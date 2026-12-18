extends RefCounted
## A curled leaf and daisy at the corner of the cabbage patch. The insect
## and the water drops use the same surface as the leaf so they stay on it.

const DAISY := Vector3(0.484, 0.08, -0.039)
const INK := Color("251d30")
const DARK := Color("191828")
const IVORY := Color("fff2c7")


static func ball(parent: Node3D, at: Vector3, radius: Vector3, paint: Color, sides := 10) -> MeshInstance3D:
	var piece := MeshKit.sphere(parent, 1.0, at, "dark", radius, sides, sides / 2)
	piece.material_override = Style.flat(paint)
	return piece


static func _twig(parent: Node3D, a: Vector3, b: Vector3, radius: float, paint: Color) -> void:
	var stick := MeshKit.cylinder(parent, radius * 0.8, radius, a.distance_to(b) + radius * 0.5, (a + b) / 2, "dark", 6)
	stick.material_override = Style.flat(paint)
	stick.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


static func surface(x: float, z: float) -> Vector3:
	var y := 0.18 * z * z - 0.17 * z - 0.22 * (x + 0.13) * (x + 0.13)
	return Vector3(x, y, z)


static func _rim(u: float, v: float) -> Vector3:
	var x := -0.865 + 1.245 * u
	var z := sin(PI * u) ** 0.63 * v * 0.463
	var p := surface(x, z)
	var wave := sin(u * 53.0 + v) * 0.014 + cos(u * 31.0) * 0.012
	p.y += wave * absf(v) ** 3
	p.z += wave * v * v * v
	return p


