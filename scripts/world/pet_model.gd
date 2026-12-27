class_name PetModel
extends RefCounted
## The child's pets, drawn in their chosen look (Pets.look). Each faces -Z like
## AnimalModel. The cat, bunny and bird are a few primitives merged into one
## mesh per material, so a coat, a marking or a collar costs no extra draws.
## The lamb, puppy and piglet are the young of the farm models (Quaternius,
## CC0), smaller and not recoloured; a collar is a small ring at the neck.

## Young sizes for the farm models, against their grown-up scale.
const YOUNG := {"lamb": ["lamb", 1.0], "puppy": ["dog", 0.72], "piglet": ["pig", 0.62]}


static var _shapes := {} # kind and look -> its mesh


static func make(kind: String, look := {}) -> Node3D:
	if kind == Pets.GUIDE:
		return GuideBird.shape(look)
	if not kind in ["cat", "bunny", "bird"]:
		var young: Array = YOUNG.get(kind, ["lamb", 1.0])
		var animal := FarmAnimal.make(str(young[0]))
		animal.scale = Vector3.ONE * float(young[1])
		Style.no_snow(animal, true)
		_farm_collar(animal, kind, str(look.get("extra", "")), str(look.get("ribbon", "")))
		return animal
	# Shaping one takes a browser 10 to 30 ms. The birds of the valley, and a
	# pet on its page, in its pen and beside the child, share one mesh.
	var key := " ".join([kind, look.get("coat", ""), look.get("marks", ""), look.get("extra", ""), look.get("ribbon", "")])
	if not _shapes.has(key):
		if _shapes.size() >= 24: # a child trying on every coat and collar
			_shapes.clear()
		_shapes[key] = _shape(kind, look)
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Batched"
	body.mesh = _shapes[key]
	body.material_override = StaticBatch.baked_material()
	(body.material_override as ShaderMaterial).set_shader_parameter("stays_whole", true)
	root.add_child(body)
	return root


## The whole pet as one mesh with one surface.
static func _shape(kind: String, look: Dictionary) -> Mesh:
	var root := parts(kind, look)
	StaticBatch.bake_accessories(root)
	var mesh := (root.get_child(0) as MeshInstance3D).mesh
	root.free()
	return mesh


## The pieces a cat, bunny or bird is made of, before they are joined into one
## mesh (KittenJoints hangs the same pieces of the cat on its joints).
static func parts(kind: String, look: Dictionary) -> Node3D:
	var root := _cat(look) if kind == "cat" else _bunny(look) if kind == "bunny" else _bird(look)
	if look.has("ribbon"):
		var at: Array = {"cat": [Vector3(0, 0.324, -0.063), 1.0], "bunny": [Vector3(0, 0.3, -0.05), 1.0], "bird": [Vector3(0, 0.142, -0.004), 0.5]}[kind]
		_ribbon(root, at[0], at[1], look.ribbon)
	return root


static var _soft := {} # material instance id -> the same colour with a soft finish


