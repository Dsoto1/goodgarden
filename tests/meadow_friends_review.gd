extends RefCounted
## Advance only the rabbit's clock so the timing checks don't depend on FPS.

const Meadow := preload("res://scripts/world/meadow_friends.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var meadow := world.get_node_or_null("MeadowFriends") as Meadow
	suite.check(meadow != null, "the cottage meadow has a rabbit")
	if not meadow:
		return
	var day := Days.current_day
	var before := world.player.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var mood := world.mood
	var dusk := world.evening
	var pending := Invitations.pending_id
	world.mood = "outdoor"
	world.evening = 0.0
	Settings.set_value("reduced_motion", false)
	Days.current_day = 1
	meadow._morning(1)
	var rabbit := meadow._rabbit
	world.player.teleport(Vector3(0, 0, 5.1), 0)
	_step(meadow, 100)
	suite.check(rabbit.visible and rabbit.position == Meadow.CLOVER, "waiting on the doorstep leaves the rabbit grazing")
	world.player.teleport(Meadow.CLOVER, 0)
	_step(meadow, 25)
	suite.check(rabbit.position.distance_to(Meadow.SHELTER) < 0.05, "a sudden arrival sends the rabbit to its bush")
	GameState.push_mode(GameState.Mode.MENU)
	_step(meadow, 130)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(not Journal.has_entry("found", Meadow.MEMORY), "time in a menu doesn't earn a visit")
	_step(meadow, 100)
	suite.check(rabbit.position.distance_to(world.player.position) < 0.8 and Journal.has_entry("found", Meadow.MEMORY), "a quiet child gets a visit and a memory")

	Settings.set_value("reduced_motion", true)
	Days.current_day = 2
	meadow._morning(2)
	world.player.teleport(Meadow.BUSH, 0)
	var height := 0.0
	for i in 100:
		meadow._process(0.05)
		height = maxf(height, rabbit._lift.position.y)
	suite.check(height == 0.0 and rabbit.position.distance_to(Meadow.BUSH) < 0.8, "Less motion keeps a second visit on the ground")
	var memories := Journal.entries().filter(func(e: Dictionary) -> bool: return e.ref == Meadow.MEMORY)
	suite.check(memories.size() == 1 and Invitations.pending_id == pending, "a return visit keeps one memory and doesn't affect letters")
	for wet_day in [7, 110]:
		Days.current_day = wet_day
		meadow._morning(wet_day)
		_step(meadow, 2)
		suite.check(not rabbit.visible, "the rabbit shelters on rainy and snowy days (%d)" % wet_day)
	world.player.teleport(before.origin, before.basis.get_euler().y)
	world.mood = mood
	world.evening = dusk
	Settings.set_value("reduced_motion", still)
	Days.current_day = day
	meadow._morning(day)


static func _step(meadow: Meadow, count: int) -> void:
	for i in count:
		meadow._process(0.05)
