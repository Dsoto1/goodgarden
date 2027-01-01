class_name PetModel
extends RefCounted
## The child's pets, drawn in their chosen look (Pets.look). Each faces -Z like
## AnimalModel. The shape on a card and the one walking beside the child
## use the same geometry. Each has one surface, including its accessories.

const Paint := preload("res://scripts/world/pet_paint.gd")
const Young := preload("res://scripts/world/young_pet.gd")

static var _shapes := {} # kind and look -> its mesh


static func make(kind: String, look := {}, picture := false) -> Node3D:
	if kind == Pets.GUIDE:
		return GuideBird.shape(look)
	# Shaping one takes a browser 10 to 30 ms. The birds of the valley, and a
	# pet on its page, in its pen and beside the child, share one mesh.
	var key := " ".join([kind, look.get("coat", ""), look.get("marks", ""), look.get("extra", ""), look.get("ribbon", "")])
	if kind in Young.PARENTS:
		return Young.build(kind, look, key, picture)
	if not _shapes.has(key):
		if _shapes.size() >= 24: # a child trying on every coat and collar
			_shapes.clear()
		_shapes[key] = _shape(kind, look)
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Batched"
	body.mesh = _shapes[key]
	body.material_override = Paint.finish()
	if kind == "cat":
		body.add_to_group(DrawAhead.BY_LAMP)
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


static func coat_color(kind: String, look: Dictionary) -> String:
	var options := Pets.choices(kind, "coat")
	var default := str(options[0][0]) if not options.is_empty() else ""
	return str(Pets.COATS.get(str(look.get("coat", default)), "cloth_gold"))


## The cat's question-mark tail, from the root to the tip.
const CAT_TAIL := [Vector3(0, 0.196, 0.186), Vector3(0.014, 0.226, 0.254), Vector3(0.035, 0.275, 0.3),
	Vector3(0.061, 0.34, 0.327), Vector3(0.093, 0.404, 0.32), Vector3(0.129, 0.444, 0.294), Vector3(0.17, 0.439, 0.26)]


