extends RefCounted
## The small discoveries of free time (docs/design/GAMEPLAY.md): each answers a
## touch at once and goes back to its own day. No score, note or save.

const FreeTime := preload("res://scripts/world/free_time.gd")
const Find := preload("res://scripts/world/finds/find.gd")
const DayLight := preload("res://scripts/world/day_light.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	var free: FreeTime = world.get_node("FreeTime")
	_seasons(suite, free)
	for day: int in [2, 44, 72, 99]:
		_morning(world, day)
		await suite.frames(2)
		_out_all_day(suite, world, free)
		_answers(suite, world, free)
	_evening(suite, world, free)
	_stirs(suite, main, free)
	Settings.set_value("reduced_motion", still)
	_morning(world, 2)


static func _seasons(suite: Node, free: FreeTime) -> void:
	var every := {}
	for season: String in ["Spring", "Summer", "Autumn", "Winter"]:
		for snow: float in ([0.0, 1.0] if season == "Winter" else [0.0]):
			for rain: bool in [false, true]:
				var names := free.names(season, snow, rain)
				suite.check(names.size() >= 1, "%s has something to come across (snow %s, rain %s): %s" % [season, snow, rain, names])
				for one: String in names:
					every[one] = true
	for one: String in every:
		suite.check(ResourceLoader.exists(FreeTime.DIR % one), "%s is there" % one)
	suite.check(not "leaf_pile" in free.names("Autumn", 0.0, true) and "frogs" in free.names("Spring", 0.0, true), "the leaves lie flat in the rain, the frogs like it")


## Nothing has to be finished first.
static func _out_all_day(suite: Node, world: World, free: FreeTime) -> void:
	suite.check(world.free_play < 0.0 and free.finds.all(func(f: Find) -> bool: return f.is_out != f.for_the_evening()), "day %d: out from the morning on, with the work still to do: %s" % [Days.current_day, free.finds.map(func(f: Find) -> String: return f.name)])
	suite.check(not free.is_processing(), "and quiet until free time")
	for find in free.finds:
		var uses := find.find_children("*", "Interactable", true, false)
		suite.check(not uses.is_empty() and uses.all(func(it: Interactable) -> bool: return not it.has_marker() and it.prompt == it.prompt.strip_edges() and not it.prompt.is_empty()), "%s has a name to read and no marker" % find.name)
		for it: Interactable in uses:
			it.answer(true)
			var far := it.reach
			it.answer(false)
			suite.check(far >= 6.0 and it.reach < 4.6 and it.reach < far, "%s: a finger reaches it from the path, the action button only from close by" % find.name)


## A touch changes something at once, and after a while all is as it was.
static func _answers(suite: Node, world: World, free: FreeTime) -> void:
	var journal := Journal.entries().size()
	var facts := WorldState.to_save().duplicate(true)
	for find in free.finds:
		find.come_out(true)
		find._process(0.05)
		for it: Interactable in find.find_children("*", "Interactable", true, false):
			it.action.call()
			for step in 60:
				find._process(0.1)
			suite.check(find.is_out and find.visible, "%s answers and stays" % find.name)
		find._settle()
		Settings.set_value("reduced_motion", true)
		for it: Interactable in find.find_children("*", "Interactable", true, false):
			it.action.call()
			for step in 20:
				find._process(0.1)
		suite.check(find.is_out, "%s answers without motion, too" % find.name)
		Settings.set_value("reduced_motion", false)
	var after := WorldState.to_save()
	suite.check(Journal.entries().size() == journal and after == facts, "day %d: nothing is counted, noted or saved" % Days.current_day)


static func _evening(suite: Node, world: World, free: FreeTime) -> void:
	_morning(world, 44)
	var owl: Find = free.finds.filter(func(f: Find) -> bool: return f.name == &"owl")[0]
	suite.check(not owl.visible and not owl.use.enabled, "by day the owl is away")
	free.begin_evening()
	suite.check(owl.visible and owl.use.enabled, "at sunset it sits on the fence")
	_morning(world, 45)
	free.prepare()
	owl = free.finds.filter(func(f: Find) -> bool: return f.name == &"owl")[0]
	suite.check(not owl.visible, "and is gone in the morning")
	_morning(world, 2)
	suite.check(not free.finds.any(func(f: Find) -> bool: return f.name == &"dandelions"), "another season, other finds")


## In free time the nearest one in the picture stirs now and then.
static func _stirs(suite: Node, main: Main, free: FreeTime) -> void:
	var world := main.world
	_morning(world, 2)
	world.set_mood("outdoor")
	var hedgehog: Find = free.finds.filter(func(f: Find) -> bool: return f.name == &"hedgehog")[0]
	world.player.teleport(hedgehog.global_position + Vector3(1.0, 0, 4.5), 0)
	world.rig.snap()
	suite.check(free.next_to_stir() == hedgehog, "the one near the child would stir next")
	var other := Bell.new()
	other.add_to_group(FreeTime.WONDERS)
	world.add_child(other)
	other.global_position = world.player.global_position + Vector3(0.3, 0, -2.0)
	suite.check(free.next_to_stir() == other, "anything that joins the group takes part")
	suite.check(not free.is_processing() and other.rung == 0, "but not before the work is done")
	world.begin_free_play()
	free.begin_free_play()
	suite.check(free.is_processing(), "free time wakes them")
	other.rung = 0
	free._last = null
	free._process(FreeTime.EVERY)
	free._process(FreeTime.EVERY)
	suite.check(other.rung == 1, "taking turns with its neighbour (%d)" % other.rung)
	other.hide()
	free._process(FreeTime.EVERY)
	suite.check(other.rung == 1, "what cannot be seen stays asleep")
	GameState.push_mode(GameState.Mode.MENU)
	free._wait = 0.0
	free._process(1.0)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(free._wait == 0.0, "nothing stirs behind a menu")
	world.player.teleport(world.regions.village.to_global(Vector3(0, 0, 6)), 0)
	world.rig.snap()
	suite.check(free.next_to_stir() != hedgehog, "nor far away")
	other.free()


class Bell extends Node3D:
	var rung := 0
	func stir() -> void:
		rung += 1


static func _morning(world: World, day: int) -> void:
	WorldState.clear_fact(DayLight.PLAYED)
	world.free_play = -1.0
	Days.current_day = day
	Days.day_started.emit(day)
	world.free_play = -1.0
	world.set_evening(0.0)
	world.set_night(0.0)
	(world.get_node("FreeTime") as FreeTime).prepare()
	if not GameState.is_exploring():
		GameState.reset(GameState.Mode.EXPLORE)
