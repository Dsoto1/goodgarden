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

const PourArt := preload("res://scripts/activity/pour_art.gd")
const GLASS := Vector2(90, 150)
const BASE_Y := 420.0

var glasses: Array[PourArt] = []
var levels: Array[float] = []
var lines: Array[float] = []
var jug: DragPiece
var pour_backs := 0
var _pouring_into := -1
var _held_glass := -1
var _jug_home := Vector2(780, 250)
var _source: String
var _vessel: String


func _build() -> void:
	for l: Variant in config.get("lines", [0.6, 0.6, 0.6]):
		lines.append(float(l))
	var activity := str(context.get("activity_id", ""))
	var setting: Array = PourArt.TABLES.get(activity, PourArt.TABLES.home_pour_water)
	_source = tr(setting[2])
	_vessel = tr("glass") if setting[1] == "bell" else tr(setting[1])
	var liquid := "honey" if activity == "abbey_honey" else str(config.get("liquid", "water"))
	var labels: Array = config.get("labels", [])
	var tray := Control.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.draw.connect(PourArt.tray.bind(tray, BASE_Y, setting[0]))
	add_child(tray)
	var n := lines.size()
	var spread := 620.0 / n
	for i in n:
		var label := tr(str(labels[i])) if i < labels.size() else ""
		var g := PourArt.new(setting[1], liquid, lines[i], label)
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
	jug = DragPiece.create("jug", Vector2(120, 150), {"painting": setting[0]})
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
			prompt_changed.emit(tr("Hold a %s to pour. Watch for the tick!") % _vessel)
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
			# Leave the handle on a feeder and the fill mark in view.
			jug.position = glasses[index].position + Vector2(GLASS.x * .5 - 10, -185)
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
		prompt_changed.emit(tr("Tap the %s, then hold a %s to pour.") % [_source, _vessel])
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
				prompt_changed.emit(tr("This one is too full. Tap it to pour it back."))
			else:
				prompt_changed.emit(tr("Tap the %s, then hold this %s. Watch for the tick!") % [_source, _vessel])
			Sparkle.burst(self, glasses[i].position + Vector2(GLASS.x / 2.0, GLASS.y * (1.0 - lines[i])))
			return


func supports_hint() -> bool:
	return true


func _draw() -> void:
	for i in glasses.size():
		glasses[i].display(levels[i], is_right(i))
	if _pouring_into < 0:
		return
	var g := glasses[_pouring_into]
	var rim := g.position + Vector2(g.size.x * .5, 0)
	var lip: Vector2 = PourArt.LIPS[jug.data.painting]
	var tip := jug.get_transform() * lip
	if tip.y < rim.y:
		var stream := PackedVector2Array([tip, Vector2(lerpf(tip.x, rim.x, .7), lerpf(tip.y, rim.y, .4)), rim])
		var ink: Color = PourArt.FLUID.get(g.liquid, PourArt.FLUID.water)
		if g.liquid == "grain":
			# Separate seeds along the arc. Follow the rise of the feed,
			# so there is no timer or extra animation to run while idle.
			var progress := 0. if reduced_motion else fmod(levels[_pouring_into] * 15., 1.)
			for i in 9:
				var t := (i + progress) / 9.
				var at := tip.bezier_interpolate(stream[1], stream[1], rim, t)
				at.x += 2. if i % 2 else -2.
				draw_circle(at, 5., ink.darkened(.48), true, -1., true)
				draw_circle(at, 3., PourArt.CREAM if i % 2 else ink, true, -1., true)
		else:
			draw_polyline(stream, ink.darkened(.45 if g.liquid == "milk" else .3), 10., true)
			draw_polyline(stream, ink, 6., true)
