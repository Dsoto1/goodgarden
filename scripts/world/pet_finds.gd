extends RefCounted
## Little things picked up along the path. No inventory, quest marker or
## collision. The gift follows the same head bone as the eyes and mouth.
const Wings := preload("res://scripts/world/bloom_wings.gd")
const MOUTH := {
	"puppy": Vector3(0, -0.042, -0.171), "bunny": Vector3(0, 0.219, -0.276),
	"piglet": Vector3(0, -0.063, -0.163), "calf": Vector3(0, -0.074, -0.18),
	"foal": Vector3(0, -0.127, -0.214),
}
const NOSE := {
	"cat": Vector3(0, 0.347, -0.363), "bunny": Vector3(0, 0.273, -0.262),
	"lamb": Vector3(0, 0.025, -0.164), "puppy": Vector3(0, 0.023, -0.174),
	"piglet": Vector3(0, 0.034, -0.158), "calf": Vector3(0, 0.031, -0.171),
	"foal": Vector3(0, -0.006, -0.224),
}
static var _gifts := {}


static func _stem(root: Node3D, a: Vector3, b: Vector3, thick: float, hue: String) -> void:
	var stem := MeshKit.cylinder(root, thick * 0.78, thick, a.distance_to(b), a.lerp(b, 0.5), hue, 6)
	stem.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


static func _leaf(root: Node3D, at: Vector3, angle: float, green := "cloth_green") -> void:
	MeshKit.sphere(root, 0.03, at, green, Vector3(1.48, 0.68, 0.36), 7, 3).rotation.z = angle


static func _gift(kind: String) -> ArrayMesh:
	if _gifts.has(kind):
		return _gifts[kind]
	var root := Node3D.new()
	var end := Vector3(0.204, 0.048, 0)
	match kind:
		"puppy":
			_stem(root, Vector3(-0.191, -0.036, 0), end, 0.023, "wood_dark")
			_stem(root, Vector3(0.09, 0.02, 0), Vector3(0.146, 0.105, 0), 0.012, "wood")
			_leaf(root, Vector3(0.173, 0.117, 0), 0.5)
			MeshKit.sphere(root, 0.017, end, "wood_light", Vector3(0.44, 1, 1), 6, 3)
		"bunny":
			_stem(root, Vector3(-0.10, -0.026, 0), end, 0.009, "cloth_green")
			_leaf(root, Vector3(0.132, -0.003, 0), -0.61)
			for i in 8:
				var a := TAU * i / 8.0
				var p := end + Vector3(cos(a), sin(a), 0) * 0.046
				MeshKit.sphere(root, 0.023, p, "white", Vector3(1.5, 0.88, 0.45), 6, 3).rotation.z = a
			MeshKit.sphere(root, 0.035, end, "flower_yellow", Vector3.ONE, 8, 4)
		"calf":
			_stem(root, Vector3(-0.079, -0.028, 0), end, 0.012, "cloth_green")
			for i in 3:
				var a := TAU * i / 3.0
				var p := end + Vector3(cos(a), sin(a), 0) * 0.049
				MeshKit.sphere(root, 0.045, p, "cloth_green", Vector3(1.23, 0.96, 0.47), 7, 3).rotation.z = a
				_leaf(root, p + Vector3(0, 0, -0.016), a, "leaf_light")
		"piglet":
			MeshKit.sphere(root, 0.056, Vector3(0, -0.056, 0), "wood_light", Vector3(1, 1.28, 1), 8, 5)
			MeshKit.sphere(root, 0.063, Vector3(0, -0.021, 0), "wood_dark", Vector3(1, 0.48, 1), 9, 4)
			_leaf(root, Vector3(0.046, -0.01, 0), -0.36)
		"foal":
			_stem(root, Vector3(-0.124, -0.038, 0), end, 0.008, "wood_light")
			for i in 6:
				var side := 1.0 if i % 2 == 0 else -1.0
				var seed := Vector3(0.138 + i * 0.029, 0.031 + i * 0.008 + side * 0.018, 0)
				MeshKit.sphere(root, 0.019, seed, "cloth_gold", Vector3(1.9, 0.75, 0.76), 6, 3).rotation.z = 0.24 + 0.6 * side
	StaticBatch.bake_accessories(root)
	_gifts[kind] = (root.get_child(0) as MeshInstance3D).mesh
	root.free()
	return _gifts[kind]


static func bring(model: Node3D, kind: String, butterfly: bool) -> Node3D:
	var rig := model.get_node_or_null("Joints") as Skeleton3D
	var holder: Node3D
	if rig:
		var bone := BoneAttachment3D.new()
		rig.add_child(bone)
		bone.bone_name = "head"
		holder = bone
	else:
		holder = Node3D.new()
		model.add_child(holder)
	holder.name = "LittleFind"
	if butterfly:
		var guest := Wings.make()
		holder.add_child(guest)
		guest.scale = Vector3.ONE * 0.65
		guest.position = NOSE[kind]
		guest.rotation.y = 0.21
	else:
		var piece := MeshInstance3D.new()
		piece.mesh = _gift(kind)
		piece.material_override = StaticBatch.baked_material()
		(piece.material_override as ShaderMaterial).set_shader_parameter("stays_whole", true)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.position = MOUTH[kind]
		holder.add_child(piece)
	model.set_meta(&"offering", "butterfly" if butterfly else "gift")
	return holder


static func flutter(guest: Node3D, kind: String, elapsed: float) -> void:
	var travel := 1.0 - smoothstep(0.0, 1.6, elapsed) + smoothstep(4.2, 5.9, elapsed)
	var side := 1.0 if elapsed < 3.0 else -1.0
	guest.position = NOSE[kind] + Vector3(side * 0.44 + 0.12 * sin(elapsed * 6.2), 0.61 + sin(elapsed * 8.6) * 0.12, -0.3) * travel
	guest.scale = Vector3.ONE * 0.65 * (1.0 - smoothstep(0.76, 1.0, travel))
	var tip := 0.62 + sin(elapsed * lerpf(8.0, 21.0, travel)) * (0.31 + travel * 0.34)
	(guest.get_node("Left") as Node3D).rotation.z = -tip
	(guest.get_node("Right") as Node3D).rotation.z = tip
