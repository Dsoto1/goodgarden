extends RefCounted

const Parade := preload("res://scripts/world/playmates.gd")


static func run(suite: Node, main: Main) -> void:
	var game := main.world.get_node_or_null("Playmates") as Parade
	suite.check(game != null, "the children's parade belongs to this world")
	if not game:
		return
	var player := main.world.player
	var before := player.global_transform
	var day := Days.current_day
	Days.start_day(1)
	player.teleport(game.to_global(Vector3(0, 0, 6.2)), 0)
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	suite.check(game.steps[0].is_available() and not game.leading, "walking into the square only offers a parade")
	# People strolling in the square stop beside the pictures, not on them.
	var stroller := Wanderer.new().setup(AnimalModel.make("chicken"), 5)
	game.add_child(stroller)
	stroller.position = game.spots[1]
	stroller.home = stroller.position
	stroller.radius = 2.5
	var beside := true
	for k in 40:
		var stop: Vector3 = game.to_global(stroller._somewhere())
		for i in game.count:
			var picture: Vector3 = game.to_global(game.spots[i])
			beside = beside and Vector2(stop.x - picture.x, stop.z - picture.z).length() >= Wanderer.KEEP_CLEAR
	suite.check(beside and Wanderer.keep_clear.size() == game.count, "passers-by leave the chalk pictures free")
	stroller.free()
	Interaction.interact(game.steps[0])
	suite.check(game.leading and game.square._ask.is_available(), "only choosing to lead starts it, and Rosie can still play hide-and-seek")
	var tom := game.square.friends[2]
	var start := tom.position
	for i: int in [0, 2, 1]:
		player.teleport(game.to_global(game.spots[i]), 0)
		await suite.get_tree().physics_frame
		await suite.get_tree().physics_frame
	suite.check(tom.position.distance_to(start) > 0.01, "Tom follows the child's footsteps")
	suite.check(Journal.has_entry("work", "parade_1"), "the child can visit the chalk pictures in either order")
	player.teleport(game.to_global(Vector3(0, 0, 8.5)), 0)
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	suite.check(not game.leading and tom.is_processing() and player.model.position.y == 0.0, "walking away releases the children and resets hops")
	for d: int in [6, 7, 27, 110]:
		Days.start_day(d)
		suite.check(not game.steps[0].is_available(), "chalk stays away on weekends and wet or snowy days (%d)" % d)
		suite.check(Wanderer.keep_clear.is_empty(), "and then nobody walks round it (%d)" % d)
	Days.start_day(2)
	suite.check(game.count == 4 and game.steps[3].visible, "a finished parade adds a flower tomorrow")
	_check_spacing(suite, game, 4)
	# Each finished parade adds one more picture, and the loop spreads them out.
	var journal := Journal.to_save()
	Journal.add("work", "A test parade.", "parade_2")
	var grown := true
	for d: int in [3, 4, 5, 8, 9]:
		Days.start_day(d)
		var expected := mini(Parade.STEPS.size(), 3 + Parade.Company.completed_before(d))
		grown = grown and game.count == expected and game.spots.size() == expected
		_check_spacing(suite, game, expected)
		Journal.add("work", "A test parade.", "parade_%d" % d)
	suite.check(grown and game.count == Parade.STEPS.size(), "the parade gains a picture each day until all %d are out" % Parade.STEPS.size())
	Journal.from_save(journal)
	WorldState.set_fact("animals.dog.petted_day", 2)
	Days.start_day(167)
	player.teleport(game.to_global(Parade.SUN), 0)
	await _settle(suite)
	Interaction.interact(game.steps[0])
	await _settle(suite)
	suite.check(main.hud._prompt_panel.visible and Interaction.focused == game._shortcut, "the next picture stays tappable during the welcome")
	suite.check(game.leading and game.count == Parade.STEPS.size() and game.company.guests.size() >= 4 and game.company.animals.size() >= 1, "the festival brings the neighbours and animal friends")
	_check_spacing(suite, game, Parade.STEPS.size())
	for i in range(1, game.count):
		var picture := game.to_global(game.spots[i])
		main.world.rig.snap()
		player._pointer_at(player.camera.unproject_position(picture), true)
		suite.check(player.walk_goal() != null and player.walk_goal().distance_to(picture) < 0.2, "tap picture %d through the crowd" % i)
		player.teleport(picture, 0)
		await _settle(suite)
	suite.check(game.steps[0].enabled and not Journal.has_entry("work", "parade_167"), "the festival ends back at the sun")
	player.teleport(game.to_global(Parade.SUN), 0)
	await _settle(suite)
	suite.check(game.touring and not Journal.has_entry("work", "parade_167"), "tapping the sun starts the real village circuit")
	var bounds := Rect2(Vector2.ZERO, Vector2.ZERO)
	var visits := {}
	var songs := {}
	var discoveries := Discovery.to_save()
	for tick in 6800:
		if not game.touring:
			break
		var pos := game._child()
		if game._leg < 0 or game._leg == game._roads.size():
			bounds = bounds.expand(Vector2(pos.x, pos.z))
		else:
			var id := game._roads[game._leg]
			if Discovery.current == id:
				visits[id] = visits.get(id, 0) + 1
				songs[game._celebration.song] = true
		await suite.get_tree().physics_frame
	for id in ["wilderness", "farmlands", "lake", "city", "monastery", "coast", "mountains"]:
		suite.check(visits.get(id, 0) > 120, "the procession walks inside " + id)
	suite.check(songs.size() == 7 and not game._celebration._decor, "each place has its own song and the decorations stay behind")
	Discovery.from_save(discoveries)
	suite.check(bounds.position.x < -7 and bounds.end.x > 7 and bounds.position.y < -14, "the procession visits both lanes and the open city overlook")
	suite.check(Journal.has_entry("work", "parade_167") and game._child().distance_to(Parade.SUN) < 0.55, "the last cheer goes in the journal only after returning")
	game._stop()
	suite.check(game.company.guests.is_empty() and game.company.animals.is_empty(), "festival guests return home")
	Days.start_day(19)
	player.teleport(game.to_global(Parade.SUN), 0)
	await _settle(suite)
	var mask := player.collision_mask
	Interaction.interact(game.steps[0])
	await _settle(suite)
	for i in range(1, game.count) + [0]:
		player.teleport(game.to_global(game.spots[i]), 0)
		await _settle(suite)
	suite.check(game.touring and game._prize.id == "wilderness", "first road festival is ready on Friday")
	player.walk_to(game.to_global(Vector3(0, 0, 6.7)))
	await _settle(suite)
	suite.check(not game.leading and player.collision_mask == mask and player.walk_goal() != null and not World.earned_road(game._prize), "a new tap leaves the march without an early prize or a lost destination")
	player.teleport(before.origin, before.basis.get_euler().y)
	Days.start_day(day)
	await suite.get_tree().physics_frame


