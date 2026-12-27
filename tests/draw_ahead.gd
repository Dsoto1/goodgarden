extends RefCounted
## Nothing has to be made ready for drawing after the loading picture lifts
## (scripts/world/draw_ahead.gd), and the picture's detail doesn't come and
## go (scripts/world/frame_budget.gd).


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	_shelf(suite, world)
	await _tour(suite, world)
	_detail(suite, world)
	_reads(suite, main)
	await _rooms(suite, world)
	_journal(suite)
	var shell := FileAccess.get_file_as_string("res://html/shell.html")
	suite.check("touch-callout: none" in shell and "overscroll-behavior: none" in shell and "user-select: none" in shell, "a finger held on the game is left to the game")
	var early := shell.get_slice("<script src=\"$GODOT_URL\">", 0)
	suite.check("gl.shaderSource = " in early and "gl.getBufferSubData = " in early, "the page skips the engine's unused programs and remembers small shapes, before the engine starts")
	suite.check(ProjectSettings.get_setting("rendering/driver/depth_prepass/enable.web") == false, "in a browser each thing is drawn once")


## Everything that is hidden when a garden opens and is drawn in a way of its
## own must stand on the shelf, or the game stops when it first appears.
static func _shelf(suite: Node, world: World) -> void:
	var shown := {}
	var hidden := {}
	var ready := {}
	for thing: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		for look: String in _looks(thing):
			if thing.is_in_group(DrawAhead.GROUP):
				ready[look] = true
			elif thing.is_visible_in_tree() and not (thing is CPUParticles3D and not thing.emitting):
				shown[look] = true
			else:
				hidden[look] = world.get_path_to(thing)
	# Hearts and sparkles have their own place on the shelf. One that has been
	# used lies hidden until the next. Further down is whether they stand there.
	for kind: String in ["heart", "sparkle"]:
		var piece := HeartPuffs.sample(kind)
		for look: String in _looks(piece):
			ready[look] = true
		piece.free()
	var missing := []
	for look: String in hidden:
		if not shown.has(look) and not ready.has(look):
			missing.append("%s (%s)" % [hidden[look], look])
	suite.check(ready.size() >= 12 and missing.is_empty(), "what is hidden at first is drawn behind the loading picture: %s" % ", ".join(missing))
	var mode := GameState.mode()
	var shelf := DrawAhead.new()
	world.add_child(shelf)
	shelf.fill()
	var pages := shelf.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is CalendarPanel)
	suite.check(pages.size() == 1 and pages[0].tile(Days.current_day) != null and preload("res://scripts/ui/storybook.gd")._kept.has("seasons"), "the calendar's page and its painting are ready before it is opened")
	suite.check(GameState.mode() == mode and pages[0].position.x > world.get_viewport().get_visible_rect().size.x, "out of sight, and the garden goes on")
	suite.check(MapPanel.parchment() == MapPanel.parchment(), "the map's paper is made once")
	suite.check(shelf.find_children("*", "ColorRect", true, false).any(func(speck: ColorRect) -> bool: return speck.material == MapPanel.parchment()), "and is ready before the map is opened")
	var stands := {}
	for speck: GeometryInstance3D in shelf.find_children("*", "GeometryInstance3D", true, false):
		for look: String in _looks(speck):
			stands[look] = true
	suite.check(ready.keys().all(func(look: String) -> bool: return stands.has(look)), "a speck is drawn the way the real thing is")
	# In the chapel the lamps shine on the child and the rose window.
	var by_lamp := {}
	for speck: GeometryInstance3D in shelf.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D and is_equal_approx(n.position.y, 1.0)):
		for look: String in _looks(speck):
			by_lamp[look] = true
	var lit := func(look: String) -> bool: return by_lamp.has(look)
	var indoors := world.get_tree().get_nodes_in_group(DrawAhead.BY_LAMP)
	suite.check(indoors.size() >= 2 and indoors.all(func(thing: Node) -> bool: return _looks(thing).all(lit)), "the rose window and its light on the floor are ready by lamplight")
	var worn := world.player.model.find_children("*", "GeometryInstance3D", true, false)
	suite.check(worn.size() > 3 and worn.all(func(part: Node) -> bool: return _looks(part).all(lit)), "and so is the child, whatever they wear")
	shelf.free()


static func _tour(suite: Node, world: World) -> void:
	var shadows := world.sun.shadow_enabled
	var running := world.is_processing()
	var pieces := world.get_child_count()
	world.rig.release_focus()
	world.rig.snap()
	var at := world.rig.camera.global_transform
	await DrawAhead.run(world)
	await suite.frames()
	suite.check(world.sun.shadow_enabled == shadows and world.is_processing() == running, "the look around leaves the light as it was")
	suite.check(world.get_child_count() == pieces and world.rig.camera.global_transform.origin.distance_to(at.origin) < 0.5, "and the view, with nothing left behind")


