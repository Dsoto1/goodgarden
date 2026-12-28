extends RefCounted
## The room games' turns, what the child sews kept in the valley, the guide
## bird's name and feathers, and a grown-up's trial garden.

const Play := preload("res://scripts/ui/visit_play.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")
const Solve := preload("res://tests/visit_play.gd")
const Needlework := preload("res://scripts/ui/needlework.gd")
const Sewn := preload("res://scripts/world/sewn_thing.gd")
const Trial := preload("res://scripts/trial_garden.gd")


static func run(suite: Node) -> void:
	var level: Variant = Settings.get_value("work_level")
	await _turns(suite)
	_sewing(suite)
	Settings.set_value("work_level", level)
	_bird(suite)
	_whole_year(suite)
	await _preview(suite)


## The calendar remains reachable without a scroll gesture, even at 1.6.
static func _preview(suite: Node) -> void:
	var scale: float = Settings.get_value("text_scale")
	Settings.set_value("text_scale", 1.6)
	var page := preload("res://scripts/ui/trial_panel.gd").new()
	suite.add_child(page)
	var chose := []
	page.go.connect(func(day: int, evening: bool) -> void: chose.append([day, evening]))
	page.show_chapters()
	await suite.frames(5)
	suite.check(page.find_child("Chapter1", true, false) != null and page.content.size.x <= 932 and not page.content.has_node("FitScroll"), "first sample chapters fit the paper")
	page.find_child("Later", true, false).pressed.emit()
	await suite.frames(5)
	suite.check(page.find_child("Earlier", true, false) != null and page.content.size.x <= 932 and not page.content.has_node("FitScroll"), "later sample chapters fit and have a way back")
	page.find_child("Chapter239", true, false).pressed.emit()
	await suite.frames(5)
	page.find_child("Day252", true, false).pressed.emit()
	page.find_child("Evening", true, false).pressed.emit()
	page._open.pressed.emit()
	suite.eq(chose, [[252, true]], "a parent can pick the last evening straight away")
	Settings.set_value("text_scale", scale)
	await suite.frames(2)


static func _game(suite: Node, n: int) -> Play:
	var game := Play.new()
	suite.add_child(game)
	game.begin(n, Callable())
	return game


## Every game is new three times over, always with a way to the end.
static func _turns(suite: Node) -> void:
	SaveService.new_game()
	Settings.set_value("work_level", "younger")
	for n: int in [1, 2, 4, 10, 6, 28, 19]:
		var game := _game(suite, n)
		var sizes := []
		for turn in 3:
			suite.eq(game.turn, turn, "room %d, turn %d" % [n, turn])
			sizes.append(game.buttons.size() + game._goal)
			for b in game.buttons:
				if b.size.x < 72.0 or b.size.y < 72.0:
					suite.check(false, "room %d turn %d: a piece too small for a finger" % [n, turn])
			var hint := game._example()
			suite.check(hint.size() == 1 and game.buttons.any(func(b: Button) -> bool: return b.get_rect().has_point(hint[0])), "the glove points at a piece in room %d" % n)
			Solve._solve(game)
			suite.check(game.finished, "room %d can be finished on turn %d" % [n, turn])
			game._result()
			game._result() # the pause before the ending may run out twice
			await suite.frames(2)
			var home := game.field.get_node("Home") as Button
			suite.check(home != null and home.has_focus() and not game._back.visible, "one way on, back to the room")
			game._again()
			await suite.frames(1)
		suite.check(sizes[0] < sizes[1] or n == 2, "a second round has a little more in it (room %d)" % n)
		game.close()
		await suite.frames(1)
	var again := _game(suite, 1)
	suite.eq(again.turn, 1, "a room played before starts a step further")
	again.close()
	Settings.set_value("work_level", "older")
	again = _game(suite, 1)
	suite.eq(again.turn, 2, "and further still for bigger children")
	var full: String = again.targets[0]
	var spare := again.pieces.find(full)
	while again._missing(full) > 0:
		again.choose(range(again.pieces.size()).filter(func(i: int) -> bool: return again.pieces[i] == full and i not in again.picked)[0])
	var before := again.picked.size()
	again.pieces[again.pieces.find(again.pieces.filter(func(p: String) -> bool: return p not in again.targets)[0])] = full
	again.choose(again.pieces.rfind(full) if again.pieces.rfind(full) not in again.picked else spare)
	for i in again.pieces.size():
		if again.pieces[i] == full:
			again.choose(i)
	suite.check(again.picked.size() == before and not again.finished, "four loaves on the list are four, never five")
	again.close()
	var fresh := _game(suite, 2)
	suite.check(fresh.turn == 2 and fresh.targets.size() == 4, "a song of four for an older child")
	fresh.choose(fresh.pieces.find(fresh.targets[0]))
	fresh.choose(fresh.pieces.find(fresh.pieces.filter(func(p: String) -> bool: return p != fresh.targets[1])[0]))
	suite.check(fresh.picked.size() == 1 and fresh._seen == 1, "a wrong bell shows the hidden picture again")
	fresh.close()
	await suite.frames(2)


