extends CharacterBody2D

class_name Mushroom

const SPEED: float = 50.0
const GRAVITY: float = 800.0
const MAX_FALL_SPEED: float = 450.0
const SPAWN_BOUNCE_FORCE: float = -80.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collection_area: Area2D = $CollectionArea

var direction: int = 1
var has_spawned: bool = false

func _ready() -> void:
	collision_layer = 8
	collision_mask = 3
	
	collection_area.collision_layer = 0
	collection_area.collision_mask = 2
	collection_area.body_entered.connect(_on_body_entered)
	
	# Set collection area size
	(collection_area.get_child(0) as CollisionShape2D).shape.size = Vector2(20, 20)
	
	_spawn_bounce()

func _spawn_bounce() -> void:
	velocity.y = SPAWN_BOUNCE_FORCE
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "position:y", sprite.position.y - 4, 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position:y", sprite.position.y, 0.2).set_trans(Tween.TRANS_SINE).set_delay(0.2)
	await tween.finished
	has_spawned = true

func _physics_process(delta: float) -> void:
	if not has_spawned:
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)
		move_and_slide()
		return
	
	if not is_on_floor():
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)
	
	velocity.x = SPEED * direction
	move_and_slide()
	
	if is_on_wall():
		direction *= -1

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("_on_powerup_collected"):
		body._on_powerup_collected(self)
