extends StaticBody2D

class_name BrickBlock

@export var is_breakable: bool = true
@export var debris_scene: PackedScene

var is_bumping: bool = false
@onready var sprite: Sprite2D = $Sprite2D
@onready var trigger: Area2D = $Trigger
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var bump_sfx: AudioStreamPlayer = $Bump
@onready var origin_y: float = sprite.position.y

func _ready() -> void:
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	trigger.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and not is_bumping:
		var mario_is_big = body.get("is_big") == true
		
		if mario_is_big and is_breakable:
			break_block()
		else:
			bump()

func bump() -> void:
	bump_sfx.play()
	is_bumping = true
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "position:y", origin_y - 8, 0.08).set_trans(Tween.TRANS_SINE)
	tween.tween_property(collision_shape, "position:y", origin_y - 8, 0.08).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position:y", origin_y, 0.08).set_trans(Tween.TRANS_SINE).set_delay(0.08)
	tween.tween_property(collision_shape, "position:y", origin_y, 0.08).set_trans(Tween.TRANS_SINE).set_delay(0.08)
	await tween.finished
	is_bumping = false

func break_block() -> void:
	var debris = debris_scene.instantiate()
	get_parent().add_child(debris)
	debris.global_position = global_position + Vector2(8, 8)
	queue_free()
