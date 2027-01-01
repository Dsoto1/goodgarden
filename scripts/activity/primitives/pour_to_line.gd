extends ActivityStep
## Pouring primitive, after Montessori practical-life pouring: a jug and a
## row of glasses (or dishes), each with a line to fill to. Holding the jug
## over a glass tips it and pours; letting go stops. The child watches the
## water rise. A tick closes that glass for both dragging and holding, even
## if a slow frame would have taken the liquid above its line.
##
## Some lessons begin with a glass already too full. Tap it to empty it
## and try again. A glass already at the line is safe from the first touch.
##
## Config:
##   lines: [float]     fill line for each glass, 0..1 of its height (a glass
##                      per entry; default three at 0.6)
##   starts: [float]    initial levels to check or top up (default empty)
##   labels: [String]   optional word under each glass ("half", "full")
##   tolerance: float   how close to the line counts (default 0.06)
##   rate: float        how fast the jug pours, glass-heights per second
##                      (default 0.35)
##   liquid: "water" | "milk" | "grain"   (default "water")
## Feedback keys: "too_full", "just_right", "all_good".
## Result: {"glasses": int, "pour_backs": int}

const GLASS := Vector2(90, 150)
const BASE_Y := 420.0

var glasses: Array[Control] = []
var levels: Array[float] = []
var lines: Array[float] = []
var jug: DragPiece
var pour_backs := 0
var _pouring_into := -1
var _held_glass := -1
var _jug_home := Vector2(780, 250)


func _build() -> void:
	for l: Variant in config.get("lines", [0.6, 0.6, 0.6]):
		lines.append(float(l))
	var n := lines.size()
	var spread := 620.0 / n
	for i in n:
		var g := Control.new()
		g.size = GLASS
		g.position = Vector2(60 + spread * (i + 0.5) - GLASS.x / 2.0, BASE_Y - GLASS.y)
		g.mouse_filter = Control.MOUSE_FILTER_STOP
		var index := i
		g.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				_glass_press(index, e.pressed))
		add_child(g)
		glasses.append(g)
		levels.append(_start_level(i))
	jug = DragPiece.create("jug", Vector2(120, 150))
	jug.home = _jug_home
	jug.position = jug.home
	jug.pivot_offset = Vector2(60, 75)
	jug.dropped.connect(func(_p: DragPiece) -> void: _stop_pouring())
	jug.drag_canceled.connect(_stop_pouring)
	jug.tapped.connect(func(_p: DragPiece) -> void:
		if is_done:
			return
		_pick(jug)
		if _picked:
			prompt_changed.emit(tr("Hold a glass to pour. Watch for the tick!"))
		else:
			prompt_changed.emit(_initial_prompt()))
	jug.grabbed.connect(_cancel_pick)
	add_child(jug)
	queue_redraw()


# A steady finger can time a pour without holding the jug in midair.
func _glass_press(index: int, down: bool) -> void:
	if is_done:
		return
	if down:
		if is_right(index):
			return # keep the jug picked up for the next glass
		if _picked == jug and levels[index] < lines[index] - _tol():
			clear_pick()
			jug.stop_move()
			_held_glass = index
			jug.position = glasses[index].position + Vector2(GLASS.x * .5 - 10, -125)
		else:
			if _picked:
				clear_pick()
				prompt_changed.emit(_initial_prompt())
			pour_back(index)
	elif _held_glass == index:
		_stop_pouring()


func _place_at(_point: Vector2) -> void:
	clear_pick()
	prompt_changed.emit(_initial_prompt())


func _liquid_color() -> Color:
	match str(config.get("liquid", "water")):
		"milk":
			return Color("f6f1e4")
		"grain":
			return Color("e0b45a")
	return Color(0.45, 0.68, 0.86, 0.85)


func _process(delta: float) -> void:
	super(delta)
	if is_done:
		return
	var over := _held_glass
	if jug.dragging:
		# The spout is the jug's top-left corner: it pours into the glass below it.
		var spout := jug.position + Vector2(10, 20)
		for i in glasses.size():
			var g := glasses[i]
			if spout.x > g.position.x - 20 and spout.x < g.position.x + g.size.x + 20 and spout.y < g.position.y + 30 and spout.y > g.position.y - 160:
				over = i
				break
	if over >= 0 and (is_right(over) or levels[over] > lines[over]):
		over = -1
	if over != _pouring_into:
		_pouring_into = over
		jug.rotation = -0.7 if over >= 0 and not reduced_motion else 0.0
		queue_redraw()
		if over >= 0:
			AudioService.play("place")
	if over >= 0:
		levels[over] = minf(levels[over] + float(config.get("rate", 0.35)) * delta, lines[over])
		if is_right(over):
			levels[over] = lines[over]
			_pouring_into = -1
			jug.rotation = 0.0
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if _held_glass >= 0:
			_stop_pouring()


func _stop_pouring() -> void:
	if _held_glass >= 0:
		prompt_changed.emit(tr("Tap the jug, then hold a glass to pour."))
	_held_glass = -1
	_pouring_into = -1
	jug.rotation = 0.0
	queue_redraw()
	tween_to(jug, jug.home)
	_check()


## Tapping a glass pours what's in it back into the jug.
func pour_back(i: int) -> void:
	if is_done or levels[i] <= 0.0:
		return
	if is_right(i):
		return # just right: leave it
	pour_backs += 1
	observed.emit("self_correction", {"step": config.get("id", "")})
	levels[i] = 0.0
	AudioService.play("return")
	prompt_changed.emit(tr("Poured back. Try again, and stop at the line."))
	queue_redraw()


