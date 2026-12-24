extends RefCounted
## Hand-finished details on the chest bone. The moving parts of a garment
## (skirt, apron, sleeves, vest and boots) live on the skinned BodyMesh.
## Sizes here are metres, relative to the chest pivot, with -Z forward.

const SIDES := [-1.0, 1.0]


static func dress(look: Dictionary, chest: Node3D) -> void:
	var outfit: String = look.get("outfit", "")
	var clothes := Node3D.new()
	var width: float = look.get("build", 1.0)
	clothes.scale = Vector3(width, 1, width)
	chest.add_child(clothes)
	if look.has("gender"):
		_child(clothes, look)
		return
	if look.has("apron") and look.get("shirt") != "monk_brown":
		_straps(clothes, look.apron)
		if look.apron != "leather":
			_bow(clothes, look.apron)
	if _neighbour(clothes, look.get("person", "")):
		return
	match outfit:
		"explorer":
			_kerchief(clothes, "roof_red")
			_buttons(clothes, 0.0, -0.148, "leather", 2)
		"gardener", "farmer", "merchant":
			_collar(clothes, "cloth_cream" if outfit != "merchant" else "cloth_purple")
			if outfit == "gardener":
				_daisy(clothes, Vector3(0, 0.111, -0.155))
				_gardener(clothes)
			elif outfit == "merchant":
				_ribbons(clothes, false)
			else:
				_pin(clothes, Vector3(0, 0.114, -0.159), "cloth_red")
				_grain(clothes)
		"baker":
			_kerchief(clothes, "roof_red")
			_baker(clothes)
		"carpenter":
			_tools(clothes)
		"captain":
			_captain(clothes)
		"angler":
			_kerchief(clothes, "cloth_gold")
			_angler(clothes)
		"shepherd":
			_fleece(clothes)
			_bedroll(clothes, "pine")
		"shawl":
			_river_shawl(clothes)
		_:
			if look.get("shirt") == "monk_brown":
				_shawl(clothes, "leather", "cloth_brown")
				_rope(clothes)
				if outfit == "scribe":
					_scribe(clothes)
			elif not look.has("apron"):
				_buttons(clothes, 0.0, -0.145, "leather", 2)


## These small, raised pieces ride with the chest and bake into a single
## mesh with the bag. The colourful panels below them bend with the body.
static func _child(parent: Node3D, look: Dictionary) -> void:
	var fabric: String = look.get("pants", "cloth_blue")
	match look.get("outfit", "explorer"):
		"explorer":
			var season := CharacterModel.accessory_season() if look.get("own_clothes", false) else ""
			_kerchief(parent, {"Summer":"cloth_green", "Winter":"cloth_purple", "Rain":"cloth_gold", "Autumn":"hair_red"}.get(season, "roof_red"))
			_buttons(parent, 0, -0.145, "leather", 2)
			# A little enamel compass on the scarf, its red needle north.
			_pad(parent, Vector3(0, 0.121, -0.183), Vector3(0.036, 0.036, 0.011), "gold")
			_pad(parent, Vector3(0, 0.121, -0.191), Vector3(0.029, 0.029, 0.008), "enamel_dark")
			for side: float in SIDES:
				var tip := Vector3(side * 0.007, 0.121 + side * 0.011, -0.2)
				_pad(parent, tip, Vector3(0.008, 0.016, 0.005), "roof_red" if side > 0 else "white", -0.56)
		"overalls":
			_braces(parent, fabric, false)
			_seed_pocket(parent, fabric)
		"dress":
			_braces(parent, look.get("skirt", fabric), true)
			_collar(parent, "cloth_cream")
			_daisy(parent, Vector3(0, 0.113, -0.157))
			_buttons(parent, 0, -0.157, "gold", 2)
			if not look.has("backpack"):
				_bow(parent, look.shirt)
		"play":
			_sunrise(parent)


static func _braces(parent: Node3D, color: String, pinafore: bool) -> void:
	# Keep both clasps visible beside the leather backpack straps.
	for side: float in SIDES:
		var x := side * 0.076
		var h := 0.065 if pinafore else 0.041
		var path := [
			Vector3(x, 0.083, 0.136), Vector3(x, 0.162, 0.107),
			Vector3(x, 0.211, 0.048), Vector3(x, 0.214, -0.047),
			Vector3(x, 0.185, -0.094), Vector3(x, 0.125, -0.129),
			Vector3(x, h, -0.151),
		]
		_strap(parent, path, 0.05, color)
		_pad(parent, Vector3(x, h, -0.152), Vector3(0.025, 0.021, 0.008), color)
		_pad(parent, Vector3(x, h, -0.16), Vector3(0.017, 0.017, 0.007), "leather")
		_pad(parent, Vector3(x, h + 0.002, -0.165), Vector3(0.014, 0.014, 0.007), "gold")


