extends RefCounted
## A little bluebird painted on both pots ties the cutting to the mother
## plant. Only the growth above the soil needs its own moving mesh.

const SOIL := 0.32
const BLUE := Color("3472dd")
const SKY := Color("73c8ff")
const DEEP := Color("2945a0")


static func pot(stage: int) -> Node3D:
	var root := Node3D.new()
	root.name = "BlueFlowers"
	var clay := SurfaceTool.new()
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)
	_vessel(root, clay)
	if stage <= 1:
		_feather(root, stage == 0)
	_bake(root, clay)
	if stage >= 2:
		var plant := Sprig.new()
		plant.position.y = SOIL
		plant.name = "Sprig"
		var green := SurfaceTool.new()
		green.begin(Mesh.PRIMITIVE_TRIANGLES)
		if stage == 2:
			_stem(plant, Vector3.ZERO, Vector3(-0.012, 0.162, 0))
			_leaf(green, Vector3(0, 0.116, 0), Vector3(0.206, 0.071, 0.043))
			_leaf(green, Vector3(-0.011, 0.149, 0), Vector3(-0.194, 0.116, -0.03))
			_leaf(green, Vector3(-0.012, 0.16, 0), Vector3(0.055, 0.15, -0.061))
		else:
			_cluster(plant, green)
		_bake(plant, green)
		root.add_child(plant)
	return root


static func cutting() -> Node3D:
	var root := Node3D.new()
	root.name = "BlueCutting"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stem(root, Vector3.ZERO, Vector3.UP * 0.34)
	_flower(root, st, Vector3.UP * 0.34, 0.136, Vector3(0, 0.23, 1).normalized())
	for s: int in [-1, 1]:
		_leaf(st, Vector3.UP * (0.157 + 0.031 * s), Vector3(0.145 * s, 0.073, -0.032))
		MeshKit.sphere(root, 0.061, Vector3(s * 0.052, 0.126, 0.016), "cloth_red", Vector3(1, 0.57, 0.26)).rotation.z = s * 0.43
		MeshKit.box(root, Vector3(0.032, 0.09, 0.012), Vector3(s * 0.03, 0.071, 0.009), "cloth_red").rotation.z = s * 0.54
	MeshKit.sphere(root, 0.032, Vector3(0, 0.112, 0.027), "gold")
	_bake(root, st)
	return root


static func _bake(root: Node3D, st: SurfaceTool) -> void:
	st.index()
	st.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.material_override = Style.material("solid", {"use_vertex_color": true})
	root.add_child(part)
	StaticBatch.bake_accessories(root)
	StaticBatch.mark_live(root)
	root.get_node("Batched").visibility_range_end = 28.0


## Cross-section of a thrown pot, up the outside and back over its lip.
static func _vessel(root: Node3D, st: SurfaceTool) -> void:
	var prev := PackedVector3Array()
	var old := Color.WHITE
	for level: Array in [
		[0.0, 0.166, "834130"], [0.021, 0.184, "bb6141"], [0.04, 0.181, "ee9865"],
		[0.047, 0.175, "a34633"], [0.081, 0.19, "c85a39"], [0.094, 0.194, "ffd28b"],
		[0.103, 0.197, "d65d3d"], [0.238, 0.237, "ed8454"], [0.248, 0.24, "ffdb96"],
		[0.268, 0.246, "ad4830"], [0.274, 0.265, "bc5137"], [0.287, 0.274, "f5a966"],
		[0.295, 0.276, "fff0cb"], [0.331, 0.276, "ffe4b1"], [0.34, 0.274, "db613a"],
		[0.353, 0.261, "ffb87b"], [0.353, 0.231, "fda571"], [0.342, 0.222, "b14f37"],
		[0.306, 0.216, "713924"], [0.317, 0.158, "73472f"], [SOIL, 0.0, "966246"]
	]:
		var row := PackedVector3Array()
		for i in 24:
			var a := i * TAU / 24
			row.append(Vector3(cos(a) * level[1], level[0], sin(a) * level[1]))
		var tint := Color(level[2])
		if not prev.is_empty():
			_join(st, prev, row, old, tint)
		prev = row
		old = tint
	for i in 24:
		var a := i * TAU / 24
		var dot := Vector3(sin(a) * 0.275, 0.313, cos(a) * 0.275)
		MeshKit.sphere(root, 0.012, dot, "iris_blue" if i % 2 else "hair_red", Vector3(1.06, 1, 0.48), 6, 3).rotation.y = a
	# Raised slip decoration, repeated so the pots read from both paths.
	for i in 3:
		var badge := Node3D.new()
		badge.position = Vector3(0, 0.17, 0.217).rotated(Vector3.UP, i * TAU / 3)
		badge.rotation = Vector3(0.29, TAU * i / 3, 0)
		root.add_child(badge)
		MeshKit.sphere(badge, 0.068, Vector3.ZERO, "cloth_cream", Vector3(1, 1, 0.1), 16, 5)
		MeshKit.sphere(badge, 0.035, Vector3(-0.004, -0.011, 0.007), "iris_blue", Vector3(1.06, 0.75, 0.11)).rotation.z = 0.48
		MeshKit.sphere(badge, 0.023, Vector3(0.019, 0.016, 0.007), "iris_blue", Vector3(1, 1, 0.16))
		MeshKit.sphere(badge, 0.006, Vector3(0.023, 0.021, 0.011), "hair_black")
		MeshKit.cone(badge, 0.01, 0.021, Vector3(0.047, 0.012, 0.008), "bread").rotation.z = -PI / 2
		MeshKit.sphere(badge, 0.029, Vector3(-0.021, 0, 0.011), "glass_blue", Vector3(1, 0.55, 0.14)).rotation.z = -0.53
		for s: int in [-1, 1]:
			MeshKit.sphere(badge, 0.032, Vector3(0.107 * s, 0, -0.025), "cloth_cream", Vector3(1, 0.48, 0.2)).rotation = Vector3(0, s * 0.48, s * 0.44)


