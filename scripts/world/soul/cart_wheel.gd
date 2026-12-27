extends VillageStory
## The flour cart's wheel.
##
## One spring morning Mr. Tobias's cart has lost a wheel: its axle rests on a
## block and the sacks are down on the ground. For two days Mr. Amos has the
## wheel on his trestle, with new spokes in it. Then the cart stands on both
## wheels again, and for the next few mornings a loaf in a cloth lies on its
## tail for him. It stays mended: the new spokes are paler than the old for a
## long time, and a red ribbon stays on the hub.
##
## The next year it is the turn of the other wheel.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")

## The day each wheel comes off (west, east).
const OFF := [11, 130]
const ON_THE_BENCH := 2 # days after that
const MENDED := 4
const THANKS := 3 # mornings with a loaf on the tail
const WHOLE := 0
const BROKEN := 1
const BENCH := 2
const THANKED := 3
const KEPT := 4
## The trestle beside the cart, in the village's own space.
const TRESTLE := Vector3(5.65, 0, -8.55)
const OLD := Color("6f4a30")
const FRESH := Color("e6c792")

var _trestle: StaticBody3D


func _init() -> void:
	who = "amos"
	friend = "Mr. Amos"
	small = true


func prepare(region: Region) -> void:
	if region.region_id != "village":
		return
	# On the cart itself, so that it comes along when the cart makes room for
	# the Christmas tree.
	var here := Node3D.new()
	here.name = "FlourCartWheel"
	here.position = region.CART
	here.rotation.y = region.CART_TURN
	StaticBatch.mark_live(here)
	region.flour_cart.add_child(here)
	sites["village"] = here
	_trestle = MeshKit.solid(region, Vector3(0.95, 0.6, 0.95), TRESTLE + Vector3(0, 0.3, 0))


## Which wheel it is about by `day`, and how far that has come.
func _chapter(day: int) -> Array:
	var wheel := 1 if day >= OFF[1] else 0
	var d: int = day - OFF[wheel]
	if d < 0:
		return [wheel, WHOLE]
	if d < ON_THE_BENCH:
		return [wheel, BROKEN]
	if d < MENDED:
		return [wheel, BENCH]
	return [wheel, THANKED if d < MENDED + THANKS else KEPT]


func stage(day: int) -> int:
	return _chapter(day)[1]


func look(day: int) -> String:
	return "%s %d %d %s" % [_chapter(day), _weathered(day, 0) * 10.0, _weathered(day, 1) * 10.0, Days.raining(day)]


## 0 for spokes just made, 1 for as old as they will ever look.
func _weathered(day: int, wheel: int) -> float:
	return clampf(floorf((day - OFF[wheel] - MENDED) / 14.0) / 5.0, 0.0, 1.0)


func habits() -> Array[String]:
	return ["mallet", "sight"]


func weave(round: Round, day: int) -> void:
	if stage(day) != BENCH or Christmas.on():
		return
	var at := TRESTLE + Vector3(0.88, 0, 0.12)
	for leg: Array in [[7.4, -7.95, 0.05, 0.0, ""], [at.x, at.z, 6.4, PI / 2.0 - 0.13, "mallet"], [at.x, at.z, 4.6, PI / 2.0 - 0.13, "sight"], [7.4, -7.95, 0.05, 0.0, ""]]:
		round.route.append(stop_at(leg[0], leg[1], leg[2], leg[3], leg[4], 3, 1))


