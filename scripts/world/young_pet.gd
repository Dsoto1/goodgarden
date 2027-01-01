extends RefCounted
## A small companion has its own silhouette, coat and face. The cards use
## its still shape. In the pen and on walks, seven joints move that same
## surface. Animation, visibility and touch still use FarmAnimal.

const Paint := preload("res://scripts/world/pet_paint.gd")
const PARENTS := {"lamb": "lamb", "puppy": "dog", "piglet": "pig", "calf": "cow", "foal": "horse"}
const BONES := ["body", "head", "tail", "front_l", "front_r", "back_l", "back_r"]
# Hip height, head centre, head size and shoulder depth.
const SIZES := {
	"lamb": [0.205, Vector3(0, 0.375, -0.212), 0.149, 0.155],
	"puppy": [0.159, Vector3(0, 0.305, -0.182), 0.155, 0.128],
	"piglet": [0.154, Vector3(0, 0.285, -0.191), 0.148, 0.134],
	"calf": [0.245, Vector3(0, 0.403, -0.225), 0.159, 0.166],
	"foal": [0.305, Vector3(0, 0.5, -0.229), 0.16, 0.165],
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
	body.material_override = Paint.finish()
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
	# These gestures are keys on the existing head and tail tracks, baked
	# once per species. Each animal starts at its own point in the loop.
	var idle_time := float({"puppy": 3.6, "lamb": 4.3, "piglet": 3.9, "calf": 5.1, "foal": 4.6}[k])
	for id: String in [FarmAnimal.IDLE, FarmAnimal.WALK, FarmAnimal.JUMP]:
		var walking := id == FarmAnimal.WALK
		var jump := id == FarmAnimal.JUMP
		var anim := Animation.new()
		anim.length = 0.56 if jump else 0.78 if walking else idle_time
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
			var steps := 16 if id == FarmAnimal.IDLE and i <= 2 else 8
			for j in steps + 1:
				var d := j / float(steps)
				var wave := sin(d * TAU)
				var glance := 0.5 - 0.5 * cos(d * TAU)
				var turn := Vector3.ZERO
				if i == 1:
					if walking or jump:
						turn.x = 0.046 * wave
					else:
						match k:
							"puppy": # a quizzical lean as the tail picks up
								turn = Vector3(0.13, 0.22, -0.24) * glance
							"lamb": # a little dip, then look up
								turn = Vector3(-0.10 * wave, -0.19 * glance, 0.12 * glance)
							"piglet": # two short sniffs
								turn = Vector3(-0.12 + 0.11 * cos(2.0 * TAU * d), 0.12 * wave, 0.0) * glance
							"calf": # look to one side, then nod
								turn = Vector3(0.11 * wave, 0.28 * glance, 0.09 * wave)
							"foal": # ears up at a sound
								turn = Vector3(0.16 * glance, -0.24 * glance, 0.07 * wave)
				elif i == 2:
					if k == "puppy":
						var wag := sin(d * TAU * (3.0 if id == FarmAnimal.IDLE else 2.0))
						turn = Vector3(0, 0.25, -0.43) * wag * (0.45 + 0.55 * glance)
					elif k == "foal" or k == "calf":
						turn.z = 0.32 * sin(d * TAU * 2.0) * glance
					else:
						turn.y = 0.26 * sin(d * TAU * 2.0)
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
	var tint := Paint.coat(k, look)
	var brush := Paint.WOOL if k == "lamb" else Paint.SILK if k == "puppy" else Paint.SHORT
	var dark := "hair_brown" if fur == "hair_black" else "hair_dark"
	var patch := Color("484048") if tint.v > 0.88 else Paint.CREAM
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
	MeshKit.sphere(torso, roundness, center, fur, Vector3(1.0, 0.94, (reach + 0.08) / roundness), 14, 7)
	# A sloping neck that holds the head above the front feet.
	var throat := center.lerp(head, 0.52)
	var chest := MeshKit.sphere(torso, 0.113, throat, fur, Vector3(1.0, 1.0, 1.53), 10, 5)
	chest.rotation.x = atan2(head.y - center.y, center.z - head.z)
	if wool:
		for j in 7:
			var a := j * TAU / 7.0
			MeshKit.sphere(torso, 0.093, center + Vector3(sin(a) * 0.087, 0.05 + sin(3 * a) * 0.025, cos(a) * 0.151), fur, Vector3.ONE, 8, 4)
	if marks == "spots":
		for side: float in [-1.0, 1.0]:
			for i in 2:
				var at := center + Vector3(side * roundness * 0.85, 0.01, (-0.055 if i else 0.09))
				Paint.puff(torso, at, Vector3(0.46, 1.0, 0.96) * (0.068 if i else 0.083), patch, brush, 8, 4)
	_leg_pairs(k, bones, pivots, hip, reach, fur, marks)
	_tail(bones[2], k, tail, fur, dark)
	Paint.dye(root, fur, tint, brush, 0.48 if k == "piglet" else 0.85)
	if k == "foal":
		Paint.dye(bones[2], dark, _mane(tint), Paint.SILK)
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
	bones[1].rotation = Vector3(0.06 if k == "foal" else 0.17, 0, 0.14 if k in ["puppy", "calf"] else -0.11)
	_face(bones[1], k, tint, marks, patch)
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
	for fore: bool in [true, false]:
		for side: float in [-1.0, 1.0]:
			var limb := bones[pivots.size()]
			limb.position = Vector3(side * 0.083, hip, -reach if fore else reach)
			pivots.append(limb.position)
			var foot := "flour" if marks == "socks" else fur if paws else "shoe"
			var sock := hip * 0.42 if marks == "socks" else 0.04
			MeshKit.cylinder(limb, 0.06, 0.036, hip - sock + 0.026, Vector3(0, -(hip - sock) / 2.0, 0), fur, 8)
			if marks == "socks":
				MeshKit.cylinder(limb, 0.039, 0.04, sock, Vector3(0, -hip + sock / 2.0 + 0.005, 0), foot, 9)
			MeshKit.sphere(limb, 0.046, Vector3(0, -hip + 0.032, -0.01), foot, Vector3(1.0, 0.72, 1.26), 8, 4)
			MeshKit.sphere(limb, 0.070, Vector3(0, 0.012, 0.004), fur, Vector3(0.922, 1.23, 1.0), 8, 4)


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
				MeshKit.sphere(t, 0.013, at, fur, Vector3.ONE, 5, 2)


## Work in head radii so a change of proportions keeps the features together.
static func _face(head: Node3D, k: String, tint: Color, marks: String, patch: Color) -> void:
	var wool := k == "lamb"
	var horse := k == "foal"
	var dog := k == "puppy"
	var pig := k == "piglet"
	var base := tint.lerp(Color("ffc397"), 0.35) if wool else tint
	var brush := Paint.SILK if dog else Paint.SHORT
	var dims := Vector3(0.89, 1, 0.94) if horse else Vector3(1.045, 0.95, 0.94)
	Paint.puff(head, Vector3.ZERO, dims, base, brush, 18, 9, 0.4 if pig else 0.78)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.454, 0.014, -0.829)
		if horse:
			eye = Vector3(side * 0.476, 0.04, -0.78)
		var marked := marks == "spots" and side < 0
		var outer := patch if marked else tint
		if marked:
			var spot := Paint.puff(head, eye + Vector3(side * 0.043, 0.094, 0.104), Vector3(0.418, 0.51, 0.111), patch, brush, 11, 6)
			spot.rotation = Vector3(0.14, -side * 0.49, side * -0.31)
		_ear(head, k, side, outer, marked)
		Paint.eye(head, eye, 0.198 if horse else 0.21, side, 0.52 if horse else 0.405)
		if dog:
			Paint.puff(head, Vector3(side * 0.491, 0.298, -0.745), Vector3(0.131, 0.056, 0.041), base.lightened(0.27), Paint.SILK, 8, 3).rotation = Vector3(0.35, -side * 0.41, -side * 0.22)
		if not horse:
			var blush := base.lerp(Paint.ROSE, 0.58)
			Paint.puff(head, Vector3(side * 0.623, -0.259, -0.682), Vector3(0.148, 0.077, 0.053), blush, Paint.SHORT, 8, 3).rotation = Vector3(-0.27, -side * 0.61, 0)
	if marks == "blaze":
		Paint.puff(head, Vector3(0, 0.271, -0.865), Vector3(0.177, 0.462, 0.101), Color.WHITE, Paint.SHORT, 10, 5).rotation.x = 0.323
	if wool:
		# A ruffled bonnet behind a fringe of smaller curls.
		for i in 6:
			var a := TAU * i / 6.0
			Paint.puff(head, Vector3(sin(a) * 0.63, 0.68, cos(a) * 0.43), Vector3(0.436, 0.388, 0.48), tint, Paint.WOOL, 9, 4)
		for i in [-1, 0, 1]:
			Paint.puff(head, Vector3(i * 0.344, 0.706 + i * 0.042, -0.61), Vector3(0.329, 0.292, 0.309), tint.lightened(0.08), Paint.WOOL)
	elif horse:
		_forelock(head, tint)
	else:
		var tuft := tint.lightened(0.08)
		Paint.lock(head, Vector3(0.051, 0.852, -0.236), Vector3(0.184, 0.295, 0.169), Vector3(0.67, 0.23, 2.089), tuft)
		Paint.lock(head, Vector3(-0.135, 0.863, -0.129), Vector3(0.209, 0.266, 0.21), Vector3(0.81, 0, 2.37), tint)
	if dog or wool:
		_smile(head, dog, base)
	else:
		_muzzle(head, k, base)