static func _seed_pocket(parent: Node3D, fabric: String) -> void:
	# A sprout peeks over the turned lip of a rounded patch pocket.
	_seam(parent, Vector3(0, -0.054, -0.163), Vector3(0, -0.005, -0.166), 0.005, "pine")
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.024, -0.01 + side * 0.011, -0.167),
			Vector3(0.033, 0.016, 0.008), "leaf" if side > 0 else "leaf_light", side * 0.58)
	var edge := "felt_blue" if fabric == "cloth_blue" else "leather"
	_pad(parent, Vector3(0, -0.081, -0.154), Vector3(0.084, 0.057, 0.014), edge)
	_pad(parent, Vector3(0, -0.079, -0.163), Vector3(0.079, 0.052, 0.012), fabric)
	MeshKit.box(parent, Vector3(0.165, 0.027, 0.022), Vector3(0, -0.05, -0.167), edge)
	for k in 6:
		MeshKit.box(parent, Vector3(0.014, 0.005, 0.005), Vector3(0.026 * (k - 2.5), -0.054, -0.178), "cloth_cream")


static func _sunrise(parent: Node3D) -> void:
	# A little stitched view of the hills at sunrise.
	var at := Vector3(0, 0.024, -0.149)
	_pad(parent, at, Vector3(0.095, 0.095, 0.017), "cloth_cream")
	_pad(parent, at + Vector3.FORWARD * 0.006, Vector3(0.082, 0.082, 0.017), "enamel_dark")
	_pad(parent, at + Vector3(0, 0.013, -0.023), Vector3(0.032, 0.032, 0.008), "glass_gold")
	for i in 5:
		var a := i * PI * 0.25
		_pad(parent, at + Vector3(0.052 * cos(a), 0.013 + 0.044 * sin(a), -0.022),
			Vector3(0.012, 0.004, 0.004), "cloth_gold", a)
	for side: float in SIDES:
		_pad(parent, at + Vector3(0.022 * side, -0.036, -0.032 + side * 0.004),
			Vector3(0.055, 0.026, 0.008), "leaf" if side > 0 else "leaf_light", side * 0.34)


## Each side runs continuously over a shoulder, ending in a brass stud.
static func _straps(parent: Node3D, color: String) -> void:
	for side: float in SIDES:
		var x := side * 0.086
		var path := [
			Vector3(x, -0.209, 0.112), Vector3(x, 0.09, 0.119),
			Vector3(x, 0.19, 0.089), Vector3(x, 0.211, 0.035),
			Vector3(x, 0.208, -0.048), Vector3(x, 0.19, -0.093),
			Vector3(x, 0.116, -0.133), Vector3(x, 0.032, -0.151),
		]
		_strap(parent, path, 0.042, color)
		_pad(parent, Vector3(x, 0.029, -0.161), Vector3(0.014, 0.014, 0.008), "gold")


static func _strap(parent: Node3D, path: Array, width: float, color: String) -> void:
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var strap := MeshKit.box(parent, Vector3(width, a.distance_to(b) + 0.006, 0.014), (a + b) * 0.5, color)
		strap.rotation.x = atan2(b.z - a.z, b.y - a.y)


static func _bow(parent: Node3D, color: String) -> void:
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.048, -0.198, 0.158), Vector3(0.049, 0.026, 0.018), color, side * 0.24)
		var tail := _pad(parent, Vector3(side * 0.031, -0.265, 0.18), Vector3(0.019, 0.074, 0.013), color, side * 0.46)
		tail.rotation.x = -0.22
	_pad(parent, Vector3(0, -0.207, 0.17), Vector3(0.028, 0.028, 0.022), color)


static func _kerchief(parent: Node3D, color: String) -> void:
	_pad(parent, Vector3(0, 0.198, 0), Vector3(0.162, 0.046, 0.128), color)
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.064, 0.157, -0.097), Vector3(0.098, 0.033, 0.045), color, side * 0.42)
		_pad(parent, Vector3(side * 0.023, 0.084, -0.154), Vector3(0.024, 0.06, 0.016), color, side * 0.46)
	_pad(parent, Vector3(0, 0.121, -0.157), Vector3(0.036, 0.033, 0.024), color)
	_pad(parent, Vector3(0, 0.12, -0.18), Vector3(0.014, 0.014, 0.008), "gold")


static func _collar(parent: Node3D, color: String) -> void:
	for side: float in SIDES:
		var flap := _pad(parent, Vector3(side * 0.068, 0.161, -0.101), Vector3(0.09, 0.066, 0.032), color, side * 0.4)
		flap.rotation.x = 0.56
		flap.rotation.y = -side * 0.31


