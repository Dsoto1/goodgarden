extends RefCounted
## A finished unit and what becomes of it: one memory, with a ribbon and a
## keepsake, that is never given twice, never lost and never pressed on anyone.

const Orchard := preload("res://scripts/learning/orchard.gd")
const Party := preload("res://scripts/ui/milestone_card.gd")
const Shelf := preload("res://scripts/world/keepsake_shelf.gd")
const YardTree := preload("res://scripts/world/learning_tree.gd")
const Sections := preload("res://scripts/ui/scrapbook_sections.gd")
const Trial := preload("res://scripts/trial_garden.gd")
const Album := preload("res://scripts/ui/scrapbook.gd")
const NEVER := ["best", "score", "points", "win", "won", "winner", "perfect", "streak", "level", "%", "faith", "holy", "good child", "better", "only", "must"]


static func run(suite: Node) -> void:
	var saved := SaveService.path
	var host := ActivityRunner.host
	var garden: bool = Settings.garden_active
	var calm: Variant = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	LearningPlan.date_override = "2026-12-28"
	SaveService.path = Trial.path()
	_designs(suite)
	await _once(suite)
	_kept(suite)
	_copies(suite)
	await _shown(suite)
	await _looked_back(suite)
	for slot in [4, 5, SaveService.TRIAL]:
		SaveService.path = SaveService.garden_path(slot)
		SaveService.delete_save()
	LearningPlan.date_override = ""
	SaveService.path = saved
	ActivityRunner.host = host if is_instance_valid(host) else null
	Settings.set_value("reduced_motion", calm)
	Settings.garden_active = garden


static func _garden(slot := SaveService.TRIAL) -> void:
	SaveService.path = SaveService.garden_path(slot)
	SaveService.new_game()
	Settings.garden_active = true
	Days.current_day = 45


## A unit of these lessons; the last `left` are still to be done.
static func _plan(unit: String, title: String, lessons: Array, left := 1) -> void:
	var items: Array = LearningPlan.papers(LearningPlan.Family.me()).get("items", [])
	for n in lessons.size():
		items.append({"id": "%s_%d" % [unit, n], "lesson": lessons[n], "date": "2026-12-28", "order": n, "state": "done" if n < lessons.size() - left else "planned", "unit": unit, "theme": title})
	WorldState.set_fact(LearningPlan.FACT, LearningPlan._pack({"items": items}))


static func _do(suite: Node, lesson: String) -> void:
	suite.check(ActivityRunner.practise(lesson), "%s opens" % lesson)
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(2)


static func _designs(suite: Node) -> void:
	var wrong := []
	var said := ""
	for one: Dictionary in Milestones.designs():
		if Milestones.picture_of({"details": {"award": one["id"]}}) == null or not Color.html_is_valid(str(one["ribbon"])):
			wrong.append(one["id"])
		if not str(one["who"]).is_empty() and preload("res://scripts/ui/storybook.gd").portrait(one["who"]) == null:
			wrong.append(one["who"])
		if one.has("topic") and not Curriculum.open().topics.has(one["topic"]):
			wrong.append(one["topic"])
		said += " %s %s" % [one["words"], one["keepsake"]["name"]]
	suite.eq(wrong, [], "every keepsake has a painting, a ribbon and somebody who brings it")
	suite.eq(NEVER.filter(func(word: String) -> bool: return RegEx.create_from_string("(?i)\\b%s\\b" % word if word != "%" else word).search(said) != null), [], "nobody ranks, measures or compares a child")
	suite.eq([Milestones.design_for(["mill_flour", "oven_bake", "share_rolls"])["id"], Milestones.design_for(["abbey_honey", "abbey_bee_house"])["id"], Milestones.design_for([])["id"]], ["bread", "bees", "home"], "the design follows what a unit is about, and there is always one")
	var pins := Trial.ORCHARD_UNITS.keys().map(func(title: String) -> String: return str(Milestones.design_for(Trial.ORCHARD_UNITS[title])["keepsake"].get("art", "")))
	suite.eq(pins, ["tools", "oak", "book", "bird", "apple", ""], "work of one kind brings Astra's piece for it, though nearly all of it has some math")


