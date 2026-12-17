extends RefCounted
## Carved stone, woodwork and leaded glass for the chapel. The front always
## faces +Z. Both the room and its cutaway batch these pieces at build time.

const Hearth := preload("res://scripts/world/hearth.gd")


static func _round(parent: Node3D, pos: Vector3, radius: float, color: String, depth := 0.04, sides := 16) -> void:
	MeshKit.cylinder(parent, radius, radius, depth, pos, color, sides).rotation.x = PI / 2.0


## Two pools of coloured light across the nave, below the leaded lights.
## The child and furniture mask them naturally through the depth test.
static func window_light(parent: Node3D) -> void:
	var light := MeshInstance3D.new()
	light.name = "StainedGlassLight"
	light.position = Vector3(0, 0.13, -1.2)
	var floor_patch := PlaneMesh.new()
	floor_patch.size = Vector2(6.5, 4.6)
	light.mesh = floor_patch
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/stained_light.gdshader")
	light.material_override = mat
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.visibility_range_end = 19.0
	parent.add_child(light)


## Eight petals around a golden heart, repeated in the children's room.
static func rose(parent: Node3D, at: Vector3, size: float) -> void:
	_round(parent, at, size, "stone_dark", 0.12)
	_round(parent, at + Vector3(0, 0, 0.06), size * 0.92, "plaster")
	_round(parent, at + Vector3(0, 0, 0.09), size * 0.8, "felt_blue")
	for i in 8:
		var a := TAU * i / 8
		var pos := at + Vector3(-sin(a), cos(a), 0) * size * 0.51 + Vector3(0, 0, 0.12)
		var pane := MeshKit.sphere(parent, size * 0.17, pos, "glass_red" if i % 2 else "glass_blue", Vector3(1, 1.48, 0.34), 8, 3)
		pane.rotation.z = a
	_round(parent, at + Vector3(0, 0, 0.14), size * 0.24, "glass_gold", 0.04, 8)


## Two narrow lights with a gold diamond where the leading meets.
static func window(parent: Node3D, at: Vector3, yaw := 0.0, size := 1.0) -> void:
	var frame := Node3D.new()
	parent.add_child(frame)
	frame.position = at
	frame.rotation.y = yaw
	frame.scale = Vector3.ONE * size
	_round(frame, Vector3(0, 1.37, 0), 0.59, "stone_dark", 0.12)
	_round(frame, Vector3(0, 1.37, 0.05), 0.5, "felt_blue", 0.06)
	_round(frame, Vector3(0, 1.37, 0.09), 0.44, "glass_blue")
	_round(frame, Vector3(0, 1.52, 0.12), 0.14, "glass_gold", 0.04, 8)
	MeshKit.box(frame, Vector3(1.18, 1.37, 0.13), Vector3(0, 0.685, 0), "stone_dark")
	MeshKit.box(frame, Vector3(1.0, 1.38, 0.06), Vector3(0, 0.69, 0.085), "felt_blue")
	MeshKit.box(frame, Vector3(1.36, 0.14, 0.32), Vector3(0, 0, 0.08), "plaster")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(frame, Vector3(0.1, 1.29, 0.12), Vector3(side * 0.54, 0.72, 0.07), "plaster_warm")
		MeshKit.box(frame, Vector3(0.19, 0.1, 0.18), Vector3(side * 0.54, 1.34, 0.08), "plaster")
		for i in 3:
			var pos := Vector3(side * 0.23, 0.29 + 0.42 * i, 0.12)
			MeshKit.box(frame, Vector3(0.4, 0.37, 0.03), pos, "glass_red" if i == 1 else "glass_blue")
	for i in 2:
		MeshKit.box(frame, Vector3(0.24, 0.24, 0.04), Vector3(0, 0.71, 0.15 + i * 0.03), "felt_blue" if i == 0 else "glass_gold").rotation.z = PI / 4.0
	MeshKit.box(frame, Vector3(0.16, 0.19, 0.18), Vector3(0, 1.91, 0.04), "plaster")


static func _lantern(parent: Node3D, pos: Vector3) -> void:
	MeshKit.box(parent, Vector3(0.1, 0.1, 0.4), pos + Vector3(0, 0.27, -0.17), "wood_dark")
	MeshKit.cone(parent, 0.23, 0.18, pos + Vector3(0, 0.21, 0), "roof_slate", 6)
	MeshKit.cylinder(parent, 0.15, 0.1, 0.28, pos, "lantern", 6)
	MeshKit.cylinder(parent, 0.15, 0.07, 0.12, pos - Vector3(0, 0.18, 0), "wood_dark", 6)
	Hearth.lamp(parent, pos, 0.59)


