class_name ChristmasTown
extends Node
## Hangs Christmas all over the valley while Christmas Mode is on, and takes
## it all down again the moment it is switched off. Every place gets two
## things: its trimmings (garlands, wreaths, bows, presents, snowmen: one mesh)
## and its lights (one draw, however many bulbs). They hang on walls, posts
## and roofs, or stand where nobody walks, so no path, job or view changes.

## The big tree stands where the flour cart waits the rest of the year: on the
## far side of the square, clear of the parades, and seen from all over it. The
## cart moves up the road a little, behind the crate where the child packs it.
const TREE_AT := Vector3(3.9, 0, -11.35)
const CART_MOVES := Vector3(-1.2, 0, -3.4)
## A small lit tree to greet the child at each far place: beside something
## that was there already, off the roads and the ways to what there is to do.
const GREETING := {
	"wilderness": Vector3(10.24, 0, 4.03), "farmlands": Vector3(4.33, 0, -18.5), "lake": Vector3(-1.94, 0, 6.5),
	"city": Vector3(3.75, 0, 11.0), "coast": Vector3(-6.34, 0, 9.11), "mountains": Vector3(-14.78, 0, 9.06)}

const WORK := 5 # milliseconds in a frame for hanging things up and changing clothes

var world: World
## The big tree on the square and the child's own Christmas at home.
var tree: ChristmasTree
var cottage: ChristmasHome
var crib: Crib
var snowmen: Snowman
var _up: Array[Node] = [] # everything that comes down again
var _on := false
var _jobs: Array[Callable] = [] # what is still to be done, a little in each frame


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # the switch is on a page that pauses the game
	set_process(false)


func build(valley: World) -> void:
	world = valley
	refresh()


func is_up() -> bool:
	return _on


## Everything hangs (or is gone), and everyone is dressed for it.
func is_done() -> bool:
	return _jobs.is_empty()


## Puts everything up or takes it down, as the setting says. A garden that is
## being opened has it all at once. In one that is being played in it would
## hold up the switch, so there it goes up a few things in each frame, the
## nearest place first, and then everybody in the valley changes: hair and a
## hat take a while to make, but whoever shares a look with somebody is quick.
func refresh() -> void:
	if Christmas.on() == _on:
		return
	_on = not _on
	_jobs.clear()
	if _on:
		_jobs = _to_put_up()
	else:
		_take_down()
	if not world.is_node_ready():
		while not _jobs.is_empty():
			_jobs.pop_front().call()
		return
	var people := get_tree().get_nodes_in_group(&"wardrobe")
	_nearest_first(people)
	for person: CharacterModel in people:
		_jobs.append(_change_clothes.bind(person.get_instance_id()))
	set_process(true)


func _process(_delta: float) -> void:
	var until := Time.get_ticks_msec() + WORK
	while not _jobs.is_empty() and Time.get_ticks_msec() < until:
		_jobs.pop_front().call()
	if _jobs.is_empty():
		set_process(false)


func _nearest_first(places: Array) -> void:
	if world.player == null:
		return
	var here := world.player.global_position
	places.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))


## Whoever it was may have gone home since.
static func _change_clothes(id: int) -> void:
	var person := instance_from_id(id) as CharacterModel
	if person and not person.is_queued_for_deletion():
		person.change_clothes()


func _take_down() -> void:
	for node in _up:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	_up.clear()
	tree = null
	cottage = null
	crib = null
	snowmen = null
	Trimmings.forget()
	world.regions.village.flour_cart.position = Vector3.ZERO


## One job for each place, and for each of the big things.
func _to_put_up() -> Array[Callable]:
	var jobs: Array[Callable] = []
	var places: Array = world.regions.values()
	_nearest_first(places)
	for region: Region in places:
		jobs.append(_dress_place.bind(region))
		if region == world.regions.home:
			jobs.append(_home.bind(region))
			jobs.append(func() -> void:
				cottage = ChristmasHome.make(region)
				_up.append(cottage))
		elif region == world.regions.village:
			jobs.append(_big_tree)
			jobs.append(_snowmen)
		elif region == world.regions.chapel:
			jobs.append(_chapel.bind(region))
			jobs.append(func() -> void:
				crib = Crib.make(region)
				_up.append(crib))
	jobs.append(_waysides.bind(world.get_node("Waysides")))
	jobs.append(Trimmings.forget)
	return jobs


