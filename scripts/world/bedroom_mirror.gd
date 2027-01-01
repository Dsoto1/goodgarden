extends RefCounted
## A cheval mirror by the hat pegs. Its painted glints and glass
## batch with the room, so there is no second camera to render on tablets.


static func build(home: Node3D, at: Vector3, turn: float) -> void:
	var mirror := Node3D.new()
	mirror.name = "BedroomMirror"
	mirror.position = at
	mirror.rotation.y = turn
	home.add_child(mirror)
	MeshKit.solid(mirror, Vector3(1.16, 1.62, 0.39), Vector3(0, 0.81, 0))
	# Turned uprights with a brass pivot on each side and little bun feet.
	MeshKit.box(mirror, Vector3(1.1, 0.1, 0.1), Vector3(0, 0.18, 0), "wood_dark")
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 0.54, 0, 0)
		for end: float in [-0.17, 0.17]:
			MeshKit.sphere(mirror, 0.078, foot + Vector3(0, 0.052, end), "wood_dark", Vector3(1, 0.7, 1))
		MeshKit.box(mirror, Vector3(0.16, 0.11, 0.5), foot + Vector3.UP * 0.13, "wood")
		MeshKit.cylinder(mirror, 0.051, 0.061, 1.15, foot + Vector3.UP * 0.74, "wood_dark", 10)
		for h: float in [0.21, 0.31, 0.98, 1.12, 1.3]:
			MeshKit.cylinder(mirror, 0.075, 0.075, 0.043, foot + Vector3.UP * h, "gold", 10)
		MeshKit.sphere(mirror, 0.089, foot + Vector3.UP * 1.392, "wood", Vector3(1, 1.16, 1))
		MeshKit.sphere(mirror, 0.043, foot + Vector3.UP * 1.498, "gold")
		MeshKit.cylinder(mirror, 0.05, 0.05, 0.19, foot + Vector3.UP * 1.05, "gold").rotation.z = PI / 2
		MeshKit.sphere(mirror, 0.063, foot + Vector3(side * 0.09, 1.05, 0), "wood")
	_glass(mirror)
	# The child walks to the open space in front. A tap on the oval itself
	# should work even from the higher, cutaway view of the whole room.
	var spot := Interactable.create(mirror, Vector3(0, 0, .56), "Look in the mirror", func() -> void:
		home.get_tree().call_group("main", "open_mirror"), 0.3, 1.5)
	spot.tap_box(Vector3(0, .94, .09), Vector3(1.02, 1.4, .4))
	# The daisy projects over the pegs from the door. Give that small,
	# receding end of the oval a patch of its own, even after today's look.
	spot.tap_box(Vector3(0, 1.72, -.05), Vector3(.43, .44, .18))
	spot.reach = 1.65
	spot.icon = "child"
	spot.add_to_group("bedroom_mirror")


static func _glass(mirror: Node3D) -> void:
	var frame := Node3D.new()
	frame.position.y = 1.05
	frame.rotation.x = -0.23
	mirror.add_child(frame)
	# Concentric ovals form the wood, gilt bevel and silvered edge.
	var depth := 0.0
	for layer: Array in [
			[0.476, 0.807, "wood_dark"], [0.45, 0.78, "wood"], [0.41, 0.737, "gold"],
			[0.381, 0.703, "enamel_dark"], [0.365, 0.683, "glass_blue"]]:
		var oval := MeshKit.cylinder(frame, 1, 1, 0.07, Vector3.BACK * depth, layer[2], 40)
		oval.scale = Vector3(layer[0], 1, layer[1])
		oval.rotation.x = PI / 2
		depth += 0.016
	# The sash reflected in the glass and two white points of light.
	var reflection := Style.flat(Color("97bfd9"))
	for shine: Array in [[-0.112, 0.134, 0.426, 0.059], [-0.034, 0.062, 0.48, 0.019], [0.136, -0.219, 0.31, 0.029]]:
		var shape := Vector3(shine[3], shine[2], 0.006)
		var line := MeshKit.sphere(frame, 1.0, Vector3(shine[0], shine[1], 0.106), "white", shape, 8, 8)
		line.rotation.z = -0.56
		line.material_override = reflection
	for point: Vector3 in [Vector3(0.218, 0.239, 0.132), Vector3(-0.164, -0.345, 0.132)]:
		for i in 2:
			MeshKit.sphere(frame, 0.094, point, "white", Vector3(0.25, 1, 0.18), 6, 2).rotation.z = PI / 2 * i
	# A carved daisy and leaves at the crown.
	var crest := Vector3(0, 0.772, 0.078)
	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(frame, 0.096, crest + Vector3(side * 0.134, -0.025, 0), "pine", Vector3(1, 0.47, 0.39)).rotation.z = -side * 0.37
	for i in 8:
		var angle := i * TAU / 8
		var petal := crest + Vector3(-sin(angle), cos(angle), 0.45) * 0.072
		MeshKit.sphere(frame, 0.054, petal, "flower_white", Vector3(0.67, 1, 0.46)).rotation.z = angle
	MeshKit.sphere(frame, 0.057, crest + Vector3.BACK * 0.055, "gold")