static func entrance(parent: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var post := Vector3(side * 1.06, 0, 5.15)
		MeshKit.box(parent, Vector3(0.32, 2.16, 0.34), post + Vector3(0, 1.08, 0), "stone_dark")
		MeshKit.cylinder(parent, 0.125, 0.14, 1.87, post + Vector3(0, 1.14, 0.14), "plaster_warm")
		for y: float in [0.26, 2.12]:
			MeshKit.box(parent, Vector3(0.45, 0.19, 0.48), post + Vector3(0, y, 0.06), "plaster")
		MeshKit.box(parent, Vector3(2.33, 0.46, 0.28), Vector3(side * 2.39, 0.23, 5.09), "stone_dark")
		MeshKit.box(parent, Vector3(2.33, 0.09, 0.3), Vector3(side * 2.4, 0.5, 5.12), "stone")
		window(parent, Vector3(side * 2.43, 0.86, 5.15), 0, 1.1)
		_lantern(parent, Vector3(side * 1.56, 1.99, 5.48))
	# Fill only the space above the curve. Keep the opening clear all the
	# way through to the hall, including when the harvest garland appears.
	for i in 9:
		var x := (i - 4) * 0.2
		var height := 3.4 - (2.14 + sqrt(1.0 - x * x))
		MeshKit.box(parent, Vector3(0.2, height, 0.25), Vector3(x, 3.4 - height / 2, 5.0), "stone")
	for i in 13:
		var a := (i + 0.5) * PI / 13
		var at := Vector3(cos(a) * 1.055, 2.14 + sin(a) * 1.055, 5.15)
		var key := i == 6
		var size := Vector3(0.43, 0.27, 0.48) if key else Vector3(0.32, 0.255, 0.39)
		MeshKit.box(parent, size, at, "plaster" if key else "plaster_warm").rotation.z = a


## A lighter gable inset between the slate slopes, with a cut timber verge.
static func roof(parent: Node3D, base: Vector3, width: float, height: float, depth: float) -> void:
	var center := base + Vector3(0, height / 2, 0)
	var front := base + Vector3(0, 0, depth / 2)
	MeshKit.roof(parent, width, height, depth, center, "roof_slate")
	MeshKit.roof(parent, width - 0.2, height - 0.05, 0.09, front + Vector3(0, height / 2, 0), "plaster_warm")
	MeshKit.box(parent, Vector3(width, 0.15, 0.28), front, "wood_dark")
	MeshKit.box(parent, Vector3(0.21, 0.15, depth + 0.41), base + Vector3(0, height, 0), "roof_blue")
	for side: float in [-1.0, 1.0]:
		var slope := Vector2(width / 2, height)
		var pos := front + Vector3(side * width / 4, height / 2, 0.08)
		MeshKit.box(parent, Vector3(slope.length() + 0.16, 0.2, 0.22), pos, "wood_dark").rotation.z = -side * slope.angle()
		MeshKit.box(parent, Vector3(0.13, 0.16, depth), base + Vector3(side * width / 2, 0, 0), "wood_dark")


static func belfry(parent: Node3D) -> void:
	var at := Vector3(0, 6.0, -6.2)
	MeshKit.box(parent, Vector3(2.2, 6, 2.2), at - Vector3(0, 3, 0), "stone", true)
	for y: float in [0.04, 1.83]:
		MeshKit.box(parent, Vector3(2.57, 0.23, 2.57), at + Vector3(0, y, 0), "stone_dark")
		MeshKit.box(parent, Vector3(2.43, 0.09, 2.43), at + Vector3(0, y - 0.16, 0), "plaster")
	for x: float in [-0.88, 0.88]:
		for z: float in [-0.88, 0.88]:
			MeshKit.box(parent, Vector3(0.42, 1.67, 0.42), at + Vector3(x, 0.94, z), "stone")
	MeshKit.box(parent, Vector3(0.18, 0.55, 0.18), at + Vector3(0, 1.49, 0), "wood_dark")
	MeshKit.cylinder(parent, 0.31, 0.46, 0.68, at + Vector3(0, 0.96, 0), "gold", 12)
	MeshKit.cylinder(parent, 0.46, 0.61, 0.17, at + Vector3(0, 0.59, 0), "gold", 12)
	MeshKit.sphere(parent, 0.16, at + Vector3(0, 0.48, 0), "wood_dark")
	MeshKit.cone(parent, 2.11, 0.48, at + Vector3(0, 2.16, 0), "roof_blue", 4).rotation.y = PI / 4
	MeshKit.cone(parent, 1.5, 2.47, at + Vector3(0, 3.33, 0), "roof_slate", 4).rotation.y = PI / 4
	MeshKit.sphere(parent, 0.17, at + Vector3(0, 4.49, 0), "gold")
	MeshKit.box(parent, Vector3(0.16, 1.21, 0.16), at + Vector3(0, 5.04, 0), "gold")
	MeshKit.box(parent, Vector3(0.74, 0.16, 0.16), at + Vector3(0, 5.24, 0), "gold")
