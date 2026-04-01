extends Node2D

var velocities = [
	Vector2(-100, -280),
	Vector2(100, -280),
	Vector2(-70, -180),
	Vector2(70, -180)
]

var gravity: float = 1000.0
@onready var pieces = get_children()

func _process(delta: float) -> void:
	var off_screen_count = 0
	
	for i in range(pieces.size()):
		if i >= velocities.size(): break
		
		velocities[i].y += gravity * delta
		pieces[i].position += velocities[i] * delta
		pieces[i].rotation += 12 * delta 
		
		if pieces[i].position.y > 600:
			off_screen_count += 1
	
	if off_screen_count >= pieces.size():
		queue_free()