static func _shawl(parent: Node3D, color: String, edge: String) -> void:
	_pad(parent, Vector3(0, 0.185, 0.027), Vector3(0.224, 0.052, 0.139), color)
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.111, 0.136, -0.081), Vector3(0.139, 0.058, 0.068), color, side * 0.44)
		_seam(parent, Vector3(0, 0.065, -0.161), Vector3(side * 0.118, 0.107, -0.146), 0.01, edge)
		_seam(parent, Vector3(side * 0.118, 0.107, -0.146), Vector3(side * 0.205, 0.147, -0.118), 0.01, edge)


static func _rope(parent: Node3D) -> void:
	for side: float in SIDES:
		_pad(parent, Vector3(0, -0.221 + side * 0.013, 0), Vector3(0.217, 0.024, 0.157), "cloth_tan")
	_seam(parent, Vector3(0.072, -0.228, -0.134), Vector3(0.098, -0.398, -0.189), 0.013, "cloth_cream")
	_seam(parent, Vector3(0.072, -0.228, -0.134), Vector3(0.045, -0.333, -0.189), 0.013, "cloth_cream")
	_pad(parent, Vector3(0.072, -0.229, -0.148), Vector3(0.036, 0.029, 0.034), "cloth_cream")


static func _tools(parent: Node3D) -> void:
	# Reinforced bib, a brass-capped rule and the carpenter's red pencil.
	for side: float in SIDES:
		var x := side * 0.09
		_seam(parent, Vector3(x, 0.052, -0.152), Vector3(x, 0.127, -0.139), 0.006, "cloth_tan")
		_seam(parent, Vector3(x, 0.024, -0.151), Vector3(x, -0.141, -0.134), 0.005, "cloth_tan")
		_seam(parent, Vector3(x, 0.057, 0.125), Vector3(0, -0.03, 0.141), 0.012, "leather")
		_seam(parent, Vector3(x, -0.112, 0.125), Vector3(0, -0.03, 0.141), 0.012, "leather")
	_pad(parent, Vector3(0, -0.03, 0.144), Vector3(0.019, 0.019, 0.008), "gold")
	var ruler := MeshKit.box(parent, Vector3(0.041, 0.175, 0.014), Vector3(-0.034, -0.001, -0.166), "wood_light")
	ruler.rotation.z = 0.19
	MeshKit.box(ruler, Vector3(0.045, 0.018, 0.018), Vector3(0, 0.079, 0), "gold")
	for i in 5:
		MeshKit.box(ruler, Vector3(0.013 if i % 2 else 0.021, 0.005, 0.007), Vector3(0.011, i * 0.019, -0.008), "leather")
	var pencil := MeshKit.cylinder(parent, 0.013, 0.013, 0.118, Vector3(0.029, -0.018, -0.166), "roof_red")
	pencil.rotation.z = -0.16
	MeshKit.cone(pencil, 0.014, 0.033, Vector3.UP * 0.074, "cloth_tan")
	MeshKit.cone(pencil, 0.006, 0.015, Vector3.UP * 0.086, "dark")
	_pocket(parent, "cloth_brown", "cloth_tan")
	_running_stitch(parent, -0.119, "cloth_tan")
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.06, -0.045, -0.188), Vector3(0.009, 0.009, 0.005), "gold")
	# The loop at his belt keeps a mallet within reach.
	var tool := MeshKit.cylinder(parent, 0.017, 0.021, 0.207, Vector3(0.151, -0.261, -0.129), "wood_light", 8)
	tool.rotation = Vector3(0.19, -0.37, 0.11)
	MeshKit.box(tool, Vector3(0.118, 0.063, 0.049), Vector3(0, 0.101, 0), "wood_dark")
	MeshKit.cylinder(tool, 0.028, 0.028, 0.039, Vector3(0, 0.033, 0), "leather", 10)
	MeshKit.box(tool, Vector3(0.047, 0.035, 0.054), Vector3(0, 0.033, 0.03), "leather")
	_pad(tool, Vector3(0, 0.032, -0.025), Vector3(0.009, 0.009, 0.005), "gold")


static func _pocket(parent: Node3D, color: String, edge: String) -> void:
	MeshKit.box(parent, Vector3(0.152, 0.088, 0.029), Vector3(0, -0.088, -0.166), color)
	MeshKit.box(parent, Vector3(0.157, 0.017, 0.032), Vector3(0, -0.046, -0.169), edge)


static func _pin(parent: Node3D, at: Vector3, gem: String) -> void:
	_pad(parent, at, Vector3(0.034, 0.034, 0.016), "gold")
	_pad(parent, at + Vector3(0, 0, -0.012), Vector3(0.02, 0.02, 0.013), gem)