static func _ear(head: Node3D, k: String, side: float, outer: Color, marked: bool) -> void:
	match k:
		"puppy":
			var fur := outer if marked else outer.lerp(Color("9b4720"), 0.4) if outer.v > 0.8 and outer.s > 0.22 else outer.darkened(0.19)
			# A folded lobe with overlapping, honey-coloured locks at the tips.
			Paint.puff(head, Vector3(side * 0.994, 0.05, -0.058), Vector3(0.367, 0.706, 0.476), fur, Paint.SILK, 11, 6).rotation.z = side * 0.36
			for i in 3:
				var pos := Vector3(side * (0.96 + 0.128 * i), -0.151 - 0.077 * i, -0.322 + i * 0.19)
				Paint.lock(head, pos, Vector3(0.249, 0.6 - i * 0.062, 0.218), Vector3(0.157, side * 0.39, side * 0.193), fur.lightened(i * 0.036))
		"piglet", "foal":
			var pig := k == "piglet"
			var at := Vector3(side * 0.814, 0.734, 0) if pig else Vector3(side * 0.531, 0.94, 0)
			var turn := Vector3(0.09, -side * 0.19, -side * (0.81 if pig else 0.33))
			var dims := Vector3(0.359, 0.478, 0.185) if pig else Vector3(0.229, 0.452, 0.169)
			Paint.puff(head, at, dims, outer, Paint.SHORT, 9, 5).rotation = turn
			Paint.puff(head, at + Vector3(0, 0, -0.102), dims * Vector3(0.703, 0.76, 0.56), Color("dd7968") if pig else Color("854535")).rotation = turn
			if pig:
				Paint.lock(head, Vector3(side * 1.08, 0.852, -0.085), Vector3(0.204, 0.269, 0.16), Vector3(0, 0, side * 0.781), outer)
		_:
			var wool := k == "lamb"
			var at := Vector3(side * 1.03, 0.361, 0)
			var tilt := side * (-0.36 if wool else 0.387)
			Paint.puff(head, at, Vector3(0.565, 0.267, 0.218), outer, Paint.WOOL if wool else Paint.SHORT, 10, 5).rotation.z = tilt
			Paint.puff(head, at + Vector3(side * 0.052, 0, -0.137), Vector3(0.402, 0.173, 0.101), Paint.ROSE).rotation.z = tilt