static func _leaf(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 41:
		var u := i / 40.0
		for j in 13:
			var v := (j - 6) / 6.0
			var tint := Color("77b836").lerp(Color("288761"), absf(v))
			tint = tint.lerp(Color("bfd94a"), 0.23 + 0.16 * sin(6 * u - v) + 0.07 * cos(u * 34))
			if absf(v) > 0.99:
				tint = tint.lerp(Color("b7d94c"), 0.58)
			st.set_color(tint)
			st.add_vertex(_rim(u, v))
			if i < 40 and j < 12:
				var a := 13 * i + j
				for ix: int in [a, a + 13, a + 1, a + 1, a + 13, a + 14]:
					st.add_index(ix)
	st.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = st.commit()
	blade.material_override = Style.material("solid", {"use_vertex_color": true})
	parent.add_child(blade)
	# A cream-green vein down the middle and paired veins to the margin.
	for i in 12:
		_twig(parent, _rim(i / 12.0, 0), _rim((i + 1) / 12.0, 0), 0.004 + 0.011 * (1.0 - i / 12.0), Color("b6d865"))
	for side: int in [-1, 1]:
		for i in 6:
			var u := 0.104 + i * 0.119
			var start := _rim(u, 0)
			for j in 5:
				var v := (j + 1) * 0.18
				var end := _rim(u + v * 0.18 + v * v * 0.05, side * v) + Vector3.UP * 0.002
				_twig(parent, start, end, 0.008 - j * 0.0014, Color("a0ce54"))
				start = end


## The whole plant spans just a few pixels from the path. Keep the curved
## leaf, two flashes of colour and white petals in a single small mesh.
static func from_path(parent: Node3D) -> void:
	var leaf := ball(parent, Vector3(-0.24, -0.027, 0), Vector3(0.62, 0.053, 0.445), Color("6cb437"), 10)
	leaf.rotation.x = 0.17
	_twig(parent, Vector3(-0.4, -1.42, -0.2), Vector3(-0.65, -0.04, 0), 0.058, Color("387744"))
	_twig(parent, DAISY + Vector3(0.05, -1.5, -0.13), DAISY, 0.032, Color("4a934d"))
	for i in 5:
		var a := i * TAU / 5.0
		var p := Vector3(0.35 * cos(a), -0.44, 0.26 * sin(a))
		ball(parent, p, Vector3(0.42, 0.18, 0.56), Color("438445") if i % 2 else Color("50a649"), 6).rotation = Vector3(-0.51, a, 0)
	for i in 8:
		var a := TAU * i / 8.0
		var p := DAISY + Vector3(0.2 * sin(a), -0.054 * cos(a), 0.2 * cos(a))
		ball(parent, p, Vector3(0.092, 0.035, 0.147), Color.WHITE, 6).rotation = Vector3(0.26 * cos(a), a, 0)
	ball(parent, DAISY + Vector3.UP * 0.047, Vector3(0.14, 0.074, 0.14), Color("ffba24"), 7)
	ball(parent, Vector3(-0.54, 0.096, -0.12), Vector3(0.083, 0.067, 0.106), Color("ffae2c"), 6)
	ball(parent, Vector3(-0.185, 0.094, 0.085), Vector3(0.139, 0.11, 0.173), Color("ed2530"), 8)
	ball(parent, Vector3(-0.092, 0.078, 0.198), Vector3.ONE * 0.084, INK, 6)
	StaticBatch.bake_accessories(parent)


static func plant(parent: Node3D) -> void:
	_leaf(parent)
	var root := Vector3(-0.46, -0.57, -0.128)
	_twig(parent, root, _rim(0.003, 0), 0.039, Color("489049"))
	_twig(parent, root, Vector3(-0.32, -1.42, -0.2), 0.062, Color("387744"))
	_twig(parent, DAISY + Vector3(0.05, -1.5, -0.13), DAISY, 0.028, Color("4a934d"))
	for i in 7:
		var a := i * 2.4
		var pos := Vector3(0.30 * cos(a), -0.63 - i * 0.055, -0.24 + 0.19 * sin(a))
		ball(parent, pos, Vector3(0.39, 0.155, 0.64), Color("428850") if i % 2 else Color("50a649")).rotation = Vector3(-0.62, a, 0.2)
	for i in 10:
		var angle := i * 2.4
		var p := Vector3(-0.72 + i * 0.157, -0.21 - 0.03 * cos(angle), -0.23 * sin(angle))
		var lower := ball(parent, p, Vector3(0.18, 0.069, 0.355), Color("287654") if i % 2 == 0 else Color("489440"))
		lower.rotation = Vector3(-0.35, angle, -0.11)
	for point: Vector3 in [Vector3(-0.485, 0.26, 0.062), Vector3(-0.372, 0.29, 0.029), Vector3(0.044, -0.213, 0.052), Vector3(-0.05, -0.25, 0.016), Vector3(-0.693, -0.044, 0.035), Vector3(-0.043, 0.306, 0.02)]:
		_drop(parent, surface(point.x, point.y), point.z)
	_daisy(parent, DAISY, 0.326)
	# A few forget-me-nots peeking from lower down the plant.
	for pos: Vector3 in [Vector3(0.56, -0.138, 0.30), Vector3(0.70, -0.16, 0.244), Vector3(0.78, -0.13, 0.376)]:
		_twig(parent, DAISY + Vector3(0, -0.46, 0), pos, 0.012, Color("2f7b43"))
		for i in 5:
			var angle := 2.4 + i * TAU / 5.0 + pos.x * 8
			var dir := Vector3(sin(angle), 0, cos(angle))
			ball(parent, pos + dir * 0.05, Vector3(0.034, 0.025, 0.054), Color("6087cf")).rotation.y = angle
		ball(parent, pos + Vector3.UP * 0.019, Vector3.ONE * 0.029, Color("f3b526"))
	StaticBatch.bake_accessories(parent)
	# At this magnification the valley shadow map leaves stripes across a
	# leaf. Only the insects cast shadows onto this miniature landscape.
	(parent.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _drop(parent: Node3D, base: Vector3, r: float) -> void:
	var center := base + Vector3.UP * (r * 0.47)
	ball(parent, base, Vector3(1.1, 0.18, 1.08) * r, Color("397d53"))
	ball(parent, center, Vector3(1, 0.79, 1) * r, Color("5caebe"), 16)
	ball(parent, center + Vector3(-0.19, 0.55, 0.245) * r, Vector3(0.56, 0.24, 0.55) * r, Color("93cec7"))
	ball(parent, center + Vector3(-0.4, 0.66, 0.07) * r, Vector3.ONE * r * 0.25, Color.WHITE)
	ball(parent, center + Vector3(0.1, 0.78, 0.27) * r, Vector3.ONE * r * 0.12, Color.WHITE)


static func _daisy(parent: Node3D, at: Vector3, r: float) -> void:
	var bloom := Node3D.new()
	parent.add_child(bloom)
	bloom.position = at
	bloom.rotation.x = 0.32
	for i in 15:
		var a := TAU * i / 15.0
		var d := Vector3(sin(a), 0, cos(a))
		var petal := ball(bloom, (d * 0.61 + Vector3.UP * 0.045 * sin(3.6 * i)) * r,
				Vector3(0.157, 0.098, 0.421 + 0.047 * cos(i * 2.07)) * r, Color("e4d3b5") if i % 2 else Color("f1ecde"), 14)
		petal.rotation = Vector3(-0.11 * cos(i * 2.4), a, 0.16 * sin(i))
		ball(bloom, d * r * 0.4 + Vector3.UP * r * 0.085, Vector3(0.037, 0.026, 0.164) * r, Color("edb85c")).rotation.y = a
	ball(bloom, Vector3.UP * r * 0.105, Vector3(0.416, 0.184, 0.416) * r, Color("b67222"), 20)
	for i in 39:
		var radial := 0.061 * sqrt(i)
		var p := Vector3(radial * cos(i * 2.4), 0.282 - radial * radial * 0.71, radial * sin(i * 2.4))
		ball(bloom, p * r, Vector3.ONE * 0.065 * r, Color("efaf35") if i % 3 else Color("ef9621"), 7)


## Local +Z is the head. The seam and seven spots follow the curve of
## the domed wing cases. Two tripods of legs take alternating steps.
static func beetle(root: Node3D, orange: bool) -> void:
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	ball(body, Vector3(0, 0.236, -0.064), Vector3(0.94, 0.237, 1.08), DARK, 18)
	var centre := Vector3(0, 0.317, -0.135)
	var radii := Vector3(0.975, 0.81, 1.06)
	_shell(body, centre, radii, orange)
	var last := centre + Vector3(0, 0, -radii.z)
	for i in 17:
		var angle := (i + 1) * PI / 18
		var p := centre + radii * Vector3(0, sin(angle), -cos(angle))
		_twig(body, last, p, 0.028, Color("742032"))
		last = p
	for side: int in [-1, 1]:
		for spot: Vector3 in [Vector3(0.48, -0.63, 0.19), Vector3(0.78, -0.049, 0.207), Vector3(0.53, 0.49, 0.17)]:
			_patch(body, centre, radii, side * spot.x, spot.y, spot.z, INK)
		ball(body, Vector3(side * 0.45, 0.55, 0.71), Vector3(0.208, 0.205, 0.222), IVORY, 12)
	_patch(body, centre, radii, 0, 0.39, 0.169, INK)
	_patch(body, centre, radii, -0.39, -0.145, 0.122, Color("ffded1"))
	_patch(body, centre, radii, -0.258, -0.279, 0.055, Color.WHITE)
	ball(body, Vector3(0, 0.421, 0.771), Vector3(0.683, 0.394, 0.46), INK, 20)
	ball(body, Vector3(0, 0.363, 1.065), Vector3(0.485, 0.322, 0.384), DARK, 20)
	for side: int in [-1, 1]:
		var eye := Vector3(side * 0.297, 0.534, 1.261)
		ball(body, eye, Vector3.ONE * 0.149, IVORY, 14)
		ball(body, eye + Vector3(0, 0.045, 0.049), Vector3.ONE * 0.119, INK, 12)
		ball(body, eye + Vector3(-0.036, 0.121, 0.112), Vector3.ONE * 0.043, Color.WHITE, 9)
		var feeler := Vector3(side * 0.493, 0.42, 1.576)
		var tip := Vector3(side * 0.72, 0.53, 1.65)
		_twig(body, eye - Vector3.UP * 0.185, feeler, 0.025, DARK)
		_twig(body, feeler, tip, 0.024, DARK)
		ball(body, tip, Vector3.ONE * 0.065, INK)
	StaticBatch.bake_accessories(body)
	for side: int in [-1, 1]:
		var legs := Node3D.new()
		root.add_child(legs)
		for row: int in [-1, 0, 1]:
			var s := side if row != 0 else -side
			var knee := Vector3(s * (0.94 - 0.117 * row * row), 0.304, row * 0.69)
			var toe := Vector3(s * (1.126 - 0.17 * row * row), 0.028, row * 0.89)
			_twig(legs, Vector3(0.56 * s, 0.22, row * 0.46), knee, 0.077, INK)
			_twig(legs, knee, toe, 0.061, DARK)
			ball(legs, toe, Vector3(0.078, 0.05, 0.113), INK, 7)
		StaticBatch.bake_accessories(legs)
	_shadow(root)


## Flatten the underside of a sphere and carry the deeper red of the
## turned-in rim up to the sunlit shoulders of the wing cases.
static func _shell(body: Node3D, center: Vector3, radii: Vector3, orange: bool) -> void:
	var dome := ball(body, center, radii, Color.WHITE, 32)
	var arrays := dome.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	for i in vertices.size():
		var p := vertices[i]
		var shade := clampf(p.y * 1.17 - p.x * 0.25, 0.0, 1.0)
		var tint := Color("9f1830").lerp(Color("ff3b2f"), shade)
		if orange:
			tint = Color("d95a1d").lerp(Color("ffae2c"), shade)
		colors.append(tint)
		if p.y < 0:
			vertices[i].y *= 0.24
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	dome.mesh = mesh
	dome.material_override = Style.material("solid", {"use_vertex_color": true})


## A little soft shade follows the feet even with world shadows turned off.
static func _shadow(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv: Vector2 in [Vector2.ONE, Vector2(1, -1), -Vector2.ONE, -Vector2.ONE, Vector2(-1, 1), Vector2.ONE]:
		st.set_uv(uv * 0.68)
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(Vector3(1.58 * uv.x, 0.086, 1.88 * uv.y))
	var shade := MeshInstance3D.new()
	shade.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/contact_shade.gdshader")
	shade.material_override = mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shade)


static func _patch(parent: Node3D, center: Vector3, radii: Vector3, x: float, z: float, r: float, color: Color) -> void:
	var direction := Vector3(x, sqrt(1.0 - x*x - z*z), z)
	var d := ball(parent, center + radii * direction * 0.986, Vector3(r, 0.039, r), color, 16)
	d.quaternion = Quaternion(Vector3.UP, (direction / radii).normalized())
