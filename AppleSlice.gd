extends CharacterBody2D

class_name Coin

const GRAVITY: float = 800.0
const MAX_FALL_SPEED: float = 450.0
const JUMP_FORCE: float = -260.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $Sprite2D/AnimationPlayer

var is_active: bool = false
var original_y: float
var has_bounced: bool = false

func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	original_y = global_position.y

func spawn_from_block(block_position: Vector2) -> void:
	global_position = block_position + Vector2(8, -16)
	original_y = global_position.y
	velocity.y = JUMP_FORCE
	is_active = true

func _physics_process(delta: float) -> void:
	if not is_active: return
	
	if not is_on_floor():
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)
	
	move_and_slide()
	
	if not has_bounced and global_position.y >= original_y:
		has_bounced = true
		_collect()

func _collect() -> void:
	is_active = false
	collision_layer = 0
	collision_mask = 0
	
	if anim and anim.has_animation("Collect"):
		anim.play("Collect")
		await anim.animation_finished
	
	queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.get_script().get_global_name() == "Mario":
		queue_free()
