extends BaseButton
## Drawn in the camera's water plane with a generous touch area. Each pool
## hints at what's swimming there through the size and colour of the fish.

var pool := 0
var elapsed := 0.0
var nibbling := false
var swimming := 0.0
var _tick := 0.0
const FIN := [Color("a0ece2"), Color("ffb176"), Color("ffdf75")]
const TEAL := Color("124e56")


func _ready() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size = Vector2(132, 100)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	set_process(not Settings.get_value("reduced_motion"))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	_tick += delta
	if _tick >= 0.06:
		_tick = 0.0
		queue_redraw()


func _draw() -> void:
	var phase := elapsed * 2.5 + pool * 1.7
	var middle := size * 0.5
	var lit := has_focus() or is_hovered() or nibbling
	var gold := Color("ffe692")
	var cream := Color("fff9e2")
	var ring := gold if lit else Color("cffcf6")
	# The ripples spread in the water, always at the same world position.
	var breathe := sin(phase) * 2.8
	draw_set_transform(middle, 0.0, Vector2(1.0, 0.41))
	draw_circle(Vector2(0, 5), 54, Color("103e555c"))
	draw_circle(Vector2.ZERO, 48, Color("5acfc06b"))
	draw_arc(Vector2.ZERO, 53 + breathe, 0, TAU, 40, Color("205568ba"), 7.5, true)
	draw_arc(Vector2.ZERO, 53 + breathe, 0, TAU, 40, ring, 4.5 if lit else 3.0, true)
	draw_arc(Vector2.ZERO, 61 + breathe, 0.24, 2.68, 18, cream, 2.8, true)
	draw_arc(Vector2.ZERO, 62 - breathe, PI + 0.21, TAU - 0.55, 18, Color("e1fff8b0"), 3.5, true)
	var front := -1.0 if pool == 2 else 1.0
	var swim := Vector2(4 * cos(phase), 2 * sin(phase))
	if nibbling:
		swim += Vector2(front * 18, 10)
	if swimming > 0:
		swim += Vector2(front * (18 + 25 * swimming), 10)
	draw_set_transform(middle + swim, 0.09 * sin(phase), Vector2(front, 1) * (0.74 + 0.13 * pool))
	var accent: Color = FIN[pool]
	# A forked tail, shaded back, flashing scales and one bright eye.
	draw_colored_polygon(PackedVector2Array([Vector2(15,0), Vector2(35,-13), Vector2(31,0), Vector2(35,13)]), TEAL)
	draw_colored_polygon(PackedVector2Array([Vector2(19,0), Vector2(32,-9), Vector2(29,0), Vector2(32,9)]), accent)
	draw_colored_polygon(PackedVector2Array([Vector2(-7,-9), Vector2(8,-18), Vector2(12,-8)]), TEAL)
	draw_set_transform(middle + swim, 0.09 * sin(phase), Vector2(front, 0.5) * (0.74 + 0.13 * pool))
	draw_circle(Vector2(-3, 0), 26, TEAL, true, -1, true)
	draw_circle(Vector2(-4, 0), 21, accent, true, -1, true)
	draw_arc(Vector2(-4, -2), 16, 0.16, 2.61, 14, cream, 4, true)
	draw_circle(Vector2(-15, -3), 4.4, TEAL)
	for k in 2:
		draw_arc(Vector2(1 + k * 7, -3), 5, -0.9, 1.0, 6, Color("236b7499"), 2.4)
	draw_set_transform(Vector2.ZERO)
	for k in 3:
		var b := middle + Vector2(front * (-30 - k * 6), -6 - k * 11 - 3 * sin(phase + k))
		draw_circle(b, 2.0 + k, Color("9bf0ff8a"))
		draw_circle(b, 2.0 + k, cream, false, 1.5, true)
	if lit:
		var glint := middle + Vector2(41, -17)
		draw_colored_polygon(PackedVector2Array([glint + Vector2(0,-12), glint + Vector2(3,-3), glint + Vector2(9,0), glint + Vector2(3,3), glint + Vector2(0,12), glint + Vector2(-3,3), glint + Vector2(-9,0), glint + Vector2(-3,-3)]), gold)


## A little wooden reel under a child's thumb. The brass handle makes a
## half turn and stays there until the next tap.
class Spool:
	extends Control
	var angle := 0.0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		size = Vector2(70, 70)
		set_anchors_and_offsets_preset(PRESET_CENTER_LEFT, PRESET_MODE_KEEP_SIZE, 15)

	func wind() -> void:
		if Settings.get_value("reduced_motion"):
			_turn(PI)
			return
		var tw := create_tween()
		tw.tween_method(_turn, 0.0, PI, 0.48).set_trans(Tween.TRANS_SINE)

	func _turn(to: float) -> void:
		angle = to
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(size * 0.5, angle)
		var c := Vector2.ZERO
		draw_circle(c, 31, Color("402419"), true, -1, true)
		draw_circle(c, 28, Color("ffc965"), true, -1, true)
		draw_circle(c, 25, Color("904525"), true, -1, true)
		for r in [20, 17, 14]:
			draw_circle(c, r, Color("e29746"), false, 1.5, true)
		for i in 4:
			draw_circle(Vector2.from_angle(i * PI / 2.0) * 17, 4, Color("6d2c18"))
		draw_line(c, Vector2(15, -15), Color("ffe9a2"), 6, true)
		draw_circle(c, 7, Color("faa83c"))
		draw_circle(c, 4, Color("fff4ad"))
		draw_circle(Vector2(15, -15), 10, Color("593320"))
		draw_circle(Vector2(15, -15), 8, Color("e5ae53"))
		draw_circle(Vector2(13, -17), 4, Color("fff1ad"))