static func _daisy(parent: Node3D, at: Vector3) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		_pad(parent, at + Vector3(cos(a), sin(a), 0) * 0.029, Vector3(0.021, 0.014, 0.012), "flower_white", a)
	_pad(parent, at + Vector3(0, 0, -0.013), Vector3(0.02, 0.02, 0.014), "gold")


static func _sprig(parent: Node3D) -> void:
	_seam(parent, Vector3(0, -0.1, -0.164), Vector3(0, -0.041, -0.166), 0.006, "pine")
	for side: float in SIDES:
		_pad(parent, Vector3(side * 0.029, -0.042 + side * 0.013, -0.166), Vector3(0.043, 0.021, 0.009), "pine", side * 0.67)


static func _buttons(parent: Node3D, x: float, z: float, color: String, count: int) -> void:
	for i in count:
		_pad(parent, Vector3(x, -0.005 - i * 0.067, z + i * i * 0.005), Vector3(0.014, 0.014, 0.009), color)


static func _pad(parent: Node3D, at: Vector3, size: Vector3, color: String, angle := 0.0) -> MeshInstance3D:
	var part := MeshKit.sphere(parent, 1, at, color, size, 9, 5)
	part.rotation.z = angle
	return part


static func _seam(parent: Node3D, a: Vector3, b: Vector3, r: float, color: String) -> void:
	var segment := MeshKit.cylinder(parent, r, r, a.distance_to(b), (a + b) * 0.5, color, 7)
	segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


## Sam brings his letter; neighbours along the roads carry little clues
## to their trades. Leave the left lapel free for the child's real flowers.
static func _neighbour(p: Node3D, person: String) -> bool:
	match person:
		"sam":
			_collar(p, "cloth_cream")
			_satchel(p)
		"market_basket":
			_collar(p, "cloth_cream")
			_berries(p)
		"market_joiner":
			_kerchief(p, "cloth_blue")
			_buttons(p, 0, -0.148, "gold", 3)
		"market_granny":
			_shawl(p, "cloth_purple", "cloth_cream")
			_daisy(p, Vector3(0, 0.069, -0.17))
			_buttons(p, 0, -0.145, "gold", 3)
		"woodcutter":
			_straps(p, "leather")
			_kerchief(p, "pine")
			_kindling(p)
		"drover":
			_kerchief(p, "cloth_red")
			_buttons(p, 0, -0.145, "cloth_tan", 3)
			_bedroll(p, "cloth_gold")
		"pedlar":
			_collar(p, "cloth_red")
			_ribbons(p, true)
		"pilgrim":
			_shawl(p, "monk_brown", "cloth_tan")
			_cross(p)
			_bedroll(p, "cloth_blue")
		"keeper":
			_kerchief(p, "felt_blue")
			_buttons(p, 0, -0.145, "gold", 3)
			_bird(p, Vector3(0.09, 0.037, -0.138))
		"deckhand", "rigger":
			var sailor := person == "deckhand"
			_kerchief(p, "roof_red" if sailor else "felt_blue")
			for side: float in SIDES:
				var corner := Vector3(side * 0.155, 0.173, -0.098)
				for edge: float in [0.0, 0.026]:
					var tip := Vector3(0, 0.013 - edge, -0.151)
					var mid := Vector3(side * 0.09, 0.091 - edge, -0.145)
					_seam(p, tip, mid, 0.008, "cloth_cream")
					_seam(p, mid, corner - Vector3.UP * edge, 0.008, "cloth_cream")
			_buttons(p, 0, -0.151, "gold", 3)
			if sailor:
				_bird(p, Vector3(0.09, 0.016, -0.14))
			else:
				_rope(p)
		"fieldhand":
			_kerchief(p, "pine")
			_pocket(p, "felt_blue", "cloth_tan")
			_wheat(p, Vector3(0, -0.043, -0.181), -0.24)
		"copyist", "novice", "cantor":
			_shawl(p, "leather", "cloth_tan" if person != "cantor" else "cloth_gold")
			_rope(p)
			if person == "copyist":
				_scribe(p)
			elif person == "cantor":
				_cross(p)
			else:
				_sprig(p)
				_pocket(p, "leather", "cloth_tan")
		_:
			return false
	return true


