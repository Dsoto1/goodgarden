class_name DrawAhead
extends Node3D
## A browser builds the program for a material the first time it is drawn, and
## the whole game stands still for it. On a tablet that was a long wait just
## as the child stepped out of the door. So while the loading picture is still
## up, the places nearest home are drawn from above, in both of the lights
## they may need: the sun with its shadows, and the plain sun that a
## struggling tablet falls back to (FrameBudget).
##
## What can't be seen yet (the light under a tap, hearts, rain, fireflies)
## stands on a shelf in front of the camera, each as a speck. Such a thing
## joins GROUP when it is made; tests/draw_ahead.gd says if one is missing.

const GROUP := &"draw_ahead"
const BY_LAMP := &"draw_ahead_by_lamp" # for what stands in lamplight indoors
const PLACES := ["home", "garden", "village", "chapel"]
const HIGH := 20.0 # metres back from the ground, near enough for the shadows
const TILT := 55.0


## Call with the loading picture up. Leaves the view and the light as they were.
static func run(world: World) -> void:
	var shelf := DrawAhead.new()
	world.add_child(shelf)
	shelf.fill()
	var watching := world.is_processing()
	world.set_process(false) # these slow frames say nothing about the tablet
	var views: Array[Vector3] = [world.player.global_position]
	for id: String in PLACES:
		views.append((world.regions[id] as Region).global_position)
	var shadows := world.sun.shadow_enabled
	for sunlight: bool in ([not shadows, shadows] if Quality.adaptive() else [shadows]):
		world.light_shadows(sunlight)
		for at in views:
			world.rig.focus_on(at + Vector3.UP, HIGH, TILT)
			world.rig.snap()
			shelf.global_position = world.rig.camera.to_global(Vector3(0, 0, -6))
			await world.get_tree().process_frame
			if not is_instance_valid(world):
				return
	# And once as the map shows the valley, with the river and all its roofs.
	var above := Camera3D.new()
	above.far = 600.0
	shelf.add_child(above)
	above.global_transform = MapPanel.VALLEY
	above.make_current()
	await world.get_tree().process_frame
	if not is_instance_valid(world):
		return
	world.rig.camera.make_current()
	shelf.queue_free()
	world.rig.release_focus()
	world.rig.snap()
	await world.get_tree().process_frame
	if is_instance_valid(world):
		world.set_process(watching)


func fill() -> void:
	var page := CanvasLayer.new()
	add_child(page)
	page.add_child(MapPanel.sample())
	page.add_child(CalendarPanel.sample(get_viewport().get_visible_rect().size))
	_stand([Interactable.glow_sample(), HeartPuffs.sample("heart"), HeartPuffs.sample("sparkle")], 0.0)
	var alone: Array[GeometryInstance3D] = []
	var crowds: Array[GeometryInstance3D] = []
	for thing: GeometryInstance3D in get_tree().get_nodes_in_group(GROUP):
		(alone if thing is MeshInstance3D else crowds).append(_speck(thing))
	_stand(alone, 0.1)
	_stand(crowds, 0.2)
	# A batch that reaches across the valley has the chapel's and the
	# village's lamps "near" it, and that too is a program of its own. So has
	# the child who walks in there, down to their face.
	var lamp := OmniLight3D.new()
	lamp.position.y = 1.0
	lamp.omni_range = 0.3
	lamp.light_energy = 0.01
	add_child(lamp)
	var lit := crowds.map(func(speck: Node) -> Node: return speck.duplicate())
	lit.append_array([Interactable.glow_sample(), Interactable.halo_sample()])
	for thing: GeometryInstance3D in get_tree().get_nodes_in_group(BY_LAMP):
		lit.append(_speck(thing))
	var worn := {}
	var child := get_tree().get_first_node_in_group("player")
	for part: GeometryInstance3D in child.model.find_children("*", "GeometryInstance3D", true, false) if child else []:
		for look: Array in looks(part):
			if not worn.has(kind(look[1])):
				worn[kind(look[1])] = true
				lit.append(_plain(look[1]))
	_stand(lit, 1.0)


func _stand(specks: Array, height: float) -> void:
	for i in specks.size():
		var speck: GeometryInstance3D = specks[i]
		speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		speck.position = Vector3((i - specks.size() * 0.5) * 0.02, height, 0)
		speck.scale = Vector3.ONE * 0.01
		add_child(speck)


static func _plain(material: Material) -> MeshInstance3D:
	var speck := MeshInstance3D.new()
	speck.mesh = QuadMesh.new()
	speck.material_override = material
	return speck


## The same shape and material, one of it, drawn the same way (many at once
## for a crowd of petals or drops, which is a program of its own).
static func _speck(thing: GeometryInstance3D) -> GeometryInstance3D:
	var one := thing as MeshInstance3D
	var mesh: Mesh = one.mesh if one else thing.multimesh.mesh if thing is MultiMeshInstance3D else thing.get("mesh")
	if mesh == null or mesh.get_surface_count() == 0:
		mesh = QuadMesh.new()
	var speck: GeometryInstance3D
	if one:
		speck = MeshInstance3D.new()
		speck.mesh = mesh
	else:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = mesh
		many.instance_count = 1
		many.set_instance_transform(0, Transform3D.IDENTITY)
		speck = MultiMeshInstance3D.new()
		speck.multimesh = many
	speck.material_override = thing.material_override
	return speck


## How a thing is drawn: for each of its surfaces, whether as one of a crowd,
## and with which material.
static func looks(thing: GeometryInstance3D) -> Array:
	var mesh: Mesh
	if thing is MeshInstance3D or thing is CPUParticles3D:
		mesh = thing.mesh
	elif thing is MultiMeshInstance3D and thing.multimesh:
		mesh = thing.multimesh.mesh
	var many := not thing is MeshInstance3D
	if thing.material_override:
		return [] if thing is Label3D else [[many, thing.material_override]]
	var found := []
	for i in mesh.get_surface_count() if mesh else 0:
		var worn: Material = thing.get_active_material(i) if thing is MeshInstance3D else mesh.surface_get_material(i)
		if worn:
			found.append([many, worn])
	return found


## Materials of the same kind share their program: the shader's name, or the
## switches of a plain material.
static func kind(material: Material) -> String:
	if material is ShaderMaterial:
		return material.shader.resource_path.get_file() if material.shader and material.shader.resource_path else "made in code"
	var switches := PackedStringArray(["plain"])
	for setting: Dictionary in material.get_property_list():
		if setting.usage & PROPERTY_USAGE_STORAGE and setting.type in [TYPE_BOOL, TYPE_INT] and setting.name != "render_priority":
			var value := int(material.get(setting.name))
			if value != int(ClassDB.class_get_property_default_value(material.get_class(), setting.name)):
				switches.append("%s %d" % [setting.name, value])
	return " ".join(switches)