func _dress_place(region: Region) -> void:
	var id: String = world.regions.find_key(region)
	var t := Trimmings.new()
	var l := FairyLights.new()
	for house in _houses(region):
		_dress_house(t, l, Props.relative_transform(house, region), house.get_meta(Christmas.HOUSE))
	match id:
		"village":
			_square(t, l, region)
		"valley":
			_bridge(t, l, Vector3(5.5, 0, -14.0))
		"garden":
			_garden(t, l)
		"city":
			_city(t, l)
		"monastery":
			_monastery(t, l)
		"coast":
			_coast(t, l, region)
	if GREETING.has(id):
		_small_tree(t, l, GREETING[id])
		var trunk := MeshKit.solid(region, Vector3(0.5, 1.4, 0.5), (GREETING[id] as Vector3) + Vector3(0, 0.7, 0), 0.0, MeshKit.LAYER_CHARACTER)
		_up.append(trunk)
	_hang(t, l, region)


func _big_tree() -> void:
	world.regions.village.flour_cart.position = CART_MOVES
	tree = ChristmasTree.new()
	tree.name = "ChristmasTree"
	tree.position = TREE_AT
	world.regions.village.add_child(tree)
	tree.build()
	_up.append(tree)


## A big snowman and a little one by the road to the overlook.
func _snowmen() -> void:
	snowmen = Snowman.make(world.regions.village, Vector3(-2.75, 0, -10.2), 1.45, 0.3, Trimmings.BLUE)
	snowmen.with(Snowman.make(world.regions.village, Vector3(-1.95, 0, -9.85), 0.9, 0.15, Trimmings.RED, false))
	snowmen.greetable(Vector3(0.75, 0, 1.55))
	_up.append(snowmen)
	_up.append(snowmen.friend)


## Adds a place's trimmings and lights under `parent`, if it has any.
func _hang(t: Trimmings, l: FairyLights, parent: Node3D) -> void:
	if not t.is_empty():
		var mesh := t.finish(parent)
		StaticBatch.mark_live(mesh)
		_up.append(mesh)
	if l.count() == 0:
		l.free()
		return
	l.name = "FairyLights"
	parent.add_child(l)
	l.light()
	_up.append(l)


## The cottages along the roads, seen in passing.
func _waysides(roads: Node3D) -> void:
	var t := Trimmings.new()
	var l := FairyLights.new()
	for house in _houses(roads):
		_dress_house(t, l, Props.relative_transform(house, roads), house.get_meta(Christmas.HOUSE))
	_hang(t, l, roads)