## Fur, cloth, eyes and beak with one soft finish (the light wrap of cloth),
## so the merge draws a pet in one call instead of one per finish.
static func _one_finish(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null or m.get_shader_parameter("wrap") == 0.5:
			continue
		var id := m.get_instance_id()
		if not _soft.has(id):
			var soft := m.duplicate() as ShaderMaterial
			soft.set_shader_parameter("wrap", 0.5)
			_soft[id] = soft
		mi.material_override = _soft[id]


static func coat_color(kind: String, look: Dictionary) -> String:
	var default: String = {"cat": "ginger", "bunny": "brown", "bird": "bluebird"}.get(kind, "")
	return str(Pets.COATS.get(str(look.get("coat", default)), "cloth_gold"))


## The cat's question-mark tail, from the root to the tip.
const CAT_TAIL := [Vector3(0, 0.196, 0.186), Vector3(0.014, 0.226, 0.254), Vector3(0.035, 0.275, 0.3),
	Vector3(0.061, 0.34, 0.327), Vector3(0.093, 0.404, 0.32), Vector3(0.129, 0.444, 0.294), Vector3(0.17, 0.439, 0.26)]


## Rounded head and haunches, tapered ears, a question-mark tail. Ring
## segments follow the tail bend so stripes never float above the fur.
static func _cat(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var fur := coat_color("cat", look)
	var marks := str(look.get("marks", "none"))
	var cream := "flour" if fur == "cloth_cream" else "cloth_cream"
	var stripe: String = {"ginger": "hair_red", "cream": "cloth_tan", "black": "hair_brown"}.get(look.get("coat", "ginger"), "hair_dark")
	MeshKit.sphere(root, 0.14, Vector3(0, 0.184, 0.029), fur, Vector3(0.86, 0.88, 1.54), 14, 7)
	MeshKit.sphere(root, 0.117, Vector3(0, 0.19, -0.093), fur, Vector3(0.99, 1.12, 1.06), 10, 6)
	if marks == "bib":
		MeshKit.sphere(root, 0.085, Vector3(0, 0.159, -0.173), "white", Vector3(1, 1.21, 0.64), 10, 6)
	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(root, 0.081, Vector3(side * 0.067, 0.154, 0.12), fur, Vector3(0.87, 1.18, 1.25), 9, 5)
		for hind: bool in [true, false]:
			var base := Vector3(side * (0.082 if hind else 0.065), 0.0, 0.148 if hind else -0.126)
			var paw := "white" if marks == "socks" else fur
			MeshKit.cylinder(root, 0.052, 0.036, 0.133, base + Vector3.UP * 0.104, fur, 9)
			MeshKit.sphere(root, 0.047, base + Vector3(0, 0.038, -0.016), paw, Vector3(1, 0.83, 1.23), 9, 4)
			if marks == "socks":
				MeshKit.cylinder(root, 0.044, 0.038, 0.047, base + Vector3.UP * 0.065, paw, 9)
	if marks == "tabby":
		for i in 3:
			MeshKit.sphere(root, 0.126, Vector3(0, 0.188, -0.026 + 0.062 * i), stripe, Vector3(0.97, 1, 0.16), 14, 6)
	for i in CAT_TAIL.size() - 1:
		var start: Vector3 = CAT_TAIL[i]
		var end: Vector3 = CAT_TAIL[i + 1]
		var tint := stripe if marks == "tabby" and i % 2 else fur
		var radius := 0.034 + 0.008 * sin(i * 0.56)
		var link := MeshKit.cylinder(root, radius, radius, start.distance_to(end), (end + start) * 0.5, tint, 9)
		link.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
		MeshKit.sphere(root, radius, end, tint, Vector3.ONE, 9, 4)
	var neck := str(look.get("extra", ""))
	if not neck.is_empty():
		var band := MeshKit.cylinder(root, 0.128, 0.123, 0.035, Vector3(0, 0.244, -0.141), neck, 16)
		band.rotation.x = -0.57
		MeshKit.sphere(root, 0.029, Vector3(0, 0.154, -0.252), "gold", Vector3.ONE, 10, 5)
		MeshKit.sphere(root, 0.006, Vector3(0, 0.146, -0.28), "hair_dark", Vector3.ONE, 6, 3)
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.32, -0.203)
	head.rotation.x = 0.18
	MeshKit.sphere(head, 0.15, Vector3.ZERO, fur, Vector3(1.12, 0.96, 0.94), 18, 10)
	for side: float in [-1.0, 1.0]:
		var ear := MeshKit.cylinder(head, 0.009, 0.079, 0.145, Vector3(side * 0.104, 0.116, 0), fur, 9)
		ear.scale.z = 0.68
		ear.rotation.z = -side * 0.26
		var inner := MeshKit.cone(head, 0.047, 0.102, Vector3(side * 0.106, 0.118, -0.03), "cheek", 8)
		inner.scale.z = 0.55
		inner.rotation = Vector3(0.17, 0, -side * 0.29)
		var eye := Vector3(side * 0.068, 0.008, -0.123)
		MeshKit.sphere(head, 0.036, eye, "hair_black", Vector3(1, 1.12, 0.57), 12, 6)
		MeshKit.sphere(head, 0.031, eye + Vector3(0, -0.003, -0.008), "iris_green", Vector3(1, 1.06, 0.53), 12, 6)
		MeshKit.sphere(head, 0.025, eye + Vector3(-side * 0.002, 0.004, -0.015), "hair_black", Vector3(1, 1.11, 0.56), 10, 5)
		MeshKit.sphere(head, 0.01, eye + Vector3(0.008, 0.015, -0.028), "eye_white", Vector3.ONE, 7, 4)
		MeshKit.sphere(head, 0.033, Vector3(side * 0.026, -0.041, -0.133), cream, Vector3(1.23, 0.92, 0.77), 10, 5)
		for k in 2:
			var whisker := MeshKit.cylinder(head, 0.0008, 0.0026, 0.093, Vector3(side * 0.093, -0.045 - k * 0.015, -0.145), cream, 4)
			whisker.rotation.z = side * (1.47 + k * 0.23)
	MeshKit.sphere(head, 0.024, Vector3(0, -0.066, -0.119), cream, Vector3(1.32, 0.83, 1.08), 9, 5)
	MeshKit.sphere(head, 0.016, Vector3(0, -0.025, -0.159), "lips", Vector3(1.13, 0.8, 0.57), 8, 5)
	if marks == "tabby":
		for i in [-1, 0, 1]:
			var blaze := MeshKit.sphere(head, 0.015, Vector3(i * 0.039, 0.101, -0.086), stripe, Vector3(0.88, 3.24, 0.77), 8, 4)
			blaze.rotation = Vector3(0.76, 0, -0.31 * i)
	return root


static func _bunny(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var fur := coat_color("bunny", look)
	var light := "white" if fur != "white" else "flour"
	MeshKit.sphere(root, 0.15, Vector3(0, 0.15, 0.03), fur, Vector3(1, 0.95, 1.2), 8, 4)
	MeshKit.sphere(root, 0.095, Vector3(0, 0.25, -0.14), fur, Vector3(1, 1, 1.05), 8, 4)
	for side: float in [-1.0, 1.0]:
		var ear := MeshKit.sphere(root, 0.04, Vector3(side * 0.04, 0.39, -0.12), fur, Vector3(0.7, 2.2, 0.45), 6, 3)
		ear.rotation.z = -side * 0.18
		var inner := MeshKit.sphere(root, 0.026, ear.position + Vector3(0, 0.004, -0.012), "cheek", Vector3(0.6, 2.58, 0.34), 8, 5)
		inner.rotation.z = ear.rotation.z
		MeshKit.sphere(root, 0.016, Vector3(side * 0.05, 0.263, -0.22), "hair_black", Vector3.ONE, 8, 4)
		MeshKit.sphere(root, 0.006, Vector3(side * 0.054, 0.27, -0.233), "eye_white", Vector3.ONE, 6, 3)
		MeshKit.sphere(root, 0.045, Vector3(side * 0.069, 0.036, -0.089), light, Vector3(1, 0.77, 1.65), 8, 4)
	MeshKit.sphere(root, 0.012, Vector3(0, 0.235, -0.244), "lips", Vector3.ONE, 7, 4)
	MeshKit.sphere(root, 0.05, Vector3(0, 0.18, 0.2), "white", Vector3.ONE, 6, 3)
	match str(look.get("marks", "blaze")):
		"blaze":
			MeshKit.sphere(root, 0.03, Vector3(0, 0.29, -0.225), light, Vector3(0.8, 1.6, 0.5), 6, 3)
		"band":
			MeshKit.sphere(root, 0.152, Vector3(0, 0.15, -0.02), light, Vector3(1.02, 0.97, 0.35), 8, 4)
		"spots":
			for p: Vector3 in [Vector3(0.1, 0.22, 0.05), Vector3(-0.09, 0.2, 0.1), Vector3(0.02, 0.28, 0.08)]:
				MeshKit.sphere(root, 0.04, p, light, Vector3(1, 0.6, 1), 6, 3)
	var bow := str(look.get("extra", ""))
	if not bow.is_empty():
		for side: float in [-1.0, 1.0]:
			MeshKit.sphere(root, 0.03, Vector3(side * 0.035, 0.18, -0.21), bow, Vector3(1.3, 0.9, 0.6), 6, 3)
		MeshKit.sphere(root, 0.016, Vector3(0, 0.18, -0.215), bow, Vector3.ONE, 5, 3)
	return root


## At Christmas: a red bow with a little bell, tied behind the neck, where the
## child sees it when the pet trots ahead or lies curled up.
static func _ribbon(root: Node3D, at: Vector3, size: float, cloth: String) -> void:
	var bow := Node3D.new()
	root.add_child(bow)
	bow.position = at
	bow.rotation.x = 0.7
	bow.scale = Vector3.ONE * size
	for side: float in [-1.0, 1.0]:
		var loop := MeshKit.sphere(bow, 0.05, Vector3(side * 0.05, 0.012, 0), cloth, Vector3(1.05, 0.72, 0.5), 9, 5)
		loop.rotation.z = side * 0.34
		var tail := MeshKit.box(bow, Vector3(0.026, 0.085, 0.012), Vector3(side * 0.032, -0.045, 0.012), cloth)
		tail.rotation.z = side * 0.5
	MeshKit.sphere(bow, 0.022, Vector3(0, 0.004, 0.022), "gold", Vector3.ONE, 8, 5)


static func _bird(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var coat := str(look.get("coat", "bluebird"))
	var feathers := coat_color("bird", look)
	var breast: String = {"bluebird": "hair_red", "robin": "cloth_red", "canary": "flower_yellow", "dove": "flour"}.get(coat, feathers)
	MeshKit.sphere(root, 0.07, Vector3(0, 0.08, 0), feathers, Vector3(0.9, 0.9, 1.3), 6, 3)
	MeshKit.sphere(root, 0.05, Vector3(0, 0.075, -0.05), breast, Vector3(0.95, 0.9, 0.8), 6, 3)
	# The pieces that move are marked with their joint (lives/joints.gd).
	MeshKit.sphere(root, 0.051, Vector3(0, 0.14, -0.06), feathers, Vector3.ONE, 10, 5).set_meta(&"joint", &"head")
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.033, 0.15, -0.094)
		MeshKit.sphere(root, 0.011, eye, "hair_black", Vector3.ONE, 8, 4).set_meta(&"joint", &"head")
		MeshKit.sphere(root, 0.004, eye + Vector3(0, 0.004, -0.009), "eye_white", Vector3.ONE, 5, 3).set_meta(&"joint", &"head")
		var wing := MeshKit.sphere(root, 0.044, Vector3(side * 0.046, 0.083, 0.01), "bird_wing" if coat == "bluebird" else feathers, Vector3(0.57, 0.86, 1.6), 8, 4)
		wing.rotation.x = -0.12
		wing.set_meta(&"joint", &"wing_l" if side < 0.0 else &"wing_r")
		var tail := MeshKit.sphere(root, 0.025, Vector3(side * 0.012, 0.091, 0.096), feathers, Vector3(0.73, 0.45, 2.12), 8, 4)
		tail.rotation = Vector3(-0.31, side * 0.2, 0)
	var b := MeshKit.cone(root, 0.015, 0.04, Vector3(0, 0.14, -0.11), "gold", 4)
	b.rotation.x = -PI / 2
	b.set_meta(&"joint", &"head")
	match str(look.get("marks", "none")):
		"bars":
			for side: float in [-1.0, 1.0]:
				MeshKit.box(root, Vector3(0.012, 0.012, 0.07), Vector3(side * 0.064, 0.1, 0.019), "white")
		"crest":
			var crest := MeshKit.cone(root, 0.022, 0.06, Vector3(0, 0.19, -0.04), feathers, 4)
			crest.rotation.x = 0.5
	return root


## The farm models' necks, on the animal's own scale: the middle, how wide, how
## far the ring leans (a pig carries its head low) and how big a bow suits it.
const NECKS := {
	"lamb": [Vector3(0, 0.42, -0.2), 0.12, -0.6, 1.25],
	"puppy": [Vector3(0, 0.333, -0.208), 0.108, -1.0, 1.0],
	"piglet": [Vector3(0, 0.45, -0.44), 0.215, -1.25, 1.9]}


## A small ring at the neck. The farm models are not recoloured, so a collar
## is all that changes.
static func _farm_collar(animal: FarmAnimal, kind: String, color: String, ribbon := "") -> void:
	if color.is_empty() and ribbon.is_empty():
		return
	var neck: Array = NECKS.get(kind, NECKS.lamb)
	var at: Vector3 = neck[0]
	var wide: float = neck[1]
	var holder := Node3D.new()
	holder.name = "Collar"
	animal.add_child(holder)
	var band := MeshKit.cylinder(holder, wide - 0.01, wide, 0.05, at, color if not color.is_empty() else ribbon, 10 if wide < 0.2 else 14)
	band.rotation.x = neck[2]
	MeshKit.sphere(holder, 0.03, at + Vector3(0, -0.08 if wide < 0.2 else -wide - 0.01, -0.06), "gold", Vector3.ONE, 6, 3)
	if not ribbon.is_empty():
		_ribbon(holder, at + Vector3(0, wide - 0.005, 0.05), neck[3], ribbon)
	Style.no_snow(holder, true)
	_one_finish(holder)
	StaticBatch.merge(holder, INF)
