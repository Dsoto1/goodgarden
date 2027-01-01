extends RefCounted
## Keep the CC0 animals' bouncy walks, breathing, jumps and tail swings.
## A single rounded skin replaces their original angular body and head.
## Sculpt once in metres, bind to the existing joints in skeleton space and
## share that mesh between all instances. A lamb shares the ewe's mesh too.

const Paint := preload("res://scripts/world/pet_paint.gd")
const INK := Color("4b3f46")
const FLEECE := Color("fff4d9")
const CHESTNUT := Color("bf6432")
const MANE := Color("8d402a")
const BISCUIT := Color("e9ad6e")
const CORAL := Color("ffb3a2")
const HOOF := Color("66443a")
const HAIR := {"sheep": FLEECE, "cow": FLEECE, "horse": CHESTNUT, "pig": CORAL, "dog": BISCUIT}
# Barrel centre and radii, leg thickness, neck thickness.
const SHAPES := {
	"sheep": [Vector3(0, .553, .035), Vector3(.334, .304, .479), .065, .214],
	"cow": [Vector3(0, .824, .043), Vector3(.417, .408, .806), .085, .262],
	"horse": [Vector3(0, .976, .025), Vector3(.39, .377, .827), .075, .237],
	"pig": [Vector3(0, .42, .089), Vector3(.349, .314, .614), .067, .238],
	"dog": [Vector3(0, .236, .01), Vector3(.159, .148, .257), .042, .118],
}
static var _skins := {}
static var _paints := {}


static func material(kind: String) -> ShaderMaterial:
	if not _paints.has(kind):
		var paint := Paint.finish()
		paint.set_shader_parameter("stays_whole", kind != "horse" and kind != "cow")
		_paints[kind] = paint
	return _paints[kind]


static func wear(model: Node3D, rig: Skeleton3D, pose: Transform3D, kind: String) -> void:
	if not _skins.has(kind):
		_skins[kind] = _make(rig, pose, kind)
	for old: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		old.free()
	var body := MeshInstance3D.new()
	body.name = "Coat"
	body.mesh = _skins[kind]
	body.material_override = material(kind)
	body.skin = rig.create_skin_from_rest_transforms()
	body.skeleton = ^".."
	rig.add_child(body)


## Attach a group of parts to each joint. StaticBatch keeps their order.
static func _make(rig: Skeleton3D, pose: Transform3D, kind: String) -> ArrayMesh:
	var root := Node3D.new()
	var joints := {}
	for i in rig.get_bone_count():
		joints[str(rig.get_bone_name(i))] = pose * rig.get_bone_global_rest(i).origin
	var shape: Array = SHAPES[kind]
	var tint: Color = HAIR[kind]
	var brush := Paint.WOOL if kind == "sheep" else Paint.SHORT
	var torso := _group(root, "Torso")
	Paint.puff(torso, shape[0], shape[1], tint, brush, 12, 5, .48 if kind == "pig" else .9)
	var neck := _group(root, "Neck")
	_round(neck, joints.Shoulders, joints.Head, shape[3], tint, brush, 9, 4)
	for end: String in ["Front", "Back"]:
		for side: String in [".L", ".R"]:
			var upper := end + "UpLeg" + side
			var lower := end + "LowLeg" + side
			var hip: Vector3 = joints[upper]
			var knee: Vector3 = joints[lower]
			var foot: Vector3 = joints[lower + "_end"]
			var width: float = shape[2]
			var ankle := foot + Vector3.UP * width * .57
			var feet := Color("fff2d9") if kind == "dog" else HOOF
			var thigh := _group(root, upper)
			var shin := _group(root, lower)
			_round(thigh, hip + Vector3.UP * width * 1.93, knee, width * 1.61, tint, brush, 6, 3)
			_stem(shin, knee + Vector3.UP * width * .54, ankle, width, tint.lightened(.5) if kind == "horse" else tint)
			Paint.puff(shin, foot + Vector3(0, width * .38, -width * .29), Vector3(1.21, .89, 1.4) * width, feet, 0, 6, 3)
	match kind:
		"cow", "horse":
			_switch(root, joints, kind)
			if kind == "cow":
				for side: float in [-1, 1]:
					for i in 2:
						var at := Vector3(side * (.313 - .041 * i), .894 - i * .075, -.339 + .803 * i)
						var patch := Paint.puff(torso, at, Vector3(.101, .261, .224), INK, Paint.SHORT, 7, 3)
						patch.rotation.y = side * (-.291 if i else .277)
			else:
				for i in 3:
					Paint.lock(neck, Vector3(-.028, 1.459 - .139 * i, -.54 + .13 * i), Vector3(.214, .291, .195), Vector3(-.81, .1, .43), MANE.lightened(.055 * i))
		"sheep":
			for i in 7:
				var a := TAU * i / 7
				Paint.puff(torso, Vector3(sin(a) * .203, .649 + .041 * sin(3 * a), .042 + cos(a) * .327), Vector3(.17, .192, .2), tint, Paint.WOOL, 6, 3)
			Paint.puff(torso, Vector3(0, .604, .481), Vector3(.096, .122, .108), FLEECE, Paint.WOOL, 6, 3)
		"pig", "dog":
			# A curl above the pig's rump. A pug has a fuller loop.
			var tail := _group(root, "Hips")
			var dog := kind == "dog"
			var start := Vector3(0, .281, .211) if dog else Vector3(0, .501, .644)
			var size := .062 if dog else .082
			_curl(tail, start, size, .029 if dog else .022, tint)
	return _sew(root, rig, pose.affine_inverse())


