extends RefCounted
## The Learning Orchard prototype: what it says about a child, what a finger
## does in it, and that nothing in the game opens it.

const Children := preload("res://tests/orchard_children.gd")
const Branch := preload("res://scripts/learning/orchard_branch.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")
const Land := preload("res://scripts/ui/orchard/orchard_land.gd")

const ROOT := "math.number.one_by_one"
const SHARING := "math.groups.fair_shares"
const FAR := "math.fractions.compare"
## Nothing of the grown-ups' pages, and nothing that closes a door.
const NEVER := ["lock", "level", "First steps", "Reaching", "%", "score", "wrong", "fail", "not yet", "too hard", "must", "missing", "missed", "remaining", "behind", "best", "points", "checked", "practised", "assisted", "independent"]


static func run(suite: Node) -> void:
	var saved := SaveService.path
	var host := ActivityRunner.host
	var garden: bool = Settings.garden_active
	var level: Variant = Settings.get_value("work_level")
	SaveService.path = "user://orchard_test/save.json"
	_apart(suite)
	_child(suite)
	await _wander(suite)
	await _work(suite)
	await _shapes(suite)
	SaveService.delete_save()
	SaveService.path = saved
	ActivityRunner.host = host if is_instance_valid(host) else null
	Settings.set_value("work_level", level)
	Settings.garden_active = garden


static func _garden(who: String, level := "younger") -> void:
	SaveService.new_game()
	Children.move_in(who, level)


## A prototype: no page, scene or script of the game leads here.
static func _apart(suite: Node) -> void:
	var led: Array[String] = []
	var folders := ["res://scripts", "res://autoload", "res://scenes"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inside in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inside))
		if folder.ends_with("ui/orchard"):
			continue
		for file in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			if file.get_extension() in ["gd", "tscn"] and path != "res://scripts/learning/orchard_branch.gd":
				var words := FileAccess.get_file_as_string(path)
				if words.contains("ui/orchard/") or words.contains("orchard_branch"):
					led.append(path)
	suite.eq(led, [] as Array[String], "nothing in the game opens the prototype")


static func _child(suite: Node) -> void:
	_garden("new")
	var orchard := Branch.new()
	orchard.read()
	var all := orchard.skills()
	suite.check(all.size() == 13 and all[0] in [ROOT, "math.measure.pour_to_mark"] and SHARING in all and FAR in all, "the branch and all it grows from (%d places)" % all.size())
	suite.check(all.all(func(id: String) -> bool: return orchard.map.status(id) == "existing"), "work that isn't built is for the grown-ups' pages")
	suite.eq([orchard.look(ROOT), orchard.look(SHARING), orchard.look(FAR)], ["blossom", "ahead", "ahead"], "on the first day the roots are in blossom")
	suite.eq([orchard.blossoms()[0], orchard.way_to(FAR), orchard.basket().size()], [ROOT, ROOT, 0], "the trunk comes first, and every branch leads back to it")
	suite.check(orchard.lessons(FAR)[0]["level"] == "oldest" and orchard.lessons(ROOT)[0]["level"] == "", "work for later opens the way it is made for later")
	suite.eq(orchard.lessons("math.fractions.parts_of_whole").slice(0, 1), [{"id": "share_pies", "level": "", "done": false}], "a small child meets slices of pie before written fractions")
	suite.eq(orchard.stories().map(func(s: Dictionary) -> String: return s["activity"]), ["fishers", "sower", "mustard_seed", "calming_storm", "jesus_and_children"], "five stories of Mark, in the book's order")
	_garden("begun")
	orchard.read()
	suite.eq([orchard.look(ROOT), orchard.look(SHARING), orchard.look("math.fractions.parts_of_whole"), orchard.look("math.groups.times")], ["fruit", "fruit", "blossom", "ahead"], "what was done bears fruit, what comes next is in blossom")
	suite.check("share_seeds" in orchard.done(SHARING) and orchard.lessons(SHARING)[0]["done"], "work done with help is fruit like any other, and comes first to do again")
	suite.eq(orchard.stories().filter(func(s: Dictionary) -> bool: return s["opened"]).map(func(s: Dictionary) -> String: return s["activity"]), ["sower"], "an opened story has its ribbon")
	suite.check(orchard.basket().size() == 4 and orchard.basket().all(func(one: Dictionary) -> bool: return one["id"] != "sower"), "a story is never counted among the work")
	for level: String in LearningRecord.LEVELS:
		_garden("begun", level)
		orchard.read()
		suite.eq(all.filter(func(id: String) -> bool: return orchard.lessons(id).filter(func(row: Dictionary) -> bool: return not row["done"]).is_empty()), [], "%s: every place has something new to open, with fruit or without" % level)
	var fruit := {}
	_garden("grown")
	orchard.read()
	for id in all:
		fruit[id] = orchard.done(id)
	var lost := []
	for next: String in ["older", "oldest", "younger"]:
		Settings.set_value("work_level", next)
		orchard.read()
		for id in all:
			for lesson: String in fruit[id]:
				if lesson not in orchard.done(id):
					lost.append([next, id, lesson])
	suite.eq(lost, [], "no fruit ever goes when the level changes")
	for topic in orchard.joins():
		suite.check(Land.TOPICS.has(topic["id"]) and Land.TOPICS[topic["id"]][1] in topic["skills"], "the garland of \"%s\" is tied to work that has it" % topic["label"])
	var bare := all.filter(func(id: String) -> bool: return str(orchard.map.skill(id).get("child", "")).is_empty())
	suite.eq(bare, [], "each place has a sentence for a child")