static func _mane(tint: Color) -> Color:
	return tint.lightened(0.23) if tint.v > 0.65 else tint.darkened(0.21)


static func _forelock(head: Node3D, tint: Color) -> void:
	var mane := _mane(tint)
	for i in 4:
		var at := Vector3(0.082, 0.73 - 0.384 * i, 0.484 + 0.222 * i)
		Paint.lock(head, at, Vector3(0.493, 0.531, 0.34), Vector3(-0.69, 0.23, 0.47), mane.lerp(tint, i * 0.12))
	for i in 3:
		var at := Vector3((i - 1) * 0.252, 0.765 + 0.064 * i, -0.468)
		Paint.lock(head, at, Vector3(0.268, 0.551, 0.226), Vector3(0.64, 0, 0.528), mane.lightened(i * 0.04))


static func _smile(head: Node3D, dog: bool, tint: Color) -> void:
	var pale := Paint.CREAM if not dog else tint.lerp(Paint.CREAM, 0.53)
	Paint.puff(head, Vector3(0, -0.505, -0.781), Vector3(0.258, 0.224, 0.15), pale)
	Paint.puff(head, Vector3(0, -0.438, -0.894), Vector3(0.236, 0.209, 0.104), Paint.MOUTH, 0)
	Paint.puff(head, Vector3(0, -0.568, -0.974), Vector3(0.143, 0.195 if dog else 0.084, 0.093), Color("f3847a"), 0)
	for side: float in [-1.0, 1.0]:
		Paint.puff(head, Vector3(side * 0.184, -0.276, -0.894), Vector3(0.297, 0.224, 0.226), pale, Paint.SHORT, 10, 5)
	Paint.puff(head, Vector3(0, -0.176, -1.096), Vector3(0.187, 0.138, 0.127) if dog else Vector3(0.129, 0.095, 0.074), Color("392327") if dog else Color("bf6c65"), Paint.NOSE, 11, 5)