static func _houses(region: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in region.find_children("*", "Node3D", true, false):
		if node.has_meta(Christmas.HOUSE):
			out.append(node)
	return out


# --- Houses ------------------------------------------------------------------------

## Lights along the roof's edge, a garland round the door with a wreath in the
## middle of it, and a candle in every front window.
func _dress_house(t: Trimmings, l: FairyLights, at: Transform3D, shape: Dictionary) -> void:
	var half: float = shape.half
	var low: float = shape.low
	var edge: float = shape.edge + 0.09
	var rim := PackedVector3Array([Vector3(-half, low, edge), Vector3(0, shape.ridge, edge), Vector3(half, low, edge)])
	if shape.straight:
		rim = PackedVector3Array([Vector3(-half, low - 0.1, edge), Vector3(half, low - 0.1, edge)])
	l.along(at * rim, 0.33)
	_door(t, l, at, Vector3(shape.door.x, shape.door.y, shape.front), shape.get("arched", false))
	for pane: Vector2 in shape.windows:
		l.bulb(at * Vector3(pane.x, pane.y - 0.22, float(shape.front) + 0.2), FairyLights.WARM[0], 0.75)


## A wreath, with a garland hung over it from one side of the door to the other.
func _door(t: Trimmings, l: FairyLights, at: Transform3D, middle: Vector3, arched: bool) -> void:
	# A village round light projects beyond its timber surround. A flat
	# roadside door has only a thin board over the plaster.
	t.wreath(at * (middle + Vector3.BACK * (.317 if arched else .097)), .3, at.basis)
	var frame := middle + (Vector3(0, -.09, .218) if arched else Vector3(0, 0, .026))
	var arch := PackedVector3Array()
	for i in 13:
		var a := lerpf(-1.95, 1.95, i / 12.0)
		arch.append(frame + Vector3(sin(a) * .644, cos(a) * .65, 0))
	t.garland(at * arch, 0.085)
	l.along(at * arch, 0.31, FairyLights.WARM, 0.8)
	t.bow(at * (frame + Vector3(0, .665, .076)), 0.42, at.basis)


# --- The village square ----------------------------------------------------------------

func _square(t: Trimmings, l: FairyLights, village: Region) -> void:
	for stall: Node3D in village.stalls:
		var at := Props.relative_transform(stall, village)
		l.icicles(at * PackedVector3Array([Vector3(-1.1, 1.93, 0.8), Vector3(1.1, 1.93, 0.8)]), 0.3, FairyLights.MERRY)
		# Keep the green garland below the children's reading cards on the
		# bread stall. The bow at the middle used to hide "jam" and "egg".
		var rail := .38 if stall == village.stalls[0] else .72
		for side: float in [-1., 1.]:
			t.garland(at * Trimmings.swag(Vector3(0, rail, .402), Vector3(.87 * side, rail, .42), .18), .07)
		for x: float in [-.87, 0., .87]:
			t.bow(at * Vector3(x, rail + .02, .461 if x == 0 else .553), .3, at.basis)
	for post: Vector3 in village.lantern_posts:
		_wind_round(t, l, post, 0.2, 1.95)
		t.bow(post + Vector3(0, 1.98, 0.13), 0.5)
	for x: float in [-1.35, 1.85]: # where the road leaves for the overlook
		t.cane(Vector3(x, 0, -8.35), 1.15, Basis(Vector3.UP, 0.0 if x < 0.0 else PI))
		t.bow(Vector3(x, 0.62, -8.27), 0.34)
	# A string of lights from roof to roof along the north side.
	l.along(Trimmings.swag(Vector3(-4.6, 3.75, -10.4), Vector3(-10.9, 4.4, -9.6), 0.3), 0.36)
	l.along(Trimmings.swag(Vector3(10.6, 4.2, -10.2), Vector3(12.6, 3.3, -9.3), 0.2), 0.36)


## A garland wound up a post like the stripe on a candy cane.
func _wind_round(t: Trimmings, l: FairyLights, foot: Vector3, from: float, to: float, r := 0.1) -> void:
	var way := PackedVector3Array()
	for i in 41:
		var a := TAU * 3.0 * i / 40.0
		way.append(foot + Vector3(sin(a) * r, lerpf(from, to, i / 40.0), cos(a) * r))
	t.garland(way, 0.07)
	l.along(way, 0.27, FairyLights.WARM, 0.75)


## Garlands looped along both walls of the bridge.
func _bridge(t: Trimmings, l: FairyLights, at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 1.45
		for i in 4:
			var a := lerpf(-3.6, 3.6, i / 4.0)
			var b := lerpf(-3.6, 3.6, (i + 1) / 4.0)
			var top := func(z: float) -> Vector3: return at + Vector3(x, StoneBridge.deck_y(z) + StoneBridge.PARAPET + 0.03, z)
			var loop := PackedVector3Array()
			for k in 9:
				var z := lerpf(a, b, k / 8.0)
				loop.append(top.call(z) + Vector3(-side * 0.17, -0.16 * 4.0 * (k / 8.0) * (1.0 - k / 8.0), 0))
			t.garland(loop, 0.085)
			l.along(loop, 0.32, FairyLights.WARM, 0.85)
			t.bow(top.call(a) + Vector3(-side * 0.2, 0.0, 0.05), 0.42)
		t.bow(at + Vector3(side * 1.52, .95, 4.08), .5)


## A tree about twice the child's height, with a star and two presents.
func _small_tree(t: Trimmings, l: FairyLights, at: Vector3, height := 2.3) -> void:
	const TIERS := 6
	const BOUGHS := 15
	var ratio := 0.34
	t.spruce(at, height, height * ratio, TIERS, BOUGHS)
	var k := 0
	for tip: Array in Trimmings.spruce_tips(ratio, TIERS, BOUGHS):
		var there := at + (tip[0] as Vector3) * height
		l.bulb(there + Vector3(0, 0.01, 0), FairyLights.MERRY[k % 4], 0.78, k)
		if k % 4 == 1:
			t.ball(there + Vector3(0, -0.06, 0), 0.055, Trimmings.MERRY[(k / 4) % 5])
		k += 1
	t.star(at + Vector3(0, height + 0.1, 0), 0.2)
	l.glow(at + Vector3(0, height + 0.1, 0.06), Color("ffdf94"), 2.6)
	t.present(at + Vector3(0.5, 0, 0.42), Vector3(0.34, 0.28, 0.3), 0.3, Trimmings.RED, Trimmings.GOLD)
	t.present(at + Vector3(0.12, 0, 0.66), Vector3(0.26, 0.34, 0.26), -0.4, Trimmings.BLUE, Trimmings.CREAM)


# --- Places further away --------------------------------------------------------------------

func _dress_post(t: Trimmings, l: FairyLights, foot: Vector3) -> void:
	_wind_round(t, l, foot, 0.62, 1.78, 0.085)
	t.bow(foot + Vector3(0, 1.8, 0.13), 0.44)


## Bellhaven: its lamp posts, and garlands along the city wall.
func _city(t: Trimmings, l: FairyLights) -> void:
	for post: Vector3 in [Vector3(-3.6, 0, 16.0), Vector3(3.6, 0, 16.0), Vector3(-3.6, 0, 6.0), Vector3(3.6, 0, 6.0), Vector3(-9.5, 0, -13.5), Vector3(9.5, 0, -13.5)]:
		_dress_post(t, l, post)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var a := Vector3(side * (6.0 + 2.4 * i), 4.12, -18.68)
			var loop := Trimmings.swag(a, a + Vector3(side * 2.4, 0, 0), 0.55)
			t.garland(loop, 0.17)
			l.along(loop, 0.42, FairyLights.MERRY, 1.5)
			t.bow(a + Vector3(0, 0.02, 0.16), 0.95)
		t.wreath(Vector3(side * 1.4, 2.55, -19.84), 0.66)


## The coast: the quay's lamp posts, and lights over Captain Mara's masts and
## yards, seen across the water.
func _coast(t: Trimmings, l: FairyLights, coast: CoastRegion) -> void:
	var shore := coast._shore_x()
	for post: Vector3 in [Vector3(-9.0, 0, 6.6), Vector3(0.0, 0, 4.0), Vector3(shore - 6.0, 0, 3.2)]:
		_dress_post(t, l, post)
	var ship := Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.1), Vector3(shore + 11.0, Terrain.SEA_LEVEL - coast.position.y - 0.9, 9.5))
	l.along(ship * PackedVector3Array([Vector3(0, 4.8, -7.1), Vector3(0, 10.45, -5.8), Vector3(0, 11.05, -0.25), Vector3(0, 7.65, 4.7), Vector3(0, 3.8, 7.1)]), 0.5, FairyLights.MERRY, 2.0)
	for yard: Vector2 in [Vector2(9.05, -6.15), Vector2(8.65, -0.65)]:
		for x: float in [-2.4, 0.0]:
			l.along(ship * Trimmings.swag(Vector3(x, yard.x, yard.y), Vector3(x + 2.4, yard.x, yard.y), 0.35), 0.4, FairyLights.WARM, 1.8)


