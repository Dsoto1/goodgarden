extends Node
## House numbers are permanent. A save inside a home encodes the number
## in its position, just like a save in the library. Only the room in use
## needs furniture, an indoor camera and navigation.
const Fronts := preload("res://scripts/world/doorfronts.gd")
const Inside := preload("res://scripts/world/visit_room.gd")
const X := 2200.0
const SPACING := 32.0

# Local threshold and the direction out of the door. Village doors at the
# ends of the six little paths. All return to their own side of the square.
const HOMES := {
	1: ["village", -10.1, 0.6, "The Honey House", "honey", 90],
	2: ["village", 11.4, -1.35, "The Blue Music Room", "chime", -90],
	3: ["village", -10.9, -9.15, "The Quilt Maker’s", "quilt", 50],
	4: ["village", 12.6, -8.45, "The Clockmaker’s", "clock", -45],
	5: ["village", 9.0, 6.5, "The Wool Cottage", "basket", -95],
	6: ["village", -11.8, 4.8, "The River Cottage", "boat", 90],
	7: ["garden", GardenRegion.SHED.x + .08, GardenRegion.SHED.z + 1.43, "The Potting Shed", "bloom", 26],
	8: ["valley", 29.74, -39.62, "The Windmill", "sails", -82],
	9: ["valley", -21.0, 0, "The Watermill", "wheel", 0],
	10: ["home", -9.1, 9.77, "The Hen House", "chick", 0],
	11: ["wilderness", -11.3, 12.0, "The Woodcutter’s Tent", "lantern", 150],
	12: ["farmlands", Fronts.FRONTS[12].at.x, Fronts.FRONTS[12].at.z, "The Harvest Mill", "sails", Fronts.FRONTS[12].yaw],
	13: ["farmlands", Fronts.FRONTS[13].at.x, Fronts.FRONTS[13].at.z, "The Red Barn", "basket", Fronts.FRONTS[13].yaw],
	14: ["farmlands", Fronts.FRONTS[14].at.x, Fronts.FRONTS[14].at.z, "The Grain Store", "wheat", Fronts.FRONTS[14].yaw],
	15: ["farmlands", 17.82, -9, "The Little Barn", "chick", -90],
	16: ["farmlands", 6, -8.45, "The Farm Hen House", "chick", 90],
	17: ["lake", -6.65, -5.45, "Mr. Finn’s Hut", "boat", 0],
	18: ["mountains", 10.55, -11.2, "The Crystal Mine", "crystal", -45],
	19: ["mountains", -3.35, -9.45, "The Mountain Tent", "stars", 20],
	20: ["monastery", 0, -7.0, "The Abbey Church", "candle", 0],
	21: ["monastery", -10.1, -1, "The Herb Room", "bloom", 90],
	22: ["monastery", 12, -7.48, "The Abbey Tower", "chime", 0],
	23: ["coast", Fronts.FRONTS[23].at.x, Fronts.FRONTS[23].at.z, "The Sailors’ Inn", "supper", Fronts.FRONTS[23].yaw],
	24: ["coast", -15, 10.6, "The Sail Loft", "quilt", 180],
	25: ["coast", -9, 10.25, "The Shell House", "pearl", 180],
	26: ["coast", 2, -7.7, "The Boat Workshop", "boat", 0],
	27: ["coast", Fronts.FRONTS[27].at.x, Fronts.FRONTS[27].at.z, "The Map Maker’s", "stars", Fronts.FRONTS[27].yaw],
	28: ["coast", 0, -4.7, "The Lighthouse", "lantern", 0],
	29: ["city", -11.7, 15, "The Tailor’s", "quilt", 90],
	30: ["city", -11.4, 6.5, "The Bell Inn", "chime", 90],
	31: ["city", -11.9, -2.5, "The Florist’s", "bloom", 90],
	32: ["city", -11.5, -11.5, "The Market Hall", "honey", 90],
	33: ["city", 11.85, 15, "The Toy Maker’s", "quilt", -90],
	34: ["city", 11.95, -2.5, "The Jeweller’s", "crystal", -90],
	35: ["city", 11.3, -11.5, "The Golden Inn", "basket", -90],
	36: ["city", -1.3, -18.8, "The Cathedral", "candle", 0],
	37: ["city", 1.3, -18.8, "The Castle Hall", "stars", 0],
	38: ["city", -17, -17.6, "The West Tower", "clock", 0],
	39: ["city", Fronts.FRONTS[39].at.x, Fronts.FRONTS[39].at.z, "The East Tower", "chime", Fronts.FRONTS[39].yaw],
	# 53–58 already belong to the bakery, workshop and other room games.
	59: ["garden", GardenRegion.STEP.x, GardenRegion.STEP.z, "Miss Miriam’s Cottage", "bloom", 0],
}

