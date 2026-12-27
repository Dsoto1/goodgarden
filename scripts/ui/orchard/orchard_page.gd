extends ModalPanel
## The Learning Orchard as a child sees it. Astra's painted meadow comes first
## (painted_orchard.gd). "All the trees" leads on to the wide one, with a tree
## for each subject. A tap goes in among that subject's branches, one finger
## moves about there, two fingers come closer or stand back, and a tap on a
## place opens a card about it. Work opened from there comes back here.
## In preview: see scripts/learning/orchard_gate.gd and
## docs/design/ORCHARD_PROTOTYPE.md.
##
## Nothing is counted out loud, nothing is closed, and nothing is stored: the
## orchard is worked out from what the garden already remembers.

## Everything on the page stands there: the painted one, or a new ground.
signal planted

const Orchard := preload("res://scripts/learning/orchard.gd")
const Ground := preload("res://scripts/ui/orchard/orchard_ground.gd")
const Meadow := preload("res://scripts/ui/orchard/orchard_meadow.gd")
const Grove := preload("res://scripts/ui/orchard/orchard_grove.gd")
const Arbour := preload("res://scripts/ui/orchard/orchard_arbour.gd")
const Card := preload("res://scripts/ui/orchard/orchard_card.gd")
const Front := preload("res://scripts/ui/orchard/painted_orchard.gd")
const Celebration := preload("res://scripts/ui/milestone_card.gd")
const Storybook := preload("res://scripts/ui/storybook.gd")

const SWIPE := 14.0
const HOLD := 0.55
## Closer than this the words can be read, and the places are buttons.
const READABLE := 0.6
## Pieces painted in each frame.
const PIECES := 4

var orchard: Orchard
var front: Front # Astra's paintings, while they are the page
var meadow: Meadow
var ground: Ground # the one looked at
var card: Card
var zoom := 1.0
## The garden's levels, for the preview and the tests.
var levels := {}
var _view: Control
var _paper: TextureRect
var _bar: HFlowContainer
var _down := Vector2.INF
var _moved := false
var _said := false
var _held_since := 0
var _under := ""
var _fingers := {} # index -> where: two of them bring it closer
var _spread := 0.0
var _between := Vector2.ZERO
var _glide: Tween
var _was := Rect2()
var _going := false # on the way from one ground to another
var _after := Callable() # what to do once it has grown
var _to_learn: Array[String] = [] # subjects not yet looked into
var _waiting_for := "" # the place work was opened from
var _last_new := ""
var _calm := false


## The meadow and the way back stand there at once. The orchard is worked out
## and painted in the next frames, so that no tap waits for all of it. `at` is a
## subject, a skill, a story or a lesson to go straight to.
func show_orchard(at := "") -> void:
	open_surface()
	clip_contents = true
	_calm = Settings.get_value("reduced_motion")
	_paper = Storybook.Board.new() # which keeps the garden asleep behind the page
	_paper.texture = Storybook.art("meadow")
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.size = size
	add_child(_paper)
	_way_back()
	for step: Callable in [func() -> void: orchard = Orchard.new(), func() -> void: orchard.map.get_ready(), func() -> void: orchard.read({}, levels)]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		step.call()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	ActivityRunner.practice_finished.connect(_came_back)
	if at.is_empty():
		show_front()
	else:
		show_wide(at)


# --- The painted front ------------------------------------------------------------------------

## The page a child comes to first.
func show_front() -> void:
	if front == null:
		front = Front.new()
		Storybook.place(self, front, 0, 0, 1, 1)
		front.leave.connect(close)
		front.wide.connect(show_wide)
		front.practice.connect(func(id: String, level: String) -> void: play(id, level))
		front.scrapbook.connect(_open_book.bind("ribbons"))
		front.display_keepsake.connect(_display)
		front.present.connect(func() -> void: celebrate(Milestones.waiting()))
		front.laid.connect(func() -> void: planted.emit(), CONNECT_ONE_SHOT)
		front.setup(orchard)
		AudioService.narrate(tr("Your orchard. Tap a tree to go in."))
	else:
		_away_with_card()
		front.refresh()
		AudioService.play("page")
	front.show()
	_bar.hide()
	if _view:
		_view.hide()