## A painting is read once, the everyday ones before the child can play.
static func _reads(suite: Node, main: Main) -> void:
	const Story := preload("res://scripts/ui/storybook.gd")
	Story.read_ahead()
	var kept := Story._kept.size()
	main.hud._show_pack(true)
	var pack := main.hud._pocket.texture
	main.hud._show_pack(false)
	suite.check(pack == Story.art("pack") and Story._kept.size() == kept, "opening the backpack has nothing left to read")
	Story.art("welcome")
	suite.check(not Story._kept.has("welcome"), "the title's large painting goes with the title")
	var cats: Array[MeshInstance3D] = []
	for coat: String in ["grey", "grey", "black"]:
		cats.append(PetModel.make("cat", {"coat": coat}).get_child(0))
	suite.check(cats[0].mesh == cats[1].mesh and cats[0].mesh != cats[2].mesh and cats[0].material_override != cats[1].material_override, "a pet on its page and in the pen is shaped once")
	for cat in cats:
		cat.get_parent().free()


## The carpentry of a country room is cut at the first visit only.
static func _rooms(suite: Node, world: World) -> void:
	const Visits := preload("res://scripts/world/visits.gd")
	var made := {}
	for n: int in [12, 9, 12]:
		var room := Visits.Inside.new()
		room.number = n
		room.kind = (Visits.HOMES.get(n, Visits.LANES.get(n)) as Array)[4]
		room.ground = world.visits.ground
		room.position = Vector3(Visits.X, 0, n * Visits.SPACING)
		world.add_child(room)
		var joinery := room.find_children("CountryJoinery", "MeshInstance3D", true, false)
		suite.check(joinery.size() == 1 and joinery[0].is_visible_in_tree() and joinery[0].material_override != null, "room %d has its carpentry, by itself" % n)
		if made.has(n):
			suite.check(joinery[0].mesh == made[n], "coming back finds the same carpentry")
		made[n] = joinery[0].mesh
		room.free()
	suite.check(made[12] != made[9], "every room has its own")
	await suite.frames()


static func _journal(suite: Node) -> void:
	var same := true
	for day in 260:
		same = same and Journal.entries_for_day(day) == Journal.entries().filter(func(e: Dictionary) -> bool: return e.day == day)
	suite.check(same, "each day of the journal has its own entries")


static func _detail(suite: Node, world: World) -> void:
	var budget := preload("res://scripts/world/frame_budget.gd").new()
	var run := func(seconds: int, fps: int, open_air := true) -> void:
		for i in seconds * fps:
			budget.sample(1.001 / fps, open_air)
	run.call(3, 20)
	suite.eq(budget.level, 1, "a slow valley steps down")
	run.call(60, 60, false)
	suite.eq(budget.level, 1, "an easy room says nothing about the valley")
	run.call(9, 60)
	suite.eq(budget.level, 0, "easy open air does")
	run.call(3, 20)
	run.call(20, 60)
	suite.eq(budget.level, 1, "a climb that didn't last isn't tried again at once")
	run.call(10, 60)
	suite.eq(budget.level, 0, "but it is, later")
	# A device with strength to spare tries the finer picture, and keeps it.
	var strong := preload("res://scripts/world/frame_budget.gd").new()
	var play := func(seconds: int, fps: int) -> void:
		for i in seconds * fps:
			strong.sample(1.001 / fps)
	play.call(20, 30)
	suite.eq(strong.level, 0, "a screen held at 30 pictures a second stays where it is")
	play.call(9, 60)
	suite.eq(strong.level, -1, "a fast device goes on to the finer picture")
	play.call(20, 52)
	suite.eq(strong.level, -1, "and keeps it while it runs well")
	play.call(3, 40)
	suite.eq(strong.level, 0, "one that slows down goes back")
	play.call(200, 60)
	suite.eq(strong.level, 0, "and doesn't try it again")
	# Smoothing goes last: every step but the final one keeps the edges clean.
	var view := SubViewport.new()
	suite.add_child(view)
	var chosen: Variant = Settings.get_value("scenery_quality")
	Settings.set_value("scenery_quality", "medium")
	var smooth := []
	for step in range(-1, strong.LAST + 1):
		Quality.apply_viewport(view, step)
		smooth.append(view.msaa_3d)
	suite.eq(smooth, [Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED], "edges stay smooth until the last step")
	var retina := Vector2i(2560, 1600)
	var shares := range(-1, 3).map(func(step: int) -> float: return Quality.render_scale(retina, "medium", step))
	suite.check(shares[0] > shares[1] and shares[1] > shares[2] and shares[2] > shares[3], "each step draws fewer pixels %s" % [shares])
	Settings.set_value("scenery_quality", chosen)
	Quality.apply_viewport(world.get_viewport(), world._budget.level)
	view.queue_free()
	# What the device needed last time is where the next garden starts.
	var tier: Variant = Settings.get_value("scenery_quality")
	Settings.set_value("picture_level", 2)
	Settings.set_value("picture_finest", 0)
	Settings.set_value("scenery_quality", "high" if tier != "high" else "low")
	suite.eq([Settings.get_value("picture_level"), Settings.get_value("picture_finest")], [0, -1], "a new choice of detail starts afresh")
	Settings.set_value("scenery_quality", tier)


static func _looks(thing: GeometryInstance3D) -> Array:
	return DrawAhead.looks(thing).map(func(look: Array) -> String: return "%s %s" % ["many" if look[0] else "one", DrawAhead.kind(look[1])])