# Buildings beyond the walkable verge. Each little door sign stands on
# its own road. The building itself can be tapped from the lane as well.
# [road, metres, side, name, discovery, location of the building]
const LANES := {
	40: [0, 9, 1, "The Woodcutter’s Cottage", "clock", -45, 2],
	41: [1, 24, -1, "The Orchard Cottage", "honey", 10, 36],
	42: [1, 36, 1, "The Meadow Mill", "sails", -19, 45],
	43: [2, 12, 1, "The Lakeside Cottage", "pearl", 22, 30],
	44: [3, 29, -1, "The River Wheel", "wheel", 68, -7],
	45: [3, 42, 1, "The Coast Mill", "wheat", 78, 12],
	46: [3, 77, 1, "The Blue Cottage", "boat", 113, 14],
	47: [3, 94, 1, "The Lemon Cottage", "bloom", 127, 19],
	48: [3, 88, -1, "The Red Roof Inn", "supper", 130, 0],
	49: [5, 58, -1, "The Hillside Hut", "lantern", 61, -66],
	50: [6, 26, -1, "The Watchtower", "stars", -2, -72],
	51: [6, 19, 1, "The Bellflower House", "chime", 19, -64],
	52: [6, 12, 1, "The Bluebell Cottage", "quilt", 15, -60],
}

# A small angle toward the doorway on return. Each is within 22 degrees
# of the region view, which stays steady on approach.
const VIEWS := {12: 162, 23: -68, 27: -74, 39: 15}

var world: World
var doors := {}
var active: RoomRegion
## The rooms have a walking map to themselves: with one more room in the
## valley's, all of that would be put together again while the door opens.
var ground := NavigationServer3D.map_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		NavigationServer3D.free_rid(ground)


func threshold(region: Region, number: int) -> Vector3:
	var h: Array = HOMES[number]
	var pos := Vector3(h[1], 0, h[2])
	if number == 9:
		pos.z = Terrain.river_z(-21) + Terrain.river_half_width(-21, false) + 3.65
	if number == 28:
		pos.x = region._shore_x() - 2.1
	return pos


func build(outside: World) -> void:
	world = outside
	NavigationServer3D.map_set_active(ground, true)
	preload("res://scripts/world/room_sounds.gd").build(world)
	for number: int in HOMES:
		var h: Array = HOMES[number]
		var region: Region = world.regions[h[0]]
		var pos := threshold(region, number)
		var outward := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(h[5]))
		var landing := pos + outward * 1.15
		if number == 10:
			landing += Vector3(-.66,0,.30) # see the hatch past the child's shoulder
		var d := _door(number, region, pos, h, landing, h[5])
		if Fronts.FRONTS.has(number):
			Fronts.target(d,number)
			continue
		# Taller targets over the painted doors, with the ground in front free.
		d.tap_box(pos - outward * 0.44 + Vector3.UP, Vector3(1.2, 1.9, 1.2))
		if number == 16:
			d.tap_box(pos + Vector3(0,1.11,.53),Vector3(1.34,1.44,.43))
		if number == 10:
			# The hens gather at the foot of the ramp. Keep the arched
			# hatch above them tappable without competing for their pats.
			d.tap_box(pos + Vector3(0,1.32,.04),Vector3(1.28,.95,.35))
		if number <= 4:
			var house := region.get_node(["Yellow","Blue","Red","Corner"][number-1]) as Node3D
			var front := house.transform * Vector3(.68 if number >= 3 else -.68,1.11,2.28 if number==3 else 2.0)
			d.tap_box(front,Vector3(1.16,2.17,1.16))
		if number in [28, 36, 37, 38]:
			_sign(d, deg_to_rad(h[5]))
		if number == 28:
			d.tap_box(Vector3(pos.x + 20.1, 3, -16), Vector3(4, 7, 4))
	for number: int in LANES:
		var l: Array = LANES[number]
		var outer := Roadside.spot(l[0], l[1], 1.85 * l[2])
		var inner := Roadside.spot(l[0], l[1], 0.25 * l[2])
		var d := _door(number, world.regions.valley, outer.pos, l, inner.pos, 0)
		d.tap_box(Vector3(l[5], Terrain.height(l[5],l[6]) + 1.5, l[6]), Vector3(3.3, 3.3, 3.3))
		_sign(d, outer.yaw - l[2] * PI / 2.0)
	(world.get_node("Roads") as Roads).ways_changed.connect(_roads)
	_roads()