static func _once(suite: Node) -> void:
	var room := Control.new()
	room.size = Vector2(1280, 720)
	suite.add_child(room)
	ActivityRunner.host = room
	_garden(4)
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake", "share_rolls"])
	var rang := []
	var hear := func(unit: String) -> void: rang.append(unit)
	ActivityRunner.unit_finished.connect(hear)
	await _do(suite, "share_rolls")
	suite.check(rang == ["u1"] and Journal.entries().is_empty() and Milestones.waiting().is_empty(), "in a child's own garden finishing a unit is as it was")
	_garden()
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake", "share_rolls"], 2)
	await _do(suite, "oven_bake")
	suite.check(Milestones.all().is_empty(), "a single lesson is no milestone")
	await _do(suite, "share_rolls")
	var entry := Milestones.waiting()
	suite.check(Milestones.all().size() == 1 and entry["details"]["title"] == "From Seed to Bread" and entry["details"]["lessons"] == ["mill_flour", "oven_bake", "share_rolls"], "the last lesson of a unit leaves one memory, with all of it")
	suite.check(room.get_children().all(func(c: Node) -> bool: return not c is ModalPanel), "and nothing opens by itself")
	await _do(suite, "share_rolls")
	await _do(suite, "mill_flour")
	Milestones.settle()
	Milestones.remember("u1")
	suite.check(Milestones.all().size() == 1 and rang == ["u1", "u1"], "doing it again earns nothing more")
	_plan("u2", "Two stories", ["sower", "calming_storm"])
	await _do(suite, "calming_storm")
	entry = Milestones.all().back()
	suite.check(LearningPlan.units_done().has("u2") and Milestones.all().size() == 2 and Milestones.is_quiet(entry) and Milestones.keepsake(entry)["art"] == "bookmark", "stories read together leave a bookmark")
	var map := Curriculum.open()
	suite.check(Milestones.greeting(entry) == TranslationServer.translate("We read together") and not Milestones.on_subjects(map).has("scripture"), "which praises nobody and ties no ribbon")
	var prayer: String = Content.activities.keys().filter(func(id: String) -> bool: return Content.get_activity(id).ends_quietly() and map.passage_of(id).is_empty()).front()
	_plan("prayer", "Thanks", [prayer], 0)
	Milestones.settle()
	suite.check(LearningPlan.units_done().has("prayer") and Milestones.all().size() == 2, "a prayer (%s) is never rewarded" % prayer)
	_plan("u3", "At home", ["home_pour_water"], 0)
	Milestones.settle()
	suite.check(Milestones.all().size() == 3, "a unit whose last thing was ticked at home is found when the garden opens")
	ActivityRunner.unit_finished.disconnect(hear)
	room.queue_free()


static func _kept(suite: Node) -> void:
	_garden()
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake"], 0)
	WorldState.set_fact(LearningPlan.UNITS, {"u1": "2026-12-27"})
	suite.check(Milestones.all().is_empty(), "a garden that closed before the memory was written")
	Milestones.settle()
	var entry := Milestones.waiting()
	suite.check(not entry.is_empty(), "has it when it opens again")
	Milestones.open(entry)
	Milestones.put_on_shelf(entry, true)
	SaveService.save_game()
	SaveService.load_game()
	entry = Milestones.all()[0]
	suite.check(Milestones.waiting().is_empty() and Milestones.on_shelf(entry), "opened and put in the room, it stays so after a reload")
	SaveService.path = SaveService.garden_path(5)
	suite.check(Milestones.kept().is_empty(), "in a child's own garden the case is not there")
	SaveService.path = Trial.path()
	WorldState.clear_fact(LearningPlan.FACT)
	Milestones.settle()
	suite.check(Milestones.all().size() == 1 and Milestones.title_of(entry) == "From Seed to Bread" and Milestones.design(entry["details"]["award"])["id"] == "bread", "and whole, whatever becomes of the plan")
	_garden(5)
	suite.check(Milestones.all().is_empty(), "a brother's or sister's garden knows nothing of it")
	# What an older or damaged save might hold.
	SaveService.path = Trial.path()
	WorldState.set_fact(LearningPlan.UNITS, "not a list")
	Milestones.settle()
	Journal.add("milestone", "?", "unit:x")
	Journal.entries().back()["details"] = 7
	suite.check(Milestones.all().is_empty() and Milestones.on_display(5).is_empty(), "damaged pages are passed over")


