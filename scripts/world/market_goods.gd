extends "res://scripts/world/market_paint.gd"
## Four market tables, each with its own silhouette and cloth. Preserve the
## food words at Tobias's. The other tables are scenery, never new jobs.

const Cloth := preload("res://scripts/world/market_cloth.gd")
const BERRY := Color("b6284c")
const PLUM := Color("633a90")
const RED := Color("ea3c32")
const HONEY := Color("ee8613")
const CRUST := Color("db7322")
const COTTON := [Color("4081b8"), Color("cb4941"), Color("32886d"), Color("c24938")]


func lay(stall: Node3D, index: int) -> Node3D:
	start()
	_runner(COTTON[index], [Cloth.STAR, Cloth.HEART, Cloth.LEAF, Cloth.HEART][index])
	piece(stall, "TableLinen")
	var goods := Node3D.new()
	goods.name = "BreadGoods" if index == 0 else "Goods"
	goods.position.y = .808
	stall.add_child(goods)
	match index:
		0: _baker(goods)
		1: _garden(goods)
		2: _fruit(goods)
		3: _pantry(goods)
	return goods


## A striped runner with a scalloped end facing the approaching child.
## Keep the central rail free for the child's labels and the night cloth.
func _runner(dye: Color, motif: Array) -> void:
	var bands := [-.255, -.218, -.197, -.166, .166, .197, .218, .255]
	for i in 7:
		var ink: Color = [dye, CREAM, dye, dye.lightened(.14), dye, CREAM, dye][i]
		var a: float = bands[i]
		var b: float = bands[i + 1]
		quad(Vector3(-.983, .806, a), Vector3(.983, .806, a), Vector3(.983, .806, b), Vector3(-.983, .806, b), ink)
		for side: float in [-1., 1.]:
			var top := Vector3(.983 * side, .806, 0)
			var lo := Vector3(.983 * side, .724, 0)
			var steps := 10 if i == 3 else 2
			for j in steps:
				var first := lerpf(a, b, j / float(steps)) * -side
				var last := lerpf(a, b, (j + 1) / float(steps)) * -side
				var left := Vector3.BACK * first
				var right := Vector3.BACK * last
				var y := Vector3(.953 * side, .421 - .038 * cos(first * 40.), first)
				var z := Vector3(.953 * side, .421 - .038 * cos(last * 40.), last)
				quad(top + left, top + right, lo + right, lo + left, ink)
				quad(lo + left, lo + right, z, y, ink)
				quad(y, z, z - Vector3.UP * .025, y - Vector3.UP * .025, CREAM)
	for side: float in [-1., 1.]:
		_patch(Vector3(.984 * side, .553, 0), motif, CREAM, .012, -Vector3.BACK * side)


func _patch(centre: Vector3, points: Array, ink: Color, step: float, right := Vector3.RIGHT) -> void:
	var prev: Vector2 = points.back()
	for next: Vector2 in points:
		tri(centre, centre + (right * prev.x + Vector3.UP * prev.y) * step,
			centre + (right * next.x + Vector3.UP * next.y) * step, ink)
		prev = next


func _baker(goods: Node3D) -> void:
	var p := Vector3(-.58, 0, .05)
	basket(p, .22, .147)
	for k in 6:
		var centre := p + Vector3.UP * .245 if k == 5 else p + Vector3(.13, .168, 0).rotated(Vector3.UP, k * TAU / 5.)
		roundel(centre, Vector3(.105, .077, .09), CRUST.lightened(.07 * (k % 3)))
		for n: float in [-.032, .032]:
			stroke(centre + Vector3(n - .025, .065, -.034), centre + Vector3(n + .022, .067, .032), .011, CREAM)
	piece(goods, "Buns")
	preserve(Vector3(-.19, 0, .14), .119, BERRY, RED)
	piece(goods, "Jam")
	for k in 2:
		var bowl := Vector3(.185 + .371 * k, 0, .126)
		basket(bowl, .165, .093, Color("4797a9") if k == 0 else WICKER)
		for j in 7:
			var at := bowl + Vector3(.099, .104, 0).rotated(Vector3.UP, j * TAU / 6.)
			if j == 6:
				at = bowl + Vector3.UP * .17
			if k == 0:
				turn(at, Vector3(.052, .078, .052), [Vector2(0, -1), Vector2(.94, -.48), Vector2(1, .13), Vector2(.66, .78), Vector2(0, 1)],
					[CREAM, Color("ffebcc"), Color("fff5ed"), Color.WHITE], 7)
			else:
				roundel(at, Vector3(.055, .048, .053), Color("a85026") if j % 2 else INK, 6)
				stroke(at + Vector3.UP * .031, at + Vector3.UP * .059, .023, WICKER, .008)
		piece(goods, "Eggs" if k == 0 else "Nuts")
	# Plaited bread behind the jars, propped against the lower loaf.
	for k in 2:
		for j in 9:
			var at := Vector3(-.263 + j * .102, .077 + k * .134, -.186 + (.04 if j % 2 else -.04))
			var axis := Basis(Vector3.UP, .66 if j % 2 else -.66)
			roundel(at, Vector3(.132, .085, .075), CRUST if j % 2 else Color("e89733"), 7, axis)
			stroke(at + axis * Vector3(-.055, .073, 0), at + axis * Vector3(.054, .073, 0), .009, CREAM)
	piece(goods, "Plaits")


