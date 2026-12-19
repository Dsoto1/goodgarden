extends Control
## Visible only during a deliberate drag. Touch and mouse share one path.
var _offset := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func steer(origin: Vector2, direction: Vector2) -> void:
	position = origin
	_offset = direction * 56.0
	show()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 59, Color("214d4966"))
	draw_arc(Vector2.ZERO, 58, 0, TAU, 36, Color("fff5d8cc"), 4, true)
	draw_circle(_offset, 23, Color("ffefc5de"))
	draw_circle(_offset, 16, Color("578866dc"))
