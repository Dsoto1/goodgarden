extends RefCounted
## The Learning Orchard: what it says about a child, what fingers do in it,
## and that only the trial garden has a way in.

const Children := preload("res://tests/orchard_children.gd")
const Orchard := preload("res://scripts/learning/orchard.gd")
const Gate := preload("res://scripts/learning/orchard_gate.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")
const Grove := preload("res://scripts/ui/orchard/orchard_grove.gd")

const ROOT := "math.number.one_by_one"
const SHARING := "math.groups.fair_shares"
const FAR := "math.fractions.compare"
## Nothing of the grown-ups' pages, and nothing that closes a door.
const NEVER := ["lock", "locked", "level", "First steps", "Reaching", "%", "score", "wrong", "fail", "not yet", "too hard", "must", "missing", "missed", "remaining", "behind", "best", "points", "checked", "practised", "assisted", "independent"]


static func run(suite: Node) -> void:
	var saved := SaveService.path
	var host := ActivityRunner.host
	var garden: bool = Settings.garden_active
	var level: Variant = Settings.get_value("work_level")
	var calm: Variant = Settings.get_value("reduced_motion")
	SaveService.path = SaveService.garden_path(SaveService.TRIAL)
	_apart(suite)
	_child(suite)
	_ground(suite)
	Settings.set_value("reduced_motion", true)
	await _front(suite)
	await _learn_in_book(suite)
	await _meadow(suite)
	await _wander(suite)
	await _work(suite)
	await _shapes(suite)
	SaveService.delete_save()
	SaveService.path = saved
	ActivityRunner.host = host if is_instance_valid(host) else null
	Settings.set_value("work_level", level)
	Settings.set_value("reduced_motion", calm)
	Settings.garden_active = garden


static func _garden(who: String, level := "younger") -> void:
	SaveService.new_game()
	Children.move_in(who, level)


## In preview: the gate is open in the trial garden and nowhere else.
static func _apart(suite: Node) -> void:
	var trial := SaveService.path
	Settings.garden_active = true
	suite.check(Gate.open(), "the trial garden has its orchard")
	for slot in range(1, SaveService.GARDENS + 1):
		SaveService.path = SaveService.garden_path(slot)
		suite.check(not Gate.open(), "garden %d has none" % slot)
	var yard := Node3D.new()
	suite.add_child(yard)
	suite.check(preload("res://scripts/world/learning_tree.gd").offer(yard) == null and yard.get_child_count() == 0, "so no tree stands in a child's yard")
	suite.check(not preload("res://scripts/ui/scrapbook_sections.gd").there(), "and the scrapbook is as it was")
	yard.free()
	SaveService.path = trial
	Settings.garden_active = false
	suite.check(not Gate.open(), "nor on the title page")


