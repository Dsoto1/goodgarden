extends "res://scripts/world/woodland.gd"
## A little reading nook for the bluebird. The wood, leaves and flowers
## share the same vertex-painted surface as the surrounding hedgerows.
## The nook and its ornaments are baked together. The bird has its own
## single surface so it can hop up from its perch to greet the child.

# Low boughs in pairs, leaving a window on the book roof.
const BOUGHS := [
	Vector3(-.61, 1.84, .29), Vector3(.62, 1.95, .32),
	Vector3(-.56, 2.05, -.4), Vector3(.58, 1.83, -.35), Vector3(.02, 1.9, -.64),
]
const FRUIT := [
	Vector3(-.76, 1.79, .69), Vector3(.65, 2.0, .82), Vector3(.05, 2.24, .88),
	Vector3(.8, 1.65, -.65), Vector3(-.76, 2., -.78), Vector3(-.32, 2.59, .55),
	Vector3(1.05, 1.91, .35), Vector3(-.15, 1.76, -1.01), Vector3(-1.02, 1.78, .16),
	Vector3(.32, 2.58, .46), Vector3(.23, 2.32, -.75), Vector3(-.47, 1.64, -.07),
]


func grow() -> ArrayMesh:
	_start(194)
	# Roots with little pockets of buttercups, pinks and daisies.
	for i in 7:
		var ray := Vector3.BACK.rotated(Vector3.UP, TAU*i/7.)
		_twig(Vector3.UP*.29, ray*.54, .15, .03, BARK)
		_crown(ray*.39, Vector3(.24, .18, .23), MOSS)
		for j in 2:
			var sprig := ray.rotated(Vector3.UP, .27*j-.08)
			_spray(sprig*.5, .32-.1*j+.055*sin(i*3.), (i+j)%4, j == 0)
	_bent_trunk()
	for i in BOUGHS.size():
		var tip: Vector3 = BOUGHS[i]
		var bend := Vector3(tip.x*.78, tip.y-.42, tip.z*.72)
		_twig(Vector3(-.04, 1.08+.06*i, 0), bend.lerp(tip, .06), .13, .095, BARK, 7)
		_twig(bend-Vector3.UP*.07, tip, .105, .058, BARK, 7)
		_crown(tip, Vector3(.51, .43, .48), Color("479458") if i%2 else Color("619c41"))
		_crown(tip+Vector3(-.07, .26, -.08), Vector3(.39, .31, .38), Color("9bc145"))
		# A fringe of folded leaves pointing out through the scallops.
		var out := Vector3(tip.x, 0, tip.z).normalized()
		for j in 4:
			# Give the first apple a clear outline against the left bough.
			var spread := 1.29 if i == 0 and j == 3 else j*.6-.9
			var axis := out.rotated(Vector3.UP, spread)
			var stem := tip+axis*.32+Vector3.UP*.11
			_leaf(stem, axis*.26+Vector3.UP*(.08+.09*(j%2)), .075, Color("b1ce45"))
			if j%2:
				_bloom(stem+axis*.165, .126, PETALS[1 if (i+j)%3 else 0], 5, i*.3)
	_crown(Vector3(0, 2.23, .46), Vector3(.58, .4, .48), Color("558f46"))
	_crown(Vector3(.03, 2.35, -.12), Vector3(.8, .44, .74), Color("7bb14f"))
	_crown(Vector3(-.09, 2.59, .06), Vector3(.59, .41, .52), Color("a9c941"))
	for i in 9:
		var ray := Vector3.BACK.rotated(Vector3.UP, TAU*i/9.)
		var stem := ray*.51+Vector3.UP*(2.51+.09*sin(i*4.))
		_leaf(stem, ray*.17+Vector3.UP*.21, .082, Color("cde258"))
		_bloom(stem+ray*.127, .125, PETALS[0 if i%2 else 3], 5, i*.3)
	# The daisy above the roof shows where to look, even on the first day.
	_bloom(Vector3(-.32, 2.12, .84), .139, PETALS[0], 6, .4)
	_bloom(Vector3(.38, 2.25, .8), .114, PETALS[1], 5, .4)
	# A small tree. Use the hedge's local cutaway when the child is behind
	# the leaves, so simply standing alongside doesn't dissolve the crown.
	return _finish(.66, 0., true)


func _bent_trunk() -> void:
	var rings := [Vector4(0, -.03, 0, .34), Vector4(-.09, .38, 0, .21),
		Vector4(-.11, .7, 0, .17), Vector4(.03, 1.21, 0, .16),
		Vector4(.13, 1.65, -.01, .17), Vector4(-.08, 2.37, .05, .07)]
	for j in range(rings.size()-1):
		for i in 10:
			for k: int in [0, 1, 2, 2, 1, 3]:
				var tier: Vector4 = rings[j if k < 2 else j+1]
				var angle := TAU*(i+k%2)/10.
				var n := Vector3(cos(angle), 0, sin(angle))
				var ink := BARK.lerp(Color("ffbf64"), .25+.095*sin(angle*4.)+.12*n.x)
				_point(Vector3(tier.x, tier.y, tier.z)+n*tier.w, n, ink)

	# A honey-coloured heart in the bark for a child peeking round the back.
	var knot := Vector3(-.04, .97, -.174)
	var edge := [Vector2(0, .05), Vector2(.048, .091), Vector2(.096, .086),
		Vector2(.127, .04), Vector2(.106, -.024), Vector2(0, -.134)]
	for side: float in [-1., 1.]:
		for i in range(edge.size()-1):
			var a: Vector2 = edge[i]
			var b: Vector2 = edge[i+1]
			var left := knot+Vector3(side*a.x, a.y, .01)
			var right := knot+Vector3(side*b.x, b.y, .01)
			_stroke(knot+Vector3.FORWARD*.024, left, right, HONEY)
			_stroke(knot+Vector3.BACK*.125, right, left, HONEY.darkened(.24))


