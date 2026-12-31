extends RefCounted
## A small companion has its own silhouette, coat and face. The cards use
## its still shape. In the pen and on walks, seven joints move that same
## surface. Animation, visibility and touch still use FarmAnimal.

const PARENTS := {"lamb": "lamb", "puppy": "dog", "piglet": "pig", "calf": "cow", "foal": "horse"}
const BONES := ["body", "head", "tail", "front_l", "front_r", "back_l", "back_r"]
# Hip height, head centre, head size and shoulder depth.
const SIZES := {
	"lamb": [0.205, Vector3(0, 0.375, -0.212), 0.149, 0.155],
	"puppy": [0.159, Vector3(0, 0.305, -0.182), 0.155, 0.128],
	"piglet": [0.154, Vector3(0, 0.285, -0.191), 0.148, 0.134],
	"calf": [0.245, Vector3(0, 0.403, -0.225), 0.159, 0.166],
	"foal": [0.305, Vector3(0, 0.5, -0.229), 0.14, 0.165],
}
static var _cache := {} # bounded, per coat and marking
static var _motion := {} # one library for each set of proportions


static func build(k: String, look: Dictionary, key: String, picture: bool) -> Node3D:
	if not _cache.has(key):
		if _cache.size() >= 14:
			_cache.erase(_cache.keys()[0])
		_cache[key] = _sew(k, look)
	var sewn: Dictionary = _cache[key]
	var body := MeshInstance3D.new()
	body.name = "Batched"
	body.mesh = sewn.plain
	body.material_override = StaticBatch.baked_material()
	(body.material_override as ShaderMaterial).set_shader_parameter("stays_whole", true)
	if picture:
		var still := Node3D.new()
		still.add_child(body)
		return still
	var pet := FarmAnimal.new()
	pet.kind = PARENTS[k]
	pet.name = k.capitalize()
	pet.add_child(body)
	var rig := Skeleton3D.new()
	rig.name = "Joints"
	pet.add_child(rig)
	for i in BONES.size():
		rig.add_bone(BONES[i])
		if i > 0:
			rig.set_bone_parent(i, 0)
		rig.set_bone_rest(i, Transform3D(Basis.IDENTITY, sewn.pivots[i]))
	rig.reset_bone_poses()
	if not sewn.has("walking"):
		var arrays := (sewn.plain as ArrayMesh).surface_get_arrays(0)
		var ties := PackedInt32Array()
		var weights := PackedFloat32Array()
		var size := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4
		ties.resize(size)
		weights.resize(size)
		var at := 0
		for group: Vector2i in sewn.groups:
			for j in group.y:
				ties[at] = group.x
				weights[at] = 1.0
				at += 4
		arrays[Mesh.ARRAY_BONES] = ties
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		sewn.walking = ArrayMesh.new()
		sewn.walking.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	body.mesh = sewn.walking
	body.skeleton = ^"../Joints"
	body.skin = rig.create_skin_from_rest_transforms()
	pet.anim = AnimationPlayer.new()
	pet.add_child(pet.anim)
	if not _motion.has(k):
		_motion[k] = _movements(k)
	pet.anim.add_animation_library("", _motion[k])
	return pet


static func _movements(k: String) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for id: String in [FarmAnimal.IDLE, FarmAnimal.WALK, FarmAnimal.JUMP]:
		var walking := id == FarmAnimal.WALK
		var jump := id == FarmAnimal.JUMP
		var anim := Animation.new()
		anim.length = 0.56 if jump else 0.78 if walking else 3.2
		if not jump:
			anim.loop_mode = Animation.LOOP_LINEAR
		var rise := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(rise, ^"Joints:body")
		for j in 9:
			var t := j / 8.0
			var height := sin(PI * t) * 0.109 if jump else absf(sin(TAU * t)) * 0.013 if walking else 0.0
			anim.position_track_insert_key(rise, t * anim.length, Vector3.UP * height)
		for i in range(1, BONES.size()):
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath("Joints:" + BONES[i]))
			for j in 9:
				var d := j / 8.0
				var wave := sin(d * TAU)
				var turn := Vector3.ZERO
				if i == 1:
					turn = Vector3(0.046 * wave, 0, 0.069 * wave if not walking else 0.0)
				elif i == 2:
					turn = Vector3(0, (0.57 if k == "puppy" else 0.26) * sin(d * TAU * 2.0), 0)
				elif walking:
					turn.x = wave * (0.55 if i in [3, 6] else -0.55)
				elif jump:
					turn.x = sin(PI * d) * (-0.38 if i < 5 else 0.38)
				anim.rotation_track_insert_key(track, d * anim.length, Quaternion.from_euler(turn))
		library.add_animation(id, anim)
	return library