## Every part of every pattern can be found by a finger, and the thing in the
## valley is the one on the table.
static func _sewing(suite: Node) -> void:
	SaveService.new_game()
	for n: int in Pages.ROOMS:
		if Pages.ROOMS[n][0] != "sew":
			continue
		var game := _game(suite, n)
		var reached := []
		for i in 6:
			for y in range(2, int(game.buttons[i].size.y), 5):
				for x in range(2, int(game.buttons[i].size.x), 5):
					if i in reached:
						break
					var at := Vector2(x, y)
					if game.buttons[i]._has_point(at):
						var on_table := Needlework.fit(n, Play.CLOTH.grow(-22)).affine_inverse() * (at + game.buttons[i].position)
						if Needlework.part_at(n, on_table) == i:
							reached.append(i)
		suite.eq(reached.size(), 6, "six parts to touch in room %d" % n)
		var mesh := Needlework.mesh(n, [0, 1, 2, 3, 4, 5], 1.0)
		suite.check(mesh.get_surface_count() == 1 and mesh.get_aabb().size.x > .85 and mesh.surface_get_array_len(0) < 6000, "one light surface for room %d" % n)
		game.close()
	var bed := Node3D.new()
	suite.add_child(bed)
	var plain := Node3D.new()
	bed.add_child(plain)
	var quilt := Sewn.place(bed, 3, Transform3D.IDENTITY, 1.0, [plain])
	suite.check(not quilt.visible and plain.visible, "no quilt on the bed before it is sewn")
	Pages.remember(3, [0, 1, 2, 3, 0, 1])
	suite.check(quilt.visible and not plain.visible and quilt.mesh != null, "the child's quilt lies on the bed as soon as it is sewn")
	var first: Mesh = quilt.mesh
	Journal.add("found", "Something else.", "other")
	suite.check(quilt.mesh == first, "other pages leave the quilt alone")
	Pages.remember(3, [5, 5, 5, 5, 5, 5])
	suite.check(quilt.mesh != first, "new colours reach the bed")
	bed.free()
	var printout := preload("res://scripts/ui/scrapbook.gd").Print.new()
	printout.sewn = Pages.sewn(Journal.find_entry("found", Pages.REF + "3"))
	suite.eq(printout.sewn, 3, "the scrapbook draws the quilt itself")
	suite.eq(Pages.sewn(Journal.find_entry("found", "other")), 0, "and any other page its picture")
	printout.free()


static func _bird(suite: Node) -> void:
	SaveService.new_game()
	var kind := Pets.GUIDE
	suite.check(Pets.is_kind(kind) and Pets.is_home(kind) and not kind in Pets.home_kinds(), "the guide bird can be named but is no pet of the pen")
	Pets.set_walking(kind)
	suite.eq(Pets.chosen_walker(), "", "it never takes a pet's place at the child's side")
	Pets.set_typed_name(kind, "Zazu")
	suite.check(Pets.display_name(kind) == "Zazu" and not Pets.spoken_name(kind).contains("Zazu"), "a typed name is shown, never read aloud")
	Pets.set_look(kind, "coat", "rose")
	Pets.set_look(kind, "extra", "cloth_blue")
	var pink := PetModel.make(kind, Pets.look(kind))
	var blue := PetModel.make(kind, {})
	suite.check(pink.has_node("WingL") and pink.has_node("WingR") and pink.get_node("Body").get_child_count() > 0, "the pets page shows the very bird that flies")
	suite.check(GuideBird.feathers(Pets.look(kind)).blue != GuideBird.feathers({}).blue, "in the feathers the child chose")
	pink.free()
	blue.free()
	WorldState.set_fact("pets.guide.coat", "tartan")
	WorldState.set_fact("pets.guide.since", 3)
	Pets.repair()
	suite.check(Pets.look(kind).coat == "bluebird" and not WorldState.has_fact("pets.guide.since") and Pets.is_named(kind), "a damaged look is mended, the name stays")


