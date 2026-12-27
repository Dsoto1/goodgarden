extends "res://scripts/world/woodland.gd"
## Garden borders, fence ends, damp margins and woodland floors.
## Each entry is a short planting, in metres (x, z, turn, scale). The
## long axis is local X. Leave gates open and the middle of lawns empty.
## The painterly meshes are shared by all sites of a kind, even on Light.

const ROSE := "rose"
const BANK := "bank"
const SHADE := "shade"
const SPIRES := "spires"
const MEADOW := "meadow"

const BORDERS := {
	# Cottage gable, outer corners of Miriam's fence, the river cottage,
	# the horse paddock and the back of the market.
	ROSE: [
		[-4.94, 1.29, 1.41, .81], [-5.18, -.05, 1.75, .65],
		[7.57, -.64, 1.43, .91], [7.62, -2.06, 1.73, .7], [20.53, 7.29, 1.74, 1.13],
		[-10.92, -23.24, 1.71, .86], [21.12, -18.63, -.17, .77],
		[-24.96, -4.84, .15, 1.18], [-24.03, -4.69, -.08, .82],
		[19.31, -33.72, -.09, 1.02],
	],
	# The pond's scalloped north shore, millrace and bridge abutments.
	# White irises grow behind the water. Keep the near rim open to fingers.
	BANK: [
		[-27.75, 4.39, .32, .97], [-26.37, 4.08, .06, .73], [-24.15, 3.99, -.24, .79],
		[-28.99, 7.95, 1.22, .82], [-23.04, -7.63, .17, 1.1], [-21.48, -8.1, .5, .86],
		[3.09, -9.86, .24, .85], [13.97, -9.05, .21, .94],
		[-20.16, -17.02, -.22, .99], [-18.53, -17.38, .35, .66],
	],
	# Low fern fans under existing trees, including the orchard's outer
	# neighbours. The space by the barn ladder is for climbing.
	SHADE: [
		[-22.93, -1.06, .19, 1.07], [-22.61, 2.05, -.75, .77],
		[-12.8, -8.31, -.13, .88], [-4.74, -9.17, .14, 1.08], [21.2, -7.14, .36, 1.19],
		[25.03, -.79, .51, .98], [25.38, -7.74, -.23, 1.18], [-31.42, 10.71, .47, 1.14],
		[-32.6, -30.83, .46, 1.2], [-30.56, -37.63, -1.22, 1.04], [-22.88, -44.4, .16, .88],
		[-12.05, -44.64, -.2, 1.12], [25.49, -42.16, 1.02, .9], [34.12, -20.06, 1.27, .96],
	],
	# Sage and violet spires beside the chapel walk, and along the
	# outside of the herb beds. Low at each end so the turns stay legible.
	SPIRES: [
		[-25.28, -22.12, .12, 1.07], [-24.04, -22.12, -.1, .69],
		[-19.09, -21.99, -.1, .76], [-17.76, -22.1, .06, 1.02],
		[20.51, 5.87, 1.5, .77], [20.58, 4.77, 1.67, .57], [7.4, 4.67, 1.41, .62],
	],
	# The far ends of paddocks, outside the rails, and grass between the
	# last apple tree and the pen. Keep the orchard path and piano bare.
	MEADOW: [
		[-24.53, -4.02, -.23, .92], [-25.88, -4.17, .17, .78],
		[-19.72, -.65, -.09, .84], [-11.29, 1.13, -.19, .73], [-10.44, .68, -.2, .65],
		[-14.92, 6.47, .26, .7], [-15.99, 6.55, -.13, .66],
		[24.54, -18.54, -.13, .87], [27.36, -18.43, .06, .78], [30.92, -18.34, .05, .89],
		[31.34, -24.88, 1.66, 1.01], [27.41, -32.96, -.18, .94], [28.78, -32.99, .18, .7],
		[3.1, -5.14, .36, .75], [3.88, -4.53, 1.04, .64],
	],
}


## Even a future change to a walking route must leave room for the whole
## border. Bank sites can overlap the water's grass exclusion rectangle.
static func sites(kind: String, clearings: Array[Dictionary]) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for spec: Array in BORDERS[kind]:
		var p := Vector2(spec[0], spec[1])
		var scale: float = spec[3]
		var margin := .86 * scale
		var open := true
		for strip: Dictionary in clearings:
			if strip.has("rect"):
				if kind != BANK and strip.rect.has_point(p):
					open = false
					break
			elif Geometry2D.get_closest_point_to_segment(p, strip.a, strip.b).distance_to(p) < strip.width * .5 + margin:
				open = false
				break
		if open and not Terrain.in_river(p.x, p.y, .32):
			var base := Vector3(p.x, Terrain.height(p.x, p.y) - .018, p.y)
			result.append(Transform3D(Basis(Vector3.UP, spec[2]).scaled(Vector3.ONE * scale), base))
	return result