## Rounded head and haunches, tapered ears, a question-mark tail. Ring
## segments follow the tail bend so stripes never float above the fur.
static func _cat(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var fur := coat_color("cat", look)
	var tint := Paint.coat("cat", look)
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
		var ring := stripe if marks == "tabby" and i % 2 else fur
		var radius := 0.034 + 0.008 * sin(i * 0.56)
		var link := MeshKit.cylinder(root, radius, radius, start.distance_to(end), (end + start) * 0.5, ring, 7)
		link.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
		MeshKit.sphere(root, radius, end, ring, Vector3.ONE, 7, 3)
	var neck := str(look.get("extra", ""))
	if not neck.is_empty():
		var band := MeshKit.cylinder(root, 0.137, 0.132, 0.044, Vector3(0, 0.232, -0.143), neck, 16)
		band.rotation.x = -0.57
		MeshKit.sphere(root, 0.029, Vector3(0, 0.144, -0.256), "gold", Vector3.ONE, 10, 5)
		MeshKit.sphere(root, 0.006, Vector3(0, 0.136, -0.284), "hair_dark", Vector3.ONE, 6, 3)
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.32, -0.203)
	head.rotation = Vector3(0.2, 0.0, -0.09)
	MeshKit.sphere(head, 0.15, Vector3.ZERO, fur, Vector3(1.12, 0.96, 0.94), 18, 9)
	Paint.lock(head, Vector3(0.019, 0.122, -0.046), Vector3(0.03, 0.039, 0.026), Vector3(0.58, 0, 1.94), tint)
	Paint.lock(head, Vector3(-0.013, 0.13, -0.031), Vector3(0.027, 0.031, 0.026), Vector3(0.65, 0, 2.19), tint.lightened(0.06))
	for side: float in [-1.0, 1.0]:
		var ear := MeshKit.cylinder(head, 0.009, 0.079, 0.145, Vector3(side * 0.104, 0.116, 0), fur, 9)
		ear.scale.z = 0.68
		ear.rotation.z = -side * 0.26
		var inner := MeshKit.cone(head, 0.047, 0.102, Vector3(side * 0.106, 0.118, -0.03), "cheek", 8)
		inner.scale.z = 0.55
		inner.rotation = Vector3(0.17, 0, -side * 0.29)
		Paint.eye(head, Vector3(side * 0.068, 0.008, -0.123), 0.039, side, 0.32, true)
		Paint.lock(head, Vector3(side * 0.128, -0.036, -0.045), Vector3(0.036, 0.046, 0.051), Vector3(0, 0, side * 0.68), tint.lightened(0.11), Paint.SHORT)
		Paint.lock(head, Vector3(side * 0.108, -0.066, -0.046), Vector3(0.039, 0.04, 0.046), Vector3(0, 0, side * 0.78), tint.lightened(0.14), Paint.SHORT)
		Paint.puff(head, Vector3(side * 0.026, -0.041, -0.133), Vector3(0.042, 0.031, 0.028), Paint.CREAM)
		for k in 2:
			var whisker := MeshKit.cylinder(head, 0.0008, 0.0026, 0.093, Vector3(side * 0.093, -0.045 - k * 0.015, -0.145), cream, 4)
			whisker.rotation.z = side * (1.47 + k * 0.23)
	MeshKit.sphere(head, 0.024, Vector3(0, -0.066, -0.119), cream, Vector3(1.32, 0.83, 1.08), 9, 5)
	MeshKit.sphere(head, 0.019, Vector3(0, -0.061, -0.142), "hair_brown", Vector3(1.08, 1.02, 0.44), 9, 5)
	MeshKit.sphere(head, 0.014, Vector3(0, -0.072, -0.147), "cheek", Vector3(1, 0.65, 0.42), 8, 5)
	Paint.puff(head, Vector3(0, -0.025, -0.159), Vector3(0.019, 0.013, 0.012), Color("cb6960"), Paint.NOSE)
	if marks == "tabby":
		for i in [-1, 0, 1]:
			var blaze := MeshKit.sphere(head, 0.014, Vector3(i * 0.036, 0.093, -0.095), stripe, Vector3(0.88, 3.07, 0.62), 8, 4)
			blaze.rotation = Vector3(0.76, 0, -0.31 * i)
	Paint.dye(root, fur, tint, Paint.SHORT)
	return root