## A well-loved open book shelters the garden's little guide.
const NOOK := Transform3D(Basis(Vector3.UP, -.28), Vector3(-.1, 1.04, .31))
const PERCH := Vector3(0, -.13, .345)


static func _nest(parent: Node3D) -> void:
	var home := Node3D.new()
	home.name = "ReadingNook"
	parent.add_child(home)
	home.transform = NOOK
	MeshKit.box(home, Vector3(.51, .46, .42), Vector3.ZERO, "enamel")
	MeshKit.roof(home, .51, .16, .42, Vector3(0, .31, 0), "enamel")
	MeshKit.box(home, Vector3(.59, .06, .52), Vector3(0, -.23, .025), "wood_light")
	for side: float in [-1., 1.]:
		MeshKit.box(home, Vector3(.39, .065, .54), Vector3(.16*side, .29, 0), "cloth_cream").rotation.z = -.56*side
		var cover := MeshKit.box(home, Vector3(.41, .044, .58), Vector3(.19*side, .34, 0), "cloth_red")
		cover.rotation.z = -.56*side
		cover.material_override = Style.flat(Palette.color("awning_red"))
	MeshKit.cylinder(home, .05, .05, .6, Vector3(0, .45, 0), "gold").rotation.x = PI/2
	MeshKit.cylinder(home, .157, .157, .025, Vector3(0, .025, .216), "cloth_gold", 16).rotation.x = PI/2
	MeshKit.cylinder(home, .128, .128, .02, Vector3(0, .025, .223), "hair_black", 16).rotation.x = PI/2
	MeshKit.cylinder(home, .028, .028, .22, Vector3(0, -.15, .31), "wood_light").rotation.x = PI/2


static func bluebird(parent: Node3D) -> Node3D:
	var bird := Node3D.new()
	bird.name = "Bluebird"
	parent.add_child(bird)
	bird.transform = NOOK.translated_local(PERCH)
	var home := Node3D.new()
	bird.add_child(home)
	home.position = -PERCH
	MeshKit.sphere(home, .103, Vector3(0, -.027, .316), "bird_blue", Vector3(.99, .94, 1.12), 7, 3)
	MeshKit.sphere(home, .08, Vector3(0, -.042, .367), "bird_breast", Vector3.ONE, 7, 3)
	MeshKit.sphere(home, .112, Vector3(0, .092, .36), "bird_blue", Vector3(1., .97, 1.), 10)
	for side: float in [-1., 1.]:
		MeshKit.sphere(home, .052, Vector3(side*.092, 0, .305), "bird_wing", Vector3(.6, 1.04, 1.42), 6, 3)
		MeshKit.sphere(home, .019, Vector3(side*.05, .106, .457), "hair_black", Vector3.ONE, 6, 2)
	MeshKit.cone(home, .034, .07, Vector3(0, .075, .49), "gold").rotation.x = PI/2
	StaticBatch.bake_accessories(bird)
	return bird


static func dress(hung: Node3D, counts: Vector2i, kept: Array) -> void:
	_nest(hung)
	var red := Style.flat(Palette.color("awning_red"))
	for n in counts.x:
		var at: Vector3 = FRUIT[n]
		MeshKit.sphere(hung, .119, at, "cloth_red", Vector3(1, .96, 1), 8, 4).material_override = red
		MeshKit.cylinder(hung, .012, .015, .09, at+Vector3(.01, .133, 0), "wood_dark", 5).rotation.z = -.23
		MeshKit.sphere(hung, .07, at+Vector3(-.042, .139, 0), "leaf_light", Vector3(1, .38, .54), 6, 2).rotation.z = -.42
	for n in counts.y:
		var bow := Node3D.new()
		hung.add_child(bow)
		var tip: Vector3 = BOUGHS[n]
		bow.rotation.y = atan2(tip.x, tip.z)*(.42 if n < 2 else 1.)
		bow.position = tip+Vector3(0, -.403, 0)+Vector3.BACK.rotated(Vector3.UP, bow.rotation.y)*.23
		MeshKit.cylinder(bow, .013, .013, .33, Vector3(0, .166, 0), "gold", 5)
		var dye := Style.flat(Milestones.ribbon(kept[n]))
		for side: float in [-1., 1.]:
			var loop := MeshKit.sphere(bow, .1, Vector3(.105*side, .02, 0), "white", Vector3(1.16, .79, .49), 6, 3)
			loop.rotation.z = .33*side
			loop.material_override = dye
			var tail := MeshKit.box(bow, Vector3(.08, .235, .028), Vector3(.067*side, -.116, -.015), "white")
			tail.rotation.z = .41*side
			tail.material_override = dye
		MeshKit.sphere(bow, .061, Vector3(0, 0, .033), "gold", Vector3.ONE, 6, 2)
	StaticBatch.bake_accessories(hung, true)
