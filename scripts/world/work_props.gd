extends RefCounted
## Working tools live in the neighbour's own coordinate system. The few
## objects which change position are each baked into a single mesh.

static func make(person: Node3D, kind: String) -> Node3D:
	if kind == "water":
		var can := CraftedProps.watering_can(person, Vector3.ZERO)
		can.scale = Vector3.ONE * 1.22
		return can
	var art := Node3D.new()
	art.name = kind.capitalize()
	person.add_child(art)
	match kind:
		"flour":
			_sack(art)
		"bread":
			_loaf(art)
		"plane":
			_plane(art)
		"bucket":
			_bucket(art)
		"umbrella":
			_umbrella(art)
		"basket", "washing":
			_wash_basket(art, kind == "washing")
	StaticBatch.bake_accessories(art)
	return art


static func particles(actor: Node3D, colour: String, count: int) -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	group.material_override = Palette.mat(colour)
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.multimesh = MultiMesh.new()
	group.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	group.multimesh.mesh = mesh
	group.multimesh.instance_count = count
	actor.add_child(group)
	return group


static func _sack(root: Node3D) -> void:
	MeshKit.sphere(root, 0.194, Vector3.ZERO, "cloth_cream", Vector3(1, 1.18, 0.82), 16, 9)
	MeshKit.cylinder(root, 0.057, 0.154, 0.139, Vector3.UP * 0.16, "cloth_cream", 14).scale.z = 0.8
	for i in 8:
		var p := Vector3.UP * 0.274
		var a := i * TAU / 8
		var pleat := MeshKit.sphere(root, 0.032, p + Vector3(sin(a), 0, cos(a)) * 0.047, "dough", Vector3(1.1, 2.5, 0.8))
		pleat.rotation = Vector3(0.33, a, 0)
	MeshKit.cylinder(root, 0.069, 0.069, 0.036, Vector3.UP * 0.223, "cloth_red", 12)
	MeshKit.sphere(root, 0.115, Vector3(0, 0, -0.14), "cloth_blue", Vector3(0.8, 1, 0.28), 14, 8)
	# A stitched ear of wheat.
	for s: int in [-1, 1]:
		for i in 3:
			MeshKit.sphere(root, 0.016, Vector3(s * 0.018, -0.031 + 0.036 * i, -0.169), "flower_yellow", Vector3(0.78, 1.6, 0.52)).rotation.z = -s * 0.62


static func _loaf(root: Node3D) -> void:
	MeshKit.box(root, Vector3(0.52, 0.032, 0.34), Vector3.ZERO, "wood_light")
	MeshKit.box(root, Vector3(0.33, 0.008, 0.36), Vector3.UP * 0.019, "cloth_cream")
	MeshKit.box(root, Vector3(0.33, 0.106, 0.012), Vector3(0, -0.03, -0.174), "cloth_cream")
	for x: float in [-0.14, 0.14]:
		MeshKit.box(root, Vector3(0.024, 0.106, 0.014), Vector3(x, -0.03, -0.175), "cloth_red")
	MeshKit.sphere(root, 0.129, Vector3.UP * 0.133, "bread", Vector3(1.71, 0.97, 1.06), 24, 14)
	for i in range(-1, 2):
		var score := MeshKit.sphere(root, 0.023, Vector3(i * 0.096, 0.248 - abs(i) * 0.014, -0.014), "dough", Vector3(0.93, 0.64, 2.9), 10, 5)
		score.rotation = Vector3(0.1, -0.33, -i * 0.23)


static func _plane(root: Node3D) -> void:
	MeshKit.box(root, Vector3(0.11, 0.052, 0.24), Vector3.UP * 0.027, "wood")
	MeshKit.box(root, Vector3(0.116, 0.01, 0.244), Vector3.UP * 0.005, "stone_dark")
	MeshKit.box(root, Vector3(0.086, 0.092, 0.024), Vector3(0, 0.065, 0.025), "felt_blue").rotation.x = 0.59
	MeshKit.sphere(root, 0.035, Vector3(0, 0.07, -0.084), "wood_dark")
	MeshKit.box(root, Vector3(0.04, 0.085, 0.036), Vector3(0, 0.076, 0.082), "wood_dark").rotation.x = 0.18


