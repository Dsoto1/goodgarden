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
	# No one solicits a game on the way to a chosen target.
	player.walk_to(game.square._ask.global_position, game.square._ask)
	await _settle(suite)
	suite.check(player.approaching() and game.square._ask.is_marked() and not Interaction.focused and Interaction.nearby().is_empty(), "only the chosen destination stays marked")
	player.stop()
	Interaction.interact(game.steps[0])
	suite.check(game.leading and game.square._ask.is_available() and not Interaction.can_choose(game.square._ask), "Rosie waits to offer hide-and-seek until the parade is over")
	Interaction.interact(game.square._ask)
	await _settle(suite)
	suite.check(game.leading and not game.square.playing and main.hud._leave_play.visible and not main.hud._right.visible, "only the chosen game and its way out are offered")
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
	suite.check(not Interaction.playing() and Interaction.can_choose(game.square._ask), "other games come back after the cheer")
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
	var pats := {}
	for t in Interaction._all:
		# A befriended animal may already have a different invitation.
		if not main.world.regions.village.is_ancestor_of(t):
			continue
		for pet in ["cat", "dog"]:
			if "animals.%s.petted_day" % pet in t.guide_jobs and not Interaction.can_choose(t):
				pats[pet] = true
				Interaction.interact(t)
	suite.check(pats.size() == 2 and game.leading and Interaction.focused == game._shortcut, "village pets cannot take a parade step or change its prompt %s" % [pats])
	var eye := player.camera
	player._pointer_at(eye.unproject_position(game.steps[0].global_position))
	suite.check(game._visited == 1 and player.walk_goal() == null, "a repeated tap on a spent sun does not set off again")
	player.teleport(game.to_global(Vector3(0, 0, 8.1)), 0)
	await _settle(suite)
	suite.check(game.leading and game._outside and game._visited == 1 and Interaction.focused == game._shortcut, "a wide turn keeps the same next picture and progress")
	Interaction.interact_focused()
	suite.check(player.walk_goal() != null and player.walk_goal().distance_to(game.steps[1].global_position) < 0.2, "the picture still brings the child back")
	for i in range(1, game.count):
		var picture := game.to_global(game.spots[i])
		main.world.rig.snap()
		player._pointer_at(player.camera.unproject_position(picture))
		suite.check(player.walk_goal() != null and player.walk_goal().distance_to(picture) < 0.2, "tap picture %d through the crowd" % i)
		player.teleport(picture, 0)
		if i == 4:
			# The earlier loop teleported too quickly for a follower to reach
			# the north edge. This is well beyond the starting radius.
			tom.position = game.spots[i] + Vector3.RIGHT
			await _settle(suite)
			suite.check(tom.position.distance_to(Parade.SUN) > 5.6 and game.leading and game._visited == 5, "friends following around the far side never cancel the lap")
		await _settle(suite)
	suite.check(game.steps[0].enabled and not Journal.has_entry("work", "parade_167"), "the festival ends back at the sun")
	player.teleport(game.to_global(Parade.SUN), 0)
	await _settle(suite)
	suite.check(game.touring and not Journal.has_entry("work", "parade_167"), "tapping the sun starts the real village circuit")
	var next: Variant = player.walk_goal()
	player._pointer_at(eye.unproject_position(game.to_global(Vector3(0, 0, 6.7))))
	await _settle(suite)
	suite.check(game.touring and player.on_parade and player.walk_goal() == next, "a stray tap leaves the village tour running")
	GameState.push_mode(GameState.Mode.MENU)
	await _settle(suite)
	GameState.pop_mode(GameState.Mode.MENU)
	await _settle(suite)
	suite.check(game.touring and player.on_parade and main.hud._leave_play.visible, "a pause resumes the same march")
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
	suite.check(not game.leading and player.collision_mask == mask and player.walk_goal() != null and not World.earned_road(game._prize), "a deliberate change of route leaves the march without an early prize or a lost destination")
	var clear := true
	for w in game.square.friends:
		var original := w.position
		w.position = Vector3(1, 0, -2.5)
		for tick in 260:
			var to := w.home - w.position
			if to.length() < .1:
				break
			w.position += w._round_center(to).limit_length(.05)
			clear = clear and w.position.length() > 2.15
		clear = clear and w.position.distance_to(w.home) < .1
		w.position = original
	suite.check(clear, "all three friends can return from the far side without stepping through the fountain")
	game.square.start()
	suite.check(game.square._stars.size() == 3 and game.square._stars.all(func(star: Sprite3D) -> bool: return star.is_visible_in_tree()), "only the three playmates wear gold stars before counting")
	var wait := game.square._count_in
	GameState.push_mode(GameState.Mode.MENU)
	await _settle(suite)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(game.square.playing and game.square._count_in == wait and not Interaction.can_choose(game.steps[0]), "Rosie's count waits for an open menu and excludes chalk")
	Interaction.leave_play()
	suite.check(not game.square.playing and not Interaction.playing() and game.square._count_in == 0.0, "leaving before counting cancels the pending count")
	suite.check(not game.square._stars.any(func(star: Sprite3D) -> bool: return star.visible), "no stars stay on villagers after cancelling the count")
	_check_seeking(suite, main, game.square)
	player.teleport(before.origin, before.basis.get_euler().y)
	Days.start_day(day)
	await suite.get_tree().physics_frame


static func _check_seeking(suite: Node, main: Main, seek: HideAndSeek) -> void:
	var player := main.world.player
	seek.start()
	seek.hide_all([7, 4, 5])
	var pip := seek._found_prompts[0]
	player.teleport(pip.global_position + Vector3.BACK * 4.0, 0)
	main.world.rig.snap()
	seek._process(0.0)
	suite.check(seek._stars[0].is_visible_in_tree() and not seek._stars[1].visible and not seek._stars[2].visible, "a star identifies just the nearby hider")
	var star_at := player.camera.unproject_position(seek._stars[0].global_position)
	player._pointer_at(star_at)
	suite.check(player.approaching() and player._pending_use == pip and pip.icon == "star", "tapping the star itself walks to Pip")
	player.teleport(pip.global_position + Vector3.BACK, 0)
	main.world.rig.snap()
	player._pointer_at(player.camera.unproject_position(seek._stars[0].global_position))
	suite.check(not seek._stars[0].visible and seek.hidden.size() == 2 and not seek.hidden.has(0), "a tap in reach finds Pip and retires his star")
	Interaction.leave_play()
	suite.check(not seek._stars.any(func(star: Sprite3D) -> bool: return star.visible) and not Interaction.playing(), "leaving the search clears the stars and restores village invitations")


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
