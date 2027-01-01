extends Node3D
## Quiet sightings in the wilderness. Each animal faces -Z, uses one
## opaque surface, and shares the pet book's paints. No physics or timers.

const Paint := preload("res://scripts/world/pet_paint.gd")
const CREAM := Paint.CREAM
const COCOA := Color("4b3036")
const CHESTNUT := Color("b4572b")
const COPPER := Color("e47731")
const FAWN := Color("e59a55")
const SIDES := [-1.0, 1.0]

var kind := ""
var _rig := Skeleton3D.new()
var _paint := Paint.finish()
var _blink := 0.0
var _resting := true


func is_deer() -> bool:
	return kind in ["doe", "fawn", "deer"]


func dress(species: String) -> Node3D:
	kind = species
	name = kind.capitalize()
	_rig.name = "Joints"
	add_child(_rig)
	var model := Node3D.new()
	match kind:
		"fox": _fox(model)
		"squirrel": _squirrel(model)
		_:
			_paint.set_shader_parameter("stays_whole", false)
			_deer(model)
			if kind == "fawn":
				scale *= 0.64
			elif kind == "doe":
				scale *= 0.9
	_sew(model)
	model.free()
	return self


## The modelling groups are siblings in animal space. Ear joints inherit
## the head motion once bound. Keep the order body, head, ears, tail, feet.
func _part(model: Node3D, joint: String, at: Vector3, parent := 0) -> Node3D:
	var part := Node3D.new()
	part.position = at
	model.add_child(part)
	var i := _rig.add_bone(joint)
	if i > 0:
		_rig.set_bone_parent(i, parent)
		at -= (model.get_child(parent) as Node3D).position
	_rig.set_bone_rest(i, Transform3D(Basis.IDENTITY, at))
	return part


func _sew(model: Node3D) -> void:
	var counts := PackedInt32Array()
	for joint in model.get_children():
		var count := 0
		for part: MeshInstance3D in joint.get_children():
			count += (part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		counts.append(count)
	StaticBatch.bake_accessories(model)
	var arrays := (model.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	var ties := PackedInt32Array()
	var weights := PackedFloat32Array()
	ties.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4)
	weights.resize(ties.size())
	var at := 0
	for i in counts.size():
		for v in counts[i]:
			weights[at] = 1.0
			ties[at] = i
			at += 4
	arrays[Mesh.ARRAY_BONES] = ties
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_rig.reset_bone_poses()
	var body := MeshInstance3D.new()
	body.name = "Coat"
	body.mesh = skin
	body.material_override = _paint
	body.skeleton = ^"../Joints"
	body.skin = _rig.create_skin_from_rest_transforms()
	body.visibility_range_end = 35.0
	if not is_deer() and not Quality.value("small_shadows"):
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)


func _fur(group: Node3D, at: Vector3, size: Vector3, color: Color, sides := 7, rings := 3) -> MeshInstance3D:
	return Paint.puff(group, at, size, color, Paint.SHORT, sides, rings, 0.85)


func _reed(group: Node3D, at: Vector3, to: Vector3, wide: float, tip: float, color: Color) -> MeshInstance3D:
	var rod := MeshKit.cylinder(group, tip, wide, at.distance_to(to), (at + to) * 0.5, "trunk", 7)
	rod.material_override = Paint.ink(color, Paint.SHORT)
	rod.quaternion = Quaternion(Vector3.UP, at.direction_to(to))
	return rod


