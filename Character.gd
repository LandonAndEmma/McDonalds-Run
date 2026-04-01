extends CharacterBody2D

# --- STATUS ---
@export_group("Player State")
@export var is_big: bool = false
@export var big_mario_texture: Texture2D
@export var small_mario_texture: Texture2D

# --- PHYSICS (16px Tile Math) ---
@export_group("Horizontal Movement")
@export var max_walk_speed: float = 120.0
@export var max_run_speed: float = 200.0
@export var acceleration: float = 650.0
@export var friction: float = 900.0
@export var skid_friction: float = 1100.0

@export_group("Jump Physics")
@export var gravity_jump: float = 800.0
@export var gravity_fall: float = 1500.0
@export var jump_force_walk: float = -320.0
@export var jump_force_run: float = -358.0
@export var min_jump_force: float = -237.0
@export var death_jump_force: float = -420.0
@export var max_fall_speed: float = 450.0

# --- NODES ---
@onready var big_collision_shape: CollisionShape2D = $BigCollision
@onready var small_collision_shape: CollisionShape2D = $SmallCollision
@onready var small_sprite: Sprite2D = $SmallSprite
@onready var big_sprite: Sprite2D = $BigSprite
@onready var small_anim: AnimationPlayer = $SmallSprite/SmallSpritePlayer
@onready var big_anim: AnimationPlayer = $BigSprite/BigSpritePlayer
@onready var jump_sfx: AudioStreamPlayer = $Jump
@onready var death_sfx: AudioStreamPlayer = $DeathJingle
@onready var powerup_area: Area2D = $PowerupArea
@onready var powerup_sfx: AudioStreamPlayer = $Powerup
@onready var powerdown_sfx: AudioStreamPlayer = $Powerdown

var is_dead: bool = false
var is_invincible: bool = false
var invincibility_timer: float = 0.0
var flash_timer: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 13
	powerup_area.collision_layer = 0
	powerup_area.collision_mask = 8
	powerup_area.body_entered.connect(_on_powerup_collected)
	_update_mario_sprite()

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.y += gravity_fall * delta
		position += velocity * delta
		return
	
	if get_meta("auto_walk", false):
		velocity.x = 60.0
		_apply_gravity(delta)
		move_and_slide()
		_update_animations()
		return
	
	_update_invincibility(delta)
	_apply_gravity(delta)
	_handle_movement(delta)
	_handle_jump()
	move_and_slide()
	_handle_enemy_collisions()
	_handle_world_boundaries()
	_update_animations()

# --- CORE LOGIC ---
func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		var rising: bool = velocity.y < 0 and Input.is_action_pressed("jump")
		var gravity: float = gravity_jump if rising else gravity_fall
		velocity.y = move_toward(velocity.y, max_fall_speed, gravity * delta)

func _handle_movement(delta: float) -> void:
	var move_input: float = Input.get_axis("left", "right")
	var is_running: bool = Input.is_action_pressed("run")
	var can_sprint: bool = is_running and (is_on_floor() or abs(velocity.x) > (max_walk_speed + 10.0))
	var target_speed: float = move_input * (max_run_speed if can_sprint else max_walk_speed)
	
	if move_input != 0:
		var is_skidding: bool = (velocity.x != 0 and sign(velocity.x) != sign(move_input) and abs(velocity.x) > 5.0)
		if is_skidding:
			velocity.x = move_toward(velocity.x, 0, skid_friction * delta)
		else:
			if small_sprite: small_sprite.flip_h = (move_input < 0)
			if big_sprite: big_sprite.flip_h = (move_input < 0)
			velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, friction * delta)

func _handle_jump() -> void:
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		var fast: bool = abs(velocity.x) > (max_walk_speed + 10.0)
		velocity.y = jump_force_run if fast else jump_force_walk
		if jump_sfx: jump_sfx.play()
		
	if Input.is_action_just_released("jump") and velocity.y < min_jump_force:
		velocity.y = min_jump_force