func _door(number: int, region: Region, at: Vector3, spec: Array, out: Vector3, turn: float) -> Interactable:
	var title: String = spec[3]
	var d := Interactable.create(region, at, "Go into " + title.replace("The ", "the "), enter.bind(number), 0.57, 1.8)
	d.icon = "door"
	d.reach = 1.75
	doors[number] = d
	region.add_anchor("outside_%d" % number, out, deg_to_rad(turn) + PI)
	return d


func _sign(d: Interactable, yaw: float) -> void:
	var board := Node3D.new()
	d.add_child(board)
	board.rotation.y = yaw
	MeshKit.box(board, Vector3(.09, .92, .09), Vector3.UP * .46, "wood_dark")
	MeshKit.box(board, Vector3(.53, .45, .10), Vector3.UP * .89, "wood_light")
	MeshKit.roof(board, .68, .22, .35, Vector3.UP * 1.22, "roof_red", PI/2)
	for side: int in [-1, 1]:
		MeshKit.box(board, Vector3(.21,.32,.02), Vector3(0,.86,.06*side), "pine")
		MeshKit.sphere(board,.039,Vector3(.06,.85,.079*side),"gold")
	d.tap_box(d.position + Vector3.UP*.85, Vector3(.76,.9,.76))
	StaticBatch.merge(board, 27.0)


func _roads() -> void:
	for number: int in LANES:
		var row: Array = LANES[number]
		var d: Interactable = doors[number]
		d.visible = Roads.open_length(row[0]) > row[1]
		d.collision_layer = MeshKit.LAYER_INTERACTABLE if d.visible else 0


## The side to look from on the step of a door (see VIEWS), null elsewhere.
func view_at(here: Vector3) -> Variant:
	for number: int in VIEWS:
		if world.anchor("outside_%d" % number).global_position.distance_to(here) < 1.0:
			return VIEWS[number]
	return null


func _id(number: int) -> String:
	return "visit_%d" % number


func enter(number: int) -> void:
	if not _prepare(number):
		return
	world.move_player_to_anchor(active.region_id + "_arrive")
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud:
		hud.show_work_table(active.toy, world.player.camera)
	SaveService.autosave()


func restore(here: Vector3) -> bool:
	if absf(here.x - X) > 6 or absf(here.z - roundf(here.z / SPACING) * SPACING) > 5:
		return false
	return _prepare(roundi(here.z / SPACING))


func _prepare(number: int) -> bool:
	if not doors.has(number) or not doors[number].is_available():
		return false
	if active and active.region_id == _id(number):
		if number != 7 or active.toy.flower == SeedGarden.last_flower():
			return true
	if active:
		world.regions.erase(active.region_id)
		world.remove_child(active)
		active.queue_free()
	var spec: Array = HOMES.get(number, LANES.get(number))
	var inside := Inside.new()
	inside.region_id = _id(number)
	inside.display_name = spec[3]
	inside.position = Vector3(X, 0, number * SPACING)
	inside.number = number
	inside.kind = spec[4]
	inside.ground = ground
	world.add_child(inside)
	NavigationServer3D.map_force_update(ground)
	world.regions[inside.region_id] = inside
	active = inside
	return true