static func _child(suite: Node) -> void:
	_garden("new")
	var orchard := Orchard.new()
	orchard.read()
	var subjects := orchard.subjects()
	suite.eq(subjects.size(), 11, "ten subjects and the Bible")
	suite.check(subjects.all(func(id: String) -> bool: return not orchard.subject_name(id).is_empty()), "each with a name for a child")
	var places := []
	var strange := []
	for subject in subjects:
		if subject == Orchard.SCRIPTURE:
			continue
		for tree in orchard.trees(subject):
			places.append_array(tree["skills"])
		var fresh := orchard.blossoms(subject)
		if fresh.is_empty():
			strange.append(subject)
	# Spelling begins with letters that reading brings.
	suite.eq(strange, ["spelling"], "something is in blossom in every other subject on the first day")
	suite.check(orchard.skills("spelling").all(func(id: String) -> bool: return orchard.look(orchard.way_to(id)) == "blossom"), "and what isn't leads back to a blossom")
	strange.clear()
	suite.eq(places.size(), orchard.map.skills.keys().filter(func(id: String) -> bool: return orchard.map.status(id) == "existing" and orchard.map.skill(id)["subject"] != Orchard.SCRIPTURE).size(), "every skill of the curriculum that the garden has work for has one place")
	suite.check(places.size() > 100 and places.all(func(id: String) -> bool: return orchard.map.status(id) == "existing"), "work that isn't built is only a bud (%d places)" % places.size())
	suite.eq([orchard.look(ROOT), orchard.look(SHARING), orchard.look(FAR)], ["blossom", "ahead", "ahead"], "on the first day the roots are in blossom")
	suite.check(orchard.current() in places and orchard.way_to(FAR) == ROOT, "a new child begins at a blossom, and every branch leads back to it")
	suite.check(orchard.lessons(FAR)[0]["level"] == "oldest" and orchard.lessons(ROOT)[0]["level"] == "", "work for later opens the way it is made for later")
	suite.check(orchard.leads_to(ROOT).size() > 1 and places.any(func(id: String) -> bool: return not orchard.crosses(id).is_empty()), "what comes next can be seen, and work that reaches another subject")
	for pair: Array in orchard.paths():
		if orchard.map.crossings(pair[0]).filter(func(c: Dictionary) -> bool: return pair[1] in [orchard.subject_of(c["from"]), orchard.subject_of(c["to"])]).is_empty():
			strange.append(pair)
	suite.check(strange.is_empty() and orchard.paths().size() >= 8, "a path in the grass only where one subject really leans on another %s" % [strange])
	_garden("begun")
	orchard.read()
	suite.eq([orchard.look(ROOT), orchard.look(SHARING), orchard.look("math.fractions.parts_of_whole"), orchard.look("math.groups.times")], ["fruit", "fruit", "blossom", "ahead"], "what was done bears fruit, what comes next is in blossom")
	suite.check("share_seeds" in orchard.done(SHARING) and orchard.lessons(SHARING)[0]["done"], "work done with help is fruit like any other, and comes first to do again")
	var opened := []
	for book in orchard.books():
		for story: Dictionary in orchard.stories(book):
			if orchard.is_opened(story["activity"]):
				opened.append(story["activity"])
	suite.eq(opened, ["sower"], "an opened story has its ribbon, and no other")
	suite.check(orchard.place_of("sower").is_empty() and orchard.done(ROOT).all(func(id: String) -> bool: return orchard.map.passage_of(id).is_empty()), "a story is never counted among the work")
	suite.eq(orchard.subject_of(orchard.current()), orchard.subject_of(orchard.place_of("home_pour_water")), "\"Where I was\" is the place of the last work done")
	for level: String in LearningRecord.LEVELS:
		_garden("begun", level)
		orchard.read()
		suite.eq(orchard.skills("math").filter(func(id: String) -> bool: return orchard.lessons(id).filter(func(row: Dictionary) -> bool: return not row["done"]).is_empty()), [], "%s: every place in math has something new to open, with fruit or without" % level)
	var fruit := {}
	_garden("grown")
	orchard.read()
	for id: String in places:
		fruit[id] = orchard.done(id)
	var lost := []
	for next: String in ["older", "oldest", "younger"]:
		Settings.set_value("work_level", next)
		orchard.read()
		for id: String in places:
			for lesson: String in fruit[id]:
				if lesson not in orchard.done(id):
					lost.append([next, id, lesson])
	suite.eq(lost, [], "no fruit ever goes when the level changes")


## Every subject finds room for all it has, at any size of words.
static func _ground(suite: Node) -> void:
	_garden("grown")
	var orchard := Orchard.new()
	orchard.read()
	var wrong := []
	for text: float in [1.0, UiStyle.MAX_TEXT]:
		Settings.set_value("text_scale", text)
		for subject in orchard.subjects():
			var on: Page.Ground = Page.Arbour.new() if subject == Orchard.SCRIPTURE else Grove.new()
			on.lay(orchard, subject)
			var ids := on.places.keys()
			for id: String in ids:
				if minf(on.size_of(id).x, on.size_of(id).y) < 130.0 or not Rect2(Vector2.ZERO, on.size).encloses(on.reach(id)):
					wrong.append([subject, id])
				for other: String in ids:
					if other > id and on.reach(id).intersects(Rect2(on.places[other] - on.size_of(other) / 2.0, on.size_of(other)).grow(-10)):
						wrong.append([subject, id, other])
			on.free()
	Settings.set_value("text_scale", 1.0)
	suite.eq(wrong, [], "in every subject places are large, stand apart and stay on the ground")


