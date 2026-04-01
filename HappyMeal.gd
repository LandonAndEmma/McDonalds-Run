extends StaticBody2D

class_name QuestionBlock

@export_group("Question Block Contents")
@export var coin_count: int = 1
@export var has_powerup: bool = false
@export var mushroom_scene: PackedScene
@export var coin_scene: PackedScene

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $Sprite2D/AnimationPlayer
@onready var trigger: Area2D = $Trigger
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var origin_y: float = sprite.position.y

var is_bumping: bool = false
var is_empty: bool = false

func _ready() -> void:
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	trigger.body_entered.connect(_on_body_entered)

func _on_body_entered(_body: Node2D) -> void:
	if _body is CharacterBody2D and not is_bumping and not is_empty:
		_hit_block(_body)

func _hit_block(_mario: Node2D) -> void:
	if is_empty: return
		
	is_bumping = true
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "position:y", origin_y - 8, 0.08).set_trans(Tween.TRANS_SINE)
	tween.tween_property(collision_shape, "position:y", origin_y - 8, 0.08).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position:y", origin_y, 0.08).set_trans(Tween.TRANS_SINE).set_delay(0.08)
	tween.tween_property(collision_shape, "position:y", origin_y, 0.08).set_trans(Tween.TRANS_SINE).set_delay(0.08)
	
	if has_powerup and mushroom_scene:
		_spawn_mushroom()
		_empty_block()
	else:
		coin_count -= 1
		_spawn_coin()
		if coin_count <= 0:
			_empty_block()
	
	await tween.finished
	is_bumping = false

func _empty_block() -> void:
	is_empty = true
	anim.play("Empty")

func _spawn_mushroom() -> void:
	var mushroom = mushroom_scene.instantiate()
	get_parent().add_child(mushroom)
	mushroom.global_position = global_position + Vector2(0, -16)

func _spawn_coin() -> void:
	var coin = coin_scene.instantiate()
	get_parent().add_child(coin)
	coin.spawn_from_block.call_deferred(global_position + Vector2(-4, 0))
