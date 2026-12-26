extends ModalPanel
## The Learning Orchard as a child sees it: a painted garden to wander round
## with one finger. A tap on a place opens a card about it, and work opened
## from there comes back here. A prototype: only tools/orchard_preview.tscn
## opens it (docs/design/ORCHARD_PROTOTYPE.md).
##
## Nothing is counted out loud, nothing is closed, and nothing is stored: the
## orchard is worked out from what the garden already remembers.

## Everything stands there and can be touched.
signal planted

const Branch := preload("res://scripts/learning/orchard_branch.gd")
const Land := preload("res://scripts/ui/orchard/orchard_land.gd")
const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")
const Card := preload("res://scripts/ui/orchard/orchard_card.gd")
const Storybook := preload("res://scripts/ui/storybook.gd")

const SWIPE := 14.0
const HOLD := 0.55
## Fruit for each part of the tree.
const FRUITS := {"math.groups": "apple", "math.fractions": "pear", "math.number": "apple", "math.measure": "plum"}

var orchard: Branch
var land: Land
var card: Card
var spots := {} # id -> Spot
var near := true
## The garden's data and levels, for the preview and the tests. Empty means
## the open garden.
var levels := {}
var _view: Control
var _meadow: TextureRect
var _lies := Rect2()
var _bar: HFlowContainer
var _whole: Button
var _down := Vector2.INF
var _moved := false
var _said := false
var _held_since := 0
var _under: Spot
var _glide: Tween
var _waiting_for := "" # the place work was opened from
var _last_new := ""
var _calm := false


## The meadow and the way back stand there at once. The orchard is worked out
## and planted in the next frames, so that no tap waits for all of it.
func show_orchard(at := "") -> void:
	open_surface()
	clip_contents = true
	_calm = Settings.get_value("reduced_motion")
	_meadow = Storybook.Board.new() # which keeps the garden asleep behind the page
	_meadow.texture = Storybook.art("meadow")
	_meadow.mouse_filter = MOUSE_FILTER_IGNORE
	_meadow.size = size
	add_child(_meadow)
	_way_back()
	for step: Callable in [func() -> void: orchard = Branch.new(), func() -> void: orchard.map.get_ready(),
			func() -> void: orchard.read({}, levels), func() -> void: orchard.blossoms()]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		step.call()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	Storybook.place(self, _view, 0, 0, 1, 1)
	move_child(_view, _meadow.get_index() + 1)
	land = Land.new()
	_view.add_child(land)
	_plant()
	_buttons()
	resized.connect(func() -> void:
		_bar_beside_card(is_instance_valid(card))
		look_at_spot(_middle_spot(), false))
	ActivityRunner.practice_finished.connect(_came_back)
	var new := orchard.blossoms()
	look_at_spot(at if spots.has(at) else (new[0] if not new.is_empty() else orchard.skills()[0]), false)
	planted.emit()
	AudioService.narrate(tr("Your orchard. Tap a picture to see what is there."))


# --- Planting ---------------------------------------------------------------------------

func _plant() -> void:
	for skill in orchard.skills():
		land.places[skill] = Land.place_of(skill, orchard.map)
		var spot := _spot("skill", skill, orchard.name_of(skill), land.places[skill])
		_dress(spot)
	land.boughs = orchard.boughs()
	var way := PackedVector2Array()
	var told := orchard.stories()
	for n in told.size():
		var at: Vector2 = Land.STORIES[n] if n < Land.STORIES.size() else Land.STORIES.back() + Vector2(0, 300)
		var spot := _spot("story", told[n]["activity"], orchard.map.label(told[n]["activity"]), at, orchard.map.cite(told[n]["passage"]).get_slice(":", 0))
		spot.opened = told[n]["opened"]
		way.append(at - Vector2(0, 118))
	_grow_vine(way)
	_spot("shelf", orchard.book, orchard.book_name(), Land.SHELF)
	for topic in orchard.joins():
		if not Land.TOPICS.has(topic["id"]):
			continue
		var at: Vector2 = Land.TOPICS[topic["id"]][0]
		_spot("topic", topic["id"], topic["label"], at)
		var tied: String = Land.TOPICS[topic["id"]][1]
		var tint := Color("3f8f7c") if topic["id"] == "sea" else Color("c9832e")
		if tied in topic["skills"]:
			land.garlands.append([Land.swag(land.places[tied] + Vector2(60, -30), at), tint])
		for story: Dictionary in topic["stories"]:
			land.garlands.append([Land.swag(at, spots[story["activity"]].middle() - Vector2(80, 60)), tint])
	land.queue_redraw()


func _spot(kind: String, id: String, words: String, at: Vector2, under := "") -> Spot:
	var spot := Spot.new()
	spot.setup(kind, id, words, at, under)
	spots[id] = spot
	land.add_child(spot)
	spot.pressed.connect(visit.bind(id))
	spot.focus_entered.connect(func() -> void:
		spot.queue_redraw()
		if AudioService.navigated_recently():
			look_at_spot(id))
	spot.focus_exited.connect(spot.queue_redraw)
	return spot


