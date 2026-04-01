extends StaticBody2D

class_name Plate

@onready var sprite: Sprite2D = $Sprite2D
@onready var trigger: Area2D = $Trigger
@onready var goal_audio: AudioStreamPlayer = $Goal

@export var empty_plate_texture: Texture2D

var is_activated: bool = false
var mario: Node2D

func _ready() -> void:
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	trigger.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and not is_activated:
		is_activated = true
		mario = body
		
		# Stop background music and play complete theme
		get_node("/root/Node2D/Music").stop()
		goal_audio.play()
		
		# Switch to EmptyPlate sprite
		sprite.texture = empty_plate_texture
		
		# Start auto-walk sequence
		mario.set_meta("auto_walk", true)
		mario.velocity = Vector2(60.0, 0)
		mario.get_node("SmallSprite").flip_h = false
		mario.get_node("BigSprite").flip_h = false
		
		# Wait for Mario to reach screen edge
		await _wait_for_screen_edge()
		
		# Wait for fanfare to complete
		await goal_audio.finished
		
		# Restart scene
		get_tree().reload_current_scene()

func _wait_for_screen_edge() -> void:
	var rect: Rect2 = get_parent().get_node("ColorRect").get_global_rect()
	
	while mario.global_position.x < rect.end.x - 16.0:
		await get_tree().process_frame