## A keepsake goes to the shelf over the bed, or comes down.
func _display(entry: Dictionary, there: bool) -> void:
	Milestones.put_on_shelf(entry, there)
	SaveService.autosave()
	AudioService.play("place")
	front.refresh()
	var what := tr(Milestones.keepsake(entry)["name"])
	AudioService.narrate((tr("%s stands on the shelf in your room.") if there else tr("%s, to keep.")) % what)


func at_front() -> bool:
	return front != null and front.visible


## All the trees there are, or straight in among the ones of `at`.
func show_wide(at := "") -> void:
	if front:
		front.hide()
	_bar.show()
	if meadow == null:
		_plant()
	_view.show()
	if not orchard.map.subjects.has(at) and orchard.subject_of(at).is_empty():
		at = orchard.place_of(at) # a lesson: where it grew
	var subject := _subject_of(at)
	if subject.is_empty():
		if ground != meadow:
			_stand_on(meadow)
	else:
		enter(subject, at if at != subject else "", at != subject and front != null)


func _plant() -> void:
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	Storybook.place(self, _view, 0, 0, 1, 1)
	move_child(_view, _paper.get_index() + 1)
	# Going straight to a Bible story or a skill can bypass the map entirely.
	# The page must still own the map and release its artwork on close.
	meadow = Meadow.new()
	meadow.hide()
	_attach(meadow)
	meadow.lay(orchard, "")
	meadow.now = orchard.subject_of(orchard.current())
	meadow.ribbons = Milestones.on_subjects(orchard.map)
	_buttons()
	resized.connect(_resized)
	for subject: String in orchard.subjects():
		if subject != Orchard.SCRIPTURE:
			_to_learn.append(subject)


func _subject_of(at: String) -> String:
	return at if orchard.map.subjects.has(at) else orchard.subject_of(at)


# --- From one ground to another ---------------------------------------------------------

func _attach(plot: Ground) -> void:
	_view.add_child(plot)
	plot.chosen.connect(_choose)
	plot.reached.connect(func(spot: Control) -> void: look_at_place(spot.id))


func _stand_on(new: Ground, at := Vector2.INF) -> void:
	if ground and ground != meadow:
		ground.queue_free()
	elif ground:
		ground.hide()
	ground = new
	if ground.get_parent() == null:
		_attach(ground)
	ground.show()
	_paper.texture = ground.backdrop
	_was = Rect2()
	zoom = _least() if not at.is_finite() else ground.near
	_look_at(at if at.is_finite() else ground.size / 2.0, false)
	ground.begin(at if at.is_finite() else ground.size / 2.0)
	_bar_beside_card(is_instance_valid(card))


## In among a subject's trees, at one place or at what is new there. `visiting`
## opens the card of that place as well.
func enter(subject: String, at := "", visiting := false) -> void:
	if _going or orchard == null or not orchard.map.subjects.has(subject):
		return
	if ground == null or ground.id != subject:
		_to_learn.erase(subject)
		if not visiting:
			_away_with_card()
		if ground == meadow and not _calm and meadow.places.has(subject):
			# A step towards the tree, and there they are.
			_going = true
			zoom = meadow.most
			_look_at(meadow.places[subject], true)
			await get_tree().create_timer(0.3).timeout
			_going = false
			if not is_inside_tree():
				return
		var new: Ground = Arbour.new() if subject == Orchard.SCRIPTURE else Grove.new()
		new.lay(orchard, subject)
		if new is Grove:
			new.ribbons = Milestones.on_skills(orchard)
		_last_new = ""
		if not new.places.has(at):
			var fresh := orchard.blossoms(subject)
			at = fresh[0] if not fresh.is_empty() else str(new.places.keys()[0])
		meadow.now = subject
		meadow.renew(subject)
		_stand_on(new, new.places[at])
		if not visiting:
			AudioService.narrate(orchard.subject_name(subject))
	elif ground.places.has(at):
		look_at_place(at)
	if visiting:
		visit(at)


