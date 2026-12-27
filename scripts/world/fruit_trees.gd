extends "res://scripts/world/woodland.gd"
## Small fruit trees by the pond path. Each tree has a different leader,
## with open space between the low branches. A tree, its blossom and its
## fruit share the same boughs, wind and cutaway, each on one surface.

const SHOOTS := [Color("256650"), Color("428844"), Color("709d39"), Color("95bc47")]
const BLUSH := [Color("ed8298"), Color("ffcad4"), Color("fff5df")]
const REACH := 1.16
const BLOOMS := 24
const APPLES := 10
const BEND := [-.16, .12, -.06]
const HEIGHT := [1.0, 1.11, .92]
## Over the piano a broad left arm, a taller tree with a split leader,
## then a low, spreading crown by the basket. Use the same points for
## the fruit so that it follows each tree instead of a spherical shell.
const TIPS := [
	[Vector3(-.77, 1.71, .07), Vector3(.64, 1.87, -.06), Vector3(-.32, 2.17, -.27),
		Vector3(-.08, 1.86, .31), Vector3(-.07, 2.43, .04)],
	[Vector3(.57, 1.67, .14), Vector3(-.54, 1.98, .02), Vector3(.17, 2.09, -.28),
		Vector3(.16, 1.95, .24), Vector3(-.13, 2.45, -.05)],
	[Vector3(-.65, 1.9, -.17), Vector3(.72, 1.81, -.06), Vector3(.08, 1.91, -.4),
		Vector3(-.29, 1.68, .27), Vector3(.24, 2.25, .11)],
]


static func plant(parent: Node3D, mesh: ArrayMesh, at: Vector3, label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = label
	mi.position = at
	parent.add_child(mi)
	return mi


## A knuckle low on the trunk, three visible roots, a patch of wood sorrel.
func _foot(lean: float, size: float) -> Vector3:
	var bend := Vector3(-lean * .47, .48, -.025) * size
	var fork := Vector3(lean, .95, 0) * size
	_twig(Vector3.DOWN * .045, bend * 1.12, .149 * size, .092 * size, BARK, 8)
	_twig(bend, fork * 1.08, .1 * size, .072 * size, BARK, 7)
	_crown(Vector3.UP * .014, Vector3(.42, .046, .31) * size, Color("714c35"))
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 1.26 * i + lean) * size
		_twig(Vector3.UP * .22 * size, ray * .34, .065 * size, .018 * size, BARK)
		for j in 3:
			var axis := ray.rotated(Vector3.UP, .65 * j)
			_leaf(ray * .23, axis * .16 + Vector3.UP * (.08 + .055 * j) * size, .052 * size, SHOOTS[j])
	return fork


## Roughly fan-shaped, with an elbow on the sunward side. The far arm
## fills the back so there's a silhouette when coming from the watermill.
func _tip(i: int, arm: int) -> Vector3:
	var p: Vector3 = TIPS[i][arm]
	return Vector3(p.x, p.y * HEIGHT[i], p.z)


## Broken edges in the light. Paired leaves along the rim are big enough to
## read as brush strokes at the size of a child's hand on a tablet.
func _sprig(p: Vector3, ray: Vector3, size: float, tint: Color) -> void:
	var base := p - ray * (.32 * size)
	_leaf(base, (ray + Vector3.UP * .48) * size, .32 * size, tint)
	_leaf(base, (ray.rotated(Vector3.UP, 1.13) * .83 + Vector3.UP * .18) * size, .27 * size, tint.darkened(.16))
	_leaf(base, (ray.rotated(Vector3.UP, -1.2) * .76 + Vector3.UP * .67) * size, .31 * size, tint.lightened(.09))


func _bough(p: Vector3, radius: float, depth: float, tone: int) -> void:
	var shade: Color = SHOOTS[tone]
	_crown(p, Vector3(1, .63, depth) * radius, shade)
	for j in 5:
		var angle := j * TAU / 5.0 + p.x * .7
		var ray := Vector3(cos(angle), 0, sin(angle))
		var fringe := p + (ray * Vector3(.68, 0, .68 * depth) + Vector3.UP * (.24 + .22 * sin(3.5 * j + p.y))) * radius
		var tint := shade.lerp(SHOOTS[3], _rng.randf_range(.08, .65))
		_crown(fringe, Vector3(.46, .37, .47 * depth) * radius, tint)
		_sprig(fringe + (ray * .32 + Vector3.UP * .17) * radius, ray, radius * .42, tint)
		_sprig(fringe + Vector3.UP * .28 * radius, ray.rotated(Vector3.UP, .43), radius * .43, SHOOTS[3])
		_leaf(p + ray * radius * .78, (ray * .53 + Vector3.DOWN * .36) * radius, .12 * radius, shade)


## Three bare-root whips bundled in the nursery crate.
func nursery() -> ArrayMesh:
	_start(612)
	for k in 3:
		var root := Vector3((k - 1) * .114, .16, 0)
		var head := root + Vector3((k - 1) * .2, 1.12 if k == 1 else .88, .08 * sin(k * 3.9))
		_twig(root, head, .033, .012, BARK)
		for j in 3:
			var at := root.lerp(head, .5 + .24 * j)
			var out := Vector3.RIGHT.rotated(Vector3.UP, 3.4 * j + k)
			_twig(at, at + out * .13 + Vector3.UP * .08, .012, .007, BARK, 3)
			_sprig(at + out * .13 + Vector3.UP * .08, out, .174, SHOOTS[j + 1])
	_twig(Vector3(-.21, .38, .03), Vector3(.21, .39, .03), .036, .04, Color("d97a46"))
	return _finish(.38, .54)