## The monastery keeps it quiet: warm lights wound up the avenue of cypresses.
func _monastery(t: Trimmings, l: FairyLights) -> void:
	for z: float in [9.5, 12.5, 15.5]:
		for x: float in [-2.2, 2.2]:
			var way := PackedVector3Array()
			for i in 73:
				var up := lerpf(0.12, 0.97, i / 72.0) * PI
				var turn := TAU * 6.0 * i / 72.0
				way.append(Vector3(x, 3.0, z) + Vector3(sin(turn) * sin(up) * 0.71, -cos(up) * 2.36, cos(turn) * sin(up) * 0.71))
			l.along(way, 0.34, FairyLights.WARM, 0.95)
	t.wreath(Vector3(0, 1.96, -7.74), 0.42)


# --- The garden --------------------------------------------------------------------------

## The gate, the shed, and the fence at the back that faces the camera.
func _garden(t: Trimmings, l: FairyLights) -> void:
	var gate := GardenRegion.GATE_X
	var post := GardenRegion.GATE_POST
	for x: float in [gate - .16, gate + .16]:
		l.icicles(PackedVector3Array([Vector3(x, 2.24, -post), Vector3(x, 2.24, post)]), .27)
	for z: float in [-post, post]:
		_wind_round(t, l, Vector3(gate, 0, z), .15, 2.1, .135)
		t.bow(Vector3(gate, 1.96, z + .155), .4)
	t.wreath(Vector3(gate, 2.5, post + .32), .24)
	# Hang from the turned roof's front lip. The green door is to the
	# left of the window, with a rose and handle to keep clear.
	var shed := GardenRegion.SHED
	l.icicles(PackedVector3Array([shed + Vector3(-1.02, 1.94, 1.31), shed + Vector3(1.02, 1.94, 1.31)]), .27)
	t.wreath(shed + Vector3(-.4, 1.22, 1.09), .245)
	# The pickets have solid shoulders at 56 cm. End before the shed.
	var end := shed.x - 1.4
	var start := gate + .08
	var spans := maxi(1, roundi((end - start) / 1.5))
	var last := Vector3(start, .535, GardenRegion.NORTH + .105)
	for i in spans + 1:
		var tie := Vector3(lerpf(start, end, float(i) / spans), last.y, last.z)
		t.bow(tie + Vector3.BACK * .065, .3)
		if i > 0:
			var loop := Trimmings.swag(last, tie, .14)
			t.garland(loop, .075)
			l.along(loop, .29, FairyLights.MERRY, .75)
		last = tie