func _tol() -> float:
	return float(config.get("tolerance", 0.06))


func is_right(i: int) -> bool:
	return absf(levels[i] - lines[i]) <= _tol()


func _check() -> void:
	var too_full := false
	for i in glasses.size():
		if levels[i] > lines[i] + _tol():
			too_full = true
	if too_full:
		say("too_full", "Oops, that glass is too full: the water is over the line. Tap the glass to pour it back.")
		return
	for i in glasses.size():
		if not is_right(i):
			if levels[i] > 0.0:
				say("not_yet", "Not quite to the line yet. Pour a little more.")
			return
	say("all_good", "Every glass is filled to its line, and not a drop spilled.")
	AudioService.play("step")
	finish({"glasses": glasses.size(), "pour_backs": pour_backs})


func _start_level(i: int) -> float:
	var starts: Array = config.get("starts", [])
	return clampf(float(starts[i]), 0.0, 1.0) if i < starts.size() else 0.0


func reset_step() -> void:
	jug.cancel_drag()
	clear_pick()
	_held_glass = -1
	_pouring_into = -1
	jug.rotation = 0
	tween_to(jug, jug.home)
	for i in levels.size():
		levels[i] = _start_level(i)
	pour_backs = 0
	prompt_changed.emit(tr(str(config.get("prompt", ""))))
	queue_redraw()


func show_hint() -> void:
	for i in glasses.size():
		if not is_right(i):
			if levels[i] > lines[i]:
				prompt_changed.emit(tr("This glass is too full. Tap it to pour it back."))
			else:
				prompt_changed.emit(tr("Tap the jug, then hold this glass. Watch for the tick!"))
			Sparkle.burst(self, glasses[i].position + Vector2(GLASS.x / 2.0, GLASS.y * (1.0 - lines[i])))
			return


func supports_hint() -> bool:
	return true


func _draw() -> void:
	# A tray under the glasses catches drips.
	BoardArt._fill(self, BoardArt._round_rect(Rect2(40, BASE_Y - 4, 680, 29), 10), Color("925835"))
	draw_line(Vector2(52, BASE_Y + 3), Vector2(708, BASE_Y + 3), Color("f3bf78"), 5.0, true)
	draw_line(Vector2(57, BASE_Y + 15), Vector2(703, BASE_Y + 15), Color("cd8c56"), 2.0, true)
	var font := UiStyle.font()
	var labels: Array = config.get("labels", [])
	for i in glasses.size():
		var r := Rect2(glasses[i].position, GLASS)
		# The rim and edge lines remain visible on both pale wood and dark liquid.
		var rim := Vector2(r.get_center().x, r.position.y)
		var edge := Color("355763")
		draw_colored_polygon(BoardArt._ellipse(Vector2(rim.x + 6, r.end.y - 2), Vector2(55, 7)), Color("522d1c45"))
		BoardArt._fill(self, BoardArt._round_rect(Rect2(r.position + Vector2(4, 0), r.size - Vector2(8, 0)), 6), Color("dff4f795"), 2.5)
		draw_polyline(PackedVector2Array([r.position + Vector2(4, 0), Vector2(r.position.x + 4, r.end.y), r.end - Vector2(4, 0), Vector2(r.end.x - 4, r.position.y)]), edge, 3.5, true)
		# The liquid, then the glass over it.
		var h := r.size.y * levels[i]
		if h > 0.0:
			draw_rect(Rect2(r.position.x + 6, r.end.y - h, r.size.x - 12, h), _liquid_color())
			draw_line(Vector2(r.position.x + 6, r.end.y - h), Vector2(r.end.x - 6, r.end.y - h), _liquid_color().darkened(0.33), 3, true)
		draw_line(r.position + Vector2(13, 15), Vector2(r.position.x + 13, r.end.y - 12), Color("ffffffa6"), 5, true)
		draw_line(r.position + Vector2(20, 15), r.position + Vector2(20, 48), Color("ffffffbf"), 2.5, true)
		BoardArt._fill(self, BoardArt._ellipse(rim, Vector2(42, 6), 36), Color("cdedf6"), 2)
		if i == _pouring_into and levels[i] < 1.0:
			var tip := jug.get_transform() * Vector2(10, 20)
			if tip.y < rim.y:
				var stream := PackedVector2Array([tip, Vector2(lerpf(tip.x, rim.x, 0.7), lerpf(tip.y, rim.y, 0.4)), rim])
				draw_polyline(stream, _liquid_color().darkened(0.3), 10, true)
				draw_polyline(stream, _liquid_color(), 6, true)
		# The line to fill to: a painted mark, green once the level is right.
		var ly := r.end.y - r.size.y * lines[i]
		draw_line(Vector2(r.position.x - 6, ly), Vector2(r.end.x + 6, ly), Color("276038") if is_right(i) else Color("a83124"), 5.0, true)
		if is_right(i):
			var at := Vector2(r.end.x + 8, ly)
			draw_circle(at, 14, Color("276038"), true, -1.0, true)
			draw_polyline(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 5), at + Vector2(7, -6)]), Color.WHITE, 3.5, true)
		if levels[i] > lines[i] + _tol():
			# Too full: drips over the side.
			for k in 3:
				draw_circle(Vector2(r.end.x + 2, r.position.y + 20 + k * 22), 4, _liquid_color())
		if i < labels.size():
			draw_string(font, Vector2(r.position.x - 20, r.end.y + 48), tr(str(labels[i])), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 40, 22, Color("3b3430"))