static func _open(suite: Node, box := Vector2(1280, 720), text := 1.0, at := "") -> Array:
	var room := Control.new()
	room.theme = UiStyle.build_theme(text)
	room.size = box
	suite.add_child(room)
	var desk := Control.new() # where the game puts its boards
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.size = box
	var page := Page.new()
	room.add_child(page)
	room.add_child(desk)
	ActivityRunner.host = desk
	page.show_orchard(at)
	suite.check(page.find_child("Leave", true, false) != null and page.ground == null, "the way back is there at once, before anything is planted")
	await page.planted
	await suite.frames(3)
	return [room, page]


static func _finger(suite: Node, from: Vector2, to := Vector2.INF) -> void:
	var view: Viewport = suite.get_viewport()
	for step: Array in [[true, from], [false, to if to.is_finite() else from]]:
		if not step[0] and to.is_finite():
			for n in range(1, 6):
				var drag := InputEventMouseMotion.new()
				drag.position = from.lerp(to, n / 5.0)
				drag.global_position = drag.position
				drag.relative = (to - from) / 5.0
				drag.button_mask = MOUSE_BUTTON_MASK_LEFT
				view.push_input(drag, true)
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = step[0]
		press.position = step[1]
		press.global_position = step[1]
		view.push_input(press, true)
	await suite.frames(3)


## Two fingers, from one distance apart to another.
static func _pinch(suite: Node, page: Page, middle: Vector2, from: float, to: float) -> void:
	for n in 7:
		var apart := lerpf(from, to, n / 6.0) / 2.0
		for finger in 2:
			var at := middle + Vector2(apart if finger else -apart, 0)
			if n == 0:
				var press := InputEventScreenTouch.new()
				press.index = finger
				press.pressed = true
				press.position = at
				page._gui_input(press)
			else:
				var drag := InputEventScreenDrag.new()
				drag.index = finger
				drag.position = at
				page._gui_input(drag)
	for finger in 2:
		var lift := InputEventScreenTouch.new()
		lift.index = finger
		lift.position = middle
		page._gui_input(lift)
	await suite.frames(3)


static func _on_screen(page: Page, id: String) -> Vector2:
	return page.ground.position + page.ground.places[id] * page.ground.scale


static func _words(page: Control) -> String:
	var out := PackedStringArray()
	for node in page.find_children("*", "Control", true, false):
		if node is Label or node is Button:
			out.append(node.text)
		if node.has_meta(&"spoken"):
			out.append(str(node.get_meta(&"spoken")))
	return " | ".join(out)


static func _learned(suite: Node, page: Page) -> void:
	while not page._to_learn.is_empty():
		await suite.get_tree().process_frame