## A wax-sealed envelope peeks from the flap of Sam's post bag.
static func _satchel(p: Node3D) -> void:
	var path := [
		Vector3(-0.137, 0.177, -0.073), Vector3(-0.064, 0.089, -0.141),
		Vector3(0, -0.012, -0.15), Vector3(0.083, -0.112, -0.123),
		Vector3(0.138, -0.152, -0.072), Vector3(0.168, -0.147, 0.02),
		Vector3(0.094, -0.102, 0.117), Vector3(-0.073, 0.102, 0.127),
		Vector3(-0.137, 0.177, 0.078), Vector3(-0.142, 0.2, 0),
		Vector3(-0.137, 0.177, -0.073),
	]
	for i in path.size() - 1:
		_seam(p, path[i], path[i + 1], 0.017, "leather")
	var bag := MeshKit.box(p, Vector3(0.19, 0.156, 0.078), Vector3(0.09, -0.149, -0.141), "leather", false, -0.46)
	bag.rotation.z = -0.09
	var note := MeshKit.box(bag, Vector3(0.145, 0.104, 0.009), Vector3(0, 0.071, -0.025), "flour")
	note.rotation.z = -0.17
	for side: float in SIDES:
		_seam(note, Vector3(side * 0.072, 0.05, -0.005), Vector3(0, 0.008, -0.005), 0.003, "cloth_tan")
	_pad(note, Vector3(0, 0.013, -0.009), Vector3(0.016, 0.016, 0.005), "roof_red")
	# Sam draws maps and book covers. Keep the wet brush clear of the post.
	var brush := MeshKit.cylinder(bag, 0.008, 0.006, 0.126, Vector3(0.077, 0.097, 0.005), "wood_light", 7)
	brush.rotation.z = -0.23
	MeshKit.cylinder(brush, 0.012, 0.01, 0.026, Vector3.UP * 0.061, "gold", 7)
	_pad(brush, Vector3.UP * 0.087, Vector3(0.013, 0.023, 0.013), "enamel")
	MeshKit.box(bag, Vector3(0.201, 0.067, 0.024), Vector3(0, 0.036, -0.041), "cloth_brown")
	_pin(bag, Vector3(0, 0, -0.057), "leather")


## Garden cuttings, a farmer's wheat and the scored loaf on the bakery
## sign. The ear of wheat repeats on both ends of the journey.
static func _gardener(p: Node3D) -> void:
	_sprig(p)
	_pocket(p, "pine", "leaf")
	_running_stitch(p, -0.077, "cloth_cream")
	_pad(p, Vector3(0, -0.104, -0.183), Vector3(0.015, 0.014, 0.006), "gold")
	for s: float in SIDES:
		_pad(p, Vector3(s * 0.016, -0.095, -0.183), Vector3(0.014, 0.009, 0.004), "cloth_cream", s * 0.5)


static func _berries(p: Node3D) -> void:
	for s: float in SIDES:
		_seam(p, Vector3(0, 0.025, -0.17), Vector3(s * 0.033, -0.046, -0.17), 0.005, "pine")
		_pad(p, Vector3(s * 0.043, 0.014, -0.17), Vector3(0.048, 0.017, 0.009), "leaf", -s * 0.31)
		_pad(p, Vector3(s * 0.035, -0.071, -0.17), Vector3(0.032, 0.033, 0.012), "roof_red")
		_pad(p, Vector3(s * 0.035 - 0.012, -0.057, -0.182), Vector3(0.009, 0.009, 0.004), "flower_pink")


static func _wheat(p: Node3D, at: Vector3, lean: float) -> void:
	var sprig := Node3D.new()
	sprig.position = at
	sprig.rotation.z = lean
	p.add_child(sprig)
	_seam(sprig, Vector3.ZERO, Vector3.UP * 0.093, 0.005, "wood_light")
	for i in 5:
		var s := 1 if i % 2 else -1
		_pad(sprig, Vector3(0.009 * s, 0.049 + i * 0.013, -0.004), Vector3(0.009, 0.019, 0.006),
			"cloth_gold" if i % 2 else "gold", -s * 0.62)
	_pad(sprig, Vector3(0, 0.115, -0.004), Vector3(0.009, 0.017, 0.005), "gold")


static func _grain(p: Node3D) -> void:
	_pocket(p, "cloth_green", "pine")
	for i in 3:
		var s := i - 1
		_wheat(p, Vector3(0.026 * s, -0.068 - absf(s) * 0.026, -0.167), -s * 0.42)
	_running_stitch(p, -0.101, "cloth_cream")


static func _baker(p: Node3D) -> void:
	for s: float in SIDES:
		var x := s * 0.086
		_seam(p, Vector3(x, 0.05, -0.159), Vector3(x, 0.113, -0.14), 0.005, "roof_red")
		_wheat(p, Vector3(s * 0.061, -0.122, -0.155), -s * 0.33)
	_pad(p, Vector3(0, -0.075, -0.164), Vector3(0.075, 0.042, 0.016), "roof_thatch")
	_pad(p, Vector3(0, -0.064, -0.172), Vector3(0.073, 0.034, 0.016), "bread")
	for x: float in [-0.033, 0, 0.033]:
		_pad(p, Vector3(x, -0.058, -0.188), Vector3(0.006, 0.019, 0.004), "flour", -0.42)
	_running_stitch(p, -0.137, "roof_red", -0.155)


