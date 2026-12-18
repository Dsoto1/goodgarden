extends RefCounted
## Exercise real focus and camera transitions, then advance only the workers'
## clocks to see a whole round independently of frame rate or scenery quality.

const Round := preload("res://scripts/world/neighbour_day.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var village: Region = world.regions.village
	var child := world.player
	var before := child.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var day := Days.current_day
	var bunch := Gifts.count()
	var baker := village._villagers.tobias[0].routine as Round
	var miriam := world.npcs.miriam.routine as Round
	var amos := village._villagers.amos[0].routine as Round
	var ruth := village._villagers.ruth[0].routine as Round
	WorldState.set_fact(Gifts.FACT, 0)
	Settings.set_value("reduced_motion", false)
	Days.start_day(1)
	child.teleport(baker.actor.global_position + Vector3(0.55, 0, 1.15), 0)
	await suite.frames(4)
	suite.check(not main.hud._watch.visible, "walking by the bakery on the first morning leaves Watch quiet")
	main.hud._process(Hud.PAUSE_TO_NOTICE)
	var stationary := baker.actor.global_position
	suite.check(Interaction.focused == baker.talk and main.hud._watch.visible, "standing by Mr. Tobias offers both talk and watch")
	suite.check(baker._greeted and child._greeting >= 0.0, "the child returns the baker's wave")
	for i in 60:
		baker.step(0.05)
	suite.check(baker.actor.global_position == stationary, "the baker waits while the child chooses")
	WorldState.set_fact(Gifts.FACT, 1)
	main.hud.refresh()
	suite.check(not main.hud._watch.visible and baker.talk.shown_prompt() == Gifts.PROMPT, "giving a flower takes precedence")
	WorldState.set_fact(Gifts.FACT, 0)
	main.hud.refresh()
	var letter := Invitations.pending_id
	main.hud._watch.pressed.emit()
	await suite.frames()
	suite.check(baker.watching and not child.model.visible and not world.rig._focus.is_empty(), "Watch follows the baker without blocking the view")
	var tasks := {}
	var served := false
	for i in 1000:
		baker.step(0.05)
		tasks[baker.working] = true
		if tasks.has("bread") and village.fresh_bread.visible:
			served = true
	suite.check(tasks.has("knead") and tasks.has("bread") and tasks.has("flour") and served, "he kneads, fetches loaves, sets one down and brings flour")
	if baker.watching:
		# Close the view just as he walks over the child's spot.
		baker.actor.global_position = child.global_position
		main._overlay_root.get_child(-1)._close()
		suite.check(baker.actor.global_position.distance_to(child.global_position) > 0.7 and child.get_collision_exceptions().is_empty(), "the child has room to stand and normal collisions return")
	await suite.frames()
	suite.check(child.model.visible and not baker.watching and world.rig._focus.is_empty() and GameState.is_exploring() and Invitations.pending_id == letter, "Back restores play and the letter")
	# Stay within animation range of all three workplaces.
	child.teleport(Vector3(5, 0, -17), 0)
	await suite.frames()
	var poured := false
	var planed := false
	var fetched := false
	for i in 460:
		for worker: Round in [miriam, amos, ruth]:
			worker.step(0.05)
		poured = poured or (miriam._drops != null and miriam._drops.visible)
		planed = planed or amos.working == "plane"
		fetched = fetched or ruth.working == "bucket"
	suite.check(poured and planed and fetched, "the three other neighbours use the can, plane and pail")
	child.teleport(village.overlook.global_position + Vector3.BACK, 0)
	await suite.frames(3)
	world.set_evening(1.0)
	var sky := world.environment.sky.sky_material as ShaderMaterial
	var place := child.global_position
	Interaction.interact(village.overlook)
	await suite.wait(0.81)
	suite.check(GameState.mode() == GameState.Mode.REFLECTION and child.model._seat > 0 and sky.get_shader_parameter("evening_stars") > 0, "the overlook opens a starry evening view")
	suite.check(place.distance_to(child.global_position) < 0.02, "resting on the bench keeps the child's save position clear of it")
	if GameState.mode() == GameState.Mode.REFLECTION:
		main._overlay_root.get_child(-1).pressed.emit()
	await suite.wait(0.65)
	suite.check(GameState.is_exploring() and child.model._seat == 0 and world.rig._focus.is_empty() and sky.get_shader_parameter("sitting_time") < 0, "standing up ends stargazing")
	Days.start_day(8)
	await suite.frames()
	suite.check(not baker.can_watch() and baker.actor.global_position.distance_to(world.anchor("mill_tobias").global_position) < 1.0, "an errand at the mill overrides the bakery round")
	Days.start_day(17)
	await suite.frames()
	suite.check(baker.working == "umbrella" and not baker.can_watch() and not miriam._drops.visible, "rain replaces the neighbours' work with shelter")
	suite.check(world.weather._eaves.visible and sky.get_shader_parameter("evening_stars") == 0.0, "rain reaches the eaves and hides the stars")
	world.set_mood("home")
	suite.check(not world.weather._eaves.visible and world.get_node("WindowLight/CottageSun").visible, "stepping inside switches the eaves off and opens the indoor lighting")
	world.set_mood("outdoor")
	Settings.set_value("reduced_motion", true)
	await suite.frames()
	suite.check(not world.weather._eaves.visible and not world.air.visible, "Less motion stops drips and airborne effects")
	Days.start_day(1)
	await suite.frames()
	stationary = baker.actor.global_position
	for i in 200:
		baker.step(0.1)
	suite.check(baker.actor.global_position == stationary and baker._wave_time < 0, "Less motion keeps the neighbours at rest")
	child.teleport(before.origin, before.basis.get_euler().y)
	WorldState.set_fact(Gifts.FACT, bunch)
	Settings.set_value("reduced_motion", still)
	Days.start_day(day)
	await suite.frames()