## Long pointed blades with a folded spine. Broad leaves for damp banks,
## a handful of finer, shorter strokes for the grass between the paths.
func _blade(at: Vector3, v: Vector3, w: float, colour: Color) -> void:
	var crosswise := Vector3(-v.z, 0, v.x).normalized() * w
	var elbow := at + v * .46 + Vector3.UP * v.y * .24
	_stroke(at, elbow + crosswise, at + v, colour)
	_stroke(at, at + v, elbow - crosswise, colour.darkened(.17))


func grass(wispy: bool) -> ArrayMesh:
	_start(904 if wispy else 642)
	for j in (16 if wispy else 10):
		var ray := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var p := ray * (.052 + .015 * j)
		var h := _rng.randf_range(.135, .33) if wispy else _rng.randf_range(.065, .18)
		var ink := Color("c2d261") if j % 3 else Color("91b441")
		_blade(p, (Vector3.UP + ray * .67) * h, .034 if wispy else .029, ink)
	return _finish(.87)


func _fern(at: Vector3, height: float) -> void:
	for j in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
		var side := ray.cross(Vector3.UP)
		var h := height * (.8 + .16 * sin(j * 1.5))
		var step := ray * h * 1.21 + Vector3.UP * h
		_blade(at, step, .031, Color("77ac4c"))
		for k in 4:
			var f := .22 + .17 * k
			var start := at + step * f + Vector3.UP * h * sin(f * PI) * .2
			for turn: float in [-1., 1.]:
				_leaf(start, (side * turn + ray * .76 + Vector3.UP * .18) * h * (.45 - f * .27), .036, Color("69a655") if j%2 else Color("38855c"))


func border(kind: String) -> ArrayMesh:
	_start(894 + kind.length())
	for j in 14:
		var a := j * 2.4
		var ray := Vector3(cos(a), 0, sin(a))
		var at := Vector3(.62 * cos(a), 0, .24 * sin(a))
		_blade(at, (ray * .76 + Vector3.UP) * _rng.randf_range(.12, .31), .04, Color("89ab49"))
	for j in 3:
		var at := Vector3((j - 1) * .41, 0, .14 if j == 1 else -.045)
		var size: float = [.71, 1., .53][j]
		match kind:
			SHADE:
				_fern(at, .41 * size)
			ROSE:
				var centre := at + Vector3.UP * .27 * size
				_crown(centre, Vector3(.42, .36, .36) * size, Color("30734d"))
				for k in 6:
					var ray := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
					var tip := centre + (ray * .26 + Vector3.UP * (.2 + .14 * sin(k * .97))) * size
					_crown(tip, Vector3(.18, .133, .154) * size, Color("589640"))
					_leaf(tip, (ray + Vector3.UP * .53) * .24, .071, Color("98ba4a"))
					if ray.z > -.12:
						_bloom(tip + ray * .105 + Vector3.UP * .086, .096 * size, Color("ff9581") if k % 2 else Color("ffe4bc"), 6, float(k))
			MEADOW:
				for k in 3:
					_spray(at + Vector3(.13 * cos(k * 2.4), 0, .16 * sin(k * 2.4)), size * (.27 + k * .083), 0 if k else 3, false)
			BANK, SPIRES:
				for k in 10:
					var ray := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
					var h := size * _rng.randf_range(.48, .85)
					_blade(at + ray * .068, (ray * .48 + Vector3.UP) * h, .052, Color("70ad76") if kind == BANK else Color("82ac68"))
					if k % 3:
						continue
					var tip := at + (ray * .32 + Vector3.UP) * h
					_twig(at, tip, .012, .008, MOSS, 3)
					if kind == BANK:
						_bloom(tip, .104 * size, Color("fff1cf"), 4, k)
					else:
						for b in 4:
							_bloom(tip - Vector3.UP * .044 * b, (.049 + .009 * b) * size, Color("a07ce1").lightened(.09 * (3 - b)), 4, k + b)
	return _finish(.78)
