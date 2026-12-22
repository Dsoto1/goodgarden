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
	shelf.queue_free()
	world.rig.release_focus()
	world.rig.snap()
	await world.get_tree().process_frame
	if is_instance_valid(world):
		world.set_process(watching)


func fill() -> void:
	_stand([Interactable.glow_sample(), HeartPuffs.sample("heart"), HeartPuffs.sample("sparkle")], 0.0)
	var alone: Array[GeometryInstance3D] = []
	var crowds: Array[GeometryInstance3D] = []
	for thing: GeometryInstance3D in get_tree().get_nodes_in_group(GROUP):
		(alone if thing is MeshInstance3D else crowds).append(_speck(thing))
	_stand(alone, 0.1)
	_stand(crowds, 0.2)
	# A batch that reaches across the valley has the chapel's and the
	# village's lamps "near" it, and that too is a program of its own.
	var lamp := OmniLight3D.new()
	lamp.position.y = 1.0
	lamp.omni_range = 0.3
	lamp.light_energy = 0.01
	add_child(lamp)
	_stand(crowds.map(func(speck: Node) -> Node: return speck.duplicate()), 1.0)


func _stand(specks: Array, height: float) -> void:
	for i in specks.size():
		var speck: GeometryInstance3D = specks[i]
		speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		speck.position = Vector3((i - specks.size() * 0.5) * 0.02, height, 0)
		speck.scale = Vector3.ONE * 0.01
		add_child(speck)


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