static func _running_stitch(p: Node3D, y: float, tint: String, z := -0.181) -> void:
	for i in 7:
		MeshKit.box(p, Vector3(0.013, 0.005, 0.004), Vector3((i - 3) * 0.021, y, z), tint)


static func _ribbons(p: Node3D, travelling: bool) -> void:
	_pin(p, Vector3(0, 0.113, -0.159), "pine")
	for i in 3:
		var tint: String = ["enamel", "roof_red", "cloth_gold"][i]
		if travelling:
			# Ribbon samples hang from a little brass bar on the pedlar's bib.
			var length := 0.092 + i * 0.021
			var ribbon := MeshKit.box(p, Vector3(0.038, length, 0.012),
				Vector3((i - 1) * 0.045, 0.013 - length * 0.5, -0.167), tint)
			MeshKit.box(ribbon, Vector3(0.039, 0.008, 0.014), Vector3(0, -length * 0.5 + 0.02, 0), "cloth_cream")
			continue
		var spool := MeshKit.cylinder(p, 0.019, 0.019, 0.074, Vector3((i - 1) * 0.044, -0.013, -0.165),
			tint, 9)
		spool.rotation.z = (1 - i) * 0.29
		for side: float in SIDES:
			MeshKit.cylinder(spool, 0.024, 0.024, 0.01, Vector3.UP * 0.034 * side, "wood_light", 9)
		MeshKit.cylinder(spool, 0.02, 0.02, 0.013, Vector3.ZERO, "cloth_cream", 9)
	if travelling:
		_seam(p, Vector3(-0.074, 0.014, -0.169), Vector3(0.074, 0.014, -0.169), 0.012, "gold")
		return
	_pocket(p, "felt_blue", "gold")
	for i in 3:
		var at := Vector3((i - 1) * 0.041, -0.087, -0.185)
		MeshKit.box(p, Vector3(0.022, 0.022, 0.004), at, "gold").rotation.z = PI / 4


## Mrs. Ruth's double-edged wrap fastens with a drop of blue glass.
static func _river_shawl(p: Node3D) -> void:
	_shawl(p, "felt_blue", "gold")
	for side: float in SIDES:
		var rear := _pad(p, Vector3(side * 0.086, 0.133, 0.102), Vector3(0.124, 0.057, 0.047), "felt_blue", side * 0.47)
		rear.rotation.y = side * 0.34
		_seam(p, Vector3(0, 0.053, 0.155), Vector3(side * 0.155, 0.126, 0.121), 0.008, "gold")
		_seam(p, Vector3(0, 0.097, -0.159), Vector3(side * 0.168, 0.162, -0.133), 0.007, "cloth_blue")
		for i in 4:
			var at := Vector3(side * (0.049 + i * 0.041), 0.081 + i * 0.017, -0.157 + 0.008 * i)
			_pad(p, at - Vector3.UP * 0.013, Vector3(0.015, 0.024, 0.01), "felt_blue", -side * 0.3)
			_pad(p, at - Vector3.UP * 0.036, Vector3(0.008, 0.012, 0.007), "gold")
	_pin(p, Vector3(0, 0.077, -0.176), "cloth_purple")
	_pad(p, Vector3(0, 0.026, -0.168), Vector3(0.019, 0.027, 0.009), "gold")
	_pad(p, Vector3(0, 0.024, -0.175), Vector3(0.014, 0.02, 0.006), "glass_blue")
	_pad(p, Vector3(0.004, 0.032, -0.181), Vector3(0.004, 0.007, 0.002), "white")
	for y: float in [-0.056, -0.125]:
		_pad(p, Vector3(0, y, -0.144), Vector3(0.013, 0.013, 0.007), "gold")


## Brother Elias carries a quill and a tiny book bound in leather.
static func _cross(p: Node3D) -> void:
	for side: float in SIDES:
		_seam(p, Vector3(side * 0.068, 0.088, -0.159), Vector3(0, 0.007, -0.158), 0.005, "cloth_tan")
	MeshKit.box(p, Vector3(0.015, 0.091, 0.012), Vector3(0, -0.029, -0.157), "wood_light")
	MeshKit.box(p, Vector3(0.063, 0.015, 0.014), Vector3(0, -0.013, -0.157), "wood_light")