func perform(round: Round, habit: String, _duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	match habit:
		"mallet":
			# Three taps, and a look.
			var beat := fposmod(t, 2.6)
			var up := absf(cos(beat * PI / 0.62)) if beat < 1.86 else 0.6
			var hand := Vector3(0.14, 0.8 + 0.3 * up, -0.48)
			Habits.Poses.lean(model, (0.34 - 0.08 * up) * amount)
			Habits.Poses.reach(model, true, hand, amount)
			Habits.Poses.reach(model, false, Vector3(-0.2, 0.74, -0.52), amount)
			var mallet := tool(round, "mallet", _make_mallet)
			mallet.position = hand
			mallet.rotation = Vector3(-0.9 + 0.75 * up, 0, 0)
			mallet.visible = amount > 0.3
			model.set_expression("thinking")
		"sight":
			# Down low, to see whether it runs true.
			Habits.Poses.lean(model, (0.62 + 0.05 * sin(t * 1.2)) * amount)
			for s: float in [-1.0, 1.0]:
				Habits.Poses.reach(model, s > 0, Vector3(s * 0.2, 0.72, -0.5), amount)
			model._pose(Habits.B.HEAD, Vector3(0.3 * amount, 0, 0.12 * sin(t * 0.8) * amount))
			model.set_expression("gentle" if t > 2.6 else "thinking")


func gaze(_at: Round, _habit: String) -> Variant:
	return Vector3(0, 0.62, -0.62)


func _make_mallet(holder: Node3D) -> void:
	var art := Art.new()
	art.stick(Vector3(0, -0.05, 0), Vector3(0, 0.2, 0), 0.014, Art.TIMBER_PALE, 1.0, 0.0, 6)
	art.stick(Vector3(0, 0.2, -0.075), Vector3(0, 0.2, 0.075), 0.045, Art.TIMBER_OLD, 1.0, 0.0, 9)
	art.finish(holder, "Mallet")


# --- The cart -------------------------------------------------------------------

func draw(day: int) -> void:
	var chapter := _chapter(day)
	var wheel: int = chapter[0]
	var now: int = chapter[1]
	var art := Art.new()
	var off := now in [BROKEN, BENCH]
	var axle := CraftedProps.CART_AXLE
	# (The east wheel is on the cart; it has a cap of its own when mended.)
	var west := Vector3(-0.6, axle, 0.15)
	if off and wheel == 0:
		_block(art, Vector3(-0.42, 0, 0.15))
		if now == BROKEN:
			# Leaning against the side, two spokes gone.
			var lean := Basis(Vector3.BACK, -0.24)
			_wheel(art, Vector3(-0.74, 0.41, -0.42), lean, 1.0, -1)
			art.beam(Vector3(-0.95, 0.03, 0.5), Vector3(-1.1, 0.03, 0.18), 0.04, 0.03, OLD)
			art.beam(Vector3(-0.82, 0.03, 0.62), Vector3(-0.98, 0.03, 0.8), 0.04, 0.03, OLD)
	else:
		_wheel(art, west, Basis.IDENTITY, _weathered(day, 0), 1 if day >= OFF[0] + MENDED else 0)
	if off:
		_put_by(art)
	else:
		for sack: Array in CraftedProps.CART_LOAD:
			_sack(art, sack[0], Basis.from_euler(sack[1]), sack[2])
	if off and wheel == 1:
		# Its new hub is being made: a wedge behind the wheel until then.
		art.box(Vector3(0.62, 0.05, 0.52), Vector3(0.14, 0.1, 0.16), Art.TIMBER, Basis(Vector3.RIGHT, 0.4))
	if day >= OFF[1] + MENDED:
		_cap(art, Vector3(0.71, axle, 0.15), 1.0)
	if now == THANKED:
		_loaf(art, Vector3(0.0, 0.6, 0.62))
	var bench := now == BENCH and not Christmas.on()
	if bench:
		_bench(art, wheel)
	_trestle.collision_layer = MeshKit.LAYER_OBSTACLE if bench else 0
	show(art, "village", "FlourCartLoad", 60.0)


## `mended`: -1 for two spokes missing, 1 for three new ones.
func _wheel(art: Art, at: Vector3, turn: Basis, weathered: float, mended: int) -> void:
	for i in 12:
		var a := (i + 0.5) * TAU / 12.0
		art.box(at + turn * (Vector3(0, cos(a), sin(a)) * 0.385), Vector3(0.06, 0.062, 0.212), OLD, turn * Basis(Vector3.RIGHT, a), 0.6)
	for i in 6:
		if mended < 0 and i in [1, 2]:
			continue
		var a := i * PI / 3.0
		var colour := Color("8a5f3c")
		if mended > 0 and i in [1, 2, 4]:
			colour = FRESH.lerp(Color("a87a4e"), weathered)
		art.box(at + turn * (Vector3(0, cos(a), sin(a)) * 0.2), Vector3(0.036, 0.36, 0.044), colour, turn * Basis(Vector3.RIGHT, a))
	art.stick(at - turn.x * 0.07, at + turn.x * 0.06, 0.082, Art.COAL.lightened(0.12), 1.0, 0.0, 9)
	if mended > 0:
		_cap(art, at - turn.x * 0.085, -1.0)


## A twist of red ribbon round the hub: he is proud of it.
func _cap(art: Art, at: Vector3, side: float) -> void:
	art.stick(at, at - Vector3(side * 0.03, 0, 0), 0.086, Art.RED, 1.0, 0.0, 9)
	art.bow(at + Vector3(side * 0.012, 0.0, 0), 0.13, Basis(Vector3.UP, side * PI / 2.0), Art.RED)


func _block(art: Art, at: Vector3) -> void:
	art.stick(at, at + Vector3.UP * 0.4, 0.13, Art.BARK, 0.95, 0.0, 10)
	art.stick(at + Vector3.UP * 0.39, at + Vector3.UP * 0.41, 0.115, Art.TIMBER_PALE, 1.0, 0.0, 10)


func _sack(art: Art, at: Vector3, turn: Basis, size := 1.0) -> void:
	var cloth := Palette.color("cloth_tan").lightened(0.06)
	art.stick(at + turn * Vector3(0, -0.18, 0) * size, at + turn * Vector3(0, -0.04, 0) * size, 0.18 * size, cloth, 1.12, 0.0, 10)
	art.ball(at, 0.21 * size, cloth, Vector3(1.0, 1.0, 0.86), 0.5, turn, 12)
	art.stick(at + turn * Vector3(0, 0.13, 0) * size, at + turn * Vector3(0, 0.265, 0) * size, 0.15 * size, cloth, 0.34, 0.0, 9)
	art.stick(at + turn * Vector3(0, 0.247, 0) * size, at + turn * Vector3(0, 0.277, 0) * size, 0.062 * size, Art.ROPE.darkened(0.15), 1.0, 0.0, 8)
	for i in 6:
		var a := i * TAU / 6.0
		var fold := turn * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42)
		art.box(at + turn * Vector3(sin(a) * 0.052, 0.315, cos(a) * 0.052) * size, Vector3(0.05, 0.1, 0.018) * size, cloth if i % 2 else cloth.lightened(0.3), fold)
	for front: float in [-1.0, 1.0]:
		art.box(at + turn * Vector3(0, -0.02, front * 0.178) * size, Vector3(0.012, 0.15, 0.008) * size, Art.QUILT_BLUE, turn)
		for i in 3:
			for s: float in [-1.0, 1.0]:
				art.box(at + turn * Vector3(s * 0.024, i * 0.03, front * 0.177) * size, Vector3(0.018, 0.045, 0.008) * size, Art.QUILT_BLUE, turn * Basis(Vector3.BACK, -s * 0.6))


