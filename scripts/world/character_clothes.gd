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
	match outfit:
		"explorer":
			_kerchief(clothes, "roof_red")
			_buttons(clothes, 0.0, -0.148, "leather", 2)
		"gardener", "farmer", "merchant":
			_collar(clothes, "cloth_cream" if outfit != "merchant" else "cloth_purple")
			if outfit == "gardener":
				_daisy(clothes, Vector3(0, 0.111, -0.155))
				_sprig(clothes)
			elif outfit == "merchant":
				_pin(clothes, Vector3(0, 0.113, -0.159), "pine")
				_pocket(clothes, "felt_blue", "gold")
			else:
				_pin(clothes, Vector3(0, 0.114, -0.159), "cloth_red")
				_pocket(clothes, "cloth_green", "pine")
		"baker":
			_kerchief(clothes, "roof_red")
			# A scored loaf, also seen on the shop sign.
			_pad(clothes, Vector3(0, -0.046, -0.158), Vector3(0.075, 0.04, 0.017), "bread")
			for x: float in [-0.033, 0, 0.033]:
				_pad(clothes, Vector3(x, -0.036, -0.174), Vector3(0.006, 0.018, 0.004), "flour", -0.42)
		"carpenter":
			_tools(clothes)
		"captain":
			_collar(clothes, "felt_blue")
			for side: float in SIDES:
				_pad(clothes, Vector3(side * 0.178, 0.205, 0), Vector3(0.077, 0.018, 0.086), "gold", side * -0.21)
				_buttons(clothes, side * 0.082, -0.145, "gold", 3)
			_pin(clothes, Vector3(0, 0.11, -0.157), "cloth_red")
		"angler":
			_kerchief(clothes, "cloth_gold")
			for side: float in SIDES:
				var at := Vector3(side * 0.104, -0.071, -0.133)
				var pocket := MeshKit.box(clothes, Vector3(0.093, 0.092, 0.022), at, "cloth_brown", false, -side * 0.52)
				MeshKit.box(pocket, Vector3(0.102, 0.034, 0.025), Vector3(0, 0.034, -0.006), "leather")
				_pad(pocket, Vector3(0, 0.03, -0.019), Vector3(0.011, 0.011, 0.007), "gold")
		"shepherd":
			for side: float in SIDES:
				_seam(clothes, Vector3(side * 0.092, 0.17, -0.112), Vector3(side * 0.055, -0.014, -0.153), 0.018, "cloth_cream")
				_seam(clothes, Vector3(side * 0.055, -0.014, -0.153), Vector3(side * 0.055, -0.195, -0.131), 0.018, "cloth_cream")
			_buttons(clothes, 0, -0.15, "leather", 3)
			_pad(clothes, Vector3(0, 0.175, 0), Vector3(0.198, 0.061, 0.141), "cloth_cream")
		"shawl":
			_shawl(clothes, "felt_blue", "gold")
			_pin(clothes, Vector3(0, 0.077, -0.176), "cloth_purple")
			_buttons(clothes, 0, -0.143, "gold", 2)
		_:
			if look.get("shirt") == "monk_brown":
				_shawl(clothes, "leather", "cloth_brown")
				_rope(clothes)
			elif not look.has("apron"):
				_buttons(clothes, 0.0, -0.145, "leather", 2)


## These small, raised pieces ride with the chest and bake into a single
## mesh with the bag. The colourful panels below them bend with the body.
static func _child(parent: Node3D, look: Dictionary) -> void:
	var fabric: String = look.get("pants", "cloth_blue")
	match look.get("outfit", "explorer"):
		"explorer":
			_kerchief(parent, "roof_red")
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
	var ruler := MeshKit.box(parent, Vector3(0.041, 0.156, 0.014), Vector3(-0.034, -0.012, -0.166), "wood_light")
	ruler.rotation.z = 0.19
	for i in 4:
		MeshKit.box(ruler, Vector3(0.013 if i % 2 else 0.021, 0.005, 0.007), Vector3(0.011, i * 0.019, -0.008), "leather")
	var pencil := MeshKit.cylinder(parent, 0.013, 0.013, 0.105, Vector3(0.029, -0.024, -0.166), "roof_red")
	pencil.rotation.z = -0.16
	MeshKit.cone(pencil, 0.014, 0.033, Vector3.UP * 0.065, "wood_light")
	_pocket(parent, "cloth_brown", "cloth_tan")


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