func _garden(goods: Node3D) -> void:
	# Big cabbage leaves fold up in alternating cool and warm greens.
	for i in 2:
		var p := Vector3(-.62 + .194 * i, .15 - .027 * i, -.081 + .192 * i)
		roundel(p, Vector3(.176, .172, .175), MINT)
		for k in 7:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, k * TAU/7.)
			leaf(p + ray * .095 - Vector3.UP * .12, ray * .126 + Vector3.UP * (.221 if k % 2 else .18),
				.102, LEAF if k % 2 else Color("43914e"))
	# A pair of small copper onions at the open corner.
	for j in 2:
		var bulb := Vector3(-.266 - .138 * j, .003, .212)
		turn(bulb, Vector3.ONE * .075, [Vector2(.5, 0), Vector2(1, .67), Vector2(.83, 1.36), Vector2(.23, 1.8), Vector2(.11, 2.28)],
			[INK, Color("d68a3a"), GOLD, LEAF])
	piece(goods, "Cabbages")
	var pumpkin := Vector3(-.025, .163, -.012)
	for i in 9:
		var arm := Vector3.RIGHT.rotated(Vector3.UP, i * TAU/9)
		roundel(pumpkin + arm * .133, Vector3(.1, .17, .097), Color("ff7e11") if i % 2 else Color("ff9820"), 7)
	stroke(pumpkin + Vector3.UP * .26, pumpkin + Vector3(.049, .425, 0), .04, Color("45652d"), .024)
	leaf(pumpkin + Vector3.UP * .345, Vector3(-.162, .067, .13), .083, LEAF)
	piece(goods, "Pumpkin")
	# Shallow slatted crate with carrots tilted up at the back.
	for side: float in [-1., 1.]:
		for h: float in [.044, .132]:
			_board(Vector3(.526, h, side * .251), Vector3(.238, .035, .014))
			_board(Vector3(.526 + side * .222, h, 0), Vector3(.014, .034, .24))
		for edge: float in [-1., 1.]:
			_board(Vector3(.526 + side * .192, .096, .222 * edge), Vector3(.02, .096, .02))
	for j in 4:
		var p := Vector3(.383 + j * .093, .19, .052)
		var crown := p + Vector3(.018, .088, -.161)
		stroke(crown, p + Vector3(-.014, -.072, .164), .063, Color("fc7316"), .011)
		for n in 3:
			leaf(crown, Vector3(.081 * (n - 1), .155 + .029 * sin(j + n), -.063 * n), .037, MINT if n % 2 else LEAF)
	piece(goods, "CarrotCrate")


func _board(p: Vector3, r: Vector3) -> void:
	var a := Vector3(r.x, 0, 0)
	var b := Vector3(0, r.y, 0)
	var c := Vector3(0, 0, r.z)
	for v in [1., -1.]:
		var x: Vector3 = a * v
		var z: Vector3 = c * v
		quad(p - x + b + z, p + x + b + z, p + x - b + z, p - x - b + z, WICKER)
		quad(p + x + b + z, p + x + b - z, p + x - b - z, p + x - b + z, INK)
	quad(p - a + b - c, p + a + b - c, p + a + b + c, p - a + b + c, CREAM)


func _apple(p: Vector3, hue: Color, angle: float) -> void:
	turn(p, Vector3.ONE * .093, [Vector2(0, -.78), Vector2(.69, -.72), Vector2(1, .14), Vector2(.76, .82), Vector2(0, .68)],
		[hue.darkened(.32), hue.darkened(.08), hue, hue.lightened(.13)], 8)
	var top := p + Vector3(0, .113, .015)
	stroke(p + Vector3.UP * .056, top, .011, INK, .007)
	leaf(top, Vector3(.077, .025, 0).rotated(Vector3.UP, angle), .029, LEAF)
	tri(p + Vector3(-.048, .04, .066), p + Vector3(-.03, .048, .076), p + Vector3(-.037, .024, .087), CREAM)


