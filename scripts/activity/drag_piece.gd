class_name DragPiece
extends Control
## A concrete material the child can pick up and move: a seed, a peg, a plate,
## a wooden figure. Works the same for mouse and touch (touch arrives as
## emulated mouse events). The owning step decides what a drop means.

## Emitted once a press becomes a drag. Most boards empty a slot here.
signal grabbed(piece: DragPiece)
signal dropped(piece: DragPiece)
signal drag_canceled
## Pressed and released without moving: used to lay figures down / stand them up.
signal tapped(piece: DragPiece)
signal pose_changed

var kind := ""
## Extra drawing data (label, color) for PieceArt.
var data: Dictionary = {}
var draggable := true
var selected := false:
	set(value):
		selected = value
		queue_redraw()
var dragging := false
## Where the piece rests when not placed; steps update this.
var home := Vector2.ZERO
## Whatever slot/hole the piece currently sits in, if any.
var placed_in: Variant = null:
	set(value):
		placed_in = value
		queue_redraw() # the "inside" outline comes and goes with it
var lying := false
## A story illustration can paint the figure at a different scale, while the
## original control still owns taps, drags, and its position on the board.
var illustrated_hit: Callable

var _grab_offset := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _moved := false
var _lift_tween: Tween

## Small pieces (a seed, a fork) can be picked up from a little around them:
## at least this many board units across, for small fingers.
const MIN_TOUCH := 64.0
## A finger that comes down on the table this close to a loose piece (in
## pixels, about 6 mm on a small tablet) means that piece.
const BESIDE := 34.0
## A press that moves less than this (in pixels) is a tap, not a drag.
const TAP_SLOP := 16.0


static func create(piece_kind: String, piece_size: Vector2, piece_data: Dictionary = {}) -> DragPiece:
	var p := DragPiece.new()
	p.kind = piece_kind
	p.data = piece_data
	p.size = piece_size
	p.pivot_offset = piece_size / 2.0
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return p


func center() -> Vector2:
	return position + size / 2.0


func set_center(c: Vector2) -> void:
	position = c - size / 2.0


## A card may be bigger on the table than in its place. Its middle stays where
## it is, also under a finger that holds it.
func reshape(to: Vector2) -> void:
	var middle := center()
	_grab_offset += (to - size) / 2.0
	size = to
	pivot_offset = to / 2.0
	set_center(middle)


func set_lying(value: bool) -> void:
	lying = value
	rotation = PI / 2.0 if lying else 0.0
	pose_changed.emit()


## Of pieces that lie close together a finger means the one it is on, or else
## the nearest. (The engine alone would take the one drawn last.)
func _has_point(point: Vector2) -> bool:
	var at := get_transform() * point
	if illustrated_hit.is_valid():
		return illustrated_hit.call(at)
	var mine := _beside(at)
	if mine == INF or dragging or not get_parent():
		return mine < INF
	for other in get_parent().get_children():
		if other == self or not other is DragPiece or not other.visible or other.mouse_filter == MOUSE_FILTER_IGNORE or other.illustrated_hit.is_valid():
			continue
		var its: float = other._beside(at)
		if its < mine or (its == mine and at.distance_squared_to(other.center()) < at.distance_squared_to(center())):
			return false
	return true


## How far a place on the board lies beside the piece: 0 when it is on it, INF
## where a finger no longer reaches it. With a finger on both, or beside both,
## what is fixed in its place comes after anything that can be picked up.
func _beside(at: Vector2) -> float:
	var point := get_transform().affine_inverse() * at
	# Keep a small piece easy to catch as the board scales down.
	var zoom := maxf(0.5, get_global_transform().x.length())
	var least := maxf(MIN_TOUCH, 64.0 / zoom)
	var grow := (Vector2.ONE * least - size).max(Vector2.ZERO) / 2.0
	# Most hit tests are nowhere near this piece. Only consult the board
	# for the narrow strip where extra finger reach could change the answer.
	if not Rect2(-grow, size + grow * 2.0).has_point(point):
		grow = grow.max(Vector2.ONE * BESIDE / zoom)
		if not Rect2(-grow, size + grow * 2.0).has_point(point) or not _wanted(at):
			return INF
	var off := point.distance_to(point.clamp(Vector2.ZERO, size))
	if draggable:
		return off
	return 0.001 if off == 0.0 else off + 1000.0


## Loose on a table where nothing is picked up yet, so a finger beside it can
## hardly mean anything else. A mouse needs no help.
func _wanted(at: Vector2) -> bool:
	var board := get_parent() as ActivityStep
	return draggable and placed_in == null and board != null and board.free_hands(at) and not AudioService.pointer_is_mouse()


