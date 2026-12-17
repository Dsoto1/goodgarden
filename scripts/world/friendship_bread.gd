extends RefCounted
## Mr. Tobias returns the child's kindness. The gift faces +Z. The little
## stool rests on the floor and the saucer rests on the table, both at y=0.

const Hearth := preload("res://scripts/world/hearth.gd")
const CROWN := Vector3(0, 0.181, 0)
const RADII := Vector3(0.251, 0.136, 0.143)


static func delivery(parent: Node3D) -> void:
	var art := Node3D.new()
	art.name = "BakersBasket"
	parent.add_child(art)
	_stand(art)
	var basket := Node3D.new()
	basket.position.y = 0.52
	art.add_child(basket)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wicker(st, basket)
	_cloth(st)
	_loaf(st, basket)
	_note(basket)
	st.generate_normals()
	st.index()
	var handmade := MeshInstance3D.new()
	handmade.mesh = st.commit()
	handmade.material_override = Style.flat(Color.WHITE, {"use_vertex_color": true})
	basket.add_child(handmade)
	_batch(art)
	# Borrow the hearth's soft puffs and its live Less Motion switch, scaled
	# down to a pair of small, slow wisps from the cuts in the loaf.
	for side in [-1, 1]:
		var warmth := Node3D.new()
		art.add_child(warmth)
		Hearth.smoke(warmth, Vector3(side * 0.072, 0.83, 0))
		var steam := warmth.get_node("ChimneySmoke") as CPUParticles3D
		steam.name = "WarmBread"
		steam.amount = 14
		steam.lifetime = 1.9
		steam.preprocess = 1.9
		steam.initial_velocity_min = 0.095
		steam.initial_velocity_max = 0.13
		steam.direction = Vector3(0.08 * side, 1, 0)
		steam.gravity = Vector3(0.033, 0.0, 0)
		steam.local_coords = true
		(steam.mesh as QuadMesh).size = Vector2(0.145, 0.29)


static func _stand(art: Node3D) -> void:
	for x in [-0.245, 0.245]:
		for z in [-0.167, 0.167]:
			MeshKit.cylinder(art, 0.04, 0.033, 0.46, Vector3(x, 0.23, z), "wood_dark")
			for y in [0.043, 0.363]:
				MeshKit.cylinder(art, 0.046, 0.042, 0.048, Vector3(x, y, z), "wood")
		MeshKit.box(art, Vector3(0.036, 0.043, 0.334), Vector3(x, 0.15, 0), "wood")
	MeshKit.box(art, Vector3(0.5, 0.047, 0.042), Vector3(0, 0.15, 0), "wood_dark")
	MeshKit.box(art, Vector3(0.56, 0.068, 0.395), Vector3(0, 0.429, 0), "wood")
	MeshKit.box(art, Vector3(0.652, 0.03, 0.472), Vector3(0, 0.473, 0), "wood_dark")
	for z in [-0.165, 0.0, 0.165]:
		MeshKit.box(art, Vector3(0.674, 0.034, 0.163), Vector3(0, 0.503, z), "wood_light")
	for x in [-0.244, 0.244]:
		MeshKit.sphere(art, 0.015, Vector3(x, 0.426, 0.199), "gold", Vector3(1, 1, 0.4))


## Each willow row alternates in front of and behind the upright stakes.
static func _wicker(st: SurfaceTool, basket: Node3D) -> void:
	MeshKit.cylinder(basket, 0.285, 0.23, 0.14, Vector3(0, 0.07, 0), "wood_dark", 32).scale.z = 0.69
	for i in 24:
		var a := TAU * i / 24
		var p := Vector3(sin(a) * 0.265, 0.075, cos(a) * 0.184)
		var stake := MeshKit.box(basket, Vector3(0.017, 0.148, 0.011), p, "wood_light")
		stake.rotation = Vector3(0.31, a, 0)
	for row in 6:
		var tint := Color("bd7741") if row % 2 else Color("db9c55")
		var y := 0.012 + row * 0.023
		for i in 96:
			var a := TAU * i / 96
			var b := TAU * (i + 1) / 96
			var r := 0.243 + row * 0.009
			var u := r + cos(12 * a + row * PI) * 0.011
			var v := r + cos(12 * b + row * PI) * 0.011
			var left := Vector3(sin(a) * u, y, cos(a) * u * 0.69)
			var right := Vector3(sin(b) * v, y, cos(b) * v * 0.69)
			var up := Vector3.UP * 0.019
			_quad(st, left, left + up, right + up, right, tint)
	# A rounded rolled rim and a bent handle set behind the bread.
	for handle in [false, true]:
		var count := 32 if handle else 56
		var turn := PI if handle else TAU
		for i in count:
			var tint := Color("b5733f") if handle else Color("d1924d")
			if i % 5 == 0:
				tint = tint.darkened(0.23)
			for k in 8:
				var a := turn * i / count
				var b := turn * (i + 1) / count
				var p := TAU * k / 8
				var q := TAU * (k + 1) / 8
				_quad(st, _cane(a, p, handle), _cane(a, q, handle), _cane(b, q, handle), _cane(b, p, handle), tint)


static func _cane(a: float, roll: float, handle: bool) -> Vector3:
	if handle:
		var r := 0.273 + 0.017 * cos(roll)
		return Vector3(r * cos(a), 0.144 + r * sin(a), -0.071 - 0.068 * sin(a) + 0.017 * sin(roll))
	var edge := 0.014 * cos(roll)
	return Vector3((0.294 + edge) * cos(a), 0.15 - 0.014 * sin(roll), (0.204 + edge) * sin(a))