## The pictures stand round the fountain, evenly apart, wherever they are.
static func _check_spacing(suite: Node, game: Parade, expected: int) -> void:
	var fountain := Vector3.ZERO
	var nearest := INF
	var farthest := 0.0
	var clear := INF
	for i in game.count:
		clear = minf(clear, game.spots[i].distance_to(fountain))
		var gap := INF
		for j in game.count:
			if j != i:
				gap = minf(gap, game.spots[i].distance_to(game.spots[j]))
		nearest = minf(nearest, gap)
		farthest = maxf(farthest, gap)
		suite.check(game.steps[i].position.is_equal_approx(game.spots[i]) and game._pictures[i].visible, "picture %d of %d stands at its place on the loop" % [i, expected])
	suite.check(game.count == expected and (expected == Parade.STEPS.size() or not game._pictures[expected].visible), "%d pictures today, the rest put away" % expected)
	suite.check(nearest > 2.6 and farthest - nearest < 0.5, "%d pictures stand evenly apart (%.2f to %.2f m)" % [expected, nearest, farthest])
	suite.check(clear > 2.4, "the pictures go round the fountain, not over it (%.2f m)" % clear)


static func _settle(suite: Node) -> void:
	# The parade records landings during physics, independent of draw rate.
	for tick in 3:
		await suite.get_tree().physics_frame
