extends RefCounted
## Cottage exterior. The ridge runs east–west. The porch has its own cross
## gable and a round loft window so the house is easy to recognise from afar.

const Vine := preload("res://scripts/world/flowering_vine.gd")
const Hearth := preload("res://scripts/world/hearth.gd")


static func build(home: Node3D, cutaway: Node3D) -> void:
	# The floor and foundation stay visible in the dollhouse view. The
	# doorway stays open, with the same walking width even when walls lift.
	# End the boards inside the side walls and just under the doorstep.
	MeshKit.box(home, Vector3(7.92, 0.1, 6.04), Vector3(0, 0.05, 0.06), "wood_light")
	MeshKit.box(home, Vector3(8.2, 2.6, 0.2), Vector3(0, 1.3, -3), "plaster_warm", true)
	MeshKit.box(home, Vector3(8.4, 0.45, 0.22), Vector3(0, 0.225, -3.05), "stone")
	MeshKit.box(home, Vector3(8.3, 0.16, 0.32), Vector3(0, 2.56, -3), "wood_dark")
	for side: float in [-1.0, 1.0]:
		var x := side * 4.0
		MeshKit.box(home, Vector3(0.2, 2.6, 6), Vector3(x, 1.3, 0), "plaster_warm", true)
		MeshKit.box(home, Vector3(0.32, 0.16, 6.32), Vector3(x, 2.56, 0), "wood_dark")
		MeshKit.box(home, Vector3(0.22, 0.45, 6.24), Vector3(side * 4.05, 0.225, 0), "stone")
		for z: float in [-3.0, 3.0]:
			# Tenon ends sit below the cap, clear of the plaster's top face.
			MeshKit.box(home, Vector3(0.3, 2.54, 0.3), Vector3(x, 1.27, z), "wood_dark")
			MeshKit.box(home, Vector3(0.4, 0.56, 0.4), Vector3(x, 0.28, z), "stone")
		var wall := Vector3(side * 2.35, 1.3, 3)
		MeshKit.box(cutaway, Vector3(3.3, 2.6, 0.2), wall, "plaster_warm")
		# Blocks feet and tap navigation, never the camera's spring arm.
		MeshKit.solid(home, Vector3(3.3, 2.6, 0.2), wall, 0, MeshKit.LAYER_INVISIBLE)
		MeshKit.solid(cutaway, Vector3(3.3, 2.6, 0.2), wall, 0, MeshKit.LAYER_FRONT)
		MeshKit.box(home, Vector3(3.26, 0.35, 0.28), Vector3(wall.x, 0.175, 3), "stone")
		MeshKit.box(home, Vector3(3.22, 0.08, 0.34), Vector3(wall.x, 0.38, 3), "wood_dark")
		# Run the rail below the sill. Sharing its top plane made the two
		# wood colours alternate as the camera moved along the side wall.
		MeshKit.box(home, Vector3(0.2, 0.09, 6.1), Vector3(side * 4.12, 0.87, 0), "wood_dark")
		window(cutaway, Vector3(wall.x, 1.54, 3.12), 0, true)
		window(home, Vector3(side * 4.12, 1.54, -1.0), side * PI / 2, true)
		for z: float in [-2.57, 1.58]:
			MeshKit.box(home, Vector3(0.09, 1.62, 0.14), Vector3(side * 4.12, 1.72, z), "wood_dark").rotation.x = 0.45 * signf(z)
	window(home, Vector3(1.25, 1.54, -3.12), PI, true)
	_roof(cutaway)
	MeshKit.solid(cutaway, Vector3(9.0, 2.34, 7.0), Vector3(0, 3.77, 0), 0, MeshKit.LAYER_FRONT)
	# Behind the house the camera's arm stops at the roof's back edge.
	MeshKit.solid(home, Vector3(9.2, 2.34, 1.2), Vector3(0, 3.77, -3.0), 0.0, MeshKit.LAYER_ROOF)
	_porch(home, cutaway)
	_rose_vine(cutaway)


