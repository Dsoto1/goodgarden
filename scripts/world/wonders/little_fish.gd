extends RefCounted
## One small goldfish, drawn once for all of them: a round body, a fan of a
## tail that shows from above, a fin along its back and two to row with. It is
## a metre long here, its nose to -Z. The colours of the points say what they
## are (shaders/little_fish.gdshader): how much fin, shade, eye, and what rows.

const AROUND := 12
const CORNERS := [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]] # two triangles of a grid, facing out
## From nose to tail: how far along, half its width, half its height.
const BODY := [
	[0.000, 0.006, 0.006], [0.020, 0.044, 0.044], [0.060, 0.076, 0.076], [0.130, 0.107, 0.112],
	[0.230, 0.126, 0.142], [0.340, 0.124, 0.148], [0.450, 0.104, 0.128], [0.550, 0.074, 0.094],
	[0.630, 0.046, 0.066], [0.700, 0.026, 0.052], [0.740, 0.014, 0.046],
]

static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	_body(st)
	st.set_smooth_group(1)
	for side: float in [-1.0, 1.0]:
		# The two lobes of the tail, spread like a swallow's.
		_fin(st, [Vector3(side * .008, .036, .215), Vector3(side * .006, -.034, .215)],
			[Vector3(side * .20, .060, .50), Vector3(side * .035, -.055, .43)], side * .055, 0.62)
		_fin(st, [Vector3(side * .105, -.030, -.250), Vector3(side * .108, -.036, -.170)],
			[Vector3(side * .235, -.075, -.090), Vector3(side * .165, -.070, -.045)], .02, 0.30, 1.0)
	_fin(st, [Vector3(0, .135, -.20), Vector3(0, .10, .06)], [Vector3(0, .212, -.05), Vector3(0, .128, .14)], 0.0, 0.25)
	for side: float in [-1.0, 1.0]:
		_eye(st, Vector3(side * .084, .050, -.402), .036)
	st.generate_normals()
	st.index()
	_mesh = st.commit()
	return _mesh


static func _body(st: SurfaceTool) -> void:
	for i in BODY.size() - 1:
		for k in AROUND:
			for corner: Array in CORNERS:
				_skin(st, i + corner[0], k + corner[1])


static func _skin(st: SurfaceTool, i: int, k: int) -> void:
	var ring: Array = BODY[i]
	var a := TAU * k / AROUND
	var along: float = ring[0]
	var up := cos(a)
	st.set_color(Color(0, .55 + .45 * smoothstep(-.7, .3, up) - .16 * smoothstep(.9, 1.0, up), 0, 0))
	st.add_vertex(Vector3(sin(a) * ring[1], up * ring[2] + .01, along - .5))


## A thin fin from its root to its edge, curved by `sag`.
static func _fin(st: SurfaceTool, root: Array, edge: Array, sag: float, pale: float, rows := 0.0) -> void:
	const LONG := 4
	const WIDE := 4
	for i in LONG:
		for j in WIDE:
			for corner: Array in CORNERS:
				var u := float(i + corner[0]) / LONG
				var v := float(j + corner[1]) / WIDE
				var a: Vector3 = root[0].lerp(root[1], v)
				var b: Vector3 = edge[0].lerp(edge[1], v)
				var p := a.lerp(b, u)
				p.z -= .045 * sin(PI * v) * u * u # a scalloped edge
				p += Vector3(sag * sin(PI * u) * .5, .012 * sin(PI * v) * u, 0)
				st.set_color(Color(pale * (.4 + .6 * u), .92, 0, rows * u))
				st.add_vertex(p)


static func _eye(st: SurfaceTool, at: Vector3, radius: float) -> void:
	st.set_smooth_group(2)
	for i in 4:
		for k in 8:
			for corner: Array in CORNERS:
				var down: float = PI * (i + corner[0]) / 4.0
				var about: float = TAU * (k + corner[1]) / 8.0
				var out := Vector3(sin(down) * cos(about), cos(down), sin(down) * sin(about))
				st.set_color(Color(0, 1, 1, 0))
				st.add_vertex(at + out * radius)
