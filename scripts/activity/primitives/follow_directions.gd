extends ActivityStep
## Map primitive: a squared map of the valley with landmarks drawn in (home,
## the mill, the chapel...) and a little walker. Each direction ("Go 3
## squares east") is read aloud; the child moves the walker square by square
## and sets it down where the direction ends. Younger children see an arrow
## and dots with each direction; older ones read compass words alone.
##
## Control of error: the walker only stays where the direction ends. Set
## down anywhere else, it hops back to where it started that direction, and
## the child is told which way, or how many squares, to look at again.
##
## Config:
##   grid: [cols, rows]                 (default [8, 5])
##   places: [{"icon": String, "at": [c, r], "name": String}]
##   start: [c, r]
##   steps: [{"dir": "north"|"south"|"east"|"west", "n": int}]
##   arrows: bool                       arrows and dots with each direction (default true)
## Feedback keys: "wrong_way", "count_again", "arrived", "all_good"; "{place}"
## is the landmark where the walk ends.
## Result: {"steps": int, "end": [c, r]}

const Chart := preload("res://scripts/activity/map_art.gd")
const Arrival := preload("res://scripts/activity/map_arrival.gd")
const CELL := 80.0
const DIRS := {"north": Vector2i(0, -1), "south": Vector2i(0, 1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}

var voyage := false
var arrival: Arrival
var grid := Vector2i(8, 5)
var origin := Vector2.ZERO
var walker: DragPiece
var at := Vector2i.ZERO
var step_index := -1
var steps: Array = []
var _trail: Array[Vector2i] = []


func _build() -> void:
	var g: Array = config.get("grid", [8, 5])
	grid = Vector2i(int(g[0]), int(g[1]))
	origin = Chart.CENTER - Vector2(grid) * CELL * .5
	var subject := str(context.get("activity_id", ""))
	voyage = subject in ["lake_regatta", "coast_chart"]
	steps = config.get("steps", [])
	var s: Array = config.get("start", [0, 0])
	at = Vector2i(int(s[0]), int(s[1]))
	_trail.append(at)
	walker = DragPiece.create("boat" if voyage else "figure:child", Vector2(68, 68))
	# The whole square belongs to the traveller. Even on a small tablet,
	# neighbouring squares must still accept taps for one-step directions.
	walker.illustrated_hit = _on_traveller
	walker.draw.connect(Chart.traveller.bind(walker, voyage))
	walker.position = cell_center(at) - walker.size / 2.0
	walker.home = walker.position
	walker.grabbed.connect(func(_p: DragPiece) -> void: queue_redraw())
	walker.drag_canceled.connect(queue_redraw)
	walker.dropped.connect(_on_dropped)
	walker.tapped.connect(func(_p: DragPiece) -> void: _say_step(true))
	add_child(walker)
	arrival = Arrival.new()
	add_child(arrival)
	arrival.subject = subject
	_next_step()


func _on_traveller(point: Vector2) -> bool:
	return Rect2(walker.center() - Vector2.ONE * CELL * .5, Vector2.ONE * CELL).has_point(point)


func cell_center(c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func cell_at(point: Vector2) -> Vector2i:
	var c := ((point - origin) / CELL).floor()
	return Vector2i(clampi(int(c.x), 0, grid.x - 1), clampi(int(c.y), 0, grid.y - 1))


func target() -> Vector2i:
	if step_index < 0 or step_index >= steps.size():
		return at
	var st: Dictionary = steps[step_index]
	return at + DIRS[str(st["dir"])] * int(st["n"])


func direction_text(i: int) -> String:
	var st: Dictionary = steps[i]
	var n := int(st["n"])
	return tr("Go %d %s %s.") % [n, tr("square") if n == 1 else tr("squares"), tr(str(st["dir"]))]


func words_to_read() -> PackedStringArray:
	return PackedStringArray() if config.get("arrows", true) else PackedStringArray(range(steps.size()).map(direction_text))


func place_at(c: Vector2i) -> String:
	for p: Dictionary in config.get("places", []):
		if Vector2i(int(p["at"][0]), int(p["at"][1])) == c:
			return tr(str(p.get("name", p["icon"])))
	return ""


func _next_step() -> void:
	step_index += 1
	queue_redraw()
	if step_index >= steps.size():
		var place := place_at(at)
		prompt_changed.emit(tr(str(config.get("feedback", {}).get("all_good", "You followed every direction. You're at the {place}!"))).replace("{place}", place))
		AudioService.play("step")
		walker.draggable = false
		arrival.greet(cell_center(at), _landmark(), reduced_motion)
		finish({"steps": steps.size(), "end": [at.x, at.y]})
		return
	_say_step()


## Shows and reads the next direction; `asked` is true when the child tapped
## the walker to hear it again.
func _say_step(asked := false) -> void:
	if step_index >= steps.size():
		return
	var text := direction_text(step_index)
	prompt_changed.emit(text + " " + (tr("Tap a square or move the boat.") if voyage else tr("Tap a square or move the walker.")))
	if AudioService.narrate(text, asked):
		was_spoken(text)


func free_hands(_at: Vector2) -> bool:
	return false # a tap on the board moves the child there


func _gui_input(event: InputEvent) -> void:
	# A finger anywhere on the walker's own square takes hold of the walker.
	if walker.dragging:
		walker._gui_input(event)
		accept_event()
		return
	if is_done or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if Rect2(origin, Vector2(grid) * CELL).has_point(event.position):
		var c := _meant_square(event.position)
		if c == at:
			walker._gui_input(event)
		else:
			walker.stop_move()
			walker.set_center(cell_center(c))
			_on_dropped(walker)
		accept_event()


## The square a finger means. On the line between two it is the right one.
func _meant_square(point: Vector2) -> Vector2i:
	var goal := Rect2(origin + Vector2(target()) * CELL, Vector2.ONE * CELL)
	return target() if goal.grow(CELL * 0.2).has_point(point) else cell_at(point)


func _on_dropped(p: DragPiece) -> void:
	queue_redraw()
	var c := _meant_square(p.center())
	var goal := target()
	if c == goal:
		at = c
		walker.home = cell_center(at) - walker.size / 2.0
		_trail.append(at)
		tween_to(p, walker.home, 0.12)
		AudioService.play("place")
		var place := place_at(at)
		if not place.is_empty() and step_index < steps.size() - 1:
			prompt_changed.emit(tr(str(config.get("feedback", {}).get("arrived", "Here's the {place}."))).replace("{place}", place))
		_next_step()
		return
	observed.emit("mismatch", {"step": config.get("id", "")})
	var d: Vector2i = DIRS[str(steps[step_index]["dir"])]
	var moved := c - at
	var along := moved.x * d.x + moved.y * d.y
	var across := absi(moved.x * d.y) + absi(moved.y * d.x)
	if across == 0 and along > 0:
		say("count_again", "Right way! Now count the squares again, one at a time.")
	else:
		say("wrong_way", "Look at which way to go. Which way is %s on the map?" % tr(str(steps[step_index]["dir"])))
	reject(p, cell_center(at) - p.size / 2.0)


func reset_step() -> void:
	at = _trail[0]
	_trail = [at]
	step_index = -1
	walker.draggable = true
	walker.stop_move()
	walker.home = cell_center(at) - walker.size / 2.0
	walker.position = walker.home
	_next_step()


func show_hint() -> void:
	if step_index < steps.size():
		Sparkle.burst(self, cell_center(target()))
		prompt_changed.emit(tr("Count with me, one square at a time... it's here."))


func supports_hint() -> bool:
	return true


func _landmark() -> String:
	for place: Dictionary in config.get("places", []):
		if Vector2i(place.at[0], place.at[1]) == at:
			return str(place.icon)
	return ""


func _draw() -> void:
	Chart.page(self, Rect2(origin, Vector2(grid) * CELL), grid, CELL, voyage, arrival.subject)
	for i in range(1, _trail.size()):
		Chart.route(self, cell_center(_trail[i - 1]), cell_center(_trail[i]))
	for place: Dictionary in config.get("places", []):
		var c := Vector2i(place.at[0], place.at[1])
		Chart.landmark(self, cell_center(c), place, c == at and not walker.dragging)
	Chart.compass(self)
	if step_index >= steps.size():
		Chart.arrived(self, _landmark())
	elif step_index >= 0 and config.get("arrows", true):
		var st: Dictionary = steps[step_index]
		Chart.instruction(self, Vector2(DIRS[str(st.dir)]), int(st.n))
	else:
		Chart.journal(self, voyage)