static func _sew(k: String, look: Dictionary) -> Dictionary:
	var size: Array = SIZES[k]
	var hip: float = size[0]
	var head: Vector3 = size[1]
	var wide: float = size[2]
	var reach: float = size[3]
	var root := Node3D.new()
	var fur := PetModel.coat_color(k, look)
	var marks := str(look.get("marks", Pets.choices(k, "marks")[0][0]))
	var light := "cloth_tan" if fur == "white" else "flour"
	var dark := "hair_brown" if fur == "hair_black" else "hair_dark"
	var patch := "hair_black" if fur in ["white", "cheek", "skin_peach", "cloth_tan", "hair_blond"] else "flour"
	var wool := k == "lamb"
	var roundness := 0.155 if wool or k == "piglet" else 0.137
	var center := Vector3(0, hip + 0.043, 0.012)
	var tail := center + Vector3(0, 0.046, reach + 0.057)
	var pivots := [Vector3.ZERO, head, tail]
	var groups: Array[Vector2i] = []
	var bones: Array[Node3D] = []
	for i in BONES.size():
		var joint := Node3D.new()
		root.add_child(joint)
		bones.append(joint)
	var torso := bones[0]
	MeshKit.sphere(torso, roundness, center, fur, Vector3(1.0, 0.94, (reach + 0.08) / roundness), 14, 8)
	# A sloping neck that holds the head above the front feet.
	var throat := center.lerp(head, 0.52)
	var chest := MeshKit.sphere(torso, 0.113, throat, fur, Vector3(1.0, 1.0, 1.53), 12, 6)
	chest.rotation.x = atan2(head.y - center.y, center.z - head.z)
	if wool:
		for j in 8:
			var a := j * TAU / 8.0
			MeshKit.sphere(torso, 0.093, center + Vector3(sin(a) * 0.082, 0.06, cos(a) * 0.151), fur, Vector3.ONE, 9, 5)
	if marks == "spots":
		for side: float in [-1.0, 1.0]:
			for i in 2:
				var at := center + Vector3(side * roundness * 0.85, 0.01, (-0.055 if i else 0.09))
				MeshKit.sphere(torso, 0.068 if i else 0.083, at, patch, Vector3(0.46, 1.0, 0.96), 10, 5)
	_leg_pairs(k, bones, pivots, hip, reach, fur, marks)
	_tail(bones[2], k, tail, fur, dark)
	var neck := str(look.get("extra", ""))
	if not neck.is_empty():
		var collar := MeshKit.cylinder(torso, 0.15, 0.147, 0.051, throat, neck, 16)
		collar.rotation.x = chest.rotation.x - PI / 2
		var at := throat + Vector3(0, -cos(chest.rotation.x), -sin(chest.rotation.x)) * 0.158
		MeshKit.sphere(torso, 0.029, at, "gold", Vector3.ONE, 9, 5)
		MeshKit.sphere(torso, 0.007, at + Vector3(0, -0.01, -0.026), "hair_dark", Vector3.ONE, 6, 3)
	if look.has("ribbon"):
		PetModel._ribbon(torso, throat + Vector3(0, cos(chest.rotation.x), sin(chest.rotation.x)) * 0.15, 1.0, look.ribbon)
	bones[1].position = head
	bones[1].scale = Vector3.ONE * wide
	_face(bones[1], k, fur, light, dark, marks, patch)
	# StaticBatch traverses the same tree in order. One pair per piece is
	# enough until this friend actually needs to walk.
	for i in bones.size():
		for part: MeshInstance3D in bones[i].find_children("*", "MeshInstance3D", true, false):
			groups.append(Vector2i(i, (part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	StaticBatch.bake_accessories(root)
	var mesh := (root.get_child(0) as MeshInstance3D).mesh
	root.free()
	return {"pivots": pivots, "groups": groups, "plain": mesh}


static func _leg_pairs(k: String, bones: Array[Node3D], pivots: Array, hip: float, reach: float, fur: String, marks: String) -> void:
	var paws := k == "puppy"
	var leg := "hair_dark" if k == "lamb" else fur
	for fore: bool in [true, false]:
		for side: float in [-1.0, 1.0]:
			var limb := bones[pivots.size()]
			limb.position = Vector3(side * 0.083, hip, -reach if fore else reach)
			pivots.append(limb.position)
			var foot := "flour" if marks == "socks" else fur if paws else "shoe"
			var sock := hip * 0.42 if marks == "socks" else 0.04
			MeshKit.cylinder(limb, 0.06, 0.036, hip - sock + 0.026, Vector3(0, -(hip - sock) / 2.0, 0), leg, 9)
			if marks == "socks":
				MeshKit.cylinder(limb, 0.039, 0.04, sock, Vector3(0, -hip + sock / 2.0 + 0.005, 0), foot, 9)
			MeshKit.sphere(limb, 0.046, Vector3(0, -hip + 0.032, -0.01), foot, Vector3(1.0, 0.72, 1.26), 10, 5)
			if paws or not fore or k == "foal":
				MeshKit.sphere(limb, 0.070, Vector3(0, 0.012, 0.004), fur, Vector3(0.89, 1.23, 1.0), 10, 5)


static func _tail(t: Node3D, k: String, root: Vector3, fur: String, dark: String) -> void:
	t.position = root
	match k:
		"lamb":
			MeshKit.sphere(t, 0.055, Vector3(0, 0, 0.031), fur, Vector3(0.9, 1.3, 1), 9, 5)
		"calf", "foal":
			var thick := 0.036 if k == "foal" else 0.015
			MeshKit.sphere(t, thick, Vector3(0, 0, 0.006), dark if k == "foal" else fur, Vector3.ONE, 8, 4)
			var strand := MeshKit.cylinder(t, thick * 0.7, thick, 0.232, Vector3(0, -0.091, 0.048), dark if k == "foal" else fur, 8)
			strand.rotation.x = -0.48
			var tip := MeshKit.sphere(t, 0.033, Vector3(0, -0.201, 0.1), dark, Vector3(1.0, 1.81, 1.0), 9, 5)
			tip.rotation.x = -0.25
		"puppy":
			for i in 4:
				var at := Vector3(0.0, i * 0.035, sin(i * 0.73) * 0.069)
				MeshKit.sphere(t, 0.043 - i * 0.004, at, "flour" if i == 3 else fur, Vector3.ONE, 8, 4)
		"piglet":
			for i in 10:
				var angle := i * 0.68
				var at := Vector3(sin(angle) * 0.021, (1.0 - cos(angle)) * 0.021, i * 0.009)
				MeshKit.sphere(t, 0.013, at, fur, Vector3.ONE, 6, 3)


## Features use the head radius as a unit. Each ear has a different fold
## or sweep. Dappled shoulders have one matching ear.
static func _face(head: Node3D, k: String, fur: String, light: String, dark: String, marks: String, patch: String) -> void:
	var wool := k == "lamb"
	var horse := k == "foal"
	var dog := k == "puppy"
	var pig := k == "piglet"
	var base := "hair_brown" if wool else fur
	MeshKit.sphere(head, 1.0, Vector3.ZERO, base, Vector3(1.03, 0.94, 0.91), 16, 9)
	for side: float in [-1.0, 1.0]:
		var outer := patch if marks == "spots" and side < 0.0 else dark if dog or wool else fur
		var rose := "skin_peach" if pig else "cheek"
		if pig or horse:
			var ear := MeshKit.cylinder(head, 0.045, 0.32, 0.76, Vector3(side * 0.65, 0.81, 0), outer, 8)
			ear.scale.z = 0.65
			ear.rotation.z = side * (-0.35 if horse else -0.69)
			var inner := MeshKit.cone(head, 0.19, 0.52, ear.position + Vector3(0, -0.02, -0.086), rose, 8)
			inner.scale.z = 0.68
			inner.rotation.z = ear.rotation.z
		elif dog:
			var ear := MeshKit.sphere(head, 0.38, Vector3(side * 0.96, 0.12, 0.04), outer, Vector3(0.83, 1.77, 1), 10, 6)
			ear.rotation.z = side * 0.3
		else:
			var ear := MeshKit.sphere(head, 0.33, Vector3(side * 1.02, 0.41, 0), outer, Vector3(1.61, 0.77, 0.59), 10, 6)
			ear.rotation.z = side * (-0.28 if wool else 0.39)
			var inner := MeshKit.sphere(head, 0.219, ear.position + Vector3(0, 0, -0.14), rose, Vector3(1.61, 0.75, 0.41), 9, 4)
			inner.rotation.z = ear.rotation.z
			if k == "calf":
				var horn := MeshKit.cone(head, 0.155, 0.45, Vector3(side * 0.58, 0.86, 0.02), "dough", 9)
				horn.rotation.z = side * -0.18
		var eye := Vector3(side * 0.45, 0.055, -0.794)
		MeshKit.sphere(head, 0.205, eye, "iris_hazel" if base in ["hair_black", "hair_brown"] else "iris_brown", Vector3(1, 1.15, 0.57), 12, 6)
		MeshKit.sphere(head, 0.178, eye + Vector3(-0.014 * side, 0.025, -0.051), "hair_black", Vector3(1.0, 1.1, 0.6), 10, 6)
		MeshKit.sphere(head, 0.061, eye + Vector3(0.046, 0.1, -0.141), "eye_white", Vector3.ONE, 7, 4)
		MeshKit.sphere(head, 0.101, Vector3(side * 0.636, -0.2, -0.68), rose, Vector3(1.21, 0.58, 0.58), 9, 4)
	if marks == "blaze":
		var blaze := MeshKit.sphere(head, 0.184, Vector3(0, 0.32, -0.821), light, Vector3(0.85, 2.32, 0.66), 10, 5)
		blaze.rotation.x = 0.4
	if wool:
		for i in 6:
			var a := TAU * i / 6.0
			MeshKit.sphere(head, 0.36, Vector3(sin(a) * 0.57, 0.72, cos(a) * 0.41), fur, Vector3(1, 0.84, 1), 10, 5)
	elif horse or k == "calf":
		for i in 3:
			var tuft := MeshKit.sphere(head, 0.26, Vector3((i - 1) * 0.26, 0.816, -0.26), dark if horse else fur, Vector3(0.81, 0.94, 1.71), 9, 5)
			tuft.rotation = Vector3(-0.56, -0.47, 0)
		if horse:
			for i in 4:
				MeshKit.sphere(head, 0.247, Vector3(0, 0.679 - 0.45 * i, 0.483 + 0.229 * i), dark, Vector3(0.8, 1.64, 1.44), 9, 5)
	if pig or horse or k == "calf":
		var nose := "flower_pink" if pig else "skin_peach" if horse else "cheek"
		var muzzle := Vector3(0, -0.283, -0.85 if pig else -0.942)
		MeshKit.sphere(head, 0.472, muzzle, nose, Vector3(1.0 if pig else 1.28, 0.74 if pig else 0.84, 0.65 if pig else 0.83), 14, 7)
		for x: float in [-0.17, 0.17]:
			var at := muzzle + Vector3(x, 0, -0.289 if pig else -0.372)
			MeshKit.sphere(head, 0.079, at, "lips" if not horse else "hair_brown", Vector3(1, 1.3, 0.42), 8, 4)
	else:
		var snout := "flour" if wool else "hair_brown" if fur == "hair_black" else "cloth_cream"
		for side: float in [-1.0, 1.0]:
			MeshKit.sphere(head, 0.246, Vector3(side * 0.17, -0.265, -0.857), snout, Vector3(1.13, 0.95, 0.84), 10, 6)
		MeshKit.sphere(head, 0.149, Vector3(0, -0.168, -1.033), "lips" if wool else "hair_black", Vector3(1.14, 0.75, 0.61), 9, 5)
		if dog:
			MeshKit.sphere(head, 0.123, Vector3(0, -0.478, -0.913), "cheek", Vector3(1, 1.32, 0.69), 8, 5)