static func _feather(root: Node3D, seed: bool) -> void:
	# The feather stays as a marker after planting.
	var feather := Node3D.new()
	root.add_child(feather)
	feather.position = Vector3(-0.09, SOIL, -0.07)
	feather.rotation.z = 0.46
	MeshKit.cylinder(feather, 0.003, 0.009, 0.32, Vector3.UP * 0.159, "cloth_cream", 6)
	for i in 6:
		for s: int in [-1, 1]:
			var width := 0.043 + 0.023 * sin(i * 0.65)
			MeshKit.sphere(feather, width, Vector3(0.031 * s, 0.103 + 0.034 * i, -0.006), "iris_blue" if i <= 3 else "glass_blue", Vector3(0.45, 1, 0.27), 8, 4).rotation.z = -0.68 * s
	MeshKit.sphere(feather, 0.053, Vector3(0, 0.299, -0.006), "glass_blue", Vector3(0.49, 1, 0.29))
	if seed:
		var p := Vector3(0.047, SOIL + 0.056, 0.047)
		MeshKit.sphere(root, 0.086, p, "iris_blue", Vector3(0.9, 1.31, 0.87), 12, 8).rotation.z = -0.59
		MeshKit.sphere(root, 0.076, p + Vector3(0, 0, 0.016), "glass_blue", Vector3(0.95, 1.32, 0.92), 12, 8).rotation.z = -0.59
		MeshKit.sphere(root, 0.019, p + Vector3(-0.013, 0.047, 0.075), "white")
		for i in 2:
			MeshKit.sphere(root, 0.046, p + Vector3(0.112, 0.114, 0), "glass_gold", Vector3(0.23, 1, 0.24)).rotation.z = i * PI / 2
	else:
		MeshKit.sphere(root, 0.115, Vector3(0, SOIL, 0), "soil", Vector3(1, 0.41, 1), 9, 5)
	for i in 8:
		var point := Vector3(0.163 * cos(i * 2.38), SOIL, 0.163 * sin(i * 2.38))
		MeshKit.sphere(root, 0.014 + i % 3 * 0.004, point, "soil_dark" if i % 2 else "wood", Vector3(1.13, 0.62, 1), 6, 3)


static func _cluster(root: Node3D, st: SurfaceTool) -> void:
	for i in 10:
		var angle := i * TAU / 10.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		_leaf(st, radial * 0.064, radial * (0.246 + 0.052 * sin(i * 2.8)) + Vector3.UP * (0.09 + 0.062 * cos(i * 4.3)))
	for p: Vector3 in [
		Vector3(-0.047, 0.496, -0.051), Vector3(-0.246, 0.327, 0.07),
		Vector3(0.212, 0.374, 0.025), Vector3(0.013, 0.264, 0.199),
		Vector3(0.139, 0.327, -0.221), Vector3(-0.19, 0.247, -0.191)
	]:
		var base := p * Vector3(0.38, 0, 0.38)
		var bend := base.lerp(p, 0.53) + Vector3(-0.025, 0.0, 0)
		_stem(root, base, bend)
		_stem(root, bend, p)
		_leaf(st, base.lerp(bend, 0.6), Vector3(0.122 if p.x < 0 else -0.122, 0.118, -0.04))
		var face := Vector3(p.x * 2.53, 0.52, 1.0 if p.z > -0.1 else -1.0)
		_flower(root, st, p, 0.143 if p.y > 0.42 else 0.119, face.normalized())
	for p: Vector3 in [Vector3(0.106, 0.543, -0.067), Vector3(-0.233, 0.452, -0.075)]:
		_stem(root, p * Vector3(0.23, 0, 0.18), p)
		MeshKit.sphere(root, 0.044, p, "flower_blue", Vector3(1, 1.44, 1))
		MeshKit.sphere(root, 0.048, p - Vector3.UP * 0.033, "leaf", Vector3(1, 0.7, 1))