## The whole book is in sight. One more tap after a subject starts a game.
static func _front(suite: Node) -> void:
	_garden("begun")
	var made := await _open(suite)
	var page: Page = made[1]
	var front := page.front
	suite.check(page.at_front() and front.screen == "meadow" and page.meadow == null and not page._bar.visible, "the learning book opens without building the map")
	var cover := front._mat
	suite.eq(cover.find_children("Shelf_*", "Button", true, false).size(), 6, "the six parent subjects all fit on the cover")
	suite.check(not cover.has_node("Trees") and not cover.has_node("NextTrees"), "no other way through the book to puzzle out")
	suite.check(not cover.get_node("Shelf_bible").has_node("Progress"), "stories have no grade")
	suite.eq(front.record.stories().filter(func(s: Dictionary) -> bool: return s.heard).size(), 1, "one story heard")
	var facts := JSON.stringify(WorldState.to_save())
	await _topics(suite, page)
	suite.eq(JSON.stringify(WorldState.to_save()), facts, "browsing every subject writes nothing")
	await _press(suite, front, "Shelf_math")
	var pick := front.record.suggestion("math")
	await _press(suite, front, "Try")
	suite.check(ActivityRunner.is_running() and ActivityRunner.practising and not page.visible and ActivityRunner.current.id == pick.id, "Play opens the pictured work directly")
	ActivityRunner.set_aside()
	await suite.frames(3)
	suite.check(page.visible and page.at_front() and front.screen == "branch" and front._shelf == "math", "cancel returns to Numbers")
	await _press(suite, front, "Sharing")
	await _press(suite, front, "Read")
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "five_thousand", "the book of sharing leads to its story")
	ActivityRunner.set_aside()
	await suite.frames(3)
	await _press(suite, front, "Back")
	suite.check(front.screen == "branch", "and closes where it was opened")
	await _press(suite, front, "Back")
	await _press(suite, front, "Shelf_bible")
	await _press(suite, front, "More")
	var story: String = front.record.stories()[6].activity
	await _press(suite, front, "Story0")
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == story, "the named story opens at once")
	ActivityRunner.set_aside()
	await suite.frames(3)
	suite.check(front._leaf == 1 and front._mat.has_node("Earlier"), "keep the child's page in Bible stories")
	await _press(suite, front, "Earlier")
	await _press(suite, front, "Back")
	await _press(suite, front, "Learned")
	await suite.frames(2)
	var album := (made[0] as Control).get_children().filter(func(c: Node) -> bool: return c is JournalPanel)
	suite.check(album.size() == 1 and album[0]._section == "learned", "completed work has its own way back from the scrapbook")
	album[0].close()
	await suite.frames(2)
	await _press(suite, front, "Keepsakes")
	suite.check(front.screen == "case" and not front._mat.has_node("Pin0") and not front._mat.has_node("Display"), "without a finished unit the case is empty")
	await _press(suite, front, "Scrapbook")
	var books := (made[0] as Control).get_children().filter(func(c: Node) -> bool: return c is JournalPanel)
	suite.check(books.size() == 1 and books[0]._section == "ribbons" and not page.visible, "the scrapbook is one tap from there")
	books[0].close()
	await suite.frames(2)
	suite.check(page.visible and front.screen == "case" and front._mat.get_node_or_null("Present") == null, "nobody has brought anything")
	for n in 8:
		Journal.add("milestone", "I finished it.", "unit:c%d" % n, {"title": "Unit %d" % n, "award": ["numbers", "reading", "nature", "birds", "making", "stories", "bread", "music"][n], "lessons": [], "opened": n < 7})
	front._open("case")
	await suite.frames(3)
	suite.check(front._mat.has_node("Pin0") and not front._mat.has_node("Pin1") and front._mat.has_node("Present"), "it opens at the newest, and one still wrapped is not shown")
	await _press(suite, front, "Earlier")
	for shape: Vector2 in [Vector2(1280, 720), Vector2(1280, 960), Vector2(960, 1280)]:
		front.set_anchors_preset(Control.PRESET_TOP_LEFT)
		front.size = shape
		await suite.frames(3)
		var hits := front._mat.get_children().filter(func(c: Node) -> bool: return c is Button)
		var boxes := hits.map(func(c: Button) -> Rect2: return Rect2(c.position, c.size))
		var over := 0
		for i in boxes.size():
			for j in i:
				over += int((boxes[i] as Rect2).grow(-8).intersects((boxes[j] as Rect2).grow(-8)))
		var small := hits.filter(func(c: Button) -> bool: return minf(c.size.x, c.size.y) * front._mat.scale.x < 55.0)
		suite.check(hits.filter(func(c: Node) -> bool: return str(c.name).begins_with("Pin")).size() == 6 and over == 0 and small.is_empty(), "%s: six keepsakes, all large and apart (%d, %s)" % [shape, over, small.map(func(c: Node) -> String: return str(c.name))])
		suite.check(boxes.all(func(box: Rect2) -> bool: return Rect2(Vector2.ZERO, front._mat.size).encloses(box)), "%s: and all in sight" % shape)
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _press(suite, front, "Pin1")
	await _press(suite, front, "Display")
	suite.check(Milestones.on_display(5).map(func(e: Dictionary) -> String: return e["ref"]) == ["unit:c1"] and (front._mat.get_node("Display") as Button).text == TranslationServer.translate("Take it down"), "the chosen one goes home")
	await _press(suite, front, "Display")
	suite.check(Milestones.on_display(5).is_empty(), "and can come down again")
	await _press(suite, front, "More")
	suite.check(front._chosen == "unit:c6", "the rest is on the next page")
	await _press(suite, front, "Back")
	suite.check(front.screen == "meadow", "and back leads to the book")
	page.close()
	await suite.frames(2)
	made[0].queue_free()


