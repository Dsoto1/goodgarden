extends RefCounted
## The half barrel under the eaves at the corner of the cottage, and the leaf
## that floats in it.

const SIDES := 18
const HIGH := 0.47 # the top of the staves
const WATER := 0.37
const INSIDE := 0.57 # from the middle to the staves, at the water
const TOP := 0.602 # and to the middle of the top of a stave

const LONG := 0.19 # half the leaf's length, and half its width
const WIDE := 0.135
const ALONG := 26
const ACROSS := 12

static var _leaf: ArrayMesh


## Joins the region's own scenery, so it costs nothing extra but its water.
static func build(parent: Node3D, at: Vector3) -> void:
	for i in SIDES:
		var yaw := TAU * i / SIDES
		var out := Vector3.BACK.rotated(Vector3.UP, yaw)
		var stave := MeshKit.box(parent, Vector3(0.226, HIGH, 0.045), at + out * 0.585 + Vector3.UP * HIGH / 2.0, "wood_light" if i % 5 == 2 else "wood")
		stave.rotation = Vector3(0.07, yaw, 0)
	for hoop: Array in [[0.095, 0.629], [0.330, 0.646]]:
		MeshKit.cylinder(parent, hoop[1] + 0.003, hoop[1], 0.045, at + Vector3.UP * hoop[0], "stone_dark", SIDES * 2)
	var water := MeshKit.cylinder(parent, 0.576, 0.576, 0.02, at + Vector3.UP * (WATER - 0.01), "water", SIDES)
	water.name = "TubWater"
	water.material_override = Style.material("water", {"deep": Color("2f8fa3"), "shallow": Color("5fc0ba")})
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_range_end = 38.0
	for size: Vector3 in [Vector3(1.14, 0.6, 0.7), Vector3(0.7, 0.6, 1.14)]: # round enough to walk by
		MeshKit.solid(parent, size, at + Vector3.UP * 0.3)


## The leaf as a little boat: its margins turn up, its tip lifts at the bow
## (+Z), and the stalk curls over the stern.
static func leaf() -> ArrayMesh:
	if _leaf:
		return _leaf
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for under in 2:
		for i in ALONG:
			for k in ACROSS:
				var corners := [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]] # facing up
				if under:
					corners.reverse()
				for corner: Array in corners:
					var u: float = float(i + corner[0]) / ALONG
					var v: float = float(k + corner[1]) / ACROSS * 2.0 - 1.0
					st.set_color(_green(u, v) if under == 0 else Color("7fae55").lerp(Color("5a8d45"), absf(v)))
					st.set_smooth_group(under)
					st.add_vertex(_skin(u, v) - Vector3.UP * 0.005 * under)
	_stalk(st)
	st.generate_normals()
	st.index()
	_leaf = st.commit()
	return _leaf


static func _skin(u: float, v: float) -> Vector3:
	var half := WIDE * pow(sin(PI * pow(clampf(u, 0.004, 0.996), 0.82)), 0.72)
	half *= 1.0 + 0.045 * absf(sin(u * 27.0)) * absf(v)
	var lift := 0.044 * pow(absf(v), 2.6) * pow(sin(PI * clampf(u, 0.02, 0.98)), 0.6)
	return Vector3(half * v, lift + 0.052 * pow(u, 6.0) + 0.032 * pow(1.0 - u, 5.0), lerpf(-LONG, LONG, u))


static func _green(u: float, v: float) -> Color:
	var paint := Color("6fc03a").lerp(Color("3f9a3c"), pow(absf(v), 1.6) * 0.8)
	var rib := 1.0 - smoothstep(0.03, 0.11, absf(v))
	var side := absf(fposmod(u * 7.5 - absf(v) * 1.35, 1.0) - 0.5) * 2.0
	rib = maxf(rib, (1.0 - smoothstep(0.0, 0.30, side)) * 0.55 * (1.0 - smoothstep(0.7, 0.95, absf(v))))
	return paint.lerp(Color("d3ec86"), rib * 0.8).lerp(Color("b9df62"), smoothstep(0.86, 1.0, absf(v)) * 0.7)


static func _stalk(st: SurfaceTool) -> void:
	var line := [Vector3(0, 0.026, -LONG + 0.02), Vector3(0, 0.046, -LONG - 0.022), Vector3(0.008, 0.078, -LONG - 0.040), Vector3(0.026, 0.106, -LONG - 0.034)]
	st.set_smooth_group(2)
	st.set_color(Color("a9c95a"))
	for i in line.size() - 1:
		for k in 5:
			for corner: Array in [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]]:
				var a: float = TAU * (k + corner[1]) / 5.0
				var radius: float = 0.0085 - 0.0014 * (i + corner[0])
				st.add_vertex(line[i + corner[0]] + (Vector3.RIGHT * cos(a) + Vector3(0, 0.6, 0.8) * sin(a)) * radius)