static func _bucket(root: Node3D) -> void:
	MeshKit.cylinder(root, 0.158, 0.127, 0.255, Vector3.DOWN * 0.275, "wood_light", 14)
	for y: float in [-0.37, -0.17]:
		var r := 0.15 + 0.14 * (y + 0.26)
		MeshKit.cylinder(root, r, r, 0.029, Vector3.UP * y, "enamel_dark", 14)
	MeshKit.cylinder(root, 0.137, 0.137, 0.006, Vector3.DOWN * 0.144, "glass_blue", 14)
	for i in 12:
		var a := PI * (i + 0.5) / 12
		MeshKit.cylinder(root, 0.012, 0.012, 0.046, Vector3(0.154 * cos(a), 0.151 * sin(a) - 0.157, 0), "wood_dark", 6).rotation.z = a


static func _wash_basket(root: Node3D, full: bool) -> void:
	MeshKit.cylinder(root, 0.215, 0.165, 0.19, Vector3.DOWN * 0.04, "bread", 14)
	for y: float in [-0.11, -0.03, 0.05]:
		var r := 0.197 + 0.25 * (y + 0.03)
		MeshKit.cylinder(root, r + 0.012, r + 0.012, 0.026, Vector3.UP * y, "wood_light", 14)
	MeshKit.cylinder(root, 0.19, 0.19, 0.012, Vector3.UP * 0.052, "wood_dark", 14)
	if full:
		for k in 5:
			var a := k * 2.4
			var paint: String = ["cloth_cream", "cloth_blue", "cloth_red", "flower_yellow", "cloth_green"][k]
			MeshKit.sphere(root, 0.1, Vector3(cos(a) * 0.085, 0.075 + 0.018 * k, sin(a) * 0.085), paint, Vector3(1.15, 0.62, 1.0), 10, 6)


## Scalloped panels with contrasting binding, a curved wooden handle and
## little brass tips. The stem goes through the closed hand at the origin.
static func _umbrella(root: Node3D) -> void:
	var colour: String = ["awning_red", "awning_blue", "pine", "cloth_purple"][posmod(root.get_parent().name.hash(), 4)]
	MeshKit.cylinder(root, 0.014, 0.014, 1.16, Vector3.UP * 0.456, "wood_dark", 8)
	for i in 7:
		var a := PI * (i + 0.5) / 7
		MeshKit.cylinder(root, 0.017, 0.017, 0.029, Vector3(0, -0.12 - 0.047 * sin(a), -0.047 + 0.047 * cos(a)), "wood", 7).rotation.x = a
	MeshKit.sphere(root, 0.038, Vector3.UP * 1.04, "gold")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var start := TAU * i / 10.0
		var paint := Palette.color(colour)
		if i % 2:
			paint = paint.lightened(0.26)
		var edge := PackedVector3Array()
		for row in 5:
			var current := PackedVector3Array()
			var r: float = [0.0, 0.306, 0.535, 0.686, 0.696][row]
			for k in 7:
				var a := start + TAU * k / 60
				var y: float = [1.018, 0.974, 0.868, 0.746, 0.723][row]
				y += sin(PI * k / 6) * (0.017 if row in [1, 2] else (-0.052 if row >= 3 else 0.0))
				current.append(Vector3(sin(a) * r, y, cos(a) * r))
			if row:
				for k in 6:
					var p := [edge[k], current[k + 1], current[k], edge[k], edge[k + 1], current[k + 1]]
					for tint: Color in [paint if row != 4 else Palette.color("cloth_cream"), paint.darkened(0.4)]:
						st.set_color(tint)
						for point: Vector3 in p:
							st.add_vertex(point)
						p.reverse()
			edge = current
		MeshKit.sphere(root, 0.021, edge[0], "gold", Vector3.ONE, 6, 3)
	st.generate_normals()
	var canvas := MeshInstance3D.new()
	canvas.mesh = st.commit()
	canvas.material_override = Style.flat(Color.WHITE, {"use_vertex_color": true})
	root.add_child(canvas)
