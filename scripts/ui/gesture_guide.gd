extends Control
## A silent example painted on the work itself. It has no focus target, input
## capture, or connection to the buttons and pieces it points at.

const DELAY := 2.6
const LENGTH := 2.8
const HONEY := Color("ffdb70")
const LIGHT := Color("fff8d2")
const EDGE := Color("64351d")
const KEY := "guidance.gestures."

var _kind: String
var _path: Callable
var _manual: bool
var _still: bool
var _time: float
var _points := PackedVector2Array()
var _hand: Texture2D
var _redraw_in := 0.0


static func learned(kind: String) -> void:
	if not kind.is_empty() and not WorldState.has_fact(KEY + kind):
		WorldState.set_fact(KEY + kind, true)


static func offer(surface: Control, kind: String, path: Callable, manual := false) -> void:
	cancel(surface)
	if kind.is_empty() or (not manual and WorldState.has_fact(KEY + kind)):
		return
	var example := new()
	example.name = "GestureGuide"
	example._kind = kind
	example._path = path
	example._manual = manual
	example._time = -0.25 if manual else -DELAY
	example.mouse_filter = Control.MOUSE_FILTER_IGNORE
	example.z_index = 12
	surface.add_child(example)
	example.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.mode_changed.connect(example.dismiss.unbind(1))


static func cancel(surface: Control) -> void:
	var old := surface.get_node_or_null("GestureGuide")
	if old:
		old.dismiss()
		surface.remove_child(old)


func dismiss() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	queue_free()


func _input(event: InputEvent) -> void:
	# Do not accept the event. The same finger that interrupts us picks up
	# the real seed. A mouse drifting over the board can still watch.
	if event.is_pressed() or event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask != 0):
		dismiss()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		dismiss()
		return
	# Wait for the directions to be spoken. Don't run through the animation
	# in one frame when a tablet comes back from sleep.
	if _time < 0 and not _manual and AudioService.is_speaking():
		return
	_time += minf(delta, .1)
	if _time < 0:
		return
	if _points.is_empty():
		# Resolve after layout and any opening motions (e.g. the scale pan).
		_points = _path.call()
		if _points.is_empty():
			dismiss()
			return
		_still = Settings.get_value("reduced_motion")
		_hand = load("res://assets/boards/garden_glove.svg")
		queue_redraw()
	if _time >= LENGTH:
		# An early stray tap or a menu interrupt never counts as a viewing.
		learned(_kind)
		dismiss()
		return
	if not _still:
		_redraw_in -= delta
		if _redraw_in <= 0:
			_redraw_in = 1.0 / 30
			queue_redraw()


func _draw() -> void:
	if _points.is_empty():
		return
	var a := _points[0]
	var b := _points[-1]
	var slide := _kind in ["slide", "pull"]
	var paired := a != b
	var t := .55 if _still else _time
	var u := smoothstep(.79, 1.87, t)
	var point := a.lerp(b, u)
	var press := smoothstep(.27, .48, t) * (1.0 - smoothstep(.60, .82, t))
	if paired:
		_trail(a, b, slide)
		_ring(b, 16 if slide else 24)
		if not slide:
			point.y -= 42.0 * sin(u * PI)
			press += smoothstep(1.81, 2.02, t) * (1.0 - smoothstep(2.43, 2.63, t))
		else:
			press = smoothstep(.27, .48, t) * (1.0 - smoothstep(2.04, 2.27, t))
		if _kind == "pour":
			var fill := .8 if _still else smoothstep(1.91, 2.59, t)
			if fill > .01:
				draw_arc(b, 32, -PI/2, TAU * fill - PI/2, 36, Color("126059"), 9, true)
				draw_arc(b, 32, -PI/2, TAU * fill - PI/2, 36, HONEY, 4, true)
	elif _kind == "turn":
		# A quarter turn in the direction the real piece will rotate.
		var angle := -.15 if _still else lerpf(-1.3, -.15, smoothstep(.42, 1.36, t))
		for color in [EDGE, HONEY]:
			draw_arc(a, 61, -1.72, angle, 26, color, 10 if color == EDGE else 5, true)
		_arrow(a + Vector2.from_angle(angle) * 61, Vector2.from_angle(angle + PI/2))
	_ring(a, 16 if slide else 24)
	if not _still:
		modulate.a = smoothstep(0, .18, t) * (1.0 - smoothstep(2.55, LENGTH, t))
		if press > .05:
			draw_arc(point, 19 if slide else 29 + 11 * press, 0, TAU, 36, Color(LIGHT, press), 4, true)
	# Turn the cuff clear of the lower rail and the piano sound buttons.
	var flip := -1.0 if a.x > size.x - 96 or b.x > size.x - 96 else 1.0
	var tilt := smoothstep(size.y - 116, size.y - 48, point.y)
	var scale_factor := .8 - .09 * press
	var offset := Vector2(0, 9 * (1.0 - press))
	# On the keyboard the wrist trails above the finger, clear of the letters.
	var angle := 2.55 if _kind == "slide" else -flip * tilt * 1.36
	draw_set_transform(point + offset, angle, Vector2(flip, 1) * scale_factor)
	draw_texture_rect(_hand, Rect2(-18, -8, 108, 126), false)


func _ring(at: Vector2, radius: float) -> void:
	draw_arc(at, radius, 0, TAU, 40, EDGE, 7, true)
	draw_arc(at, radius, 0, TAU, 40, LIGHT, 4, true)


func _trail(a: Vector2, b: Vector2, continuous: bool) -> void:
	var count := clampi(roundi(a.distance_to(b) / 22), 4, 32)
	if continuous:
		draw_line(a, b, EDGE, 7, true)
		draw_line(a, b, HONEY, 4, true)
		_arrow(a.lerp(b, .75), (b - a).normalized())
		return
	var last := a
	for i in range(1, count):
		var u := float(i) / count
		var p := a.lerp(b, u)
		p.y -= 42 * sin(PI * u)
		if i == count - 2:
			_arrow(p, (p - last).normalized())
		elif p.distance_to(a) > 30 and p.distance_to(b) > 30:
			draw_circle(p, 5, EDGE, true, -1, true)
			draw_circle(p, 3.2, HONEY, true, -1, true)
		last = p


func _arrow(at: Vector2, dir: Vector2) -> void:
	var tail := at - 13 * dir
	var side := dir.orthogonal() * 10
	var tips := PackedVector2Array([tail - side, at, tail + side])
	draw_polyline(tips, EDGE, 11, true)
	draw_polyline(tips, HONEY, 5, true)
