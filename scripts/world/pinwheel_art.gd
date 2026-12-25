extends RefCounted
## Folded paper on a stick, and the daisies round it. Each shape is painted
## into one small mesh with the garden's own material, so the wheel can turn
## and a flower can bow without another shader or a single bone.

const BLADES := 5
const STEP := TAU / BLADES
const RADIUS := .5
const PETALS := 12
const CREAM := Color("f4e8cb")
const WHITE := Color("fbf6ea")
const PIPING := Color("dba54d")
const LEAF := Color("4f8f45")
const LEAF_LIGHT := Color("8fc05a")

var _st := SurfaceTool.new()


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


## The five sheets and their brass button, facing +z. The first sheet stands
## upright, and the others follow it clockwise.
static func wheel(parent: Node3D, sheets: Array) -> void:
	var brush := new()
	for i in BLADES:
		brush._sheet(PI / 2.0 - i * STEP, _dye(sheets[i]))
	brush._finish(parent)
	MeshKit.cylinder(parent, .03, .03, .15, Vector3(0, 0, .015), "wood_dark", 6).rotation.x = PI / 2.0
	MeshKit.cylinder(parent, .068, .076, .022, Vector3(0, 0, .098), "cloth_gold", 12).rotation.x = PI / 2.0
	MeshKit.sphere(parent, .058, Vector3(0, 0, .11), "gold", Vector3(1, 1, .72), 12, 6)
	MeshKit.sphere(parent, .017, Vector3(-.019, .023, .147), "flour", Vector3(1, .8, .5), 6, 3)
	StaticBatch.bake_accessories(parent)
	(parent.get_child(0) as MeshInstance3D).material_override = paper()


## The garden's own colours, a little deeper: thin paper stands in full sun.
static func _dye(name: String) -> Color:
	var c := Palette.color(name)
	c.s = minf(c.s * 1.22, 1.0)
	return c.darkened(.13)


## Snow doesn't settle on something that turns, and the camera doesn't cut a
## hole in it: the child stands beside the toy, not behind a wall.
static func paper() -> ShaderMaterial:
	return Style.material("solid", {"stays_whole": true, "use_vertex_color": true, "vertex_pattern": true, "snow_cover": 0.0, "wrap": .5, "rim_strength": .06})


## One corner of the paper stays behind as the tip, the other is rolled over
## to the button. Every line along the tip stays straight, as paper does.
func _sheet(angle: float, dye: Color) -> void:
	var out := Vector3(cos(angle), sin(angle), 0)
	var side := Vector3(out.y, -out.x, 0) # clockwise: the closed side leads
	var tip := (out * .97 - side * .24) * RADIUS
	var loop := func(s: float) -> Vector3:
		var belly := pow(sin(PI * s), .8)
		return (out * .33 * belly + side * .46 * belly) * RADIUS + Vector3.BACK * (.012 + .084 * s + .042 * sin(PI * s))
	var at := func(s: float, q: float) -> Vector3:
		return loop.call(s) + tip * q * (1. - s)
	const ALONG := 8
	const OUT := [0., .4, .78, .93, 1.]
	var pale := dye.lerp(CREAM, .22)
	var trim := PIPING if dye.get_luminance() > .7 else CREAM
	for i in ALONG:
		var s0 := float(i) / ALONG
		var s1 := float(i + 1) / ALONG
		for j in OUT.size() - 1:
			var hem: bool = j == OUT.size() - 2
			var quad := []
			for c: Vector2 in [Vector2(s0, OUT[j]), Vector2(s1, OUT[j]), Vector2(s0, OUT[j + 1]), Vector2(s1, OUT[j + 1])]:
				var p: Vector3 = at.call(c.x, c.y)
				var along: Vector3 = at.call(minf(c.x + .01, 1.), c.y) - at.call(maxf(c.x - .01, 0.), c.y)
				var n := tip.cross(along).normalized()
				# Deep in the fold the colour pools, and thins to the edge.
				var shade := lerpf(.24, 0., smoothstep(0., .75, c.y + .5 * sin(PI * c.x)))
				quad.append([p, n, trim if hem else dye.darkened(shade), trim.darkened(.06) if hem else pale.darkened(shade * 1.4)])
			for k: int in [0, 1, 2, 2, 1, 3]:
				_dot(quad[k][0], quad[k][1], quad[k][2])
			for k: int in [0, 2, 1, 1, 2, 3]:
				_dot(quad[k][0], -quad[k][1], quad[k][3])