static func _bunny(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var fur := coat_color("bunny", look)
	var tint := Paint.coat("bunny", look)
	var light := "white" if fur != "white" else "flour"
	MeshKit.sphere(root, 0.15, Vector3(0, 0.15, 0.03), fur, Vector3(1, 0.95, 1.2), 14, 7)
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.255, -0.143)
	head.rotation = Vector3(0.18, 0, 0.14)
	MeshKit.sphere(head, 0.12, Vector3.ZERO, fur, Vector3(1.1, 0.99, 0.97), 16, 8)
	for side: float in [-1.0, 1.0]:
		var ear := Paint.puff(head, Vector3(side * 0.058, 0.151, 0.018), Vector3(0.043, 0.12, 0.029), tint, Paint.SHORT, 10, 6)
		ear.rotation = Vector3(0.13, 0, -side * (0.48 if side < 0 else 0.21))
		var inner := Paint.puff(head, ear.position + Vector3(0, 0.005, -0.017), Vector3(0.027, 0.096, 0.016), Paint.ROSE)
		inner.rotation = ear.rotation
		Paint.eye(head, Vector3(side * 0.061, 0.006, -0.101), 0.027, side)
		Paint.puff(head, Vector3(side * 0.027, -0.035, -0.102), Vector3(0.043, 0.034, 0.029), Paint.CREAM)
		Paint.puff(head, Vector3(side * 0.081, -0.038, -0.076), Vector3(0.023, 0.011, 0.011), Paint.ROSE, Paint.SHORT, 7, 3).rotation.y = -side * 0.55
		Paint.puff(root, Vector3(side * 0.093, 0.113, -0.068), Vector3(0.055, 0.093, 0.074), tint).rotation.x = 0.45
		MeshKit.sphere(root, 0.045, Vector3(side * 0.069, 0.036, -0.101), light, Vector3(1, 0.77, 1.65), 9, 4)
	Paint.puff(head, Vector3(0, -0.021, -0.129), Vector3(0.016, 0.011, 0.009), Color("cc7168"), Paint.NOSE)
	Paint.puff(head, Vector3(0, -0.061, -0.105), Vector3(0.021, 0.019, 0.013), Paint.MOUTH, 0)
	Paint.puff(head, Vector3(0, -0.069, -0.113), Vector3(0.014, 0.01, 0.007), Paint.ROSE, 0, 7, 3)
	Paint.puff(root, Vector3(0, 0.18, 0.2), Vector3.ONE * 0.058, Paint.CREAM, Paint.WOOL)
	match str(look.get("marks", "blaze")):
		"blaze":
			MeshKit.sphere(head, 0.03, Vector3(0, 0.039, -0.099), light, Vector3(0.75, 1.83, 0.54), 9, 4).rotation.x = 0.38
		"band":
			MeshKit.sphere(root, 0.152, Vector3(0, 0.15, -0.02), light, Vector3(1.02, 0.97, 0.35), 14, 7)
		"spots":
			for p: Vector3 in [Vector3(0.1, 0.22, 0.05), Vector3(-0.09, 0.2, 0.1), Vector3(0.02, 0.28, 0.08)]:
				MeshKit.sphere(root, 0.04, p, light, Vector3(1, 0.6, 1), 6, 3)
	Paint.dye(root, fur, tint, Paint.SHORT)
	var bow := str(look.get("extra", ""))
	if not bow.is_empty():
		for side: float in [-1.0, 1.0]:
			MeshKit.sphere(head, 0.026, Vector3(0.061 + side * 0.028, 0.111, -0.032), bow, Vector3(1.22, 0.82, 0.6), 10, 5).rotation.z = side * 0.38
		MeshKit.sphere(head, 0.015, Vector3(0.061, 0.111, -0.05), "gold", Vector3.ONE, 8, 4)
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
	var feathers := Paint.coat("bird", look)
	var marks := str(look.get("marks", "none"))
	var breast: Color = {"bluebird": Color("f7ae68"), "robin": Color("ef6639"), "canary": Color("ffe489"), "dove": Paint.CREAM}[coat]
	Paint.puff(root, Vector3(0, 0.08, 0), Vector3(0.066, 0.065, 0.096), feathers, Paint.DOWN, 12, 6)
	Paint.puff(root, Vector3(0, 0.079, -0.054), Vector3(0.06, 0.059, 0.059), breast, Paint.DOWN, 10, 5)
	Paint.puff(root, Vector3(0, 0.043, -0.036), Vector3(0.056, 0.029, 0.063), Paint.CREAM, Paint.DOWN)
	Paint.songbird(root, Vector3(0, 0.147, -0.059), feathers, marks == "crest")
	for side: float in [-1.0, 1.0]:
		var tail := Paint.puff(root, Vector3(side * 0.012, 0.091, 0.096), Vector3(0.018, 0.011, 0.056), feathers, Paint.DOWN, 7, 3)
		tail.rotation = Vector3(-0.31, side * 0.2, 0)
		var joint := &"wing_l" if side < 0.0 else &"wing_r"
		for j in 2:
			var wing := Paint.puff(root, Vector3(side * (0.052 + 0.004 * j), 0.085 + j * 0.012, 0.011 + 0.008 * j), Vector3(0.026 - j * 0.005, 0.038 - 0.012 * j, 0.076 - 0.008 * j), feathers.darkened(0.2 - 0.14 * j), Paint.DOWN, 8, 3)
			wing.rotation.x = -0.18
			wing.set_meta(&"joint", joint)
		if marks == "bars":
			var bar := Paint.puff(root, Vector3(side * 0.076, 0.091, 0.009), Vector3(0.005, 0.007, 0.049), Paint.CREAM, Paint.DOWN, 7, 3)
			bar.rotation.x = -0.18
			bar.set_meta(&"joint", joint)
	return root