static func _open(suite: Node, box := Vector2(1280, 720), text := 1.0) -> Array:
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
	page.show_orchard()
	suite.check(page.find_child("Leave", true, false) != null and page.spots.is_empty(), "the way back is there at once, before anything is planted")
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


static func _on_screen(page: Page, id: String) -> Vector2:
	return page.land.position + page.spots[id].middle() * page.land.scale


static func _words(page: Control) -> String:
	var out := PackedStringArray()
	for node in page.find_children("*", "Control", true, false):
		if node is Label or node is Button:
			out.append(node.text)
		if node.has_meta(&"spoken"):
			out.append(str(node.get_meta(&"spoken")))
	return " | ".join(out)


static func _wander(suite: Node) -> void:
	_garden("begun")
	var calm: Variant = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	var facts := JSON.stringify(WorldState.to_save())
	var made := await _open(suite)
	var page: Page = made[1]
	var start := page.land.position
	suite.check(page.spots.size() == 13 + 5 + 1 + 2 and page.near, "thirteen places, five stories, the book and two garlands")
	await _finger(suite, Vector2(640, 60), Vector2(840, 200))
	suite.check(page.land.position.is_equal_approx(page._within(start + Vector2(200, 140))) and not is_instance_valid(page.card), "a finger that moves looks round and opens nothing")
	page.look_at_spot(SHARING, false)
	var drawn := page.land.position
	await _finger(suite, _on_screen(page, SHARING))
	suite.check(is_instance_valid(page.card) and page.card.body.find_children("Lesson_*", "Button", true, false).size() == 3, "a tap opens a card with work to do")
	suite.check(page.land.position != drawn and _on_screen(page, SHARING).x < page.card.position.x - 60, "and the tree moves over, so that the place stays in sight beside it")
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
	var said := ""
	for id: String in page.spots:
		page.visit(id)
		said += _words(page)
		for row in page.card.body.find_children("Lesson_*", "Button", true, false):
			page.card.show_lesson(str(row.name).trim_prefix("Lesson_"), "", id)
			said += _words(page)
			page.card.back()
	page._open_card().show_basket()
	said += _words(page)
	var found := []
	for word: String in NEVER:
		var look_for := RegEx.create_from_string("(?i)[^|]*" + ("\\b%s\\b" % word if word != "%" else word) + "[^|]*")
		for one in look_for.search_all(said):
			var line := one.get_string().strip_edges()
			# A neighbour's own words, and the games for home, say what they say.
			if not line.contains("“") and not line.begins_with(TranslationServer.translate("At home:")):
				found.append(line)
	suite.eq(found, [], "no card speaks of locks, marks or levels")
	var story: Page.Spot = page.spots["calming_storm"]
	suite.check(story.look == "" and story.fruit.is_empty() and not story.opened, "a story has no state, whatever was read")
	page.card.back()
	await suite.frames(2)
	suite.check(not is_instance_valid(page.card), "and Back again leaves the tree")
	page.show_whole(true)
	suite.check(page.spots.values().all(func(s: Control) -> bool: return Rect2(Vector2.ZERO, page.size).grow(1).encloses(Rect2(page.land.position + s.position * page.land.scale, s.size * page.land.scale))), "every place can be seen at once")
	await _finger(suite, _on_screen(page, "sower"))
	suite.check(page.near and is_instance_valid(page.card), "a tap from there comes closer and opens it")
	var new := []
	for n in page.orchard.blossoms().size():
		page._show_new()
		new.append(page._last_new)
	suite.eq(new, page.orchard.blossoms(), "the bluebird shows each blossom in turn")
	suite.eq(JSON.stringify(WorldState.to_save()), facts, "looking writes nothing")
	page.close()
	await suite.frames(2)
	made[0].queue_free()
	Settings.set_value("reduced_motion", calm)