static func _group(root: Node3D, bone: String) -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.set_meta(&"bone", bone)
	return holder


static func _round(parent: Node3D, a: Vector3, b: Vector3, width: float, color: Color, brush: int, sides: int, rings: int) -> void:
	var size := Vector3(width, a.distance_to(b) * .5 + .68 * width, width * 1.12)
	var p := Paint.puff(parent, a.lerp(b, .5), size, color, brush, sides, rings, .61)
	p.quaternion = Quaternion(Vector3.UP, b.direction_to(a))


static func _stem(parent: Node3D, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var link := MeshKit.cylinder(parent, width * 1.04, width * .83, a.distance_to(b) + .25 * width, a.lerp(b, .5), "white", 6)
	link.quaternion = Quaternion(Vector3.UP, b.direction_to(a))
	link.material_override = Paint.ink(color, Paint.SHORT, .53)


static func _curl(parent: Node3D, start: Vector3, size: float, width: float, tint: Color) -> void:
	# A single continuous curl instead of a string of beads.
	var part := Paint.puff(parent, start, Vector3.ONE, tint, Paint.SHORT, 5, 2)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for step in 11:
		var a := step * .635
		var centre := Vector3(sin(a) * .714, 1 - cos(a), .099 * step) * size
		var radial := Vector3(sin(a), -cos(a), 0)
		var across := Vector3(cos(a) * .714, sin(a), .16).cross(radial).normalized()
		for i in 6:
			var u := i / 5.0
			var out := cos(TAU * u) * radial + sin(TAU * u) * across
			var idx := vertices.size()
			vertices.append(centre + out * width * (.03 if step == 10 else 1.0))
			normals.append(out)
			uv.append(Vector2(u, step * .1))
			if i > 0 and step > 0:
				indices.append_array([idx, idx - 1, idx - 6, idx - 1, idx - 7, idx - 6])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vertices
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = indices
	var curl := ArrayMesh.new()
	curl.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	part.mesh = curl


static func _switch(root: Node3D, joints: Dictionary, kind: String) -> void:
	var mane := kind == "horse"
	for i in 4:
		var bone := "Tail%d" % (i + 1)
		var part := _group(root, bone)
		var tip: Vector3 = joints["Tail%d" % (i + 2)] if i < 3 else joints.Tail4_end
		_stem(part, joints[bone], tip, .089 if mane else .026, MANE if mane else FLEECE)
		if i == 3:
			Paint.lock(part, tip, Vector3(.108, .245, .113) if mane else Vector3(.066, .12, .062), Vector3(-.194, 0, -.09), MANE if mane else INK)


static func _sew(root: Node3D, rig: Skeleton3D, to_rig: Transform3D) -> ArrayMesh:
	var pieces := []
	var ties := PackedInt32Array()
	var weights := PackedFloat32Array()
	for holder in root.get_children():
		var bone := rig.find_bone(holder.get_meta(&"bone"))
		for part: MeshInstance3D in holder.get_children():
			pieces.append([part.mesh, 0, to_rig * part.transform, part.material_override])
			var count: int = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			var first := ties.size()
			ties.resize(first + count * 4)
			weights.resize(first + count * 4)
			for i in range(first, ties.size(), 4):
				ties[i] = bone
				weights[i] = 1.0
	var arrays := StaticBatch._build(pieces, true).surface_get_arrays(0)
	arrays[Mesh.ARRAY_BONES] = ties
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var body := ArrayMesh.new()
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	root.free()
	return body