## The load down on the grass while the cart cannot carry it.
func _put_by(art: Art) -> void:
	for spot: Array in [[Vector3(-0.86, 0.19, 1.02), 0.3, 1.0], [Vector3(-0.4, 0.19, 1.14), -0.5, 1.04], [Vector3(0.05, 0.19, 1.06), 0.9, 0.98]]:
		_sack(art, spot[0], Basis(Vector3.UP, spot[1]), spot[2])
	_sack(art, Vector3(-0.6, 0.5, 1.1), Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, 1.45), 0.94)


## A loaf in a blue cloth, tied, for the one who mended it.
func _loaf(art: Art, at: Vector3) -> void:
	art.box(at + Vector3(0, 0.004, 0), Vector3(0.3, 0.012, 0.24), Art.QUILT_BLUE.lightened(0.3), Basis(Vector3.UP, 0.2))
	art.plait(at + Vector3(0, 0.012, 0), 0.34, 0.2, Art.CRUST)
	art.bow(at + Vector3(0, 0.13, 0.02), 0.13, Basis(Vector3.RIGHT, -0.9), Art.RED)


## Two trestles with a plank or two, and the wheel lying on them.
func _bench(art: Art, wheel: int) -> void:
	var here: Transform3D = (sites.village as Node3D).transform.affine_inverse()
	var o := here * TRESTLE
	var turn := here.basis
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			art.beam(o + turn * Vector3(s * 0.3 + e * 0.1, 0, -0.32), o + turn * Vector3(s * 0.3, 0.56, -0.32), 0.04, 0.04, Art.TIMBER_OLD)
			art.beam(o + turn * Vector3(s * 0.3 + e * 0.1, 0, 0.32), o + turn * Vector3(s * 0.3, 0.56, 0.32), 0.04, 0.04, Art.TIMBER_OLD)
		art.box(o + turn * Vector3(s * 0.3, 0.575, 0), Vector3(0.09, 0.05, 0.84), Art.TIMBER, turn)
	_wheel(art, o + Vector3(0, 0.64, 0), turn * Basis(Vector3.BACK, PI / 2.0), 0.0, 1 if wheel == 0 else 0)
	for k in 7:
		art.ball(o + turn * Vector3(-0.4 + k * 0.14, 0.012, 0.42 + 0.08 * sin(k * 2.0)), 0.045, Art.TIMBER_PALE, Vector3(1.0, 0.18, 1.0), 0.0, Basis.IDENTITY, 5)