static func _scribe(p: Node3D) -> void:
	_cross(p)
	_pad(p, Vector3(0, 0.091, 0.115), Vector3(0.178, 0.154, 0.074), "leather")
	var book := MeshKit.box(p, Vector3(0.092, 0.137, 0.041), Vector3(0.105, -0.15, -0.127), "flour", false, -0.48)
	book.rotation.z = -0.09
	for s: float in SIDES:
		MeshKit.box(book, Vector3(0.107, 0.15, 0.009), Vector3(0, 0, s * 0.022), "pine")
	MeshKit.box(book, Vector3(0.017, 0.153, 0.053), Vector3(-0.05, 0, 0), "leather")
	MeshKit.box(book, Vector3(0.108, 0.025, 0.012), Vector3(0, -0.014, -0.029), "leather")
	_pad(book, Vector3(0, -0.014, -0.037), Vector3(0.01, 0.01, 0.006), "gold")
	_pad(book, Vector3(0.026, 0.114, 0), Vector3(0.021, 0.062, 0.008), "flour", -0.35)
	_seam(book, Vector3(0, 0.045, -0.009), Vector3(0.043, 0.16, -0.009), 0.003, "wood_light")


## A white bird for the captain of the Dove and the keeper of the tower.
static func _bird(p: Node3D, at: Vector3) -> void:
	_pad(p, at, Vector3(0.033, 0.016, 0.009), "white", -0.31)
	_pad(p, at + Vector3(-0.025, 0.016, 0), Vector3(0.014, 0.014, 0.01), "white")
	_pad(p, at + Vector3(0.008, 0.02, -0.004), Vector3(0.03, 0.012, 0.008), "flower_white", 0.92)
	_pad(p, at + Vector3(-0.041, 0.017, -0.003), Vector3(0.008, 0.005, 0.004), "gold")


static func _captain(p: Node3D) -> void:
	_collar(p, "felt_blue")
	# A square sailor collar, with twin gold stripes across the back.
	var flap := MeshKit.box(p, Vector3(0.262, 0.174, 0.025), Vector3(0, 0.093, 0.148), "roof_blue")
	flap.rotation.x = -0.19
	for h: float in [-0.072, -0.051]:
		MeshKit.box(flap, Vector3(0.263, 0.009, 0.004), Vector3(0, h, 0.014), "gold")
	for side: float in SIDES:
		MeshKit.box(flap, Vector3(0.009, 0.157, 0.004), Vector3(side * 0.114, 0.005, 0.014), "gold")
		var shoulder := Vector3(side * 0.178, 0.205, 0)
		_pad(p, shoulder, Vector3(0.077, 0.018, 0.086), "gold", side * -0.21)
		for i in 5:
			var a := -1.35 + i * 0.675
			var at := shoulder + Vector3(side * 0.063 * cos(a), -0.027, 0.074 * sin(a))
			_pad(p, at, Vector3(0.012, 0.026, 0.013), "gold" if i % 2 else "glass_gold", side * 0.18)
		for i in 3:
			var button := Vector3(side * 0.082, -0.006 - i * 0.067, -0.153 + i * 0.005)
			_seam(p, button, Vector3(0, button.y - 0.014, button.z - 0.008), 0.007, "cloth_gold")
			_pad(p, button, Vector3(0.017, 0.017, 0.01), "gold")
	var pin := Vector3(0, 0.095, -0.151)
	_pad(p, pin, Vector3(0.056, 0.057, 0.016), "gold")
	_pad(p, pin + Vector3.FORWARD * 0.009, Vector3(0.049, 0.05, 0.016), "roof_red")
	_bird(p, pin + Vector3(0, -0.006, -0.023))


static func _angler(p: Node3D) -> void:
	_landing_net(p)
	for side: float in SIDES:
		var at := Vector3(side * 0.104, -0.071, -0.133)
		var pocket := MeshKit.box(p, Vector3(0.099, 0.114, 0.028), at, "cloth_brown", false, -side * 0.52)
		MeshKit.box(pocket, Vector3(0.105, 0.039, 0.025), Vector3(0, 0.034, -0.009), "leather")
		_pad(pocket, Vector3(0, 0.03, -0.023), Vector3(0.011, 0.011, 0.007), "gold")
		if side > 0:
			# A painted wooden float in the upper pocket.
			_seam(pocket, Vector3.UP * 0.053, Vector3.UP * 0.177, 0.005, "leather")
			_pad(pocket, Vector3.UP * 0.107, Vector3(0.024, 0.036, 0.024), "cloth_cream")
			_pad(pocket, Vector3.UP * 0.124, Vector3(0.024, 0.026, 0.024), "roof_red")
			MeshKit.cylinder(pocket, 0.026, 0.026, 0.009, Vector3.UP * 0.111, "felt_blue", 9)
		else:
			_pad(pocket, Vector3(0, -0.023, -0.016), Vector3(0.026, 0.012, 0.005), "glass_blue")
			_pad(pocket, Vector3(0.03, -0.023, -0.016), Vector3(0.008, 0.014, 0.004), "enamel")