static func _copies(suite: Node) -> void:
	_garden()
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake"], 0)
	_plan("u2", "Gone", ["coast_chart"], 0)
	Milestones.settle()
	var copy: Dictionary = JSON.parse_string(SaveService.save_text())
	var brought := LearningPlan.with_units(copy, func(id: String, _title: String) -> String: return {"u1": "u7"}.get(id, ""))
	var refs: Array = brought["journal"].filter(func(e: Dictionary) -> bool: return e["kind"] == Milestones.KIND).map(func(e: Dictionary) -> String: return e["ref"])
	suite.check(refs.size() == 2 and refs[0] == "unit:u7" and str(refs[1]).begins_with("unit:kept."), "a garden from a copy brings its memories, under this device's names %s" % [refs])
	suite.check(brought["world"][LearningPlan.UNITS].has("u7"), "next to the unit they belong to")
	var twice := LearningPlan.with_units(brought, func(id: String, _title: String) -> String: return id)
	suite.eq(twice["journal"].map(func(e: Dictionary) -> String: return str(e["ref"])), brought["journal"].map(func(e: Dictionary) -> String: return str(e["ref"])), "bringing it in again changes nothing")
	suite.eq(copy["journal"][0]["ref"], "unit:u1", "and the copy itself is not touched")


static func _shown(suite: Node) -> void:
	_garden()
	WorldState.set_fact("player.nickname", "Fern")
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake", "share_rolls"], 0)
	Milestones.settle()
	var entry := Milestones.waiting()
	for shape: Array in [[Vector2(1280, 720), 1.0], [Vector2(1280, 960), 1.0], [Vector2(1280, 720), UiStyle.MAX_TEXT]]:
		Settings.set_value("text_scale", shape[1])
		var room := Control.new()
		room.theme = UiStyle.build_theme(shape[1])
		room.size = shape[0]
		var screen := SubViewport.new()
		screen.size = shape[0]
		suite.add_child(screen)
		screen.add_child(room)
		var party := Party.new()
		room.add_child(party)
		party.show_for(entry)
		await suite.frames(5)
		var card := (party.content.get_parent() as Control).get_global_rect()
		var buttons := party.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return str(b.name) in ["Done", "Shelf", "Orchard"])
		suite.check(buttons.size() == 3 and buttons.all(func(b: Button) -> bool: return b.size.y >= 54 and Rect2(Vector2.ZERO, room.size).encloses(b.get_global_rect())), "%s at %s: three large buttons, all in sight (%s)" % [shape[0], shape[1], card])
		(party.find_child("Shelf", true, false) as Button).pressed.emit()
		party.close()
		screen.queue_free()
		await suite.frames(1)
	Settings.set_value("text_scale", 1.0)
	suite.check(Milestones.on_shelf(entry) and Milestones.waiting().is_empty(), "the child chose to put it in the room, and has seen it")
	var shelf := Shelf.new()
	suite.add_child(shelf)
	suite.eq(shelf.shown(), 1, "there it stands")
	Milestones.put_on_shelf(entry, false)
	suite.check(shelf.shown() == 0 and shelf.get_child_count() == 0, "taken down again, there is no shelf either")
	for n in 7:
		_plan("m%d" % n, "Unit %d" % n, ["coast_chart"], 0)
	Milestones.settle()
	for e in Milestones.all():
		Milestones.put_on_shelf(e, true)
	suite.check(shelf.shown() == Shelf.ROOM and Milestones.all().size() == 8, "a full shelf shows the newest, and none is lost")
	suite.eq(Milestones.all().filter(Milestones.on_shelf).size(), Shelf.ROOM, "and what had to make room is not said to stand there")
	Milestones.put_on_shelf(Milestones.all()[0], true)
	suite.check(shelf.shown() == Shelf.ROOM and Milestones.all()[0] in Milestones.on_display(Shelf.ROOM), "the oldest can go back up")
	shelf.queue_free()
	var yard := Node3D.new()
	suite.add_child(yard)
	var tree: Node3D = YardTree.offer(yard)
	var route := [Vector3(0, 0, 4.9), Vector3(4.7, 0, 5.15), Vector3(5.7, 0, 3.2), Vector3(5.7, 0, 0)]
	suite.check(route.all(func(at: Vector3) -> bool: return not Region.hides_view(tree.position, at)), "the bluebird tree leaves the walk from the door to the village in view")
	var west := [Vector3(-5.8, 0, 6.1), Vector3(-8.4, 0, 7.1), Vector3(-10, 0, -1.4)]
	suite.check(west.all(func(at: Vector3) -> bool: return not Region.hides_view(tree.position, at)), "the tree also leaves the pond path, hens and pet gate in view")
	suite.check(tree != null and tree.shown().y == YardTree.RIBBONS and yard.find_children("*", "Interactable", true, false).size() == 1, "the tree in the yard has ribbons, and leads to the orchard")
	var members := tree.find_children("*", "MeshInstance3D", true, false)
	suite.check(members.size() <= 3 and members.all(func(m: MeshInstance3D) -> bool: return m.mesh.get_surface_count() == 1), "even a full learning tree uses at most three mesh surfaces")
	var hung := tree.get_node("Hung")
	tree.refresh()
	suite.check(is_instance_valid(hung) and tree.get_node("Hung") == hung, "a visit with no new work keeps the ornaments")
	var visit: Interactable = yard.find_children("*", "Interactable", true, false)[0]
	var covers := func(point: Vector3) -> bool: return visit._parts.any(func(part: AABB) -> bool: return part.has_point(tree.position + point - visit.position))
	suite.check(visit.leaves_room and covers.call(Vector3(0, 2.72, 0)) and covers.call(Vector3(-.1, 1.04, .6)) and not covers.call(Vector3(.95, .4, 0)), "both crown and bluebird take a tap and the ground beside the trunk stays free")
	var perched: Transform3D = tree._bird.transform
	tree._greet(visit, visit)
	suite.check(tree._hello == null and tree._bird.transform == perched, "reduced motion leaves the bluebird on its perch")
	Settings.set_value("reduced_motion", false)
	tree._greet(visit, visit)
	tree._hello.custom_step(.2)
	suite.check(tree._bird.position.y > perched.origin.y, "the bird hops up when the child arrives")
	tree._hello.custom_step(1.0)
	suite.check(tree._bird.transform.is_equal_approx(perched), "and settles back without drifting")
	Settings.set_value("reduced_motion", true)
	yard.queue_free()
	var orchard := Orchard.new()
	orchard.read()
	suite.check(Milestones.on_subjects(orchard.map).has("math") and Milestones.on_skills(orchard).has("math.groups.fair_shares") and not Milestones.on_subjects(orchard.map).has("scripture"), "and so have the places in the orchard where the work grew")