## All 252 days: each morning's jobs are fresh and can be started, each
## evening they are done, so any day can be opened by itself.
static func _whole_year(suite: Node) -> void:
	SaveService.new_game()
	var days := {}
	for c in Trial.chapters():
		for day in range(c.from, c.to + 1):
			days[day] = true
	suite.check(days.size() == Trial.last_day() and Trial.chapters().size() == 18, "eighteen chapters hold every day")
	var early := []
	var late := []
	for day in range(1, Trial.last_day() + 1):
		Days.current_day = day
		Invitations.deliver(str(Days.definition().get("invitation", "")))
		for job in TodaysWork.jobs(Content.get_invitation(Invitations.pending_id)):
			if job.done or not str(job.activity).is_empty() and not job.has("goal") and not ActivityRunner.can_start(job.activity):
				early.append([day, job.text])
		Trial._live_through(day)
		for job in TodaysWork.today():
			if not job.done:
				late.append([day, job.text])
	suite.eq(early, [], "every morning's work is still to do")
	suite.eq(late, [], "every evening it is done")
	suite.check(not SaveService.save_text().contains("\"$"), "no unfilled result in the garden")
	SaveService.new_game()


## The way there and back from the title, with a child's garden beside it.
static func in_game(suite: Node) -> void:
	var was: String = SaveService.path
	var own := SaveService.garden_path(5)
	SaveService.path = own
	SaveService.new_game()
	WorldState.set_fact("player.name", "Fern")
	WorldState.set_fact("player.hat", "straw")
	Pets.set_look(Pets.GUIDE, "coat", "violet")
	Days.current_day = 4
	SaveService.save_game()
	var before := FileAccess.get_file_as_string(own)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames(2)
	main.start_trial(99)
	await _opened(suite, main)
	suite.check(Trial.is_open() and Days.current_day == 99 and Days.season() == "Winter" and Invitations.has_unread(), "day 99 opens on a winter morning with its letter")
	suite.check(WorldState.get_fact("player.hat") == "straw" and (main.get_node("GuideBird") as GuideBird)._worn.coat == "violet", "the child looks the same there, and so does the bird")
	suite.check(Discovery.is_discovered("coast") and main.world != null and TodaysWork.jobs(Content.get_invitation(Invitations.pending_id)).any(func(j: Dictionary) -> bool: return not j.done), "the far places are open and the work is fresh")
	suite.eq(FileAccess.get_file_as_string(own), before, "the child's garden is not touched")
	main.start_trial(181, true)
	await _opened(suite, main)
	suite.check(Days.current_day == 181 and main.world.evening > 0.5, "another day takes its place, in the evening light")
	await preload("res://tests/milestones.gd").in_game(suite, main)
	main.quit_to_title()
	suite.eq(FileAccess.get_file_as_string(own), before, "nor on the way out")
	SaveService.path = own
	main.continue_game()
	await _opened(suite, main)
	preload("res://tests/milestones.gd").not_there(suite, main)
	main.quit_to_title()
	before = FileAccess.get_file_as_string(own)
	suite.check(not before.contains(Milestones.KIND), "and nothing of it is written in the child's garden")
	var page := preload("res://scripts/ui/family_gardens.gd").new()
	main.add_overlay(page)
	page.show_gardens()
	suite.check(page.find_child("Trial", true, false) != null and page.find_child("AnyDay", true, false) != null, "the trial garden has a row of its own")
	page.close()
	suite.check(SaveService.TRIAL > SaveService.GARDENS, "it is never one of the family's gardens")
	main.free()
	await suite.frames(2)
	for slot_path: String in [Trial.path(), own]:
		SaveService.path = slot_path
		SaveService.delete_save()
	SaveService.path = was
	SaveService.new_game()


static func _opened(suite: Node, main: Main) -> void:
	for i in 900:
		await suite.frames(1)
		if not main._opening_garden and is_instance_valid(main.world):
			return