## The six-pane sash is the same on both faces of the wall. Shutters
## and window boxes face out, pleated curtains and tiebacks face in.
static func window(parent: Node3D, at: Vector3, yaw: float, outside: bool) -> void:
	var frame := Node3D.new()
	frame.position = at
	frame.rotation.y = yaw
	parent.add_child(frame)
	MeshKit.box(frame, Vector3(1.4, 1.18, 0.09), Vector3.ZERO, "wood_dark")
	MeshKit.box(frame, Vector3(1.23, 1.01, 0.05), Vector3(0, 0, 0.064), "glass")
	MeshKit.box(frame, Vector3(0.06, 1.06, 0.055), Vector3(0, 0, 0.11), "wood")
	MeshKit.box(frame, Vector3(1.6, 0.09, 0.32), Vector3(0, -0.6, 0.11), "wood_light")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(frame, Vector3(1.24, 0.05, 0.055), Vector3(0, side * 0.17, 0.11), "wood")
		if outside:
			for i in 3:
				MeshKit.box(frame, Vector3(0.14, 1.13, 0.07), Vector3(side * (0.8 + 0.15 * i), 0, 0.045), "cloth_blue")
			for y: float in [-0.35, 0.35]:
				MeshKit.box(frame, Vector3(0.46, 0.085, 0.06), Vector3(side * 0.95, y, 0.1), "felt_blue")
		else:
			for i in 3:
				var x := side * (0.61 + 0.085 * i)
				var cloth := "cloth_red" if i % 2 == 0 else "awning_red"
				var top := MeshKit.cylinder(frame, 0.112, 0.07, 0.79, Vector3(x, 0.25, 0.21), cloth, 8)
				top.rotation.z = side * 0.15
				# Gather the middle pleat a little higher under the tieback.
				var gather := 0.02 if i == 1 else 0.0
				MeshKit.cylinder(frame, 0.075, 0.12, 0.39 + gather, Vector3(x + side * 0.045, -0.34 + gather / 2, 0.21), cloth, 8)
			MeshKit.box(frame, Vector3(0.32, 0.086, 0.18), Vector3(side * 0.75, -0.14, 0.21), "cloth_gold")
	if not outside:
		MeshKit.box(frame, Vector3(1.93, 0.065, 0.07), Vector3(0, 0.665, 0.21), "wood_dark")
		return
	MeshKit.box(frame, Vector3(1.49, 0.23, 0.34), Vector3(0, -0.71, 0.25), "wood")
	MeshKit.box(frame, Vector3(1.57, 0.06, 0.4), Vector3(0, -0.6, 0.25), "wood_light")
	for i in 7:
		var tuft := Vector3((i - 3) * 0.2, -0.54, 0.29)
		MeshKit.sphere(frame, 0.15, tuft, "leaf" if i % 2 else "pine", Vector3(1, 0.9, 1.12), 7, 3)
		var bloom := tuft + Vector3(0, 0.1 + 0.06 * sin(i * 1.8), 0.086)
		MeshKit.sphere(frame, 0.09, bloom, ["flower_pink", "flower_white", "awning_red"][i % 3], Vector3.ONE, 7, 3)
		MeshKit.sphere(frame, 0.038, bloom + Vector3(0, 0.035, 0.068), "gold", Vector3.ONE, 6, 3)


static func _roof(root: Node3D) -> void:
	MeshKit.roof(root, 7.2, 2.34, 9.0, Vector3(0, 3.77, 0), "roof_red", PI / 2)
	MeshKit.cylinder(root, 0.115, 0.115, 9.2, Vector3(0, 4.91, 0), "roof_red", 10).rotation.z = PI / 2
	for side: float in [-1.0, 1.0]:
		# Plaster infill and a king post at the end of the roof.
		MeshKit.roof(root, 6.92, 2.18, 0.08, Vector3(side * 4.52, 3.72, 0), "plaster_warm", PI / 2)
		MeshKit.box(root, Vector3(0.13, 2.17, 0.15), Vector3(side * 4.58, 3.68, 0), "wood_dark")
		MeshKit.box(root, Vector3(0.16, 0.18, 7.26), Vector3(side * 4.55, 2.6, 0), "wood_dark")
		for end: float in [-1.0, 1.0]:
			MeshKit.box(root, Vector3(0.18, 0.17, 4.38), Vector3(side * 4.56, 3.77, 1.8 * end), "wood_dark").rotation.x = 0.576 * end
		MeshKit.box(root, Vector3(9.18, 0.17, 0.17), Vector3(0, 2.57, 3.52 * side), "wood_dark")
		MeshKit.box(root, Vector3(9.08, 0.05, 0.12), Vector3(0, 2.59, 3.61 * side), "cloth_cream")
		for i in 13:
			MeshKit.box(root, Vector3(0.1, 0.14, 0.64), Vector3((i - 6) * 0.68, 2.46, 3.28 * side), "wood_dark")
	# A red brick chimney with a stone cap and a clay flue.
	var chimney := Vector3(2.98, 4.67, -0.62)
	MeshKit.box(root, Vector3(0.72, 1.65, 0.7), chimney, "stone")
	for row in 7:
		for i in 2:
			var y := row * 0.18 - 0.44
			MeshKit.box(root, Vector3(0.342, 0.158, 0.72), chimney + Vector3(0.361 * (i - 0.5), y, 0), "hair_red" if (row + i) % 3 else "cloth_red")
	MeshKit.box(root, Vector3(0.92, 0.18, 0.89), chimney + Vector3(0, 0.85, 0), "stone_dark")
	MeshKit.cylinder(root, 0.19, 0.25, 0.33, chimney + Vector3(0, 1.08, 0), "hair_red", 10)
	MeshKit.cylinder(root, 0.24, 0.24, 0.09, chimney + Vector3(0, 1.24, 0), "wood_dark", 10)
	Hearth.smoke(root, chimney + Vector3(0, 1.32, 0))