## Finn's small landing net is lashed to his waistcoat. The cord ends
## reach the hoop itself, whatever angle the child sees it from.
static func _landing_net(p: Node3D) -> void:
	var net := Node3D.new()
	net.position = Vector3(0.047, 0.066, 0.177)
	net.rotation.z = -0.52
	p.add_child(net)
	var r := 0.118
	_seam(net, Vector3.DOWN * 0.106, Vector3.DOWN * 0.33, 0.017, "wood_dark")
	_seam(net, Vector3.DOWN * 0.137, Vector3.DOWN * 0.16, 0.019, "gold")
	for i in 18:
		var a := TAU * i / 18
		var b := TAU * (i + 1) / 18
		_seam(net, _hoop(a, r), _hoop(b, r), 0.011, "wood_dark")
	for i in range(-2, 3):
		var d := 0.044 * i
		var edge := sqrt(r * r - d * d)
		# Let the loose mesh sag toward the ground behind the wooden rim.
		var sag := Vector3(0.018, -0.036, 0.046) * (edge / r)
		for s: float in SIDES:
			_seam(net, _hoop(atan2(s * edge, d), r), Vector3(d * 0.78, 0, 0) + sag, 0.004, "cloth_cream")
			_seam(net, _hoop(atan2(d, s * edge), r), Vector3(0, d, 0) + sag, 0.004, "cloth_cream")
	_seam(p, Vector3(-0.11, -0.12, 0.119), Vector3(0.002, -0.16, 0.142), 0.018, "leather")
	_pad(p, Vector3(-0.053, -0.125, 0.172), Vector3(0.031, 0.023, 0.031), "leather")


static func _hoop(angle: float, radius: float) -> Vector3:
	return Vector3(cos(angle) * (0.78 + 0.29 * sin(angle)), sin(angle), 0) * radius


static func _fleece(p: Node3D) -> void:
	_pad(p, Vector3(0, 0.168, 0), Vector3(0.212, 0.063, 0.143), "cloth_cream")
	for i in 13:
		var a := i * TAU / 13
		_pad(p, Vector3(cos(a) * 0.18, 0.146, sin(a) * 0.119), Vector3(0.068, 0.05, 0.05), "flour")
	for side: float in SIDES:
		_seam(p, Vector3(side * 0.078, 0.145, -0.122), Vector3(side * 0.054, -0.021, -0.155), 0.018, "cloth_cream")
		_seam(p, Vector3(side * 0.054, -0.021, -0.155), Vector3(side * 0.054, -0.195, -0.131), 0.018, "cloth_cream")
	for i in 3:
		var at := Vector3(0, 0.029 - i * 0.08, -0.164 + 0.005 * i)
		_pad(p, at, Vector3(0.079, 0.011, 0.008), "leather")
		_pad(p, at + Vector3.FORWARD * 0.006, Vector3(0.031, 0.014, 0.011), "wood_light", 0.17)


static func _bedroll(p: Node3D, cloth: String) -> void:
	var roll := MeshKit.cylinder(p, 0.078, 0.078, 0.38, Vector3(0, 0.029, 0.182), cloth, 14)
	roll.rotation.z = 1.38
	for side: float in SIDES:
		var x := side * 0.113
		_strap(p, [Vector3(x, 0.14, -0.103), Vector3(x, 0.207, -0.033),
			Vector3(x, 0.206, 0.044), Vector3(x, 0.146, 0.126),
			Vector3(x, 0.09 + side * 0.022, 0.159)], 0.034, "leather")
		MeshKit.cylinder(roll, 0.08, 0.08, 0.032, Vector3.UP * side * 0.115, "leather", 14)
		MeshKit.cylinder(roll, 0.079, 0.079, 0.012, Vector3.UP * side * 0.17, "cloth_cream", 14)
		MeshKit.cylinder(roll, 0.051, 0.051, 0.008, Vector3.UP * side * 0.19, "cloth_tan", 12)


static func _kindling(p: Node3D) -> void:
	for i in 5:
		var stick := MeshKit.cylinder(p, 0.028, 0.033, 0.45 + 0.02 * (i % 3),
			Vector3((i - 2) * 0.047, 0, 0.175), "wood_dark", 7)
		stick.rotation.z = (2 - i) * 0.08
		MeshKit.cylinder(stick, 0.026, 0.026, 0.009, Vector3.UP * (0.225 + 0.01 * (i % 3)), "wood_light", 7)
	for s: float in SIDES:
		for side: float in SIDES:
			_seam(p, Vector3(side * 0.119, s * 0.079, 0.203), Vector3(side * 0.086, s * 0.079, 0.118), 0.013, "cloth_tan")
		_seam(p, Vector3(-0.119, s * 0.079, 0.203), Vector3(0.119, s * 0.079, 0.203), 0.013, "cloth_tan")
