class_name Forest
extends Node3D
## Distant forests on the hills around the valley, like the mockup's wooded
## slopes: thousands of cheap low-poly trees drawn with MultiMesh (two draw
## calls per chunk), tinted per instance so the canopy isn't one flat green.
## Near the play area the detailed Quaternius trees take over.

const CHUNK := 80.0

var tree_count := 0


func build(seed_value: int, density: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var clumps := FastNoiseLite.new()
	clumps.seed = seed_value
	clumps.frequency = 0.02
	_bellhaven_wood()
	var pine := _pine_mesh()
	var round_tree := _round_mesh()
	var cells := {}
	var attempts := int(9000 * density)
	for i in attempts:
		var p := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		var d := Terrain.outside(p.x, p.y)
		if d < 3.0 or d > 260.0:
			continue
		var h := Terrain.height(p.x, p.y)
		if h > 70.0: # above the tree line
			continue
		if (clumps.get_noise_2dv(p) + 1.0) * 0.5 < 0.35 + rng.randf() * 0.25:
			continue
		var road_distance := Terrain.road_distance(p.x, p.y)
		if _in_city_view(p) or absf(p.y - Terrain.river_z(p.x)) < 9.0 or Terrain.in_site(p.x, p.y) or h < 0.6 or road_distance < 3.5 or Terrain.near_wayside(p.x, p.y):
			continue
		var s := rng.randf_range(0.9, 1.5) * (1.0 + clampf(d / 120.0, 0.0, 1.5))
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, h - 0.3, p.y))
		var green := Color.from_hsv(rng.randf_range(0.24, 0.34), rng.randf_range(0.55, 0.82), rng.randf_range(0.3, 0.58))
		var kind := 0 if (h > 25.0 or rng.randf() < 0.45) else 1
		# Leave the road open under the widest branches of scaled trees.
		if road_distance < (1.5 if kind == 0 else 2.0) * s + 1.7:
			continue
		if road_distance < 10.0 and fills_road_view(p):
			continue
		var key := Vector3i(floori(p.x / CHUNK), floori(p.y / CHUNK), kind)
		if not cells.has(key):
			cells[key] = {"t": [] as Array[Transform3D], "c": [] as Array[Color]}
		cells[key]["t"].append(t)
		cells[key]["c"].append(green)
	for key: Vector3i in cells:
		_add(pine if key.z == 0 else round_tree, cells[key]["t"], cells[key]["c"])


## The city view is deliberately clear in the scatter pass. Frame it with
## two banks of trees beyond the walkable verge. Leave gaps for the watchtower
## and the cottages which appear when the mist lifts.
const GLADES := [
	# X, Z, scale, yaw
	Vector4(1.9,-51.55,1.18,-1.17), Vector4(11.42,-51.69,1.08,-1.76),
	Vector4(-3.6,-52.9,1.22,-.8), Vector4(16.64,-53.,1.34,2.12),
	Vector4(-9.3,-56.5,1.49,.5), Vector4(23.,-56.,1.25,-2.45),
	Vector4(.1,-59.,1.1,.34), Vector4(13.12,-56.62,.73,-.26),
	Vector4(1.08,-65.,.88,-1.92), Vector4(14.9,-68.4,.87,2.05),
	Vector4(3.7,-76.,1.17,2.77), Vector4(22.4,-74.,1.26,1.02),
	Vector4(2.8,-85.,1.32,-3.02), Vector4(25.6,-83.,1.16,2.08),
	Vector4(28.3,-92.,.84,2.88), Vector4(6.,-94.,1.54,-.72),
]


func _bellhaven_wood() -> void:
	# Just two draws. Keep the hanging flowers on the pair at the gate
	# and reuse a simpler silhouette for all the trees beyond.
	for detailed: bool in [true, false]:
		var tree := preload("res://scripts/world/woodland.gd").new().tree(detailed)
		var transforms: Array[Transform3D] = []
		var colours: Array[Color] = []
		for i in (range(2) if detailed else range(2,GLADES.size())):
			var g: Vector4 = GLADES[i]
			var at := Vector3(g.x,Terrain.height(g.x,g.y),g.y)
			transforms.append(Transform3D(Basis(Vector3.UP,g.w).scaled(Vector3.ONE*g.z),at))
			colours.append([Color.WHITE,Color("dfedff"),Color("ffe39b"),Color("a3cad6")][i%4])
		var wood := _add(tree,transforms,colours)
		wood.name = "Bellflowers" if detailed else "BellhavenWood"
		wood.visibility_range_end = 66.