func apple_tree(i: int, young: bool) -> ArrayMesh:
	_start(351 + i)
	var fork := _foot(BEND[i], .82 if young else 1.)
	if young:
		# A ribbon marks the child's new sapling until it can stand alone.
		_twig(Vector3(.16, 0, 0), Vector3(.16, 1.04, 0), .029, .025, Color("a57244"))
		_twig(fork, Vector3(.17, fork.y, 0), .041, .044, Color("dc7353"))
		_leaf(Vector3(.16, fork.y, 0), Vector3(.19, -.12, .11), .045, Color("f6ad47"))
	for arm in (3 if young else 5):
		var end := _tip(i, arm)
		if young:
			end *= Vector3(.59, .76, .68)
		# Stagger the two forks so the branches don't all meet in a star.
		var start := fork if arm < 2 else fork.lerp(_tip(i, arm % 2), .23 if not young else .12)
		if arm >= 2:
			_twig(fork, start, .072, .058, BARK)
		var elbow := start.lerp(end, .6) + Vector3(end.x * .17, -.15, -.03)
		_twig(start, elbow + (elbow - fork) * .09, .076, .048, BARK)
		_twig(elbow, end, .055, .017, BARK)
		_bough(end, .273 if young else .49, .89, [0, 1, 1, 1, 2][arm])
	if not young:
		# Grasses and low crabapple suckers at the feet of the mature trees.
		for j in 7:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
			var h := _rng.randf_range(.14, .26)
			_sprig(ray * .32, ray, h, SHOOTS[2])
			if j % 2:
				_spray(ray * .44, h, 0, false)
	return _finish(.38, REACH)


## Alternating sun and shade on a small dimpled apple. The stem disappears
## into the leaves instead of hanging in the air in front of the tree.
func _apple(p: Vector3, radius: float, index: int) -> void:
	var tint := Color("e63b36") if index % 3 else Color("ff6537")
	var profile := [Vector2(0, -.83), Vector2(.69, -.77), Vector2(1, .21), Vector2(.71, .86), Vector2(0, .71)]
	for j in 7:
		var l := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 7.)
		var r := Vector3.RIGHT.rotated(Vector3.UP, TAU * (j + 1) / 7.)
		for k in 4:
			var a: Vector2 = profile[k]
			var b: Vector2 = profile[k + 1]
			var lo := p + Vector3.UP * a.y * radius
			var hi := p + Vector3.UP * b.y * radius
			var ink := tint.darkened(.31 - k * .09)
			if k > 0:
				_stroke(lo + l * a.x * radius, hi + l * b.x * radius, lo + r * a.x * radius, ink)
			if k < 3:
				_stroke(hi + l * b.x * radius, hi + r * b.x * radius, lo + r * a.x * radius, ink)
	var stem := p + Vector3(.18, 1.48, -.49) * radius
	_twig(p, stem, .009, .008, BARK, 3)
	_leaf(stem, Vector3(.113 if index % 2 else -.107, .039, .022), .039, SHOOTS[2])
	_stroke(p + Vector3(-.54, .49, .69) * radius, p + Vector3(-.15, .62, .8) * radius,
		p + Vector3(-.24, .27, .99) * radius, Color("fff1b3"))


func crop(i: int, blossom: bool) -> ArrayMesh:
	_start(508 + i)
	for k in (BLOOMS if blossom else APPLES):
		var arm := k % 5
		var angle := floorf(k / 5.) * 2.4 + .34 * i + .48 * arm
		if not blossom:
			angle = (-.65 if k < 5 else .78) + .21 * sin(i + arm)
		var out := Vector3(sin(angle), 0, cos(angle))
		var p := _tip(i, arm) + out * .445
		if blossom:
			p.y += .06 + .12 * sin(k * 1.7)
			_bloom(p, .104, BLUSH[k % 3], 5, angle)
			_bloom(p + Vector3(.09, .056, .046), .061, BLUSH[2], 5, angle + .45)
		else:
			p.y -= .155 + .068 * sin(k * 2.2)
			_apple(p, .113, k)
	return _finish(.38, REACH)


func fig_base() -> ArrayMesh:
	_start(16)
	_foot(-.048, .85)
	return _finish(.0, .92)


## Parent pivots 78 cm above ground when shaken. Keep fruit on the near
## face and clear of the leaves for the whole drop into the basket.
func fig_fan(stems: Array) -> ArrayMesh:
	_start(76)
	for j in 5:
		var p: Vector3 = [Vector3(-.6, .63, -.05), Vector3(.58, .7, -.08),
			Vector3(-.08, .67, .016), Vector3(.32, 1.04, -.13), Vector3(-.29, .96, -.13)][j]
		var elbow := Vector3(p.x * .62, p.y * .3, -.04)
		_twig(Vector3(-.04, 0, 0), elbow, .066, .038, BARK)
		_twig(elbow, p, .045, .016, BARK)
		_bough(p, .365, .56, [1, 0, 1, 2, 2][j])
	for stem: Vector3 in stems:
		var head := stem - Vector3.UP * .78
		_twig(head + Vector3(.03, .23, -.27), head + Vector3.UP * .07, .016, .009, BARK, 3)
		_leaf(head + Vector3.UP * .13, Vector3(-.12, .029, -.028), .049, SHOOTS[2])
	return _finish(.18, .92)