static func _stem(root: Node3D, a: Vector3, b: Vector3) -> void:
	var rod := MeshKit.cylinder(root, 0.009, 0.014, a.distance_to(b) + 0.008, (a + b) * 0.5, "pine", 6)
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


static func _flower(root: Node3D, st: SurfaceTool, at: Vector3, radius: float, normal: Vector3) -> void:
	var up := normal.cross(Vector3.RIGHT).normalized()
	for i in 5:
		var dir := up.rotated(normal, i * TAU / 5.0 + at.x * 2.1)
		_blade(st, at, dir * radius, normal, true)
	MeshKit.sphere(root, radius * 0.245, at + normal * 0.013, "gold", Vector3(1, 1, 0.76), 10, 5).quaternion = Quaternion(Vector3.BACK, normal.normalized())
	for i in 6:
		var spot := up.rotated(normal, i * TAU / 6.0) * (radius * 0.15)
		MeshKit.sphere(root, 0.008, at + spot + normal * (0.013 + radius * 0.15), "flower_yellow", Vector3.ONE, 6, 3)


static func _leaf(st: SurfaceTool, at: Vector3, span: Vector3) -> void:
	_blade(st, at, span, Vector3.UP, false)


## Softly rolled petals with a bright throat, and folded, pointed leaves.
static func _blade(st: SurfaceTool, base: Vector3, span: Vector3, front: Vector3, petal: bool) -> void:
	var right := span.cross(front).normalized()
	var face := right.cross(span.normalized())
	var prev := PackedVector3Array()
	var old := Color.WHITE
	for i in 6:
		var t: float = [0, 0.26, 0.43, 0.67, 0.91, 1.0][i]
		var width: float = [0, 0.17, 0.292, 0.406, 0.302, 0][i] if petal else [0, 0.25, 0.31, 0.247, 0.09, 0][i]
		var tone: Color = [DEEP, Color("e1faff"), BLUE, BLUE, SKY, SKY][i] if petal else Color("245846").lerp(Color("9ac847"), t)
		var row := PackedVector3Array()
		for j in 6:
			var a := TAU * j / 6.0
			var curve := t * t * 0.151 if petal else sin(PI * t) * 0.192
			var h := curve + width * (0.22 * sin(a) + absf(cos(a)) * (0.23 if petal else -0.3))
			row.append(base + span * t + (right * width * cos(a) + face * h) * span.length())
		if i > 0:
			_join(st, prev, row, old, tone)
		prev = row
		old = tone


static func _join(st: SurfaceTool, lo: PackedVector3Array, hi: PackedVector3Array, a: Color, b: Color) -> void:
	for i in lo.size():
		var j := (i + 1) % lo.size()
		if lo[i] != lo[j]:
			st.set_color(a)
			st.add_vertex(lo[i])
			st.add_vertex(lo[j])
			st.set_color(b)
			st.add_vertex(hi[j])
		if hi[i] != hi[j]:
			st.set_color(b)
			st.add_vertex(hi[j])
			st.add_vertex(hi[i])
			st.set_color(a)
			st.add_vertex(lo[i])


class Sprig extends Node3D:
	var age := 0.0

	func _ready() -> void:
		Settings.changed.connect(_motion)
		visibility_changed.connect(_motion)
		_motion()

	func _motion(key := "reduced_motion") -> void:
		if key == "reduced_motion":
			set_process(is_visible_in_tree() and not Settings.get_value(key))
			if not is_processing():
				rotation = Vector3.ZERO

	func _process(delta: float) -> void:
		if not GameState.is_exploring() and GameState.mode() != GameState.Mode.REFLECTION:
			return
		age += delta
		rotation.z = 0.039 * sin(age * 1.84) + 0.025 * sin(age * 3.1)
		rotation.x = 0.028 * cos(age * 2.5)