## Visit every topic and skill page without counting future lessons.
static func _topics(suite: Node, page: Page) -> void:
	var front := page.front
	var record := front.record
	var learner = page.orchard.learner
	for shelf: String in record.TOPICS:
		var skills: Array[String] = []
		for subject: String in page.orchard.subjects():
			if Curriculum.SHELVES[subject] == shelf:
				skills.append_array(page.orchard.skills(subject))
		var met := skills.filter(func(id: String) -> bool: return learner.has(id, "encountered") or learner.worked_on(id)).size()
		var alone := skills.filter(func(id: String) -> bool: return learner.shown_alone(id)).size()
		var bar := front._mat.get_node("Shelf_" + shelf + "/Progress")
		suite.check(is_equal_approx(bar.part, float(met)/skills.size()) and is_equal_approx(bar.strong, float(alone)/skills.size()), shelf + " uses the parent's two fills")
		await _press(suite, front, "Shelf_" + shelf)
		suite.check(front._mat.has_node("Try") and page.ground == null, "one big playable choice in " + shelf)
		var groups := record.groups(shelf)
		suite.check(groups.size() <= 6 and not groups.is_empty(), "all the topics on one page of " + shelf)
		var found: Array[String] = []
		for i in groups.size():
			var group := groups[i]
			suite.check(front.Spot.picture(group.art) != null, "a picture for " + str(group.title))
			await _press(suite, front, "Group%d" % i)
			for n in ceili(group.skills.size() / 6.0):
				var buttons := front._mat.find_children("Skill*", "Button", true, false)
				suite.eq(buttons.size(), mini(6, group.skills.size() - n * 6), "every skill in sight on this page")
				for b in buttons.size():
					var id: String = group.skills[n * 6 + b]
					var icon := front.Spot.sign_of(id)
					suite.check(buttons[b].get_meta(&"spoken").begins_with(page.orchard.name_of(id)) and (not icon.is_valid_identifier() or front.Spot.picture(icon) != null), "picture and name together for " + id)
					found.append(id)
				if front._mat.has_node("More"):
					await _press(suite, front, "More")
			if "art.colour.choose" in group.skills:
				await _press(suite, front, "Skill%d" % group.skills.find("art.colour.choose"))
				suite.check(front.screen == "games" and front._mat.has_node("Garden") and not ActivityRunner.is_running(), "a village-only experience has a hint and a way home")
				await _press(suite, front, "Back")
			await _press(suite, front, "Back")
			suite.check(front.screen == "branch" and front._shelf == shelf, "Back remembers the subject")
		found.sort()
		skills.sort()
		suite.eq(found, skills, shelf + " includes all its available skills exactly once")
		await _press(suite, front, "Back")
		suite.check(front.screen == "meadow", "Back reaches the six choices")


## A first visit, a family at a different level and a completed board.
static func _learn_in_book(suite: Node) -> void:
	for level in LearningRecord.LEVELS:
		_garden("new", level)
		var garden := Orchard.new()
		garden.read()
		var record := preload("res://scripts/ui/orchard/learning_book.gd").new(garden)
		for shelf: String in record.TOPICS:
			var pick := record.suggestion(shelf)
			suite.check(not pick.is_empty() and pick.skill in record.skills(shelf) and Content.get_activity(pick.id) != null and pick.level in LearningRecord.LEVELS, "one playable suggestion at %s for %s" % [level, shelf])
	_garden("new")
	var made := await _open(suite)
	var page: Page = made[1]
	var front := page.front
	await _press(suite, front, "Shelf_math")
	var pick := front.record.suggestion("math")
	await _press(suite, front, "Try")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(4)
	suite.check(page.visible and page.ground == null and front.screen == "branch", "finishing a lesson returns to the open book")
	suite.check(front.record.status(pick.skill) != "new", "the skill reflects the finished work immediately")
	await _press(suite, front, "Back")
	var fill := front._mat.get_node("Shelf_math/Progress")
	suite.check(fill.part > 0 and fill.strong <= fill.part, "the cover fills from the same work")
	page.close()
	await suite.frames(2)
	made[0].queue_free()


static func _press(suite: Node, front: Control, called: String) -> void:
	var b: Button = front._mat.get_node_or_null(called)
	suite.check(b != null, "there is a button %s" % called)
	if b:
		b.pressed.emit()
	await suite.frames(3)


static func _wide(suite: Node, page: Page) -> void:
	page.show_wide()
	await page.planted
	await suite.frames(3)