func _deer(model: Node3D) -> void:
	var tint := Color("aa542e") if kind == "deer" else (FAWN if kind == "fawn" else Color("c98048"))
	var body := _part(model, "body", Vector3.ZERO)
	_fur(body, Vector3(0, 0.765, 0), Vector3(.276, .297, .551), tint, 12, 6)
	_fur(body, Vector3(0, .624, 0), Vector3(.217, .18, .453), CREAM, 8, 4)
	_fur(body, Vector3(0, .992, -.391), Vector3(.179, .387, .18), tint, 9, 5).rotation.x = -0.55
	_fur(body, Vector3(0, .958, -.488), Vector3(.149, .3, .134), CREAM, 8, 4).rotation.x = -0.38
	var face := _part(model, "head", Vector3(0, 1.287, -.565))
	if kind == "fawn":
		face.scale *= 1.14
	_fur(face, Vector3.ZERO, Vector3(.212, .202, .22), tint, 12, 6)
	_fur(face, Vector3(0, -.081, -.176), Vector3(.132, .09, .134), CREAM, 9, 4)
	Paint.puff(face, Vector3(0, -.041, -.291), Vector3(.068, .045, .039), COCOA, Paint.NOSE)
	Paint.lock(face, Vector3(0, .186, -.076), Vector3(.054, .077, .061), Vector3(.83, 0, 2.44), tint.lightened(.22))
	for side: float in SIDES:
		Paint.eye(face, Vector3(side * .123, .014, -.179), .048, side, .61)
		_fur(face, Vector3(side * .142, -.045, -.151), Vector3(.045, .021, .016), Paint.ROSE, 6, 2).rotation.y = -side * .65
		_fur(face, Vector3(side * .123, .084, -.151), Vector3(.045, .023, .018), CREAM, 6, 2).rotation.y = -side * .61
		var ear := _part(model, "ear_l" if side < 0 else "ear_r", face.position + Vector3(side * .13, .089, .027), 1)
		_fur(ear, Vector3(side * .102, .078, 0), Vector3(.091, .167, .059), tint, 8, 4).rotation.z = -side * .97
		_fur(ear, Vector3(side * .115, .087, -.036), Vector3(.060, .125, .031), Color("ffb191")).rotation.z = -side * .97
		if kind == "deer":
			# A small pair of velvet antlers.
			var fork := Vector3(side * .166, .338, .067)
			var tip := Vector3(side * .279, .467, .096)
			_reed(face, Vector3(side * .061, .105, .071), fork, .039, .031, Color("815039"))
			_reed(face, fork, tip, .036, .022, Color("a56740"))
			_reed(face, fork, Vector3(side * .14, .461, .024), .032, .016, Color("a56740"))
			_fur(face, tip, Vector3.ONE * .024, Color("ce9054"), 5, 2)
		elif kind == "fawn":
			# High and low rows of cream dapples, following the curve of the back.
			for k in 6:
				var z := -.24 + .114 * k
				var y := .146 if k % 2 else .071
				var x := .276 * sqrt(1.0 - pow(z / .551, 2) - pow(y / .297, 2))
				_fur(body, Vector3(side*x, .757+y, z), Vector3(.028, .04, .049), CREAM, 6, 2)
	var tail := _part(model, "tail", Vector3(0, .841, .454))
	_fur(tail, Vector3(0, .045, .077), Vector3(.091, .121, .089), CREAM).rotation.x = .65
	for z: float in [-.31, .31]:
		for side: float in SIDES:
			var leg := _part(model, "leg%d" % model.get_child_count(), Vector3(side * (.153 if z > 0 else .119), .711, z + side * .027))
			_fur(leg, Vector3.ZERO, Vector3(.102, .217, .139), tint)
			_reed(leg, Vector3(0, -.663, 0), Vector3.ZERO, .04, .079, tint)
			_fur(leg, Vector3(0, -.656, -.018), Vector3(.059, .064, .087), COCOA, 6, 2)