## A daisy's stem with its narrow leaves, one unit tall.
static func stem(parent: Node3D) -> void:
	var brush := new()
	MeshKit.cylinder(parent, .02, .031, 1., Vector3.UP * .5, "leaf", 5)
	for i in 4:
		var a := 2.4 * i + .5
		var reach := Vector3(cos(a), 0, sin(a))
		brush._blade(Vector3.UP * (.03 + .13 * i), reach * (.40 - .05 * i) + Vector3.UP * (.26 - .02 * i), .062, LEAF_LIGHT if i % 2 else LEAF)
	brush._finish(parent)
	StaticBatch.bake_accessories(parent)


## The open flower, looking along +z with its stem at the origin.
static func head(parent: Node3D) -> void:
	var brush := new()
	for i in PETALS:
		var a := TAU * i / PETALS
		brush._petal(Vector3(cos(a), sin(a), 0), .128 if i % 2 else .117, WHITE if i % 3 else CREAM)
	brush._finish(parent)
	MeshKit.sphere(parent, .045, Vector3(0, 0, .012), "gold", Vector3(1, 1, .62), 9, 4)
	MeshKit.sphere(parent, .026, Vector3(0, .004, .031), "cloth_gold", Vector3(1, 1, .5), 7, 3)
	StaticBatch.bake_accessories(parent)


## A single petal on the wind, or a flake of snow shaken from the paper.
static func petal() -> ArrayMesh:
	var brush := new()
	brush._petal(Vector3.RIGHT, .13, WHITE)
	return brush._mesh()


## The flash on the brass: a soft gold star, bright at its heart.
static func glint() -> ArrayMesh:
	var brush := new()
	for i in 8:
		var a := i * PI / 4.
		var here := Vector3(cos(a), sin(a), 0) * (1. if i % 2 == 0 else .17)
		var next := Vector3(cos(a + PI / 4.), sin(a + PI / 4.), 0) * (.17 if i % 2 == 0 else 1.)
		brush._dot(Vector3.BACK * .05, Vector3.BACK, Color.WHITE)
		brush._dot(next, Vector3.BACK, Color("ffd76a"))
		brush._dot(here, Vector3.BACK, Color("ffd76a"))
	return brush._mesh()


## A cupped petal, narrow at the button and rounded at the end.
func _petal(way: Vector3, length: float, ink: Color) -> void:
	var across := Vector3(-way.y, way.x, 0)
	var spine := [way * .03, way * length * .68 + Vector3.BACK * .012, way * length]
	var wide := [.009, .021, .009]
	for j in 2:
		for face: int in [1, -1]:
			var n := (Vector3.BACK - way * .25).normalized() * face
			var a: Vector3 = spine[j] - across * wide[j]
			var b: Vector3 = spine[j] + across * wide[j]
			var c: Vector3 = spine[j + 1] - across * wide[j + 1]
			var d: Vector3 = spine[j + 1] + across * wide[j + 1]
			var root := ink.darkened(.16) if j == 0 else ink
			for v: Array in ([[a, root], [b, root], [c, ink], [c, ink], [b, root], [d, ink]] if face > 0 else [[a, root], [c, ink], [b, root], [b, root], [c, ink], [d, ink]]):
				_dot(v[0], n, v[1])


## A folded leaf from `foot`, its middle rib a little lower than its edges.
func _blade(foot: Vector3, reach: Vector3, wide: float, ink: Color) -> void:
	var across := reach.cross(Vector3.UP).normalized() * wide
	var middle := foot + reach * .5
	var tip := foot + reach + Vector3.DOWN * reach.length() * .16
	for side: float in [-1., 1.]:
		var edge := middle + across * side + Vector3.UP * .02
		var n := (middle - foot).cross(edge - foot).normalized()
		if n.y < 0.:
			n = -n
		var tint := ink if side < 0. else ink.lightened(.1)
		for face: int in [1, -1]:
			for v: Vector3 in ([foot, edge, tip] if side * face > 0. else [foot, tip, edge]):
				_dot(v, n, tint.darkened(.25) if v == foot else tint)


func _dot(at: Vector3, normal: Vector3, ink: Color) -> void:
	_st.set_normal(normal)
	_st.set_color(ink)
	_st.set_uv2(Vector2.ZERO)
	_st.add_vertex(at)


func _mesh() -> ArrayMesh:
	_st.index()
	return _st.commit()


func _finish(parent: Node3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = _mesh()
	part.material_override = Style.material("solid", {"use_vertex_color": true})
	parent.add_child(part)