static func _meadow(suite: Node) -> void:
	_garden("begun")
	var facts := JSON.stringify(WorldState.to_save())
	var made := await _open(suite)
	var page: Page = made[1]
	await _wide(suite, page)
	await _learned(suite, page)
	var portraits := {}
	for tree: AtlasTexture in page.meadow._trees.values():
		portraits[tree.region] = true
	suite.eq(portraits.size(), 11, "every subject has its own picture")
	suite.check(page.ground == page.meadow and page.meadow.spots.size() == 11, "all the trees stand there, and each can be tapped")
	var room := Rect2(Vector2.ZERO, page.size).grow(1)
	suite.check(page.meadow.places.keys().all(func(id: String) -> bool: return room.encloses(Rect2(page.meadow.position + page.meadow.reach(id).position * page.meadow.scale, page.meadow.reach(id).size * page.meadow.scale))), "all of it is on one screen")
	suite.check(page.meadow.places.keys().all(func(id: String) -> bool: return (page.meadow.size_of(id) * page.meadow.scale).x >= 130.0), "with large trees for small fingers")
	suite.check(page.meadow._known["math"]["fruit"] > 0 and page.meadow.now == page.orchard.subject_of(page.orchard.current()), "what was done shows from afar, and the bluebird where the child was")
	await _finger(suite, _on_screen(page, "nature"))
	suite.check(page.ground is Grove and page.ground.id == "nature", "a tap goes in among a subject's trees")
	var spots := page.ground.spots.size()
	suite.check(spots > 0 and spots < page.ground.places.size(), "with buttons only for the %d of %d places in sight" % [spots, page.ground.places.size()])
	page.step_out()
	suite.check(page.ground == page.meadow and page.meadow.visible, "one button goes back to all of them")
	await suite.frames(2)
	await _pinch(suite, page, _on_screen(page, "math"), 160, 420)
	suite.check(page.ground != page.meadow and page.ground.id == "math", "two fingers that spread go in to the nearest tree")
	var near := page.zoom
	await _pinch(suite, page, Vector2(640, 300), 500, 380)
	suite.check(page.ground.id == "math" and page.zoom < near - 0.1, "closing them stands back a little")
	for n in 4:
		await _pinch(suite, page, Vector2(640, 300), 600, 150)
	suite.check(page.ground == page.meadow and page._fingers.is_empty(), "and further, back to the whole meadow")
	page.show_mine()
	await suite.frames(3)
	suite.check(page.orchard.current() in page.ground.places and Rect2(Vector2.ZERO, page._room()).has_point(_on_screen(page, page.orchard.current())), "\"Where I was\" goes there from anywhere")
	page.visit("sower")
	await suite.frames(3)
	suite.check(page.ground.id == Orchard.SCRIPTURE and is_instance_valid(page.card), "a card leads to another subject's place")
	suite.eq(JSON.stringify(WorldState.to_save()), facts, "looking writes nothing")
	page.close()
	await suite.frames(2)
	made[0].queue_free()
	var maps: Array[WeakRef] = []
	for to: String in ["share_rolls", "math", FAR, "sower"]:
		made = await _open(suite, Vector2(1280, 720), 1.0, to)
		var book: Control = made[1].front
		var wanted := {"share_rolls": "games", "math": "branch", FAR: "group", "sower": "branch"}
		suite.check(made[1].ground == null and book.screen == wanted[to], "directly into the book at %s" % to)
		suite.check(book._shelf == ("bible" if to == "sower" else "math"), "correct subject for " + to)
		maps.append(weakref(book))
		made[1].close()
		made[0].queue_free()
	await suite.frames(3)
	suite.check(maps.all(func(ref: WeakRef) -> bool: return ref.get_ref() == null), "closing a direct lesson or story releases its book")