func _fox(model: Node3D) -> void:
	var body := _part(model, "body", Vector3.ZERO)
	_fur(body, Vector3(0, .266, .055), Vector3(.179, .257, .218), COPPER, 9, 5).rotation.x = -.43
	_fur(body, Vector3(0, .319, -.067), Vector3(.15, .204, .166), CREAM, 9, 4)
	var face := _part(model, "head", Vector3(0, .554, -.119))
	_fur(face, Vector3.ZERO, Vector3(.232, .179, .188), COPPER, 12, 6)
	_fur(face, Vector3(0, -.074, -.149), Vector3(.108, .077, .104), CREAM, 9, 4)
	_fur(face, Vector3(0, -.016, -.154), Vector3(.065, .073, .088), COPPER)
	Paint.puff(face, Vector3(0, -.046, -.244), Vector3(.046, .033, .028), COCOA, Paint.NOSE)
	for side: float in SIDES:
		_fur(body, Vector3(side*.141, .139, .05), Vector3(.106, .149, .17), COPPER)
		_fur(body, Vector3(side*.085, .211, -.127), Vector3(.054, .174, .056), COPPER)
		_fur(body, Vector3(side*.085, .1, -.147), Vector3(.048, .088, .049), COCOA)
		_fur(body, Vector3(side*.085, .041, -.173), Vector3(.059, .045, .071), COCOA)
		_fur(face, Vector3(side*.125, -.065, -.08), Vector3(.118, .067, .086), CREAM, 8, 4).rotation.z = .26 * side
		Paint.lock(face, Vector3(side * .186, -.031, -.059), Vector3(.091, .085, .062), Vector3(0, 0, side * 1.43), CREAM)
		Paint.eye(face, Vector3(side*.109, .015, -.165), .042, side, .44)
		_fur(face, Vector3(side*.14, -.034, -.148), Vector3(.036, .016, .012), Paint.ROSE, 6, 2).rotation.y = -.51*side
		var ear := _part(model, "ear_l" if side < 0 else "ear_r", face.position + Vector3(side*.135, .081, .026), 1)
		var end := Vector3(side * .066, .185, .02)
		_reed(ear, Vector3.ZERO, end, .115, .016, COCOA).scale.z = .61
		_reed(ear, Vector3(0, 0, -.012), end + Vector3(-.013*side, -.012, -.012), .112, .008, COPPER).scale.z = .61
		_fur(ear, Vector3(.028 * side, .066, -.045), Vector3(.058, .097, .023), Color("ffb79d")).rotation.z = -.32 * side
	# A big, white-tipped brush tucked against one haunch.
	var tail := _part(model, "tail", Vector3(.151, .099, .172))
	Paint.puff(tail, Vector3(.144, .014, -.106), Vector3(.128, .109, .237), Color("e66326"), Paint.SILK, 9, 5).rotation.y = -.42
	Paint.lock(tail, Vector3(.176, .055, -.337), Vector3(.122, .174, .108), Vector3(1.98, 0, .47), CREAM)