## The whole way in the running game, as a grown-up tries it: the orchard opens,
## the last lesson is done from Astra's book, and somebody has a present.
static func in_game(suite: Node, main: Main) -> void:
	main.open_orchard_preview()
	var page: ModalPanel = null
	for n in 900:
		await suite.frames(1)
		page = _open_page(main)
		if page and page.at_front():
			break
	await suite.frames(3)
	var arts := func() -> Array: return Milestones.kept().map(func(e: Dictionary) -> String: return str(Milestones.keepsake(e).get("art", "")))
	suite.eq(arts.call(), ["tools", "oak", "book", "bird"], "four pieces are there of units this garden has finished")
	suite.check(page != null and page.at_front() and Days.current_day == Trial.ORCHARD_DAY, "the preview opens the painted orchard in the trial garden")
	suite.check(main.hud._shortcut != null and not main.hud._present.visible, "with a way there from the backpack, and nobody waiting yet")
	page.front._open("sharing")
	await suite.frames(3)
	page.front._mat.get_node("Rolls").pressed.emit()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "share_rolls", "the last lesson of the unit starts from the book")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(5)
	suite.check(page.at_front() and page.front._mat.has_node("Present") and main.find_child("Celebration", true, false) == null, "a present waits in the corner, and nothing opens by itself")
	page.front._mat.get_node("Read").pressed.emit()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "five_thousand", "and the story on the other page starts there too")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(5)
	page.close()
	await suite.frames(3)
	suite.check(main.hud._present.visible, "it waits in the garden just the same")
	main.open_milestone()
	await suite.frames(3)
	var party: ModalPanel = main.find_child("Celebration", true, false)
	suite.check(party != null and Milestones.keepsake(party.entry)["art"] == "apple", "the child opens it from there")
	(party.find_child("Shelf", true, false) as Button).pressed.emit()
	party.close()
	await suite.frames(3)
	var home: Node3D = main.world.regions["home"]
	var shelf := home.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == Shelf)
	var trees := home.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == YardTree)
	suite.check(main.hud._present.visible and shelf.size() == 1 and shelf[0].shown() == 1, "the apple stands over the bed")
	suite.check(trees.size() == 1 and trees[0].shown().y == 5 and trees[0].shown().x > 0, "and the learning tree has its apples and five ribbons")
	suite.check(main.world.open_spot(YardTree.VISIT).is_equal_approx(YardTree.VISIT), "there is space to walk up to the bluebird beside the sign bench")
	main.open_milestone()
	await suite.frames(3)
	party = main.find_child("Celebration", true, false)
	suite.check(party != null and Milestones.is_quiet(party.entry) and not party._gift.tied, "the bookmark comes without a ribbon")
	party.close()
	await suite.frames(3)
	suite.check(not main.hud._present.visible, "and nobody waits any more")
	suite.eq(Milestones.kept().map(func(e: Dictionary) -> String: return Album.token(e)), ["star", "star", "star", "star", "star", ""], "in the scrapbook it has no prize's seal either")
	suite.check(arts.call() == ["tools", "oak", "book", "bird", "apple", "bookmark"] and trees[0].shown().y == 5, "now all six of Astra's pieces are there, and earned")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.eq(saved["journal"].filter(func(e: Dictionary) -> bool: return e["kind"] == Milestones.KIND and e["details"].get("opened", false)).size(), 6, "in the saved garden as well")