static func _wander(suite: Node) -> void:
	_garden("begun")
	var facts := JSON.stringify(WorldState.to_save())
	var made := await _open(suite)
	var page: Page = made[1]
	page.show_wide("math")
	await page.planted
	page.look_at_place(SHARING, false)
	await suite.frames(3)
	page._look_at(page.ground.size / 2.0, false)
	var start := page.ground.position
	await _finger(suite, Vector2(640, 60), Vector2(840, 160))
	suite.check(page.ground.position.is_equal_approx(page._within(start + Vector2(200, 100))) and not is_instance_valid(page.card), "a finger that moves looks round and opens nothing")
	page.look_at_place(SHARING, false)
	await suite.frames(3)
	var drawn := page.ground.position
	await _finger(suite, _on_screen(page, SHARING))
	suite.check(is_instance_valid(page.card) and page.card.body.find_children("Lesson_*", "Button", true, false).size() == 3, "a tap opens a card with work to do")
	suite.check(page.ground.position != drawn and _on_screen(page, SHARING).x < page.card.position.x - 60, "and the tree moves over, so that the place stays in sight beside it")
	page.visit(FAR)
	suite.check(page.card.body.find_child("Way", true, false) != null and page.card.body.find_children("Lesson_*", "Button", true, false).size() == 3, "a place further along shows where it grows from, and can be tried now")
	(page.card.body.find_child("Lesson_*", true, false) as Button).pressed.emit()
	await suite.frames(4)
	var peek := page.card.body.find_children("*", "ActivityStep", true, false)
	suite.check(peek.size() == 1 and page.card.find_child("Play", true, false) != null, "a lesson shows its own board, small")
	suite.check(peek[0].find_children("*", "Control", true, false).all(func(c: Control) -> bool: return c.mouse_filter == Control.MOUSE_FILTER_IGNORE and c.focus_mode == Control.FOCUS_NONE) and not peek[0].can_process(), "which stands still and answers nobody")
	page.card.back()
	await suite.frames(1)
	suite.check(is_instance_valid(page.card) and page.card.body.find_child("Way", true, false) != null, "Back goes to the card before")
	page.card.back()
	await suite.frames(2)
	suite.check(not is_instance_valid(page.card), "and Back again leaves the tree")
	page.show_whole(true)
	await suite.frames(3)
	var room := Rect2(Vector2.ZERO, page.size).grow(1)
	suite.check(page.ground.places.keys().all(func(id: String) -> bool: return room.has_point(_on_screen(page, id))) and page.ground.spots.is_empty(), "every place of a subject can be seen at once, without a single button")
	await _finger(suite, _on_screen(page, SHARING))
	suite.check(page.zoom == page.ground.near and not is_instance_valid(page.card) and room.has_point(_on_screen(page, SHARING)), "a tap from there comes closer")
	var new := []
	for n in page.orchard.blossoms("math").size():
		page._show_new()
		new.append(page._last_new)
	suite.check(new.size() > 2 and new.size() == page.orchard.blossoms("math").filter(func(id: String) -> bool: return id in new).size(), "the bluebird shows each blossom in turn")
	# Every card there is, in every subject.
	var said := ""
	var bare := []
	for subject in page.orchard.subjects():
		page.enter(subject)
		for id: String in page.ground.places:
			page.visit(id)
			said += _words(page.card) + " | "
			if page.card.body.get_child_count() < 2:
				bare.append(id)
			if page.ground.kinds[id] == "skill" and str(page.orchard.map.skill(id).get("child", "")).is_empty():
				bare.append(id)
	for topic: String in page.orchard.map.topics:
		page.card.show_topic(topic)
		said += _words(page.card) + " | "
	suite.eq(bare, [], "every place has its card, with a sentence for a child")
	var found := []
	for word: String in NEVER:
		var look_for := RegEx.create_from_string("(?i)[^|]*" + ("\\b%s\\b" % word if word != "%" else word) + "[^|]*")
		for one in look_for.search_all(said):
			var line := one.get_string().strip_edges()
			# A neighbour's own words, and the games for home, say what they say.
			if not line.contains("“") and not line.begins_with(TranslationServer.translate("At home:")):
				found.append(line)
	suite.eq(found, [], "no card speaks of locks, marks or levels")
	suite.eq(JSON.stringify(WorldState.to_save()), facts, "and looking at all of it writes nothing")
	page.close()
	await suite.frames(2)
	made[0].queue_free()


