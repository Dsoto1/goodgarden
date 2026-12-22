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
	var missing := []
	for look: String in hidden:
		if not shown.has(look) and not ready.has(look):
			missing.append("%s (%s)" % [hidden[look], look])
	suite.check(ready.size() >= 12 and missing.is_empty(), "what is hidden at first is drawn behind the loading picture: %s" % ", ".join(missing))
	var shelf := DrawAhead.new()
	world.add_child(shelf)
	shelf.fill()
	var stands := {}
	for speck: GeometryInstance3D in shelf.find_children("*", "GeometryInstance3D", true, false):
		for look: String in _looks(speck):
			stands[look] = true
	suite.check(ready.keys().all(func(look: String) -> bool: return stands.has(look)), "a speck is drawn the way the real thing is")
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
	# What the device needed last time is where the next garden starts.
	var tier: Variant = Settings.get_value("scenery_quality")
	Settings.set_value("picture_level", 2)
	Settings.set_value("scenery_quality", "high" if tier != "high" else "low")
	suite.eq(Settings.get_value("picture_level"), 0, "a new choice of detail starts afresh")
	Settings.set_value("scenery_quality", tier)


static func _looks(thing: GeometryInstance3D) -> Array[String]:
	var mesh: Mesh
	var how := "many"
	if thing is MeshInstance3D:
		mesh = thing.mesh
		how = "one"
	elif thing is MultiMeshInstance3D:
		mesh = thing.multimesh.mesh if thing.multimesh else null
	elif thing is CPUParticles3D:
		mesh = thing.mesh
	var out: Array[String] = []
	if thing is Label3D or (mesh == null and thing.material_override == null):
		return out
	for i in mesh.get_surface_count() if mesh and thing.material_override == null else 1:
		var m := thing.material_override
		if m == null and thing is MeshInstance3D:
			m = thing.get_active_material(i)
		if m == null:
			m = mesh.surface_get_material(i)
		out.append("%s %s" % [how, _kind(m)])
	return out


static func _kind(m: Material) -> String:
	if m is ShaderMaterial:
		return m.shader.resource_path.get_file() if m.shader and m.shader.resource_path else "made in code"
	if m is BaseMaterial3D:
		return "plain %d %d %d %d %d %s %s %s" % [m.transparency, m.shading_mode, m.cull_mode, m.blend_mode, m.billboard_mode, m.vertex_color_use_as_albedo, m.emission_enabled, m.disable_fog]
	return "none"
