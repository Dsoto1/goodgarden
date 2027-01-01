extends Trimmings
## Small, solid-colour details that travel with a pet's look. No extra lights,
## textures, collision or update loop. All seven homes share one surface.


static func thread(kind: String) -> Color:
	var look := Pets.look(kind)
	var cloth := str(look.get("ribbon", look.get("extra", "")))
	if cloth != "":
		return Palette.color(cloth)
	# With no collar, pick up the fur or feathers in the embroidery.
	return Palette.color(PetModel.coat_color(kind, look)).lerp(Color("b35d37"), .18)


func sew_into(batch: Trimmings, place: Transform3D) -> void:
	batch.put([_points, _normals, _colours], place)


## A glazed dish, a cream lip and a pool of blue just inside it.
func dish(at: Vector3, cloth: Color, r := .132) -> void:
	var rim := at + Vector3.UP * r * .61
	stick(at, rim, r, cloth, .87, 0, 10)
	stick(rim, rim + Vector3.UP * .023, r * .94, CREAM, 1., 0, 10)
	stick(rim + Vector3.UP * .02, rim + Vector3.UP * .027, r * .78, Color("65c4cf"), 1., 0, 10)


## The little enclosed tile stove sits flush against the west wall between
## the keepsake table and the basket, below the child's picture rail.
func hearth() -> void:
	var teal := Color("28756e")
	var dark := Color("224b48")
	var body := Vector3(-.67, .52, -.79)
	box(body, Vector3(.306, .94, .702), teal)
	for y: float in [.06, 1.01]:
		box(Vector3(body.x, y, body.z), Vector3(.376, .105, .76), dark)
		box(Vector3(body.x, y + .05, body.z), Vector3(.351, .036, .74), GOLD)
	var grate := body + Vector3(.174, -.069, 0)
	box(grate, Vector3(.067, .554, .56), COAL)
	# Honey-coloured glass with a dark grid between the panes.
	for side: int in [-1, 1]:
		for z: float in [-.155, 0., .155]:
			box(grate + Vector3(.037, side * .109, z), Vector3(.016, .191, .133),
				Color("ffba4f") if side == 1 else Color("ffdd84"))
	for z: float in [-.207, 0., .207]:
		var tile := body + Vector3(.159, .336, z)
		box(tile, Vector3(.023, .178, .18), CREAM)
		box(tile + Vector3.RIGHT * .015, Vector3(.014, .109, .109), teal, Basis(Vector3.RIGHT, PI / 4.))
		box(tile + Vector3.RIGHT * .027, Vector3(.014, .055, .055), GOLD)


func kitten(cloth: Color) -> void:
	hearth()
	# A little woven mat, water and a ball of wool with its trailing end.
	stick(Vector3.ZERO, Vector3.UP * .011, .756, cloth, 1., 0., 22)
	stick(Vector3.UP * .011, Vector3.UP * .015, .696, CREAM, 1., 0., 22)
	dish(Vector3(.57, .012, .465), cloth, .16)
	var wool := Vector3(-.49, .124, .543)
	ball(wool, .124, cloth)
	for i: int in [-1, 0, 1]:
		var tilt := Basis(Vector3.BACK, i * .65)
		stick(wool - tilt.y * .009, wool + tilt.y * .009, .125, CREAM, 1., 0., 9)
	var loose := Vector3(-.32, .021, .768)
	stick(wool, loose, .017, cloth, 1., 0, 5)
	stick(loose, Vector3(-.088, .021, .711), .017, cloth, 1., 0, 5)


func _pad(at: Vector3, cloth: Color) -> void:
	ball(at, .238, cloth, Vector3(1.22, .313, .8), 0, Basis.IDENTITY, 8)
	for i in 5:
		box(at + Vector3((i - 2) * .088, .021, .163 - absf(i - 2) * .021),
			Vector3(.048, .019, .026), CREAM)


func _carrot(at: Vector3) -> void:
	var top := at + Vector3(.214, .034, -.065)
	stick(top, at, .059, CARROT, .12)
	for s: int in [-1, 1]:
		stick(top, top + Vector3(.082, .061, .043 * s), .014, PINE_LIGHT, 1.92, 0, 5)


func furnish(kind: String, cloth: Color) -> void:
	match kind:
		"bunny":
			_pad(Vector3(0, .065, .254), cloth)
			_carrot(Vector3(-.21, .067, .498))
		"puppy":
			_pad(Vector3(0, .059, .314), cloth)
			dish(Vector3(.261, .023, .484), cloth)
			var toy := Vector3(-.235, .111, .504)
			ball(toy, .089, RED)
			stick(toy - Vector3.LEFT * .018, toy + Vector3.LEFT * .018, .091, GOLD)
		"bird":
			# A seed shelf under the perch.
			box(Vector3(0, .941, .061), Vector3(.446, .052, .325), cloth)
			for i in 5:
				ball(Vector3(.069 * (i - 2), .977, .153), .034, GOLD, Vector3(1., .68, .72), 0, Basis.IDENTITY, 5)
		"piglet", "lamb":
			_pad(Vector3(0, .095, .147), cloth)
			if kind == "piglet":
				var apple := Vector3(-.219, .109, .363)
				ball(apple, .086, RED)
				stick(apple + Vector3.UP * .082, apple + Vector3(.083, .139, 0), .017, PINE_LIGHT, 1.8, 0, 5)
			else:
				dish(Vector3(.223, .022, .385), cloth)
		"foal", "calf":
			# A striped saddle blanket folded over the manger rail.
			box(Vector3(0, .185, .009), Vector3(.45, .148, .065), cloth)
			for x: float in [-.156, .156]:
				box(Vector3(x, .185, .015), Vector3(.039, .154, .068), CREAM)
			if kind == "foal":
				_carrot(Vector3(-.112, .066, .32))
			else:
				dish(Vector3(.075, .022, .255), cloth, .184)