## Back to all the trees.
func step_out() -> void:
	if ground == meadow or _going:
		return
	if is_instance_valid(card):
		card.put_away()
	_stand_on(meadow)
	AudioService.play("page")


## To where the child is now: the place of what they did last.
func show_mine() -> void:
	var at := orchard.current()
	_away_with_card()
	enter(orchard.subject_of(at), at)
	if ground != meadow and zoom < READABLE:
		show_whole(false, ground.places.get(at, ground.size / 2.0))


func _away_with_card() -> void:
	if is_instance_valid(card):
		card.put_away()


func _choose(id: String) -> void:
	if ground == meadow:
		enter(id)
	else:
		visit(id)


# --- The buttons below --------------------------------------------------------------------

func _way_back() -> void:
	_bar = HFlowContainer.new() # two rows of buttons with the largest words
	_bar.add_theme_constant_override("h_separation", 10)
	_bar.add_theme_constant_override("v_separation", 8)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 14)
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	_button("Leave", tr("Garden"), "back", _step_back).set_meta(&"spoken", tr("Back to the garden"))


## Out of the wide orchard to the painted one, if that is where the child came from.
func _step_back() -> void:
	if front and not at_front():
		show_front()
	else:
		close()


func _button(called: String, words: String, icon: String, then: Callable, first := false) -> Button:
	var b := UiStyle.story_button(words, first, icon)
	b.name = called
	b.pressed.connect(then)
	_bar.add_child(b)
	return b


func _buttons() -> void:
	_button("Trees", tr("All the trees"), "tree", step_out)
	_button("Whole", tr("See it all"), "lens", func() -> void: show_whole(zoom > _least() * 1.05))
	_button("Mine", tr("Where I was"), "walk", show_mine, true)
	_button("New", tr("Something new"), "bird", _show_new, true)
	_button("Book", tr("My scrapbook"), "journal", _open_book.bind("learned"), true)


## Only what fits beside an open card stays.
func _bar_beside_card(open: bool) -> void:
	if not _bar.has_node("Trees"):
		return
	var inside := ground != meadow
	_bar.get_node("Leave").text = tr("My orchard") if front else tr("Garden")
	_bar.get_node("Leave").set_meta(&"spoken", tr("Back to the garden") if front == null else tr("My orchard"))
	_bar.get_node("Trees").visible = inside
	_bar.get_node("Whole").visible = inside and not open
	_bar.get_node("Mine").visible = not open
	_bar.get_node("New").visible = not open and (not inside or not orchard.blossoms(ground.id).is_empty())
	_bar.get_node("Book").visible = not inside # one row of buttons in among the trees
	_bar.offset_right = -14.0 if not open or size.x <= 900 else -(size.x - _room().x + 6.0)


## Each tap shows the next one in blossom: here, or one of each subject.
func _show_new() -> void:
	if ground != meadow:
		var fresh := orchard.blossoms(ground.id)
		if not fresh.is_empty():
			_last_new = fresh[(fresh.find(_last_new) + 1) % fresh.size()]
			visit(_last_new)
		return
	var mine := orchard.subject_of(orchard.current())
	var fresh := orchard.blossoms(mine)
	for subject: String in orchard.subjects():
		if fresh.is_empty():
			fresh = orchard.blossoms(subject)
	if not fresh.is_empty():
		_last_new = fresh[0]
		enter(orchard.subject_of(fresh[0]), fresh[0], true)


## What was made and done is kept in one place: the scrapbook.
func _open_book(section := "learned") -> void:
	var book := JournalPanel.new()
	_aside(true)
	get_parent().add_child(book)
	book.closed.connect(func() -> void: _aside(false), CONNECT_ONE_SHOT)
	book.show_section(section)