# --- The child's house -------------------------------------------------------------------

func _home(home: Region) -> void:
	var t := Trimmings.new()
	var l := FairyLights.new()
	# Along the eaves, and up and over the porch.
	l.icicles(PackedVector3Array([Vector3(-4.55, 2.5, 3.7), Vector3(-1.7, 2.5, 3.7)]), 0.3)
	l.icicles(PackedVector3Array([Vector3(1.7, 2.5, 3.7), Vector3(4.55, 2.5, 3.7)]), 0.3)
	l.along(PackedVector3Array([Vector3(-1.66, 2.5, 4.2), Vector3(0, 4.35, 4.2), Vector3(1.66, 2.5, 4.2)]), 0.31)
	l.along(PackedVector3Array([Vector3(-4.6, 5.08, 0), Vector3(4.6, 5.08, 0)]), 0.42)
	t.garland(Trimmings.swag(Vector3(-1.5, 2.52, 4.08), Vector3(0, 2.5, 4.08), 0.16), 0.1)
	t.garland(Trimmings.swag(Vector3(0, 2.5, 4.08), Vector3(1.5, 2.52, 4.08), 0.16), 0.1)
	for x: float in [-1.5, 0.0, 1.5]:
		t.bow(Vector3(x, 2.54, 4.18), 0.42)
	t.wreath(Vector3(0, 3.17, 4.16), 0.56)
	for x: float in [-2.35, 2.35]:
		t.wreath(Vector3(x, 1.74, 3.32), 0.27)
	for side: float in [-1.0, 1.0]:
		t.cane(Vector3(side * 1.3, 0, 4.62), 0.85, Basis(Vector3.UP, 0.0 if side < 0.0 else PI))
	_hang(t, l, home.get_node("Cutaway"))
	_pen(home)


## The pets' pen: lights round the top rail, and a bow at every other post.
func _pen(home: Region) -> void:
	var t := Trimmings.new()
	var l := FairyLights.new()
	var h := PetPen.SIZE / 2.0
	var g := PetPen.GATE / 2.0
	var at: Vector3 = (home.get_node("PetPenYard") as Node3D).position
	for rail: Array in [[Vector3(-h.x, 0, -h.y), Vector3(h.x, 0, -h.y)], [Vector3(-h.x, 0, h.y), Vector3(-g, 0, h.y)], [Vector3(g, 0, h.y), Vector3(h.x, 0, h.y)],
			[Vector3(-h.x, 0, -h.y), Vector3(-h.x, 0, h.y)], [Vector3(h.x, 0, -h.y), Vector3(h.x, 0, h.y)]]:
		var start: Vector3 = rail[0]
		var end: Vector3 = rail[1]
		var loops := PetPen.bays(start.distance_to(end))
		var front := Vector3.BACK if start.z == end.z else Vector3.RIGHT * signf(start.x)
		var tie := at + Vector3.UP * .58 + front * .065
		for i in loops + 1:
			var a := tie + start.lerp(end, float(i) / loops)
			if start.z == end.z and (i == 0 or i == loops or (loops > 2 and i in [2, 3])):
				t.bow(a + front * .04, .3)
			if i < loops:
				var b := tie + start.lerp(end, float(i + 1) / loops)
				var loop := Trimmings.swag(a, b, .13)
				t.garland(loop, .05)
				l.along(loop, .24, FairyLights.MERRY, .65)
	_hang(t, l, home)


# --- The chapel ----------------------------------------------------------------------------

func _chapel(chapel: Region) -> void:
	var t := Trimmings.new()
	var l := FairyLights.new()
	l.along(PackedVector3Array([Vector3(-3.95, 3.35, 5.62), Vector3(0, 6.05, 5.62), Vector3(3.95, 3.35, 5.62)]), 0.3, FairyLights.WARM)
	t.wreath(Vector3(0, 4.5, 5.6), 1.13)
	_hang(t, l, chapel.get_node("Cutaway"))