## One picture for each lesson done, five at the most: enough to see that it
## bears fruit, too few to count against anyone.
func _dress(spot: Spot) -> void:
	spot.look = orchard.look(spot.id)
	land.looks[spot.id] = spot.look
	spot.fruit.clear()
	for lesson in orchard.done(spot.id).slice(0, 5):
		spot.fruit.append(fruit_of(spot.id))
	spot.queue_redraw()


static func fruit_of(skill: String) -> String:
	return FRUITS.get(skill.get_basename(), "apple")


func _grow_vine(way: PackedVector2Array) -> void:
	if way.is_empty():
		return
	var out := PackedVector2Array([Vector2(way[0].x - 120, 1400)])
	var before := out[0]
	for at in way:
		for n in range(1, 13):
			var t := n / 12.0
			out.append(before.lerp(at, t) + Vector2(0, sin(t * PI) * 34))
		before = at
	land.vine = out


func _way_back() -> void:
	_bar = HFlowContainer.new() # two rows of buttons with the largest words
	_bar.add_theme_constant_override("h_separation", 12)
	_bar.add_theme_constant_override("v_separation", 8)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 16)
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	# The largest words leave room for one of them.
	var back := UiStyle.story_button(tr("Back to the garden") if UiStyle.text_scale() < 1.25 else tr("Garden"), false, "back")
	back.set_meta(&"spoken", tr("Back to the garden"))
	back.name = "Leave"
	back.pressed.connect(close)
	_bar.add_child(back)


func _buttons() -> void:
	_whole = UiStyle.story_button(tr("See it all"), false, "tree")
	_whole.name = "Whole"
	_whole.pressed.connect(func() -> void: show_whole(near))
	_bar.add_child(_whole)
	var new := UiStyle.story_button(tr("Something new"), true, "bird")
	new.name = "New"
	new.pressed.connect(_show_new)
	_bar.add_child(new)
	var mine := UiStyle.story_button(tr("My basket"), true, "picnic")
	mine.name = "Basket"
	mine.pressed.connect(func() -> void: _open_card().show_basket())
	_bar.add_child(mine)
	_bar_beside_card(false)


## Each tap shows the next one in blossom.
func _show_new() -> void:
	var new := orchard.blossoms()
	if not new.is_empty():
		_last_new = new[(new.find(_last_new) + 1) % new.size()]
		visit(_last_new)


# --- Looking round -------------------------------------------------------------------------

func _scale() -> float:
	return 1.0 if near else minf(size.x / Land.LAND.x, size.y / Land.LAND.y)


## The room beside an open card.
func _room() -> Vector2:
	return Vector2(size.x - card.size.x - 24 if is_instance_valid(card) and size.x > 900 else size.x, size.y)


func look_at_spot(id: String, glide := true) -> void:
	if spots.has(id):
		_look_at(spots[id].middle() + Vector2(0, 20), glide)


func _look_at(at: Vector2, glide := true) -> void:
	_go(_room() / 2.0 - at * _scale(), glide)


func _go(to: Vector2, glide: bool) -> void:
	to = _within(to)
	if _glide:
		_glide.kill()
	if _calm or not glide:
		land.scale = Vector2.ONE * _scale()
		land.position = to
		return
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_property(land, "position", to, 0.45)
	_glide.tween_property(land, "scale", Vector2.ONE * _scale(), 0.45)


func _within(to: Vector2) -> Vector2:
	var room := _room()
	var least := room - Land.LAND * _scale()
	return Vector2(clampf(to.x, minf(least.x, 0), 0), clampf(to.y, minf(least.y, 0), 0)) + Vector2(maxf(least.x, 0), maxf(least.y, 0)) / 2.0


func land_middle() -> Vector2:
	return (_room() / 2.0 - land.position) / land.scale


func show_whole(whole: bool, at := Vector2.INF) -> void:
	if not near == whole:
		return
	var middle := at if at.is_finite() else (size / 2.0 - land.position) / land.scale
	near = not whole
	for spot: Spot in spots.values():
		spot.words_shown = near
	_whole.text = tr("Come closer") if whole else tr("See it all")
	_look_at(middle)


func _middle_spot() -> String:
	return _nearest((size / 2.0 - land.position) / land.scale, INF)


## The place nearest to a point of the land, within `most` of its edge.
func _nearest(at: Vector2, most: float) -> String:
	var found := ""
	for id: String in spots:
		var box: Rect2 = spots[id].reach()
		var away := at.distance_to(at.clamp(box.position, box.end))
		if away < most or (away == most and not found.is_empty() and at.distance_to(spots[id].middle()) < at.distance_to(spots[found].middle())):
			most = away
			found = id
	return found


func spot_at(point: Vector2) -> String:
	return _nearest((point - land.position) / land.scale, 18.0 / land.scale.x)