## Out of the way for the scrapbook, a piece of work or a celebration.
func _aside(away: bool) -> void:
	AudioService.stop_narration()
	process_mode = PROCESS_MODE_DISABLED if away else PROCESS_MODE_ALWAYS
	visible = not away


# --- Looking round -------------------------------------------------------------------------

## The room beside an open card and above the buttons.
func _room() -> Vector2:
	var wide := size.x - card.size.x - 24 if is_instance_valid(card) and size.x > 900 else size.x
	return Vector2(wide, size.y - _bar.size.y - 20.0)


## How far one can stand back: until all of it is seen.
func _least() -> float:
	var room := _room()
	return minf(1.0, minf(room.x / ground.size.x, room.y / ground.size.y))


func look_at_place(id: String, glide := true) -> void:
	if ground.places.has(id):
		_look_at(ground.places[id] + Vector2(0, 24), glide)


func _look_at(at: Vector2, glide := true) -> void:
	_go(_room() / 2.0 - at * zoom, glide)


func _go(to: Vector2, glide: bool) -> void:
	to = _within(to)
	if _glide:
		_glide.kill()
	if _calm or not glide:
		ground.scale = Vector2.ONE * zoom
		ground.position = to
		return
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_property(ground, "position", to, 0.45)
	_glide.tween_property(ground, "scale", Vector2.ONE * zoom, 0.45)


func _within(to: Vector2) -> Vector2:
	var least := _room() - ground.size * zoom
	return Vector2(clampf(to.x, minf(least.x, 0), 0), clampf(to.y, minf(least.y, 0), 0)) + Vector2(maxf(least.x, 0) / 2.0, maxf(least.y, 0) * (0.5 if ground == meadow else 1.0))


func middle() -> Vector2:
	return (_room() / 2.0 - ground.position) / ground.scale


func show_whole(whole: bool, at := Vector2.INF) -> void:
	var on := at if at.is_finite() else middle()
	zoom = _least() if whole else ground.near
	_look_at(on)


## Closer or further with the point under the fingers held still.
func zoom_by(much: float, at: Vector2) -> void:
	var least := _least()
	var on := (at - ground.position) / ground.scale
	var to := zoom * much
	if ground != meadow and to < least * 0.86:
		_let_go()
		step_out()
		return
	if ground == meadow and to > minf(least * 1.7, meadow.most): # nobody has to stretch far
		_let_go()
		enter(meadow.nearest(on))
		return
	zoom = clampf(to, least * 0.8 if ground != meadow else least, ground.most * 1.1)
	_go(at - on * zoom, false)


func _resized() -> void:
	if ground:
		_bar_beside_card(is_instance_valid(card))
		if ground == meadow or zoom < _least():
			zoom = _least()
		_look_at(middle(), false)


func place_at(point: Vector2) -> String:
	return ground.nearest((point - ground.position) / ground.scale, 20.0 / ground.scale.x)


