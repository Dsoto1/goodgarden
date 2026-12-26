extends RefCounted
## Lets the head, wings and legs of a hen or a small bird move while a child
## is near enough to see it. It is the same bird: the same pieces, hung on a
## few bones, still one mesh and one drawing. Its plain mesh is back as soon
## as it is let go.
##
## A piece says which joint it hangs on with the meta "joint"; the others
## belong to the body. (The cats have finer joints: KittenJoints.)

const JOINTS: Array[StringName] = [&"body", &"neck", &"head", &"wing_l", &"wing_r", &"leg_l", &"leg_r"]
## Where each one turns.
const RESTS := {
	"chicken": {&"body": Vector3(0, 0.22, 0), &"neck": Vector3(0, 0.32, -0.10), &"head": Vector3(0, 0.40, -0.13),
		&"wing_l": Vector3(-0.12, 0.33, -0.04), &"wing_r": Vector3(0.12, 0.33, -0.04), &"leg_l": Vector3(-0.06, 0.16, 0), &"leg_r": Vector3(0.06, 0.16, 0)},
	"bird": {&"body": Vector3(0, 0.075, 0), &"head": Vector3(0, 0.12, -0.05),
		&"wing_l": Vector3(-0.042, 0.105, -0.02), &"wing_r": Vector3(0.042, 0.105, -0.02)},
}

static var _sewn := {}

var bones := Skeleton3D.new()
var _body: MeshInstance3D
var _plain: Mesh
var _rests: Dictionary


func _init(model: Node3D, kind: String) -> void:
	_body = model.get_child(0) as MeshInstance3D
	_plain = _body.mesh
	_rests = RESTS[kind]
	bones.name = "Joints"
	for i in JOINTS.size():
		bones.add_bone(JOINTS[i])
		bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, _rests.get(JOINTS[i], Vector3.ZERO)))
	bones.reset_bone_poses()
	model.add_child(bones)
	_body.mesh = jointed(kind)
	_body.skin = bones.create_skin_from_rest_transforms()
	_body.skeleton = _body.get_path_to(bones)


## Turns `joint` and moves it from its place.
func put(joint: StringName, turn: Vector3, by := Vector3.ZERO, size := Vector3.ONE) -> void:
	var i := JOINTS.find(joint)
	bones.set_bone_pose_position(i, (_rests.get(joint, Vector3.ZERO) as Vector3) + by)
	bones.set_bone_pose_rotation(i, Quaternion.from_euler(turn))
	bones.set_bone_pose_scale(i, size)


func rest(joint: StringName) -> Vector3:
	return _rests.get(joint, Vector3.ZERO)


func let_go() -> void:
	if is_instance_valid(_body):
		_body.skin = null
		_body.skeleton = NodePath("..")
		_body.mesh = _plain
	if is_instance_valid(bones):
		bones.queue_free()


static func jointed(kind: String) -> ArrayMesh:
	if _sewn.has(kind):
		return _sewn[kind]
	var root := AnimalModel._hen() if kind == "chicken" else PetModel.parts("bird", {})
	var ties := PackedInt32Array()
	var shares := PackedFloat32Array()
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var joint := JOINTS.find(part.get_meta(&"joint", &"body"))
		for corner in (part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			ties.append_array(PackedInt32Array([joint, 0, 0, 0]))
			shares.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	StaticBatch.bake_accessories(root)
	var arrays := ((root.get_child(0) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	root.free()
	arrays[Mesh.ARRAY_BONES] = ties
	arrays[Mesh.ARRAY_WEIGHTS] = shares
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sewn[kind] = out
	return out