## Red gingham runs under the loaf and folds over the front rim.
static func _cloth(st: SurfaceTool) -> void:
	var checks := [Color("fff0d1"), Color("e37561"), Color("ad3031")]
	var fold := [Vector2(0.081, 0.15), Vector2(0.117, 0.162), Vector2(0.151, 0.18),
		Vector2(0.193, 0.19), Vector2(0.23, 0.183), Vector2(0.244, 0.157),
		Vector2(0.239, 0.121), Vector2(0.235, 0.085), Vector2(0.242, 0.049)]
	for y in fold.size() - 1:
		for x in 5:
			_quad(st, _pleat(x, fold[y]), _pleat(x + 1, fold[y]), _pleat(x + 1, fold[y + 1]),
				_pleat(x, fold[y + 1]), checks[x % 2 + y % 2])


static func _pleat(i: int, fold: Vector2) -> Vector3:
	var x := -0.232 + i * 0.039
	var wave := sin(2.5 * i) * 0.007
	return Vector3(x, fold.y + wave + i * 0.002, fold.x - x * x * 1.42 + wave)


## Three almond-shaped slashes follow the round crust, with a toasted lip
## around each pale centre.
static func _loaf(st: SurfaceTool, basket: Node3D) -> void:
	MeshKit.sphere(basket, 1, CROWN, "bread", RADII, 32, 20)
	for i in range(-1, 2):
		var x := i * 0.118
		for layer in 2:
			var w := 0.034 if layer == 0 else 0.024
			var tint := Color("9d4f22") if layer == 0 else Color("ffe0a1")
			for j in 10:
				var a := PI * (j + 0.05) / 10.1
				var b := PI * (j + 1.05) / 10.1
				_quad(st, _score(x, a, w, layer), _score(x, a, -w, layer),
					_score(x, b, -w, layer), _score(x, b, w, layer), tint)
	for i in 13:
		var angle := TAU * i / 13
		var off := Vector3(0.815 * cos(angle), 0.59, 0.815 * sin(angle))
		var seed := MeshKit.sphere(basket, 0.005, CROWN + off * RADII, "dough", Vector3(1.85, 0.75, 1), 6, 3)
		seed.rotation.y = angle * 1.7


static func _score(x: float, a: float, w: float, layer: int) -> Vector3:
	var u := (x + 0.039 * cos(a) + w * sin(a)) / RADII.x
	var v := cos(a) * (0.74 - absf(x) * 1.25)
	return CROWN + Vector3(u, sqrt(1.0 - u * u - v * v), v) * RADII + Vector3.UP * (0.002 + 0.002 * layer)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color)
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)


static func _note(basket: Node3D) -> void:
	var paper := Node3D.new()
	paper.position = Vector3(0.137, 0.167, 0.201)
	paper.rotation = Vector3(-0.74, 0.31, -0.13)
	basket.add_child(paper)
	MeshKit.box(paper, Vector3(0.195, 0.126, 0.014), Vector3.ZERO, "cloth_cream")
	for s in [-1, 1]:
		var crease := MeshKit.box(paper, Vector3(0.112, 0.006, 0.004), Vector3(s * 0.047, 0.027, 0.008), "wood_light")
		crease.rotation.z = s * 0.56
	var seal := MeshKit.cylinder(paper, 0.038, 0.04, 0.012, Vector3(0, -0.007, 0.013), "cloth_red", 14)
	seal.rotation.x = PI / 2
	seal.material_override = Style.flat(Color("b12d28"))
	for i in 6:
		var a := i * TAU / 6
		var petal := Vector3(0.017 * sin(a), 0.017 * cos(a) - 0.007, 0.021)
		MeshKit.sphere(paper, 0.007, petal, "white", Vector3(1, 1.68, 0.5)).rotation.z = -a
	MeshKit.sphere(paper, 0.011, Vector3(0, -0.007, 0.024), "gold", Vector3(1, 1, 0.53))


static func share(parent: Node3D) -> void:
	var art := Node3D.new()
	art.name = "BreadToShare"
	parent.add_child(art)
	MeshKit.cylinder(art, 0.16, 0.108, 0.024, Vector3.UP * 0.012, "felt_blue", 28)
	MeshKit.cylinder(art, 0.152, 0.154, 0.006, Vector3.UP * 0.026, "cloth_cream", 28)
	for i in 24:
		var a := i * TAU / 24
		MeshKit.cylinder(art, 0.005, 0.005, 0.002, Vector3(sin(a) * 0.141, 0.03, cos(a) * 0.141), "cloth_blue", 6)
	for i in 3:
		var piece := Node3D.new()
		art.add_child(piece)
		piece.position = Vector3((i - 1) * 0.052, 0.04 + i * 0.023, 0.015 * sin(i * PI / 2))
		piece.rotation.y = (i - 1) * 0.34
		MeshKit.cylinder(piece, 0.089, 0.088, 0.022, Vector3.ZERO, "bread", 18).scale.x = 0.74
		MeshKit.cylinder(piece, 0.078, 0.079, 0.004, Vector3.UP * 0.011, "dough", 18).scale.x = 0.73
		for j in 6:
			var pore := Vector3(cos(j * 4.2 + i) * 0.034, 0.013, sin(j * 3.71) * 0.051)
			MeshKit.sphere(piece, 0.0045 + j % 3 * 0.001, pore, "wood_light", Vector3(0.8, 0.17, 1.1), 6, 3)
	_batch(art)


## Keep just the baked meshes. All moving pieces are added afterwards.
static func _batch(art: Node3D) -> void:
	StaticBatch.merge(art, INF)
	for child in art.get_children():
		if not child is MeshInstance3D or child.mesh == null:
			child.free()