func _squirrel(model: Node3D) -> void:
	var body := _part(model, "body", Vector3.ZERO)
	_fur(body, Vector3(0, .168, .042), Vector3(.121, .162, .147), CHESTNUT, 9, 4)
	_fur(body, Vector3(0, .173, -.028), Vector3(.105, .148, .12), CREAM)
	var face := _part(model, "head", Vector3(0, .365, -.067))
	_fur(face, Vector3.ZERO, Vector3(.149, .134, .129), CHESTNUT, 12, 6)
	Paint.puff(face, Vector3(0, -.016, -.153), Vector3(.024, .017, .016), COCOA, Paint.NOSE, 7, 3)
	for side: float in SIDES:
		_fur(body, Vector3(side * .092, .083, .038), Vector3(.07, .084, .095), CHESTNUT)
		_fur(body, Vector3(side * .103, .027, -.027), Vector3(.054, .031, .083), FAWN)
		_fur(face, Vector3(side * .053, -.047, -.102), Vector3(.068, .052, .053), CREAM)
		Paint.eye(face, Vector3(side*.075, .01, -.11), .035, side, .52)
		_fur(face, Vector3(side * .102, -.028, -.117), Vector3(.028, .012, .008), Paint.ROSE, 6, 2).rotation.y = -.48 * side
		var ear := _part(model, "ear_l" if side < 0 else "ear_r", face.position + Vector3(side*.092, .069, .016), 1)
		_fur(ear, Vector3(.008 * side, .037, 0), Vector3(.046, .063, .033), CHESTNUT)
		_fur(ear, Vector3(.008 * side, .04, -.021), Vector3(.028, .041, .02), Paint.ROSE, 6, 2)
		Paint.lock(ear, Vector3(.016*side, .082, 0), Vector3(.022, .046, .021), Vector3(.46, 0, 2.89*side), CHESTNUT)
	# A high curl and a sunlit edge above the crown.
	var tail := _part(model, "tail", Vector3(0, .115, .12))
	Paint.puff(tail, Vector3(-.102, .127, .111), Vector3(.116, .252, .094), CHESTNUT, Paint.SILK, 9, 5).rotation.z = .75
	Paint.puff(tail, Vector3(-.278, .321, .099), Vector3(.138, .207, .119), COPPER, Paint.SILK, 10, 5).rotation.z = .27
	Paint.lock(tail, Vector3(-.257, .471, .073), Vector3(.086, .141, .084), Vector3(.95, 0, 1.38), FAWN)
	var nut := _part(model, "acorn", Vector3(0, .158, -.162))
	_fur(nut, Vector3.ZERO, Vector3(.047, .061, .048), Color("da8b35"))
	_fur(nut, Vector3(0, .036, 0), Vector3(.054, .03, .054), Color("7c452a"))
	_reed(nut, Vector3(0, .04, 0), Vector3(-.013, .078, 0), .008, .006, COCOA)
	for side: float in SIDES:
		_fur(nut, Vector3(side * .069, .002, .044), Vector3(.035, .038, .092), CHESTNUT).rotation.y = side * .39
		_fur(nut, Vector3(side * .047, -.011, -.02), Vector3(.029, .03, .042), FAWN)


## In the glade, look up when the child comes near. The fox tilts its
## head to listen. The red squirrel pauses halfway through a nibble.
func watch(time: float, child: Vector3, dt: float, still: bool, step := 0.0) -> void:
	if still:
		if not _resting:
			_rig.reset_bone_poses()
			_blink = 0.0
			_paint.set_shader_parameter("smile", 0.0)
			_resting = true
		return
	_resting = false
	var delta := (child - position).rotated(Vector3.UP, -rotation.y)
	var near := 1.0 - smoothstep(2.2, 5.0, delta.length())
	var glance := clampf(atan2(-delta.x, -delta.z), -.54, .54) * near
	var lift := .048 * sin(1.73 * time) + near * .17
	var tip := .055 * sin(1.34 * time) + near * (.24 if kind == "fox" else .09)
	var held := _rig.get_bone_pose_rotation(1)
	_rig.set_bone_pose_rotation(1, held.slerp(Quaternion.from_euler(Vector3(lift, glance, tip)), minf(dt * 4.9, 1.0)))
	var flick := pow(maxf(0.0, cos(2.07 * time)), 7.0) * sin(time * 14.0)
	_turn(2, Vector3(.3 * flick, 0, .19 * flick))
	_turn(3, Vector3(-.18 * flick, 0, .08 * flick))
	var swish := sin(1.64 * time)
	match kind:
		"squirrel":
			_turn(4, Vector3(.056 * swish, 0, .133 * swish))
			var nibble := smoothstep(-.18, .26, sin(3.7 * time)) * (1.0 - near)
			var paws := _rig.get_bone_rest(5).origin
			_rig.set_bone_pose_position(5, paws + Vector3(0, .047, -.032) * nibble)
		"fox":
			_turn(4, Vector3(.061 * (1.0 + swish), .045 * swish, 0))
		_:
			_turn(4, Vector3(.16 * flick, .27 * swish, 0))
			for leg in 4:
				_turn(5 + leg, Vector3(step if leg == 1 or leg == 2 else -step, 0, 0))
	var blink := 1.0 - smoothstep(.024, .13, absf(fmod(time, 4.28) - 1.02))
	if blink != _blink:
		_blink = blink
		_paint.set_shader_parameter("smile", blink)


func _turn(index: int, turn: Vector3) -> void:
	_rig.set_bone_pose_rotation(index, Quaternion.from_euler(turn))