func _handle_world_boundaries() -> void:
	var boundary_node: Control = get_parent().get_node_or_null("ColorRect") as Control
	if not boundary_node: return
	
	var rect: Rect2 = boundary_node.get_global_rect()
	if global_position.x < rect.position.x:
		global_position.x = rect.position.x
		velocity.x = 0
	elif global_position.x > rect.end.x - 16.0:
		global_position.x = rect.end.x - 16.0
		velocity.x = 0
		
	if global_position.y > rect.end.y:
		global_position.y = rect.end.y - 16.0
		die()

func _update_animations() -> void:
	if is_dead: return
	
	var current_anim: AnimationPlayer = big_anim if is_big else small_anim
	if not current_anim: return
	
	if not is_on_floor():
		current_anim.play("Jump")
		current_anim.speed_scale = 1.0
	else:
		var move_input: float = Input.get_axis("left", "right")
		var is_skidding: bool = (move_input != 0 and sign(velocity.x) != sign(move_input) and abs(velocity.x) > 5.0)
		
		if is_skidding:
			current_anim.play("Skid")
			current_anim.speed_scale = 1.0
		elif abs(velocity.x) > 5.0:
			current_anim.play("Walk")
			current_anim.speed_scale = max(0.6, abs(velocity.x) / max_walk_speed)
		else:
			current_anim.play("Idle")
			current_anim.speed_scale = 1.0

func _handle_enemy_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		
		if collider and collider.has_method("get_script") and collider.get_script():
			if collider.get_script().get_global_name() == "Burger":
				var collision_normal = collision.get_normal()
				if abs(collision_normal.x) > 0.5:
					take_damage()
					return

func die() -> void:
	if is_dead or get_meta("auto_walk", false): return
	
	if is_big: become_small()
	
	is_dead = true
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	
	get_node("/root/Node2D/Music").stop()
	death_sfx.play()
	small_anim.speed_scale = 1.0
	small_anim.play("Death")
	
	await get_tree().create_timer(0.5).timeout
	velocity.y = death_jump_force
	set_physics_process(true)
	
	await get_tree().create_timer(3.0).timeout
	get_tree().reload_current_scene()

func become_big() -> void:
	is_big = true
	_update_mario_sprite()

func become_small() -> void:
	is_big = false
	_update_mario_sprite()

func take_damage() -> void:
	if is_invincible or get_meta("auto_walk", false): return
		
	if is_big:
		powerdown_sfx.play()
		become_small()
		start_invincibility(2.0)
	else:
		die()

func start_invincibility(duration: float) -> void:
	is_invincible = true
	invincibility_timer = duration
	flash_timer = 0.0

func _update_invincibility(delta: float) -> void:
	if not is_invincible: return
	
	invincibility_timer -= delta
	flash_timer += delta
	
	var should_flash: bool = int(flash_timer * 15) % 2 == 0
	var target_color = Color(1, 1, 1, 0.2) if should_flash else Color.WHITE
	
	small_sprite.modulate = target_color
	big_sprite.modulate = target_color
	
	if invincibility_timer <= 0:
		is_invincible = false
		small_sprite.modulate = Color.WHITE
		big_sprite.modulate = Color.WHITE

func _update_mario_sprite() -> void:
	small_sprite.visible = not is_big
	big_sprite.visible = is_big
	
	if is_big and big_mario_texture:
		big_sprite.texture = big_mario_texture
	elif not is_big and small_mario_texture:
		small_sprite.texture = small_mario_texture
	
	big_collision_shape.set_deferred("disabled", not is_big)
	small_collision_shape.set_deferred("disabled", is_big)

func _on_powerup_collected(powerup: Node2D) -> void:
	if not powerup_sfx: return
		
	powerup_sfx.play()
	
	if powerup and powerup.get_script().get_global_name() == "Mushroom":
		become_big()
		powerup.queue_free()