## Whether a tree at `p` stands just south of a road, where the play camera
## looks across it from about 8 m south of the child: it could only fill the
## view of a walk there.
static func fills_road_view(p: Vector2) -> bool:
	if Terrain.road_distance(p.x, p.y - 5.0) < 4.0:
		return true
	# The camera passes east of the lane near the first bend, then north
	# of it. Leave both the camera arm and the view of the mill clear.
	if p.y < 13.0 or p.y > 63.0 or p.x < -24.0 or p.x > 15.0:
		return false
	if p.y < 33.0 and Terrain.road_distance(p.x - 6.0, p.y) < 4.5:
		return true
	return Terrain.road_distance(p.x, p.y + 6.0) < 4.0


## Keeps the sightline from the overlook to Bellhaven open.
static func _in_city_view(p: Vector2) -> bool:
	if p.y > Terrain.FLOOR.position.y or p.y < Terrain.BELLHAVEN.y + 30.0:
		return false
	var t := clampf((-p.y - 46.0) / 130.0, 0.0, 1.0)
	return absf(p.x - lerpf(6.0, Terrain.BELLHAVEN.x, t)) < lerpf(10.0, 30.0, t)


func _add(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	# Distant forests are too far for crisp shadows; skipping them saves a lot.
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	tree_count += transforms.size()
	return mmi


## Two stacked cones on a short trunk. Leaves take the instance colour.
static func _pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, 0.18, 1.2, 0.0, Color("6b4a32"), 6)
	_cone(st, 1.45, 2.16, 0.71, Color("a3ccc9"), 7)
	_cone(st, 1.18, 2.28, 1.52, Color("cce1cc"), 7)
	_cone(st, .86, 2.28, 2.32, Color.WHITE, 7)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, Style.material("solid", {"use_vertex_color": true, "wrap": 0.4, "saturation": 1.0, "far_tree": true}))
	return mesh


## A lumpy round canopy (three low-poly blobs) on a trunk.
static func _round_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, 0.22, 1.6, 0.0, Color("6b4a32"), 6)
	for blob: Array in [[Vector3(0, 2.4, 0), 1.6], [Vector3(0.8, 2.0, 0.3), 1.1], [Vector3(-0.7, 2.1, -0.4), 1.15]]:
		_blob(st, blob[0], blob[1])
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, Style.material("solid", {"use_vertex_color": true, "wrap": 0.5, "deciduous": true, "far_tree": true}))
	return mesh


static func _cone(st: SurfaceTool, radius: float, height: float, base: float, color: Color, sides: int) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var lift := .16 if radius > .5 else 0.
		st.set_color(color)
		# This way round, or the tree is drawn inside out: lit from below, and
		# no snow ever lies on it.
		st.add_vertex(Vector3(cos(a1) * radius, base+lift*sin(3.*a1), sin(a1) * radius))
		st.set_color(color.lerp(Color.WHITE,.4))
		st.add_vertex(Vector3(lift*.52, base + height, -.3*lift))
		st.set_color(color)
		st.add_vertex(Vector3(cos(a0) * radius, base+lift*sin(3.*a0), sin(a0) * radius))


static func _blob(st: SurfaceTool, center: Vector3, r: float) -> void:
	# Two staggered rings and fans avoid collapsed triangles at the poles.
	var points := PackedVector3Array()
	for row in 2:
		for i in 7:
			var a := TAU*(i+.44*row)/7.
			var reach := (.93-.13*row) + .09*sin(a*3.+center.x)
			points.append(center+r*Vector3(cos(a)*reach, -.37+.83*row+.12*sin(2.*a), sin(a)*reach))
	points.append(center+Vector3(.06,.88,-.14)*r)
	points.append(center-Vector3.UP*.76*r)
	for i in 7:
		var j := (i+1)%7
		for k: int in [i,j,i+7, i+7,j,j+7, i+7,j+7,14, j,i,15]:
			var n := (points[k]-center).normalized()
			st.set_color(Color("719397").lerp(Color("fff5ac"),clampf(.5+.5*n.y+.18*n.x,0.,1.)))
			st.add_vertex(points[k])