static func _open_page(main: Main) -> ModalPanel:
	for c in main.find_children("*", "ModalPanel", true, false):
		if c.has_method("show_orchard") and not c.is_queued_for_deletion():
			return c
	return null


static func not_there(suite: Node, main: Main) -> void:
	main.open_orchard()
	main.open_milestone()
	suite.check(_open_page(main) == null and main.find_child("Celebration", true, false) == null, "in a child's own garden nothing opens")
	suite.check(main.hud._shortcut == null and main.hud._present == null, "there is no button for it")
	suite.check(main.world.regions["home"].find_children("*", "Node3D", true, false).all(func(n: Node) -> bool: return n.get_script() != YardTree and (n.get_script() != Shelf or n.get_child_count() == 0)), "no tree in the yard, and no shelf in the room")


## The scrapbook is the one place to look back.
static func _looked_back(suite: Node) -> void:
	_garden()
	Journal.add("work", "I set the table.", "home_set_table")
	Journal.add("work", "I baked bread.", "oven_bake", {"stamp": "bread"})
	Journal.add("found", "I found a nest.", "nest")
	Journal.add("work", "I baked bread again.", "oven_bake", {"stamp": "bread"})
	LearningRecord.note("share_pies", true, "younger", 0)
	_plan("u1", "From Seed to Bread", ["mill_flour", "oven_bake"], 0)
	Milestones.settle()
	var pages := {}
	for section: String in Sections.SECTIONS:
		pages[section] = Sections.entries(section).map(func(e: Dictionary) -> String: return e["ref"])
	suite.eq(pages[""].size(), 5, "every page there is")
	suite.check(pages["made"] == ["oven_bake", "oven_bake"] and pages["ribbons"] == ["unit:u1"] and pages["moments"] == ["nest"], "what was made, ribbons and memories each have a part %s" % [pages])
	suite.check(pages["learned"].size() == 3 and "share_pies" in pages["learned"], "each lesson once, those done from the orchard too")
	var before := Journal.entries().size()
	var book := JournalPanel.new()
	suite.add_child(book)
	book.show_section("learned")
	await suite.frames(2)
	suite.check(book._tabs.visible and book._tabs.get_child_count() == 5 and not book._illustration.visible, "five parts to choose from, on the left page")
	for section: String in Sections.SECTIONS:
		book._open_section(section)
		await suite.frames(1)
		var spoken := book._spoken_page()
		suite.check(not spoken.is_empty() and book._choose_title.visible and not book._found_button.visible, "\"%s\" opens and can be heard" % section)
	book._open_section("ribbons")
	book._select(0)
	suite.check(book.find_child("Again", true, false) != null and book._illustration.photo != null, "a ribbon's page opens the celebration again")
	book._toggle_album()
	suite.check(not book._album and book._section.is_empty() and not book._tabs.visible, "and the daily journal is one tap away")
	book.close()
	suite.eq(Journal.entries().size(), before, "looking back adds nothing")
	Journal.reset()
	book = JournalPanel.new()
	suite.add_child(book)
	book.show_section("ribbons")
	suite.check(book._spoken_page() == TranslationServer.translate(Sections.EMPTY["ribbons"]), "an empty part says what comes there, and asks for nothing")
	book.close()
	SaveService.path = SaveService.garden_path(4)
	book = JournalPanel.new()
	suite.add_child(book)
	book.show_journal(false, {}, true)
	suite.check(not book._tabs.has_node("Section_ribbons") and not book._tabs.has_node("Section_learned"), "the trial keepsakes and lesson record stay out of ordinary gardens")
	book.close()
	await suite.frames(1)