func _draw() -> void:
	if selected:
		var ring := Rect2(Vector2.ZERO, size).grow(7)
		draw_rect(ring, Color("fff4a849"))
		draw_rect(ring, Color("544026"), false, 8)
		draw_rect(ring, Color("ffdf76"), false, 5)
	if illustrated_hit.is_valid():
		return
	# A soft shadow on the table; it grows and drifts while the piece is lifted.
	# Felt figures lie flat on the felt, so they only cast one while held.
	if kind.begins_with("figure:") and not dragging:
		PieceArt.draw(self, kind, size, false, data)
		return
	if data.get("flat", false):
		PieceArt.draw(self, kind, size, false, data) # brings a shadow of its own
		return
	var foot := size.y * (0.8 if not str(data.get("label", "")).is_empty() else 0.9)
	var lift := 7.0 if dragging else 0.0
	var r := Vector2(size.x * 0.42, maxf(4.0, size.y * 0.1)) * (1.15 if dragging else 1.0)
	var shadow := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		shadow.append(Vector2(size.x / 2.0 + lift * 0.6 + cos(a) * r.x, foot + lift + sin(a) * r.y))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.12 if dragging else 0.18))
	if placed_in is DropSlot and not dragging and not data.get("plain", false):
		_draw_inside_outline()
	PieceArt.draw(self, kind, size, false, data)


## A soft warm outline around a piece that is in its place, so the child can
## see at a glance what has gone in. Cards and tiles get a rounded box; other
## pieces a ring.
func _draw_inside_outline() -> void:
	var c := Color(1.0, 0.88, 0.5, 0.85)
	var w := 2.5
	if kind.begins_with("letter:") or kind.begins_with("word:") or kind.begins_with("card_") or kind == "unit_block":
		var r := Rect2(Vector2(-3, -3), size + Vector2(6, 6))
		draw_rect(r, Color(c, 0.18))
		draw_rect(r, c, false, w)
	else:
		var pts := PackedVector2Array()
		var rad := size / 2.0 + Vector2(3, 3)
		for i in 33:
			var a := TAU * i / 32.0
			pts.append(size / 2.0 + Vector2(cos(a) * rad.x, sin(a) * rad.y))
		draw_colored_polygon(pts.slice(0, 32), Color(c, 0.16))
		draw_polyline(pts, c, w, true)


## A little lift when picked up, and a settle when set down.
func _lift(up: bool) -> void:
	_end_lift()
	var goal := Vector2.ONE * (1.08 if up else 1.0)
	if Settings.get_value("reduced_motion"):
		scale = goal
	else:
		_lift_tween = create_tween()
		_lift_tween.tween_property(self, "scale", goal, 0.1)
	queue_redraw()


func _end_lift() -> void:
	if _lift_tween and _lift_tween.is_valid():
		_lift_tween.kill()


## A small bounce when a piece lands in its place.
func settle() -> void:
	if Settings.get_value("reduced_motion"):
		return
	_end_lift()
	scale = Vector2.ONE * 1.14
	_lift_tween = create_tween()
	_lift_tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if dragging and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		cancel_drag()


func cancel_drag() -> void:
	if not dragging:
		return
	dragging = false
	z_index = 0
	_lift(false)
	# grabbed already vacated the old slot. Leave the piece available
	# without passing a made-up drop or tap to the board.
	if _moved:
		position = home
	drag_canceled.emit()


func _gui_input(event: InputEvent) -> void:
	var board := get_parent() as ActivityStep
	if board and board.is_done:
		cancel_drag()
		return
	# TAKEN in tools/web_sound.gd sends a lost touch far off the left
	# edge. Godot also sends an internal release when GUI focus is lost.
	if dragging and event is InputEventMouse and (event.global_position.x < -2000 or event.device < InputEvent.DEVICE_ID_EMULATION or (event is InputEventMouseButton and event.canceled)):
		cancel_drag()
		accept_event()
		return
	if not draggable:
		# Fixed examples in a pattern and fitted letters still speak on tap.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			tapped.emit(self)
			accept_event()
		return
	# Positions come from the event (not the hardware mouse) so touch, mouse and
	# the gamepad's virtual cursor all drive pieces the same way.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			cancel_drag()
			dragging = true
			_moved = false
			_press_pos = event.global_position
			# A finger that came down beside it soon has the piece under it.
			_grab_offset = size / 2.0
			if not illustrated_hit.is_valid():
				_grab_offset += (_to_parent(event.global_position) - center()).limit_length(size.length() / 2.0)
			z_index = 10
			move_to_front()
			_lift(true)
			AudioService.play("place")
		elif dragging:
			# A quick stroke may begin and end between two rendered frames.
			# Use its actual endpoint even when no motion sample got through.
			_follow(event.global_position)
			dragging = false
			z_index = 0
			_lift(false)
			if _moved:
				dropped.emit(self)
			else:
				tapped.emit(self)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		accept_event()
		_follow(event.global_position)


func _follow(point: Vector2) -> void:
	if not _moved:
		# A wobbly tap must leave both the picture and its count intact.
		if point.distance_to(_press_pos) <= TAP_SLOP:
			return
		_moved = true
		stop_move()
		grabbed.emit(self)
	var parent_size: Vector2 = get_parent().size if get_parent() is Control else ActivityStep.BOARD_SIZE
	var p: Vector2 = _to_parent(point) - _grab_offset
	position = p.clamp(-size / 2.0, parent_size - size / 2.0)


## A new drag can interrupt a piece still sliding into place or back home.
func stop_move() -> void:
	var old: Tween = get_meta(&"move_tween") if has_meta(&"move_tween") else null
	if old and old.is_valid():
		old.kill()


func _to_parent(viewport_point: Vector2) -> Vector2:
	return (get_parent() as CanvasItem).get_global_transform_with_canvas().affine_inverse() * viewport_point
