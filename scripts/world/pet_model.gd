class_name PetModel
extends RefCounted
## The child's pets, drawn in their chosen look (Pets.look). Each faces -Z like
## AnimalModel. The cat, bunny and bird are a few primitives merged into one
## mesh per material, so a coat, a marking or a collar costs no extra draws.
## The lamb, puppy and piglet are the young of the farm models (Quaternius,
## CC0), smaller and not recoloured; a collar is a small ring at the neck.

## Young sizes for the farm models, against their grown-up scale.
const YOUNG := {"lamb": ["lamb", 1.0], "puppy": ["dog", 0.72], "piglet": ["pig", 0.62]}


static func make(kind: String, look := {}) -> Node3D:
	var root: Node3D
	match kind:
		"cat":
			root = _cat(look)
		"bunny":
			root = _bunny(look)
		"bird":
			root = _bird(look)
		_:
			var young: Array = YOUNG.get(kind, ["lamb", 1.0])
			var animal := FarmAnimal.make(str(young[0]))
			animal.scale = Vector3.ONE * float(young[1])
			Style.no_snow(animal, true)
			_farm_collar(animal, kind, str(look.get("extra", "")), str(look.get("ribbon", "")))
			return animal
	if look.has("ribbon"):
		var at: Array = {"cat": [Vector3(0, 0.285, -0.115), 1.0], "bunny": [Vector3(0, 0.3, -0.05), 1.0], "bird": [Vector3(0, 0.142, -0.004), 0.5]}[kind]
		_ribbon(root, at[0], at[1], look.ribbon)
	Style.no_snow(root, true)
	_one_finish(root)
	StaticBatch.merge(root, INF)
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


static func _cat(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var fur := coat_color("cat", look)
	var marks := str(look.get("marks", "none"))
	var light := "white" if fur != "cloth_cream" else "flour"
	MeshKit.sphere(root, 0.16, Vector3(0, 0.16, 0), fur, Vector3(0.9, 0.7, 1.6), 8, 4)
	MeshKit.sphere(root, 0.11, Vector3(0, 0.25, -0.22), fur, Vector3.ONE, 8, 4)
	for side: float in [-0.06, 0.06]:
		MeshKit.cone(root, 0.04, 0.08, Vector3(side, 0.36, -0.22), fur, 4)
		MeshKit.sphere(root, 0.014, Vector3(side * 0.62, 0.27, -0.32), "dark", Vector3.ONE, 5, 3)
	var tail := MeshKit.cylinder(root, 0.025, 0.03, 0.3, Vector3(0, 0.22, 0.3), fur, 5)
	tail.rotation.x = 0.9
	match marks:
		"socks":
			for x: float in [-0.08, 0.08]:
				for z: float in [-0.14, 0.16]:
					# Tall enough to reach her body, or they look like four pebbles.
					MeshKit.sphere(root, 0.045, Vector3(x, 0.055, z), light, Vector3(1, 1.25, 1.2), 6, 3)
		"bib":
			MeshKit.sphere(root, 0.09, Vector3(0, 0.17, -0.2), light, Vector3(0.9, 1.1, 0.6), 7, 4)
		"tabby":
			for k in 3:
				MeshKit.box(root, Vector3(0.3, 0.035, 0.04), Vector3(0, 0.22 + 0.006 * k, -0.06 + k * 0.1), "hair_brown" if fur != "hair_brown" else "hair_black")
	var collar := str(look.get("extra", ""))
	if not collar.is_empty():
		var band := MeshKit.cylinder(root, 0.088, 0.095, 0.04, Vector3(0, 0.2, -0.17), collar, 10)
		band.rotation.x = -0.5
		MeshKit.sphere(root, 0.024, Vector3(0, 0.15, -0.24), "gold", Vector3.ONE, 6, 3)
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
		MeshKit.sphere(root, 0.013, Vector3(side * 0.05, 0.27, -0.22), "dark", Vector3.ONE, 5, 3)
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
	MeshKit.sphere(root, 0.045, Vector3(0, 0.14, -0.06), feathers, Vector3.ONE, 6, 3)
	for side: float in [-1.0, 1.0]:
		MeshKit.sphere(root, 0.008, Vector3(side * 0.028, 0.15, -0.092), "dark", Vector3.ONE, 5, 3)
	var b := MeshKit.cone(root, 0.015, 0.04, Vector3(0, 0.14, -0.11), "gold", 4)
	b.rotation.x = -PI / 2
	match str(look.get("marks", "none")):
		"bars":
			for side: float in [-1.0, 1.0]:
				MeshKit.box(root, Vector3(0.012, 0.012, 0.07), Vector3(side * 0.06, 0.1, 0.02), "white")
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