# --- The finger ------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if land == null: # nothing is planted yet
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = event.position
			_moved = false
			_said = false
			_held_since = Time.get_ticks_msec()
			_press(spots.get(spot_at(_down)))
			if _glide:
				_glide.kill()
				land.scale = Vector2.ONE * _scale()
		elif _down.is_finite():
			var on := _under
			_down = Vector2.INF
			_press(null)
			if not _moved and not _said:
				if on:
					AudioService.play("place")
					on.pressed.emit()
				elif not near:
					show_whole(false, (event.position - land.position) / land.scale)
				elif is_instance_valid(card):
					card.put_away()
		accept_event()
	elif event is InputEventMouseMotion and _down.is_finite():
		if not _moved and _down.distance_to(event.position) > SWIPE:
			_moved = true
			_press(null)
		if _moved:
			_go(land.position + event.relative, false)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		var way: Vector2 = {MOUSE_BUTTON_WHEEL_UP: Vector2.DOWN, MOUSE_BUTTON_WHEEL_DOWN: Vector2.UP, MOUSE_BUTTON_WHEEL_LEFT: Vector2.RIGHT, MOUSE_BUTTON_WHEEL_RIGHT: Vector2.LEFT}[event.button_index]
		if event.shift_pressed:
			way = Vector2(way.y, way.x)
		_go(land.position + way * 70.0, false)
		accept_event()


func _press(spot: Spot) -> void:
	if _under and is_instance_valid(_under):
		_under.held = false
	_under = spot
	if spot:
		spot.held = true


## The meadow lies under the land and reaches the edges of any screen.
func _lay_meadow() -> void:
	var under := Rect2(land.position, Land.LAND * land.scale)
	if under != _lies:
		_lies = under
		var all := under.merge(Rect2(Vector2.ZERO, size))
		_meadow.position = all.position
		_meadow.size = all.size


func _process(_delta: float) -> void:
	if land == null:
		_meadow.size = size
		return
	_lay_meadow()
	# As with every button in the game, a finger that rests hears the words.
	if _under and _down.is_finite() and not _moved and not _said and AudioService.reading_enabled() and Time.get_ticks_msec() - _held_since > HOLD * 1000.0:
		_said = true
		AudioService.narrate(str(_under.get_meta(&"spoken")), true)


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and is_instance_valid(card):
		card.back()
		get_viewport().set_input_as_handled()
	else:
		super(event)


# --- Cards --------------------------------------------------------------------------------------

func visit(id: String) -> void:
	if not spots.has(id):
		return
	var on: Card = _open_card()
	if not near:
		show_whole(false, spots[id].middle())
	match spots[id].kind:
		"skill":
			on.show_skill(id)
		"story":
			on.show_story(id)
		"topic":
			on.show_topic(id)
		"shelf":
			on.show_shelf()
	look_at_spot(id)


func _open_card() -> Card:
	if not is_instance_valid(card):
		card = Card.new()
		add_child(card)
		card.open_beside(self)
		_bar_beside_card(true)
	return card


## Only the two buttons that fit beside an open card stay.
func _bar_beside_card(open: bool) -> void:
	(_bar.get_node("New") as Button).visible = not open and not orchard.blossoms().is_empty()
	(_bar.get_node("Basket") as Button).visible = not open and not orchard.basket().is_empty()
	_bar.offset_right = -16.0 if not open or size.x <= 900 else -(size.x - _room().x + 8.0)


func card_closed() -> void:
	card = null
	_bar_beside_card(false)
	_look_at(land_middle())


# --- Work and back again ---------------------------------------------------------------------------

## Opens a lesson from here. The game remembers it like any other practice:
## nothing in the village changes (ActivityRunner.practise).
func play(activity: String, level := "", from := "") -> bool:
	if not ActivityRunner.practise(activity, level):
		return false
	_waiting_for = from
	AudioService.stop_narration()
	hide()
	process_mode = PROCESS_MODE_DISABLED
	return true


func _came_back(def: ActivityDefinition, completed: bool) -> void:
	if visible:
		return
	process_mode = PROCESS_MODE_ALWAYS
	show()
	if not completed:
		return
	var before := {}
	for id: String in spots:
		before[id] = [spots[id].fruit.size(), spots[id].look]
	orchard.read({}, levels)
	var grown: Array[String] = []
	for id: String in spots:
		if spots[id].kind == "skill":
			_dress(spots[id])
			if spots[id].fruit.size() > before[id][0]:
				grown.append(id)
	for story in orchard.stories():
		spots[story["activity"]].opened = story["opened"]
		spots[story["activity"]].queue_redraw()
	land.queue_redraw()
	_bar_beside_card(is_instance_valid(card))
	if is_instance_valid(card):
		card.after_work(def.id, _waiting_for if _waiting_for in grown else (grown[0] if not grown.is_empty() else ""))
	_ripen(grown)


func _ripen(grown: Array[String]) -> void:
	if grown.is_empty():
		return
	AudioService.play("celebrate")
	look_at_spot(_waiting_for if _waiting_for in grown else grown[0])
	if _calm:
		return
	for id in grown:
		var spot: Spot = spots[id]
		spot.ripe = 0.0
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(spot, "ripe", 1.0, 0.7).set_delay(0.35)