static func _muzzle(head: Node3D, k: String, tint: Color) -> void:
	var horse := k == "foal"
	var pig := k == "piglet"
	var nose := Color("f58b82") if pig else Color("c58c6c") if horse else Color("ffac99")
	var reach := 1.224 if horse else 0.971
	var center := Vector3(0, -0.502 if horse else -0.341 if not pig else -0.292, -reach)
	var size := Vector3(0.424, 0.298, 0.242) if pig else Vector3(0.468 if horse else 0.545, 0.33, 0.324)
	if horse:
		Paint.puff(head, Vector3(0, -0.248, -0.858), Vector3(0.472, 0.421, 0.642), tint.lightened(0.08), Paint.SHORT, 12, 6).rotation.x = -0.417
	# A smiling lower lip and tongue nestled under the snout.
	Paint.puff(head, center + Vector3(0, -0.264, -0.022), Vector3(0.278, 0.157, 0.14), Paint.MOUTH, 0)
	Paint.puff(head, center + Vector3(0, -0.348, -0.107), Vector3(0.124, 0.067, 0.065), Paint.ROSE, 0, 8, 3)
	Paint.puff(head, center, size, nose, Paint.NOSE, 14, 7)
	for side: float in [-1.0, 1.0]:
		var at := center + Vector3(side * size.x * 0.425, 0.042, -size.z * 0.882)
		Paint.puff(head, at, Vector3(0.072, 0.106, 0.039), Color("914644") if not horse else Color("633e34"), 0, 8, 4).rotation = Vector3(0.195, -side * 0.41, side * 0.188)