static func _porch(home: Node3D, root: Node3D) -> void:
	MeshKit.box(home, Vector3(1.76, 0.12, 0.83), Vector3(0, 0.06, 3.48), "stone")
	MeshKit.box(home, Vector3(1.16, 0.02, 0.48), Vector3(0, 0.13, 3.43), "cloth_tan")
	for x: float in [-0.47, 0.47]:
		MeshKit.box(home, Vector3(0.055, 0.018, 0.45), Vector3(x, 0.139, 3.43), "cloth_red")
	MeshKit.box(root, Vector3(1.4, 0.51, 0.23), Vector3(0, 2.35, 3), "plaster_warm")
	MeshKit.box(root, Vector3(1.75, 0.19, 0.34), Vector3(0, 2.16, 3.1), "wood_dark")
	MeshKit.roof(root, 3.18, 1.76, 3.18, Vector3(0, 3.38, 2.28), "roof_red")
	MeshKit.roof(root, 2.98, 1.59, 0.11, Vector3(0, 3.325, 3.925), "plaster_warm")
	MeshKit.box(root, Vector3(3.18, 0.2, 0.18), Vector3(0, 2.47, 3.93), "wood_dark")
	for side: float in [-1.0, 1.0]:
		var slope := MeshKit.box(root, Vector3(2.52, 0.2, 0.22), Vector3(side * 0.8, 3.36, 3.99), "wood_dark")
		slope.rotation.z = -side * 0.835
		var stripe := MeshKit.box(root, Vector3(2.5, 0.055, 0.05), Vector3(side * 0.8, 3.39, 4.105), "cloth_cream")
		stripe.rotation.z = slope.rotation.z
		MeshKit.box(root, Vector3(0.16, 2.2, 0.3), Vector3(side * 0.76, 1.1, 3.06), "wood_dark")
		MeshKit.box(root, Vector3(0.13, 0.13, 1.2), Vector3(side * 0.92, 2.07, 3.54), "wood_dark").rotation.x = -0.62
	var eye := Vector3(0, 3.17, 4)
	for ring: Array in [[0.46, "wood_dark"], [0.386, "wood_light"], [0.327, "glass"]]:
		MeshKit.cylinder(root, ring[0], ring[0], 0.1, eye, ring[1], 20).rotation.x = PI / 2
		eye.z += 0.035
	MeshKit.box(root, Vector3(0.05, 0.69, 0.05), eye + Vector3(0, 0, 0.025), "wood_dark")
	MeshKit.box(root, Vector3(0.69, 0.05, 0.05), eye + Vector3(0, 0, 0.025), "wood_dark")
	# The blue door stays swung open even with the wall cut away.
	var leaf := Node3D.new()
	leaf.name = "DoorLeaf"
	leaf.position = Vector3(-0.66, 0.08, 3.24)
	leaf.rotation.y = -2.1
	home.add_child(leaf)
	for i in 5:
		MeshKit.box(leaf, Vector3(0.256, 2.0, 0.09), Vector3(0.14 + i * 0.26, 1.0, 0), "cloth_blue" if i % 2 == 0 else "roof_blue")
	for y: float in [0.24, 1.76]:
		MeshKit.box(leaf, Vector3(1.28, 0.13, 0.15), Vector3(0.66, y, 0), "felt_blue")
		MeshKit.box(leaf, Vector3(0.61, 0.06, 0.19), Vector3(0.31, y, 0), "dark")
	MeshKit.sphere(leaf, 0.08, Vector3(1.12, 1.0, -0.12), "gold", Vector3.ONE, 8, 4)
	var light := Vector3(1.18, 1.76, 3.36)
	MeshKit.box(root, Vector3(0.07, 0.08, 0.36), light + Vector3(0, 0.25, -0.12), "dark")
	MeshKit.cylinder(root, 0.15, 0.11, 0.28, light, "lantern", 6)
	MeshKit.cone(root, 0.2, 0.16, light + Vector3(0, 0.21, 0), "dark", 6)
	MeshKit.cylinder(root, 0.135, 0.11, 0.06, light - Vector3(0, 0.16, 0), "dark", 6)
	Hearth.lamp(root, light, 0.48, -100)


static func _rose_vine(parent: Node3D) -> void:
	# Roses clamber over the eave and follow the porch gable.
	Vine.new().grow(parent, PackedVector3Array([
		Vector3(3.78,.15,3.24), Vector3(3.68,1.04,3.27), Vector3(3.93,1.84,3.23),
		Vector3(3.69,2.42,3.36), Vector3(2.74,2.34,3.44), Vector3(2.09,2.5,3.42),
		Vector3(1.49,2.52,4.13), Vector3(.95,3.12,4.19), Vector3(.39,3.81,4.18)
	]), Color("cf3d59"), 51)
	Vine.new().grow(parent, PackedVector3Array([
		Vector3(-1.33,2.55,4.17), Vector3(-.76,2.46,4.18), Vector3(.22,2.43,4.15),
		Vector3(.98,2.56,4.16), Vector3(1.47,2.59,4.15)
	]), Color("ffa480"), 7)