# --- The finger ------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if ground == null or _going or at_front(): # nothing is planted yet
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_two_fingers(event)
	elif event is InputEventMagnifyGesture:
		zoom_by(event.factor, event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = event.position
			_moved = false
			_said = false
			_held_since = Time.get_ticks_msec()
			_press(place_at(_down))
			if _glide:
				_glide.kill()
				ground.scale = Vector2.ONE * zoom
		elif _down.is_finite():
			var on := _under
			_down = Vector2.INF
			_press("")
			if not _moved and not _said:
				_tapped(on, event.position)
		accept_event()
	elif event is InputEventMouseMotion and _down.is_finite():
		if not _moved and _down.distance_to(event.position) > SWIPE:
			_moved = true
			_press("")
		if _moved:
			_go(ground.position + event.relative, false)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		var way: Vector2 = {MOUSE_BUTTON_WHEEL_UP: Vector2.DOWN, MOUSE_BUTTON_WHEEL_DOWN: Vector2.UP, MOUSE_BUTTON_WHEEL_LEFT: Vector2.RIGHT, MOUSE_BUTTON_WHEEL_RIGHT: Vector2.LEFT}[event.button_index]
		if event.ctrl_pressed:
			zoom_by(1.12 if way == Vector2.DOWN else 1.0 / 1.12, event.position)
		else:
			_go(ground.position + (Vector2(way.y, way.x) if event.shift_pressed else way) * 70.0, false)
		accept_event()


func _tapped(on: String, at: Vector2) -> void:
	if ground != meadow and zoom < READABLE:
		# From afar a tap comes closer. The next one opens.
		AudioService.play("page")
		show_whole(false, ground.places[on] if not on.is_empty() else (at - ground.position) / ground.scale)
	elif not on.is_empty():
		AudioService.play("place")
		_choose(on)
	else:
		_away_with_card()


## The first finger also arrives as the mouse. A second one takes over from it
## until every finger has left.
func _two_fingers(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		_fingers.erase(event.index)
		if _fingers.size() < 2 and _spread > 0.0:
			_spread = 0.0
			if zoom < _least():
				show_whole(true)
		return
	_fingers[event.index] = event.position
	if _fingers.size() < 2:
		return
	var two: Array = _fingers.values()
	var apart := maxf((two[0] as Vector2).distance_to(two[1]), 1.0)
	var between: Vector2 = (two[0] + two[1]) / 2.0
	if _spread > 0.0:
		_go(ground.position + between - _between, false)
		zoom_by(apart / _spread, between)
	else:
		_down = Vector2.INF
		_press("")
	# Going to other ground lets go of both fingers.
	if not _fingers.is_empty():
		_spread = apart
		_between = between
	accept_event()


func _let_go() -> void:
	_fingers.clear()
	_spread = 0.0
	_down = Vector2.INF
	_press("")


func _press(place: String) -> void:
	if ground.spots.has(_under):
		ground.spots[_under].held = false
	_under = place
	if ground.spots.has(place):
		ground.spots[place].held = true


func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and ground:
		_let_go()


func _process(_delta: float) -> void:
	if ground == null or at_front():
		_paper.size = size
		return
	_lay_paper()
	if not _going:
		_tend_ground()
	# As with every button in the game, a finger that rests hears the words.
	if not _under.is_empty() and _down.is_finite() and not _moved and not _said and AudioService.reading_enabled() and Time.get_ticks_msec() - _held_since > HOLD * 1000.0:
		_said = true
		AudioService.narrate(". ".join(ground.words_of(_under).filter(func(w: String) -> bool: return not w.is_empty())), true)


func _tend_ground() -> void:
	if not ground.is_grown():
		if not ground.grow(PIECES):
			planted.emit()
	elif ground == meadow and not _to_learn.is_empty():
		# One subject in a frame: what stands in fruit or blossom shows from afar.
		meadow.learn(_to_learn.pop_front())
	var seen := Rect2(-ground.position / ground.scale, _room() / ground.scale)
	if seen == _was:
		return
	_was = seen
	if ground is Grove:
		ground.seen_at(ground.scale.x)
	if ground == meadow or ground.scale.x >= READABLE:
		ground.tend(seen)
	else:
		ground.clear_spots()


## The painting behind stands still like a view from a window, and only shifts
## a little as one goes along.
func _lay_paper() -> void:
	var over := ground.size * ground.scale - _room()
	var along := Vector2(clampf(-ground.position.x / over.x, 0, 1) if over.x > 1 else 0.5, clampf(-ground.position.y / over.y, 0, 1) if over.y > 1 else 1.0)
	var room := size * (Vector2(1.14, 1.1) if ground != meadow else Vector2(1.03, 1.03))
	_paper.size = room
	_paper.position = -(room - size) * along


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and (front or is_instance_valid(card) or (ground and ground != meadow)):
		if at_front():
			front.back()
		elif is_instance_valid(card):
			card.back()
		elif ground != meadow:
			step_out()
		else:
			show_front()
		get_viewport().set_input_as_handled()
	else:
		super(event)


# --- Cards --------------------------------------------------------------------------------------

## The card of a place, wherever it stands.
func visit(id: String) -> void:
	if ground == null or not ground.places.has(id):
		var subject := orchard.subject_of(id)
		if not subject.is_empty() and (ground == null or subject != ground.id):
			enter(subject, id, true)
		return
	var on := _open_card()
	if zoom < READABLE:
		zoom = ground.near
	match ground.kinds[id]:
		"skill":
			on.show_skill(id)
		"story":
			on.show_story(id)
		"shelf":
			on.show_shelf(id)
	look_at_place(id)


func _open_card() -> Card:
	if not is_instance_valid(card):
		card = Card.new()
		add_child(card)
		card.open_beside(self)
		_bar_beside_card(true)
	return card


func card_closed() -> void:
	card = null
	_bar_beside_card(false)
	_look_at(middle())


# --- Work and back again ---------------------------------------------------------------------------

## Opens a lesson from here. The game remembers it like any other practice:
## nothing in the village changes (ActivityRunner.practise).
func play(activity: String, level := "", from := "") -> bool:
	if not ActivityRunner.practise(activity, level):
		return false
	_waiting_for = from
	_aside(true)
	return true


func _came_back(def: ActivityDefinition, completed: bool) -> void:
	if visible:
		return
	_aside(false)
	if not completed:
		return
	if ground == null:
		orchard.read({}, levels)
		front.refresh()
		AudioService.play("celebrate")
		return
	var before := {}
	for id: String in ground.places:
		before[id] = orchard.done(id).size() if ground.kinds[id] == "skill" else 0
	orchard.read({}, levels)
	var grown: Array[String] = []
	for id: String in ground.places:
		if ground.kinds[id] == "skill" and orchard.done(id).size() > before[id]:
			grown.append(id)
		if ground.spots.has(id):
			ground.spots[id].look = ground.look_of(id)
		ground.renew(id)
	if front:
		front.refresh()
	for subject: String in orchard.map.subjects_of(def.id, "older", true):
		if subject not in _to_learn and subject != Orchard.SCRIPTURE:
			_to_learn.append(subject)
	show_ribbons()
	_bar_beside_card(is_instance_valid(card))
	if is_instance_valid(card):
		card.after_work(def.id, _waiting_for if _waiting_for in grown else (grown[0] if not grown.is_empty() else ""))
	_ripen(grown)


## A whole unit was finished: its ribbon is tied where it grew.
func show_ribbons() -> void:
	meadow.ribbons = Milestones.on_subjects(orchard.map)
	for subject: String in meadow.ribbons:
		meadow.renew(subject)
	if ground is Grove:
		ground.ribbons = Milestones.on_skills(orchard)
		for id: String in ground.ribbons:
			ground.renew(id)


## The small celebration of a finished unit, over the orchard.
func celebrate(entry: Dictionary) -> void:
	_aside(true)
	var party := Celebration.new()
	get_parent().add_child(party)
	party.closed.connect(func() -> void:
		_aside(false)
		if front:
			front.refresh()
		if meadow:
			show_ribbons()
		var there := card.body.find_child("Present", true, false) if is_instance_valid(card) else null
		if there:
			there.get_parent().hide(), CONNECT_ONE_SHOT)
	party.show_for(entry, false)


func _ripen(grown: Array[String]) -> void:
	if grown.is_empty():
		return
	AudioService.play("celebrate")
	look_at_place(_waiting_for if _waiting_for in grown else grown[0])
	if _calm or not ground is Grove:
		return
	for id in grown:
		var on := ground as Grove
		on.ripen(id, 0.0)
		on.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_method(func(far: float) -> void: on.ripen(id, far), 0.0, 1.0, 0.7).set_delay(0.35)
