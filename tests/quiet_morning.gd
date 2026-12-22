extends RefCounted
## Test the real cottage and a save from the earlier browser release.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var hud := main.hud
	var saved := SaveService.loaded_player
	SaveService.loaded_player = {"position": [-2, 0.100000001, -0.60000002], "facing": -PI}
	world._place_player()
	await suite.frames(3)
	suite.check(Interaction.focused == world.regions.home._letter_use, "the old day-one autosave starts with the letter too")
	SaveService.loaded_player = {"position": [-2, -0.01004, -0.60000002], "facing": -PI}
	world._place_player()
	suite.check(world.player.global_position.is_equal_approx(world.anchor("home_spawn").global_position), "saving again after settling on the floor keeps the same welcome")
	SaveService.loaded_player = {"position": [-2.4, 0.1, -0.6], "facing": 1.2}
	world._place_player()
	suite.check(world.player.global_position.is_equal_approx(Vector3(-2.4, 0.1, -0.6)), "an existing child stays where they walked")
	# The windmill moved behind the cows: a game saved there opens beside it.
	var mill := Vector3(31.2, 0, -42.4)
	SaveService.loaded_player = {"position": [mill.x, mill.y, mill.z], "facing": 0.0}
	world._place_player()
	var beside := world.player.global_position
	await suite.frames(3)
	world.player.velocity = Vector3.ZERO
	world.player.move_and_collide((beside - mill).normalized() * 0.5)
	suite.check(beside.distance_to(mill) > 0.5 and beside.distance_to(mill) < 4.0 and world.player.global_position.distance_to(beside) > 0.4,
		"a child who saved where something stands now is beside it and can walk (%s)" % beside)
	SaveService.loaded_player = saved

	# Crossing the bridge on the way here passes the chalk sun. Let any
	# invitation from Tom finish before listening at the table.
	main.hud._bubbles._process(15.0)
	var table: Interactable = suite._interactable("Set the table")
	var discovery := Interactable.create(world, table.global_position + Vector3.RIGHT * 8, "Find a leaf", func() -> void: pass)
	HappeningHints.register(discovery, "leaf")
	world.player.teleport(table.global_position + Vector3.BACK * 0.5, 0)
	await suite.frames(3)
	suite.check(Interaction.focused == table and table.is_available(), "the supper table can still be discovered before the letter")
	suite.check(not hud._prompt_panel.visible and hud._hints.shown().is_empty(), "walking past the table does not prompt for later work or a side trip")
	suite.check(hud._invite.visible and hud._invite_glyph.kind == "letter", "leaving the stand restores a single letter reminder")
	hud._process(Hud.PAUSE_TO_NOTICE)
	suite.check(hud._prompt_panel.visible and hud._prompt_label.text == "Set the table", "lingering still offers the optional table")
	world.player.teleport(discovery.global_position, 0)
	await suite.frames(3)
	suite.check(discovery.is_available() and discovery.get_meta(&"hint_seen_day", -1) == 1, "a discovery still works while its arrow is quiet")
	discovery.free()
	world.move_player_to_anchor("home_spawn")
	await suite.frames(3)

	var jobs := TodaysWork.jobs(Invitations.current())
	jobs[1].done = true
	suite.eq(TodaysWork.next_in(jobs).text, "Plant beans", "helping with supper early leaves the beans first")
	jobs[0].done = true
	suite.eq(TodaysWork.next_in(jobs).text, "Feed the hens", "a child who already set the table skips that request")
