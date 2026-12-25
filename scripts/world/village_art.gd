extends RefCounted
## Buildings around the square share the same local joinery, with the painted
## doors and roof shapes giving each house a distinct silhouette. Local +Z
## faces the street. The region batches all the fixed pieces together.

const Paint := preload("res://scripts/world/window_paint.gd")
const Windows := preload("res://scripts/world/kindness_windows.gd")
const Cloth := preload("res://scripts/world/market_cloth.gd")
const Vine := preload("res://scripts/world/flowering_vine.gd")
const Hearth := preload("res://scripts/world/hearth.gd")
const WindowLight := preload("res://scripts/world/window_light.gd")
const TIMBER := "leather"
const OAK := "wood"
const SIDES := [-1.0, 1.0]


static func _at(parent: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.rotation.y = yaw
	parent.add_child(node)
	return node


## A brace in the plane of a wall.
static func _brace(parent: Node3D, a: Vector3, b: Vector3, width: float, shade := TIMBER) -> void:
	var beam := MeshKit.box(parent, Vector3(a.distance_to(b), width, width), (a + b) / 2, shade)
	beam.rotation.z = atan2(b.y - a.y, b.x - a.x)


static func _disc(parent: Node3D, center: Vector3, radius: float, thickness: float, shade: String, edges := 16) -> void:
	MeshKit.cylinder(parent, radius, radius, thickness, center, shade, edges).rotation.x = PI / 2


## A pitched roof with overhanging skirts, exposed rafters and a capped ridge.
## The wall meets the slopes at 'eaves', inside the projecting roof edge.
static func _gable(parent: Node3D, width: float, depth: float, eaves: float, rise: float, tile: String, plaster: String, skirt := 0.36) -> void:
	MeshKit.roof(parent, width, rise, depth, Vector3(0, eaves + rise * 0.5, 0), plaster)
	var ridge := eaves + rise
	var reach := width / 2 + skirt
	var fall := rise * reach * 2 / width
	var length := Vector2(reach, fall).length()
	var slope := atan2(fall, reach)
	var run := depth + 2 * skirt
	for side: float in SIDES:
		var center := Vector3(side * reach / 2, ridge - fall / 2, 0)
		var pitch := -side * slope
		MeshKit.box(parent, Vector3(length + 0.08, 0.17, run), center, tile).rotation.z = pitch
		MeshKit.box(parent, Vector3(0.13, 0.15, run - 0.06), Vector3(side * reach, ridge - fall - 0.06, 0), TIMBER)
		# The board under the tiles frames the gable from both streets.
		for end: float in SIDES:
			var fascia := center + Vector3(0, -0.08, end * run / 2)
			MeshKit.box(parent, Vector3(length + 0.15, 0.17, 0.105), fascia, TIMBER).rotation.z = pitch
			MeshKit.box(parent, Vector3(length + 0.19, 0.09, 0.14), fascia + Vector3.UP * 0.15, tile).rotation.z = pitch
	MeshKit.cylinder(parent, 0.14, 0.14, run + 0.19, Vector3(0, ridge + 0.08, 0), tile, 8).rotation.x = PI / 2


static func _chimney(parent: Node3D, top: Vector3, smoking: bool) -> void:
	MeshKit.box(parent, Vector3(0.56, 2.35, 0.61), top - Vector3.UP * 1.3, "stone")
	MeshKit.box(parent, Vector3(0.72, 0.16, 0.74), top - Vector3.UP * 0.22, "stone_dark")
	for i in 2:
		var rim := top + Vector3(0, 0.08, i * 0.29 - 0.145)
		MeshKit.cylinder(parent, 0.114, 0.15, 0.44, rim - Vector3.UP * 0.03, "roof_red", 8)
		MeshKit.cylinder(parent, 0.145, 0.14, 0.08, rim + Vector3.UP * 0.18, TIMBER, 8)
		MeshKit.cylinder(parent, 0.104, 0.104, 0.02, rim + Vector3.UP * 0.22, "dark", 8)
	if smoking:
		Hearth.smoke(parent, top + Vector3(0, 0.23, 0.145))


## A deep sill, a cross of timber glazing bars and optional open shutters.
static func _window(parent: Node3D, at: Vector3, w: float, h: float, shutters := "") -> void:
	var glass := WindowLight.mark(parent, at, Vector2(w, h))
	MeshKit.box(parent, Vector3(w + 0.16, h + 0.16, 0.13), at, TIMBER)
	MeshKit.box(parent, Vector3(w, h, 0.05), at + Vector3(0, 0, 0.068), glass)
	# Set the glazing bars into the surround so their ends never share
	# the edge of the glass. Sill timber projects beyond the lower frame.
	MeshKit.box(parent, Vector3(w + 0.06, 0.054, 0.06), at + Vector3(0, h * 0.07, 0.105), OAK)
	MeshKit.box(parent, Vector3(0.057, h + 0.06, 0.06), at + Vector3(0, 0, 0.12), OAK)
	MeshKit.box(parent, Vector3(w + 0.31, 0.11, 0.24), at + Vector3(0, -h * 0.5 - 0.1, 0.11), "wood_light")
	if not shutters.is_empty():
		for side: float in SIDES:
			var p := at + Vector3(side * (w * 0.5 + 0.210), 0, 0.08)
			MeshKit.box(parent, Vector3(0.244, h + 0.11, 0.075), p, shutters)
			for y: float in SIDES:
				MeshKit.box(parent, Vector3(0.236, 0.06, 0.05), p + Vector3(0, y * h * 0.36, 0.055), TIMBER)


static func _window_box(parent: Node3D, at: Vector3, flower: String, place := "") -> void:
	MeshKit.box(parent, Vector3(1.06, 0.22, 0.31), at, OAK)
	MeshKit.box(parent, Vector3(1.18, 0.075, 0.35), at + Vector3.UP * 0.09, TIMBER)
	Windows.mark(parent, at, place, flower)


## A painted plank door recessed into a round-headed frame. Shop doors have
## a glazed fanlight and a lit wall lantern beside the handle.
static func door(parent: Node3D, x: float, paint: String, shop: bool) -> void:
	var arch := Vector3(x, 1.64, 0.06)
	for outer in [true, false]:
		var half := 0.68 if outer else 0.55
		var depth := 0.22 if outer else 0.12
		var mat := TIMBER if outer else paint
		var offset := Vector3.ZERO if outer else Vector3(0, 0, 0.105)
		_disc(parent, arch + offset, half, depth, mat, 20)
		MeshKit.box(parent, Vector3(half * 2, 1.56, depth + 0.01), arch + offset - Vector3.UP * 0.78, mat)
	MeshKit.box(parent, Vector3(1.47, 0.14, 0.62), Vector3(x, 0.07, 0.14), "stone")
	for y in [0.34, 1.33]:
		MeshKit.box(parent, Vector3(1.03, 0.08, 0.05), Vector3(x, y, 0.245), TIMBER)
		for k in [0.14, 0.36]:
			MeshKit.sphere(parent, 0.03, Vector3(x - k, y, 0.28), "gold", Vector3.ONE, 6, 3)
	for i in [-1, 0, 1]:
		MeshKit.box(parent, Vector3(0.016, 1.23, 0.012), Vector3(x + i * 0.27, 0.77, 0.232), TIMBER)
	_disc(parent, arch + Vector3(0, 0.09, 0.18), 0.258, 0.055, TIMBER)
	_disc(parent, arch + Vector3(0, 0.09, 0.212), 0.185, 0.024, "glass" if shop else "glass_blue")
	MeshKit.box(parent, Vector3(0.032, 0.38, 0.04), arch + Vector3(0, 0.09, 0.23), OAK)
	MeshKit.sphere(parent, 0.075, Vector3(x + 0.37, 0.94, 0.3), "gold", Vector3.ONE, 8, 4)
	if shop:
		var light := Vector3(x + 0.87, 1.97, 0.34)
		MeshKit.box(parent, Vector3(0.07, 0.08, 0.45), light + Vector3(0, 0.24, -0.15), "dark")
		lantern(parent, light)


static func lantern(parent: Node3D, center: Vector3, ground_y := 0.045) -> void:
	MeshKit.cylinder(parent, 0.13, 0.095, 0.29, center, "lantern", 6)
	MeshKit.cylinder(parent, 0.048, 0.18, 0.14, center + Vector3.UP * 0.2, "dark", 6)
	MeshKit.cylinder(parent, 0.13, 0.075, 0.086, center - Vector3.UP * 0.17, "dark", 6)
	WindowLight.mark(parent, center)
	Hearth.lamp(parent, center, 0.52, ground_y)


## A row of stitched, rounded fabric tabs. Splitting the fabric by colour
## keeps the scallops lined up with the stripes, even on a rotated stall.
static func _awning(parent: Node3D, at: Vector3, width: float, reach: float, slope: float, paint: String) -> void:
	# Leave room for the cloth to sag between the two rails.
	at.y += 0.035
	var edge := at + Vector3(0, -sin(slope) * reach, cos(slope) * reach)
	Cloth.new().hang(parent, at, width, reach, slope, paint)
	MeshKit.box(parent, Vector3(width + 0.09, 0.072, 0.08), edge + Vector3(0, -0.055, -0.08), TIMBER)


static func stall(root: Node3D, colour: String) -> void:
	var fabric: String = {"awning_blue": "cloth_blue", "awning_red": "cloth_red", "awning_green": "cloth_green"}[colour]
	MeshKit.box(root, Vector3(1.8, 0.78, 0.7), Vector3(0, 0.39, 0), OAK, true)
	MeshKit.box(root, Vector3(1.95, 0.065, 0.82), Vector3(0, 0.77, 0), "wood_light")
	MeshKit.box(root, Vector3(1.84, 0.115, 0.78), Vector3(0, 0.09, 0), TIMBER)
	for x: float in [-0.87, 0.87]:
		MeshKit.box(root, Vector3(0.09, 2.38, 0.09), Vector3(x, 1.19, -0.36), TIMBER)
		MeshKit.box(root, Vector3(0.09, 2.08, 0.09), Vector3(x, 1.04, 0.49), TIMBER)
		MeshKit.box(root, Vector3(0.12, 0.1, 1.16), Vector3(x, 2.13, 0.065), OAK).rotation.x = 0.33
		MeshKit.sphere(root, 0.09, Vector3(x, 2.49, -0.36), "gold", Vector3.ONE, 6, 3)
		_brace(root, Vector3(x, 1.57, 0.48), Vector3(x * 0.53, 1.98, 0.48), 0.07)
		_brace(root, Vector3(0, 0.14, 0.34), Vector3(x, 0.59, 0.34), 0.085, "wood_light")
	_awning(root, Vector3(0, 2.46, -0.56), 2.26, 1.39, 0.33, fabric)


## The sign sits against the lintel. A painted trade emblem above it makes
## each shop recognisable from the square before the name is readable.
static func _trade_sign(front: Node3D, bakery: bool) -> void:
	var sign := Vector3(0, 3.04, 0.22)
	var paint := "hair_red" if bakery else "felt_blue"
	var board := MeshKit.box(front, Vector3(3.09, 0.69, 0.15), sign, TIMBER)
	board.name = "SignBoard"
	MeshKit.box(front, Vector3(2.96, 0.55, 0.06), sign + Vector3.BACK * 0.1, paint)
	for side: float in SIDES:
		_disc(front, sign + Vector3(side * 1.32, 0, 0.14), 0.055, 0.03, "gold", 8)
	var label := Label3D.new()
	label.text = TranslationServer.translate("Bakery" if bakery else "Workshop")
	label.font = UiStyle.font()
	label.font_size = 88
	label.pixel_size = 0.0054
	label.modulate = Color("fff5d3")
	label.outline_size = 0
	label.position = sign + Vector3(0, 0.02, 0.145)
	front.add_child(label)
	var emblem := Vector3(0, 4.24 if bakery else 5.04, 0.15)
	_disc(front, emblem, 0.62, 0.16, TIMBER)
	_disc(front, emblem + Vector3.BACK * 0.085, 0.54, 0.04, "gold")
	_disc(front, emblem + Vector3.BACK * 0.116, 0.49, 0.04, paint)
	if bakery:
		MeshKit.sphere(front, 0.38, emblem + Vector3.BACK * 0.16, "bread", Vector3(1.13, 0.66, 0.35), 12, 6)
		for x in [-0.17, 0.0, 0.17]:
			var mid := emblem + Vector3(x, 0.045, 0.292)
			_brace(front, mid - Vector3(0.045, 0.092, 0), mid + Vector3(0.045, 0.092, 0), 0.048, "dough")
	else:
		# Crossed mallet and chisel.
		_brace(front, emblem + Vector3(-0.25, -0.28, 0.18), emblem + Vector3(0.23, 0.24, 0.18), 0.1, "wood_light")
		_brace(front, emblem + Vector3(0.08, 0.38, 0.18), emblem + Vector3(0.36, 0.1, 0.18), 0.2, "cloth_cream")
		_brace(front, emblem + Vector3(-0.24, 0.28, 0.24), emblem + Vector3(0.21, -0.25, 0.24), 0.08, "white")
		_brace(front, emblem + Vector3(0.10, -0.12, 0.24), emblem + Vector3(0.27, -0.32, 0.24), 0.13, "wood_light")


static func _shop(front: Node3D, bakery: bool) -> void:
	_trade_sign(front, bakery)
	if bakery:
		# Apricot roses over Tobias's side window.
		Vine.new().grow(front, PackedVector3Array([
			Vector3(-3.04,.24,.18), Vector3(-2.88,1.52,.22), Vector3(-3.05,2.03,.21),
			Vector3(-2.53,2.49,.22), Vector3(-1.85,2.32,.23), Vector3(-1.5,2.47,.24)
		]), Color("ff8843"), 42)
	else:
		# Blue morning glories reach up to the projecting loft.
		Vine.new().grow(front, PackedVector3Array([
			Vector3(2.38,.32,.16), Vector3(2.22,1.31,.24), Vector3(2.43,2.41,.18),
			Vector3(2.21,3.40,.24), Vector3(1.43,3.32,.25), Vector3(.75,3.48,.24)
		]), Color("8466d8"), 85)
	if bakery:
		_window(front, Vector3(-2.16, 1.41, 0), 0.84, 1.04, "cloth_green")
		Paint.new().shutters(front, Vector3(-2.16, 1.41, 0), 0.63, Cloth.HEART)
		Paint.new().bakery(front, Vector3(1.62, 1.35, 0.07))
		_window_box(front, Vector3(-1.50, 3.59, 0.29), "flower_pink", "bakery")
		# A shallow bow window with a shelf of loaves below the striped blind.
		for i in 3:
			var p := Vector3(0.92 + 0.7 * i, 1.35, 0.07)
			_window(front, p, 0.58, 1.1)
			MeshKit.sphere(front, 0.19, p + Vector3(0, -0.44, 0.32), "bread", Vector3(1.45, 0.81, 1), 8, 4)
			for cut in [-0.08, 0.08]:
				MeshKit.box(front, Vector3(0.035, 0.07, 0.14), p + Vector3(cut, -0.321, 0.35), "dough", false, -0.45)
		MeshKit.box(front, Vector3(2.45, 0.13, 0.62), Vector3(1.62, 0.7, 0.22), TIMBER)
		_awning(front, Vector3(1.62, 2.65, 0), 2.51, 0.84, 0.42, "cloth_red")
		for x in [0.49, 2.75]:
			MeshKit.box(front, Vector3(0.08, 0.085, 0.74), Vector3(x, 2.38, 0.36), TIMBER).rotation.x = 0.42
		for x in [-1.5, 1.5]:
			_window(front, Vector3(x, 3.99, 0), 0.52, 0.6)
	else:
		_window(front, Vector3(1.19, 1.45, 0), 1.41, 1.33)
		Paint.new().workshop(front, Vector3(1.19, 1.45, 0))
		_window_box(front, Vector3(1.06, 3.59, 0.29), "flower_blue", "workshop")
		# The workshop's projecting loft has tall mullioned windows.
		for side: float in SIDES:
			_window(front, Vector3(side * 1.06, 3.96, 0), 1.27, 0.72)
			_brace(front, Vector3(side * 2.33, 3.46, 0.08), Vector3(side * 1.81, 4.38, 0.08), 0.12)
		for i in 4:
			var plank := MeshKit.box(front, Vector3(0.145, 1.35 + 0.14 * i, 0.07), Vector3(0.7 + i * 0.28, 0.74 + 0.07 * i, 0.39), "wood_light" if i % 2 else OAK)
			plank.rotation.x = -0.18
			plank.rotation.z = 0.32 - i * 0.07
		MeshKit.box(front, Vector3(1.9, 0.17, 0.07), Vector3(1.2, 0.61, 0.53), TIMBER)
		for x in [0.33, 2.06]:
			MeshKit.box(front, Vector3(0.10, 0.72, 0.11), Vector3(x, 0.36, 0.52), OAK)


## A small louvred cupola topped by the workshop's brass weather vane.
static func _cupola(parent: Node3D, at: Vector3) -> void:
	MeshKit.box(parent, Vector3(1.03, 1.37, 1.0), at, TIMBER)
	for y in [0.02, 0.65]:
		MeshKit.box(parent, Vector3(1.18, 0.11, 1.14), at + Vector3.UP * y, "wood_light")
	for k in 4:
		var side := _at(parent, at, k * PI / 2.0)
		for y in [0.18, 0.34, 0.5]:
			MeshKit.box(side, Vector3(0.85, 0.09, 0.17), Vector3(0, y, 0.54), OAK).rotation.x = 0.5
	MeshKit.cone(parent, 1.11, 0.95, at + Vector3.UP * 1.16, "roof_slate", 4).rotation.y = PI / 4
	MeshKit.cylinder(parent, 0.041, 0.041, 0.93, at + Vector3.UP * 1.98, "dark", 6)
	MeshKit.sphere(parent, 0.11, at + Vector3.UP * 2.46, "gold", Vector3.ONE, 8, 4)
	var vane := _at(parent, at + Vector3.UP * 2.12, 0.31)
	MeshKit.box(vane, Vector3(1.25, 0.066, 0.08), Vector3.ZERO, "gold")
	MeshKit.roof(vane, 0.4, 0.35, 0.06, Vector3(-0.63, 0, 0), "gold").rotation.z = PI / 2
	MeshKit.box(vane, Vector3(0.38, 0.3, 0.13), Vector3(0.48, 0, 0), "roof_red")


## The red house looks down on the bakery from an upper gallery.
static func _balcony(front: Node3D) -> void:
	MeshKit.box(front, Vector3(3.25, 0.15, 0.68), Vector3(0, 2.69, 0.3), OAK)
	MeshKit.box(front, Vector3(3.31, 0.11, 0.13), Vector3(0, 3.4, 0.58), TIMBER)
	for i in 11:
		MeshKit.box(front, Vector3(0.074, 0.71, 0.074), Vector3((i - 5) * 0.31, 3.04, 0.58), OAK)
	for side: float in SIDES:
		MeshKit.box(front, Vector3(0.095, 0.11, 0.62), Vector3(side * 1.55, 3.4, 0.3), TIMBER)
		MeshKit.box(front, Vector3(0.13, 0.15, 0.67), Vector3(side * 1.51, 2.4, 0.26), TIMBER).rotation.x = -0.64
		MeshKit.sphere(front, 0.105, Vector3(side * 1.55, 3.49, 0.58), "wood_light", Vector3.ONE, 6, 4)


## Hand-cut gable trim. Small half-rounds sit under the projecting roof
## boards and pick up the colours of the shop on the other side of the square.
static func _bargeboards(front: Node3D, width: float, eaves: float, rise: float, bakery: bool) -> void:
	var shade := "cloth_cream" if bakery else "wood_light"
	var ridge := Vector3(0, eaves + rise - .028, .435)
	for side: float in SIDES:
		var end := ridge + Vector3(side * width * .5, -rise, 0)
		var run := (end - ridge).normalized()
		_brace(front, ridge, end + run * .39, .074, shade)
		if bakery:
			for k in 11:
				_disc(front, ridge.lerp(end, .12 + k * .084) + Vector3(0, -.124, -.055), .149, .04, shade, 10)
		else:
			# The woodcarver fits a pair of pierced wooden diamonds.
			var top := ridge.lerp(end, .54) + Vector3.DOWN * .05
			for dx: float in SIDES:
				var mid := top + Vector3(dx * .155, -.218, 0)
				_brace(front, top, mid, .05, shade)
				_brace(front, mid, top + Vector3.DOWN * .436, .05, shade)
			_disc(front, top + Vector3.DOWN * .218, .052, .057, "gold", 8)
	_disc(front, ridge, .11, .13, "gold", 10)


## The shops and homes retain their street footprints, including the small
## offsets between each building's siting point and its foundations.
static func building(region: Region, kind: String, at: Vector3, yaw: float) -> Node3D:
	var bakery := kind == "bakery"
	var workshop := kind == "workshop"
	var shop := bakery or workshop
	var tall := kind == "red"
	var blue := kind == "blue"
	var corner := kind == "corner"
	var w := 3.35
	var d := 4.2 if tall else 3.63
	var z := 0.05 if tall else -0.21
	var eaves := 4.85 if tall else (3.5 if corner else 2.96)
	var rise := 1.88 if blue else 1.61
	var door_x := 0.68 if tall or corner else -0.68
	var tile := "roof_red" if tall or corner else ("roof_blue" if blue else "roof_thatch")
	var paint := "hair_red" if blue else ("pine" if tall or corner else "felt_blue")
	if bakery:
		w = 6.12
		d = 4.47
		z = -0.23
		eaves = 3.62
		rise = 2.39
		door_x = -0.6
		tile = "roof_red"
		paint = "pine"
	elif workshop:
		w = 4.93
		d = 4.76
		z = 0.28
		eaves = 4.57
		rise = 1.99
		door_x = -0.8
		tile = "roof_blue"
		paint = "felt_blue"
	var root := _at(region, at + Vector3(0, 0, z).rotated(Vector3.UP, yaw), yaw)
	root.name = kind.to_pascal_case()
	region.add_clearing(root.position, Vector2.ONE * (maxf(w, d) + 1.45))
	MeshKit.solid(root, Vector3(w, eaves + rise, d), Vector3.UP * ((eaves + rise) * 0.5))
	var wall := "plaster_warm" if bakery or corner or tall else "plaster"
	var body := MeshKit.box(root, Vector3(w, eaves, d), Vector3.UP * (eaves / 2), wall)
	if not shop:
		var limewash := {"blue": "aac7ca", "red": "f0cbaa", "yellow": "f4d498", "corner": "e4b1a3"}
		body.material_override = Style.flat(Color(limewash[kind]), {"pattern": 5})
	MeshKit.box(root, Vector3(w + 0.11, 0.45, d + 0.1), Vector3.UP * 0.18, "stone")
	MeshKit.box(root, Vector3(w + 0.15, 0.1, d + 0.15), Vector3.UP * 0.44, TIMBER)
	MeshKit.box(root, Vector3(w + 0.19, 0.17, d + 0.19), Vector3.UP * eaves, TIMBER)
	if tall or shop or corner:
		MeshKit.box(root, Vector3(w + 0.21, 0.16, d + 0.21), Vector3.UP * 2.59, TIMBER)
	for side: float in SIDES:
		for end: float in SIDES:
			MeshKit.box(root, Vector3(0.19, eaves, 0.2), Vector3(side * (w / 2 - 0.03), eaves / 2, end * (d / 2 - 0.03)), TIMBER)
		var flank := _at(root, Vector3(side * w / 2, 0, 0), side * PI / 2)
		for i in [-1, 1]:
			_window(flank, Vector3(i * d * 0.25, 1.52, 0), 0.85, 1.08, paint)
			if tall or workshop:
				_window(flank, Vector3(i * d * 0.25, 3.6, 0), 0.81, 0.95)
		MeshKit.box(flank, Vector3(0.14, eaves, 0.16), Vector3(0, eaves / 2, 0), TIMBER)
	# The corner house runs its ridge across the street-facing wall.
	# A smaller dormer projects from the front slope over the door.
	if corner:
		_gable(_at(root, Vector3.ZERO, PI / 2), d, w, eaves, rise, tile, wall)
		var dormer := _at(root, Vector3(0, 0, d * 0.5 - 0.36))
		MeshKit.box(dormer, Vector3(1.51, 0.9, 1.25), Vector3(0, eaves + 0.31, 0), wall)
		_gable(dormer, 1.51, 1.25, eaves + 0.76, 0.8, tile, wall, 0.15)
		_window(dormer, Vector3(0, eaves + 0.43, 0.63), 0.73, 0.61)
	else:
		_gable(root, w, d, eaves, rise, tile, wall)
	var front := _at(root, Vector3.BACK * (d / 2))
	var back := _at(root, Vector3.FORWARD * (d / 2), PI)
	_window(back, Vector3(0, 1.53, 0), 1.19, 1.07, paint)
	for face in [front, back]:
		if corner:
			break
		for side: float in SIDES:
			_brace(face, Vector3(side * (w * 0.5 - 0.16), eaves, 0.038), Vector3(0, eaves + rise - 0.14, 0.038), 0.12)
		MeshKit.box(face, Vector3(0.13, rise, 0.12), Vector3(0, eaves + rise / 2, 0.021), TIMBER)
	door(front, door_x, paint, shop)
	if shop:
		_shop(front, bakery)
		_bargeboards(front, w, eaves, rise, bakery)
		var entry := _at(root, Vector3(door_x, 0, d / 2 + 0.95))
		entry.name = "Entrance"
	else:
		var pane := Vector3(-door_x, 1.52, 0)
		_window(front, pane, 0.81, 0.98, paint)
		Paint.new().shutters(front, pane, 0.615, Cloth.STAR if blue or corner else (Cloth.HEART if tall else Cloth.LEAF))
		_window_box(front, Vector3(-door_x, 0.83, 0.13), "flower_pink" if blue else "flower_yellow", kind)
		if tall:
			for side: float in SIDES:
				_window(front, Vector3(side * 0.78, 3.58, 0), 0.88, 1.1)
			_balcony(front)
	if not shop and not corner:
		var attic := Vector3(0, eaves + 0.63, 0.15)
		var glass := WindowLight.mark(front, attic, Vector2(0.65, 0.65))
		_disc(front, attic, 0.435, 0.18, TIMBER)
		_disc(front, attic + Vector3.BACK * 0.09, 0.327, 0.07, glass)
		for axis in [Vector3.RIGHT, Vector3.UP]:
			_brace(front, attic + Vector3.BACK * 0.13 - axis * 0.33, attic + Vector3.BACK * 0.13 + axis * 0.33, 0.062)
	_chimney(root, Vector3(w * 0.24, eaves + rise + 0.36, -d * 0.26), shop)
	if workshop:
		_cupola(root, Vector3(0, eaves + rise + 0.11, 0.83))
	var panes: Array[Vector2] = [Vector2(-door_x, 1.52)]
	if tall:
		panes.append_array([Vector2(-0.78, 3.58), Vector2(0.78, 3.58)])
	elif bakery:
		panes = [Vector2(-2.16, 1.41), Vector2(-1.5, 3.99), Vector2(1.5, 3.99)]
	elif workshop:
		panes = [Vector2(1.19, 1.45), Vector2(-1.06, 3.96), Vector2(1.06, 3.96)]
	var slope := rise / (d * 0.5) if corner else rise / (w * 0.5)
	Christmas.house(root, {"half": w * 0.5 + 0.36, "low": eaves - 0.36 * slope, "ridge": eaves + rise, "edge": d * 0.5 + 0.36,
			"front": d * 0.5, "door": Vector2(door_x, 1.73), "windows": panes, "straight": corner})
	return root
