extends CharacterBody2D
class_name Burger

const SPEED: float = 30.0
const GRAVITY: float = 800.0
const MAX_FALL_SPEED: float = 450.0
const STOMP_BOUNCE: float = -320.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $Sprite2D/AnimationPlayer
@onready var squish_sfx: AudioStreamPlayer = $Squish
@onready var stomp_area: Area2D = $Area2D

var direction: int = -1
var is_dead: bool = false

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	stomp_area.collision_layer = 0
	stomp_area.collision_mask = 2
	stomp_area.body_entered.connect(_on_stomp_area_body_entered)
	anim.play("Walk")

func _physics_process(delta: float) -> void:
	if is_dead: return
	
	if not is_on_floor():
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)
	
	velocity.x = SPEED * direction
	move_and_slide()
	
	if is_on_wall():
		direction *= -1

func _on_stomp_area_body_entered(body: Node2D) -> void:
	if is_dead or not body is CharacterBody2D: return
	
	var mario_above = body.global_position.y < global_position.y
	var moving_down = body.velocity.y > 0 
	
	if mario_above and moving_down:
		_squish(body)
	else:
		if body.has_method("take_damage"):
			body.take_damage()

func _squish(mario: Node2D) -> void:
	is_dead = true
	velocity = Vector2.ZERO
	mario.velocity.y = STOMP_BOUNCE
	collision_layer = 0
	collision_mask = 0
	stomp_area.set_deferred("monitoring", false)
	anim.play("Squish")
	squish_sfx.play()
	
	await get_tree().create_timer(0.5).timeout
	queue_free()