static func _work(suite: Node) -> void:
	_garden("begun")
	var mode := GameState.mode()
	var next := "math.fractions.parts_of_whole"
	var made := await _open(suite)
	var page: Page = made[1]
	page.show_wide("math")
	await page.planted
	page.look_at_place(next, false)
	await suite.frames(3)
	page.visit(next)
	var lesson: Dictionary = page.orchard.lessons(next)[0]
	suite.check(lesson["level"] == "" and page.card.body.find_child("Lesson_" + str(lesson["id"]), true, false) != null, "the child's own work comes first")
	page.card.show_lesson(lesson["id"], lesson["level"], next)
	var facts := WorldState.to_save()
	var play: Button = page.card.find_child("Play", true, false)
	play.pressed.emit()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.practising and ActivityRunner.current.id == lesson["id"] and not page.visible, "\"Let's do it\" opens the real work")
	ActivityRunner.set_aside()
	await suite.frames(3)
	suite.check(page.visible and page.can_process() and page.orchard.look(next) == "blossom" and is_instance_valid(page.card), "leaving it half-way comes back to the same card, and it is still in blossom")
	suite.check(page.play(lesson["id"], lesson["level"], next), "and it can be opened again")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(3)
	suite.check(page.visible and page.orchard.look(next) == "fruit" and page.ground.fruit_on(next).size() == 1, "done, it bears fruit at once")
	suite.check(page.card.body.get_child(1) is Label and page.card.body.get_child(1).text.contains(TranslationServer.translate(Content.get_activity(lesson["id"]).title)), "and the card says what it grew from")
	var changed: Array = WorldState.to_save().keys().filter(func(k: String) -> bool: return not facts.has(k) or facts[k] != WorldState.get_fact(k))
	suite.eq(changed, [LearningRecord.FACT], "nothing in the village has changed")
	var kept: Dictionary = JSON.parse_string(SaveService.save_text())
	var again := Orchard.new()
	again.read(kept)
	suite.check(lesson["id"] in again.done(next) and again.current() == again.place_of(lesson["id"]), "a saved garden grows the same tree")
	suite.check(page.play("calming_storm", "", "calming_storm"), "a story opens too")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(3)
	suite.check(page.orchard.is_opened("calming_storm") and page.orchard.place_of("calming_storm").is_empty(), "it has its ribbon, and no fruit")
	page.close()
	await suite.frames(2)
	suite.eq(GameState.mode(), mode, "closing gives the garden back")
	made[0].queue_free()


static func _shapes(suite: Node) -> void:
	_garden("grown")
	for shape: Array in [[Vector2(1280, 720), 1.0], [Vector2(1280, 960), 1.0], [Vector2(1280, 720), UiStyle.MAX_TEXT]]:
		Settings.set_value("text_scale", shape[1])
		var made := await _open(suite, shape[0], shape[1])
		var page: Page = made[1]
		var where := "%s at %s" % [shape[0], shape[1]]
		for screen: String in ["meadow", "branch", "group", "sharing"]:
			page.front._open(screen)
			await suite.frames(2)
			var on_it := page.front._mat.get_children().filter(func(b: Node) -> bool: return b is Button and not b.flat)
			var frame := Rect2(Vector2.ZERO, page.size)
			suite.check(on_it.size() >= 3 and on_it.all(func(b: Button) -> bool: return b.size.y * page.front._mat.scale.y >= 54 and frame.encloses(b.get_global_rect())), "%s: the painted %s has large buttons, all on the page" % [where, screen])
			suite.check(on_it.all(func(b: Button) -> bool: return on_it.all(func(c: Button) -> bool: return c == b or not c.get_global_rect().intersects(b.get_global_rect()))), "%s: and none over another in the %s" % [where, screen])
		await _wide(suite, page)
		for step: String in ["the meadow", "a subject", "a card"]:
			if step == "a subject":
				page.enter("math", SHARING)
			elif step == "a card":
				page.visit(SHARING)
			await suite.frames(3)
			var buttons := page._bar.get_children().filter(func(b: Button) -> bool: return b.visible)
			var on := Rect2(Vector2.ZERO, Vector2(page._room().x, page.size.y))
			suite.check(buttons.size() >= 2 and buttons.all(func(b: Button) -> bool: return on.encloses(Rect2(b.global_position - page.global_position, b.size)) and b.size.y >= 54), "%s: every button is on the page in %s" % [where, step])
		suite.check(Rect2(Vector2.ZERO, page.size).encloses(Rect2(page.card.position, page.card.size)) and page.card._foot.get_children().all(func(b: Control) -> bool: return page.card.get_global_rect().encloses(b.get_global_rect())), "%s: the card fits, with its buttons" % where)
		page.close()
		await suite.frames(2)
		made[0].queue_free()
	Settings.set_value("text_scale", 1.0)
