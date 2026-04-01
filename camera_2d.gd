extends Camera2D

@onready var sky = $"../../ColorRect"

func _ready() -> void:
	var pos = sky.position
	var size = sky.size
	limit_left = pos.x
	limit_top = pos.y
	limit_right = pos.x + size.x
	limit_bottom = pos.y + size.y
	drag_horizontal_enabled = true
	drag_vertical_enabled = true
	drag_left_margin = 0
	drag_right_margin = 0
