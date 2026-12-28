extends RefCounted
## A detour on day one, before a letter unlocks any work at the mill.
## Step the guide directly so that other village routines stay where they are.


static func run(suite: Node, main: Main) -> void:
	var bird := main.get_node("GuideBird") as GuideBird
	var player := main.world.player
	var start := player.global_position
	var yaw := player.rotation.y
	var still: bool = Settings.get_value("reduced_motion")
	var letter := GuideBird.next_job()
	var dt := .1
	Settings.set_value("reduced_motion", true)
	for id: String in ["mill", "sheep", "fish", "bridge"]:
		player.teleport(start, yaw)
		var called := bird.guide_to_landmark(id)
		for i in 7:
			bird._process(dt)
		suite.check(called and bird.active_landmark() == id and bird.is_leading() and not bird._trail.emitting and player.global_position == start, "%s has a still way from the cottage without moving the child" % id)
		if not called:
			continue
		var path := bird._ribbon.path
		var length := path.get_baked_length()
		for i in ceili(length / .3) + 1:
			if not bird.is_leading():
				break
			player.global_position = path.sample_baked(minf(length, i * .3))
			bird._process(dt)
		var distance := GuideBird._flat(player.global_position - GuideBird.landmark_point(id)).length()
		suite.check(distance <= GuideBird.LANDMARK_REACH and not bird.visible and bird.active_landmark().is_empty() and not bird.can_guide_to_landmark(id), "arriving at %s clears the way" % id)
	player.teleport(start, yaw)
	bird.guide_to_landmark("mill")
	Interaction.begin_play(bird.hide_now, [])
	bird._process(dt)
	suite.check(bird.active_landmark().is_empty() and not bird.can_guide_to_landmark("fish") and not bird.guide_to_landmark("bridge"), "a game takes over from a walk and keeps the next one from starting")
	Interaction.end_play(bird.hide_now)
	GameState.push_mode(GameState.Mode.MENU)
	suite.check(bird.can_guide_to_landmark("bridge") and not bird.guide_to_landmark("bridge"), "the map can offer a detour without calling the guide early")
	GameState.pop_mode(GameState.Mode.MENU)
	bird.guide_to_landmark("bridge")
	GameState.push_mode(GameState.Mode.MENU)
	bird._process(dt)
	suite.eq(bird.active_landmark(), "bridge", "reopen the map to stop a walk")
	bird.hide_now()
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(not bird.show_way() and not bird.visible and GuideBird.next_job() == letter, "stop keeps the letter but leaves the child in peace")
	var step := main.world.anchor("village_bakery_arrive").global_position
	player.teleport(step, yaw)
	suite.check(bird.guide_to_landmark("sheep") and bird.target and bird.target.is_in_group("room_exits") and not bird.visible, "inside the bakery the guide waits on the step")
	player.teleport(start, yaw)
	bird._process(dt)
	suite.check(bird.is_leading() and bird.active_landmark() == "sheep" and bird.target == null and bird.global_position.distance_to(start) < 5, "outside the guide picks up the walk from this side of the door")
	Settings.set_value("guide_bird", false)
	bird._process(dt)
	suite.check(not bird.visible and bird.active_landmark().is_empty() and not bird.can_guide_to_landmark("fish"), "the map respects a family's choice to turn off the bird")
	Settings.set_value("guide_bird", true)
	Settings.set_value("reduced_motion", still)
	suite.check(bird.show_way(true) and bird.job == letter, "the letter can still call the bird to the child's work")