func _fruit(goods: Node3D) -> void:
	var tub := Vector3(-.53, 0, -.018)
	basket(tub, .253, .148)
	for k in 7:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 7.)
		_apple(tub + ray * .172 + Vector3.UP * .192, RED if k % 3 else MINT, k)
	_apple(tub + Vector3.UP * .241, MINT, 1.5)
	piece(goods, "Orchard")
	# The extra red apples are the neighbours' share. The highest possible
	# pile is measured once, even when no apples have yet been delivered.
	for k in 3:
		_apple(tub + Vector3(.098, .336, 0).rotated(Vector3.UP, k * TAU/3.), RED, k)
	_apple(tub + Vector3.UP * .461, RED, 2.4)
	# A heart sewn on a red ribbon marks the gift even from across the square.
	var bow := tub + Vector3(0, .135, .272)
	for side: float in [-1., 1.]:
		roundel(bow + Vector3(side * .088, .012, 0), Vector3(.08, .055, .036), BERRY)
		roundel(bow + Vector3(side * .081, -.061, 0), Vector3(.046, .076, .021), RED, 7, Basis(Vector3.BACK, side * .59))
	_patch(bow + Vector3.BACK * .048, Cloth.HEART, CREAM, .009)
	var extra := piece(goods, "ApplesForNeighbours")
	StaticBatch.mark_live(extra)
	extra.hide()
	var bowl := Vector3(.006, 0, .033)
	basket(bowl, .23, .119, Color("369689"))
	for k in 4:
		var p := bowl + Vector3(.137, .103, 0).rotated(Vector3.UP, k * PI/2.)
		turn(p, Vector3.ONE * .109, [Vector2(0, -.15), Vector2(.95, .4), Vector2(.91, 1.19), Vector2(.56, 1.7), Vector2(.38, 2.27), Vector2(0, 2.32)],
			[LEAF, Color("b8c832"), Color("dbdd39"), Color("f8db44"), GOLD])
		stroke(p + Vector3.UP * .24, p + Vector3(.018, .297, 0), .012, INK, .008)
		leaf(p + Vector3.UP * .26, Vector3(-.08, .037, .049), .035, LEAF)
	piece(goods, "Pears")
	var dish := Vector3(.526, 0, .002)
	basket(dish, .251, .14)
	for k in 5:
		roundel(dish + Vector3(.156, .157, 0).rotated(Vector3.UP, k * TAU/5), Vector3(.093, .105, .09), Color("922c63"))
	for k in 3:
		var count := 6 - k
		for j in count:
			roundel(dish + Vector3(.105 - k * .025, .251 + .065 * k, 0).rotated(Vector3.UP, j * TAU/count + k),
				Vector3.ONE * .059, PLUM.lightened(.09 * (j % 3)), 6)
	leaf(dish + Vector3.UP * .412, Vector3(-.155, .042, -.102), .09, LEAF)
	piece(goods, "PlumsAndGrapes")


func _pantry(goods: Node3D) -> void:
	for i in 2:
		var r := .232 - .053 * i
		var base := Vector3(-.531, .15 * i, -.01)
		turn(base, Vector3(r, .15, r), [Vector2(.92, 0), Vector2(1, .12), Vector2(1, .87), Vector2(.93, .99), Vector2(0, 1)],
			[HONEY, GOLD, HONEY, Color("ffe481")], 14)
		turn(base, Vector3(r, .15, r), [Vector2(1.01, .34), Vector2(1.01, .54)], [Color("c26525")], 14)
	piece(goods, "Cheeses")
	for k in 3:
		var spot := Vector3(-.094 + .214 * k, 0, -.141 if k==1 else .073)
		preserve(spot, .145, BERRY if k==1 else HONEY, RED if k==1 else Color("347ca2"))
	piece(goods, "Preserves")
	var pot := Vector3(.591, 0, .003)
	turn(pot, Vector3.ONE * .171, [Vector2(.72, 0), Vector2(1, .49), Vector2(.88, 1.08), Vector2(.76, 1.16),
		Vector2(.85, 1.22), Vector2(.82, 1.33), Vector2(.7, 1.33), Vector2(0, 1.28)],
		[Color("227d89"), Color("55abac"), CREAM, INK, Color("3c8f96"), CREAM, HONEY])
	var end := pot + Vector3(.112, .466, .022)
	stroke(pot + Vector3.UP * .2, end, .018, WICKER)
	for k in 4:
		roundel(end - Vector3(.011, .026, .002) * k, Vector3(.054, .019, .052), GOLD)
	piece(goods, "HoneyDipper")