static func _work(suite: Node) -> void:
	_garden("begun")
	Settings.set_value("reduced_motion", true)
	var mode := GameState.mode()
	var made := await _open(suite)
	var page: Page = made[1]
	var next := "math.fractions.parts_of_whole"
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
	suite.check(page.visible and page.orchard.look(next) == "fruit" and page.spots[next].fruit.size() == 1, "done, it bears fruit at once")
	suite.check(page.card.body.get_child(1) is Label and page.card.body.get_child(1).text.contains(TranslationServer.translate(Content.get_activity(lesson["id"]).title)), "and the card says what it grew from")
	var changed: Array = WorldState.to_save().keys().filter(func(k: String) -> bool: return not facts.has(k) or facts[k] != WorldState.get_fact(k))
	suite.eq(changed, [LearningRecord.FACT], "nothing in the village has changed")
	var kept: Dictionary = JSON.parse_string(SaveService.save_text())
	var again := Branch.new()
	again.read(kept)
	suite.check(lesson["id"] in again.done(next), "a saved garden grows the same tree")
	suite.check(page.play("calming_storm", "", "calming_storm"), "a story opens too")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(3)
	suite.check(page.spots["calming_storm"].opened and page.orchard.basket().all(func(one: Dictionary) -> bool: return one["id"] != "calming_storm"), "it has its ribbon, and no fruit")
	page.close()
	await suite.frames(2)
	suite.eq(GameState.mode(), mode, "closing gives the garden back")
	made[0].queue_free()
	Settings.set_value("reduced_motion", false)


static func _shapes(suite: Node) -> void:
	_garden("grown")
	for shape: Array in [[Vector2(1280, 720), 1.0], [Vector2(1280, 960), 1.0], [Vector2(1280, 720), UiStyle.MAX_TEXT]]:
		Settings.set_value("text_scale", shape[1])
		var made := await _open(suite, shape[0], shape[1])
		var page: Page = made[1]
		var where := "%s at %s" % [shape[0], shape[1]]
		var small := []
		var over := []
		for id: String in page.spots:
			var spot: Control = page.spots[id]
			if minf(spot.size.x, spot.size.y) < 130.0 or not Rect2(Vector2.ZERO, Land.LAND).encloses(spot.reach()):
				small.append(id)
			for other: String in page.spots:
				if other > id and spot.reach().intersects(Rect2(page.spots[other].position, page.spots[other].size).grow(-10)):
					over.append([id, other])
		suite.check(small.is_empty() and over.is_empty(), "%s: places are large and stand apart %s %s" % [where, small, over])
		for open: bool in [false, true]:
			if open:
				page.visit(SHARING)
			await suite.frames(3)
			var buttons := page._bar.get_children().filter(func(b: Button) -> bool: return b.visible)
			var room := Rect2(Vector2.ZERO, page._room())
			suite.check(buttons.all(func(b: Button) -> bool: return room.encloses(Rect2(b.global_position - page.global_position, b.size)) and b.size.y >= 54), "%s: every button is on the page%s" % [where, " beside a card" if open else ""])
		suite.check(Rect2(Vector2.ZERO, page.size).encloses(Rect2(page.card.position, page.card.size)) and page.card._foot.get_children().all(func(b: Control) -> bool: return page.card.get_global_rect().encloses(b.get_global_rect())), "%s: the card fits, with its buttons" % where)
		page.close()
		await suite.frames(2)
		made[0].queue_free()
	Settings.set_value("text_scale", 1.0)
