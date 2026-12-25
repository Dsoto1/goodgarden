extends Region
## The Garden of the Resurrection: a quiet limestone garden with olive trees,
## white lilies and a rock-cut tomb, for the Easter celebration to come. See
## docs/review/RESURRECTION_GARDEN.md.
##
## It stands far off the map, like the rooms behind the painted doors, and is
## only made when somebody first walks in (resurrection_gate.gd). This file puts
## the pieces together and is the one place the Easter story needs to talk to:
##
##   show_state(id, seconds)        light, air and where the stone rests
##   roll_stone_away(seconds)       the opening, for the angel's scene only
##   frame(shot) / release_frame()  the prepared camera pictures (SHOTS)
##   mark(id)                       a place kept free for somebody (MARKS)
##   presentation() / restore(...)  what to remember, and how to come back to it
##
## The child cannot open the tomb. No tap, task or prize leads to it.

signal stone_moved(phase: int)
signal tomb_opened
signal state_changed(id: String)

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Tomb := preload("res://scripts/world/resurrection/rock_tomb.gd")
const Stone := preload("res://scripts/world/resurrection/rolling_stone.gd")
const Olive := preload("res://scripts/world/resurrection/olive_tree.gd")
const Plants := preload("res://scripts/world/resurrection/garden_plants.gd")
const Light := preload("res://scripts/world/resurrection/easter_light.gd")
const Wonders := preload("res://scripts/world/resurrection/quiet_wonders.gd")

## The HUD names a "visit_" place from its region and puts the day's letters
## away while the child is there, which is just what this garden needs.
const ID := "visit_resurrection_garden"

## Which tree, x, z, size, turn (radians), and how deep its foot stands.
const OLIVES := [
	[0, -8.3, -3.6, 1.25, 0.0, 0.03], [1, 7.4, -3.6, 1.05, 1.0, 0.03], [2, -11.2, 4.2, 1.0, 2.0, 0.03],
	[1, 14.9, 1.2, 1.1, 1.45, 0.12], [0, -3.6, 12.2, 1.0, 1.0, 0.03],
	[1, -5.6, -13.0, 1.1, 0.0, 0.1], [2, 8.5, -11.5, 1.0, 3.0, 0.1],
]
const CYPRESSES := [[11.0, -13.0, 1.1], [12.8, -11.8, 0.9], [-12.0, -10.0, 1.15]]

const BENCH := Vector3(-6.2, 0, 3.7)
const BENCH_TURN := -0.46

## Places kept free for the people of the Easter story, with the way each looks
## (degrees, 0 = towards the tomb). Nobody stands there yet: who, when and how
## is for the story's director. The names say what the place is good for, not
## what Scripture says about distances.
const MARKS := {
	"arrival": [Vector3(19.2, 0, 4.7), 90.0], # where the child comes in
	"before_tomb": [Vector3(0.1, 0, -6.3), 0.0], # where the child stands before the doorway
	"angel_on_stone": [Vector3(2.36, 2.14, -8.9), 180.0], # on top of the stone when it lies open
	"angel_by_door": [Vector3(-1.2, 0, -7.75), 205.0],
	"mary_magdalene": [Vector3(-0.35, 0, -4.6), 0.0],
	"other_mary": [Vector3(0.75, 0, -4.3), 5.0],
	"guard_left": [Vector3(-2.6, 0, -5.9), 200.0],
	"guard_right": [Vector3(4.4, 0, -5.8), 160.0],
	"risen_jesus": [Vector3(4.6, 0, 2.4), 60.0], # on the path the women leave by
	"women_meet_him": [Vector3(3.0, 0, 0.9), -125.0],
	"child_watches": [Vector3(-3.4, 0, 0.4), -20.0], # sees the tomb and the path at once
	"in_chamber": [Vector3(-0.1, 0, -10.9), 0.0],
	"hill_top": [Vector3(3.8, 5.3, -11.6), 180.0],
}

## Camera pictures ready to use: what to look at, from how far, how steeply
## down and from which side (degrees, as CameraRig.focus_on takes them).
const SHOTS := {
	"approach": [Vector3(13.0, 1.5, 4.3), 8.6, 13.0, 82.0],
	"whole_garden": [Vector3(0.4, 1.3, -2.6), 14.5, 17.0, 12.0],
	"tomb": [Vector3(1.1, 1.45, -8.6), 7.6, 9.0, 0.0],
	"stone_close": [Vector3(1.3, 1.15, -8.8), 4.7, 7.0, -22.0],
	"doorway": [Vector3(0.35, 0.95, -9.2), 4.4, 8.0, 12.0],
	"angel": [Vector3(2.2, 2.0, -8.9), 5.2, 3.0, -14.0],
	"women_at_tomb": [Vector3(0.6, 1.35, -6.4), 6.4, 9.0, 32.0],
	"meeting_on_path": [Vector3(3.8, 1.2, 1.6), 5.8, 9.0, -30.0],
	"chamber": [Vector3(-0.1, 0.55, -11.4), 6.9, 47.0, 0.0],
	"far_hills": [Vector3(-9.0, 2.2, 5.2), 10.5, 6.0, 74.0],
}

## The whole garden, for its air and its name.
const WHOLE := AABB(Vector3(-17, -2, -15), Vector3(41, 10, 31))
const CHAMBER := AABB(Vector3(-2.15, -0.5, -12.7), Vector3(4.1, 3.0, 3.45))

static var _cuts := {} # finished meshes, kept for the next time

## The walking map this garden belongs to (Visits.ground), or an empty RID for
## the world's own.
var ground := RID()
var world: World
var light: Light
var tomb: Tomb
var stone: Stone
var wonders: Wonders
var seat: Interactable
var whole: Zone
var chamber: Zone
var made_for := "" # the picture quality it was planted for
var built_in := {} # milliseconds, for the performance notes

var _door := StaticBody3D.new() # stands in the doorway while the stone does
var _face := StaticBody3D.new() # the rock behind the garden
var _way_in: NavigationRegion3D # the ground with the chamber
var _way_out: NavigationRegion3D # and without
var _marks := {}
var _still := false


func _init() -> void:
	name = "ResurrectionGarden"
	region_id = ID
	display_name = "The Quiet Garden"


func build() -> void:
	var began := Time.get_ticks_usec()
	_still = Settings.get_value("reduced_motion")
	made_for = Quality.tier()
	var lands: Array = [cut("land", _both_lands.bind(0)), cut("lid", _both_lands.bind(1))]
	Rock.show(self, lands[0], "Land")
	Rock.show(self, cut("cliff", _cliff), "Cliff")
	Rock.show(self, cut("bank", _bank), "Bank")
	Rock.show(self, cut("far_hills", Land.far_hills), "FarHills", false)
	tomb = Tomb.new()
	add_child(tomb)
	tomb.build(cut, lands[1])
	stone = Stone.new()
	stone.still = _still
	add_child(stone)
	stone.build(cut)
	built_in["rock"] = _lap(began)
	began = Time.get_ticks_usec()
	_grow()
	wonders = Wonders.new()
	wonders.still = _still
	add_child(wonders)
	wonders.build(cut)
	built_in["plants"] = _lap(began)
	began = Time.get_ticks_usec()
	light = Light.new()
	light.still = _still
	add_child(light)
	light.build(world)
	light.state_changed.connect(func(id: String) -> void: state_changed.emit(id))
	_solids()
	_walking_ground()
	_places()
	built_in["ground"] = _lap(began)
	stone.moved.connect(func(_share: float, uncovered: float) -> void: light.uncover(uncovered))
	stone.phase_changed.connect(func(phase: int) -> void:
		_doorway(phase == Stone.Phase.OPEN)
		stone_moved.emit(phase))
	stone.opened.connect(func() -> void: tomb_opened.emit())
	Settings.changed.connect(_on_setting)
	show_state("open_garden")


static func _lap(since: int) -> float:
	return (Time.get_ticks_usec() - since) / 1000.0


## Each shape is made once and shared from then on.
static func cut(id: String, maker: Callable) -> Mesh:
	if not _cuts.has(id):
		_cuts[id] = maker.call()
	return _cuts[id]


static var _ready_for := "" # the picture quality everything is shaped for
static var _preparing := false


static func is_prepared() -> bool:
	return _ready_for == Quality.tier()


## Shapes the whole garden before the first visit, while the child is still
## coming up to the opening. It gets on only while Rock.breathe is called, so a
## slower tablet takes more frames for it and not longer ones. Somebody who walks
## in before it is done still finds everything: the rest is then made at once.
static func prepare() -> void:
	if _preparing or is_prepared():
		return
	_preparing = true
	await Rock.breath.drawn
	var tier := Quality.tier()
	while not Land.survey(1) or not Land.raise(1):
		if Rock.tired():
			await Rock.breath.drawn
	for part: Array in _shapes():
		if not _cuts.has(part[0]):
			var made: Mesh = await part[1].call()
			if not _cuts.has(part[0]):
				_cuts[part[0]] = made
		if Rock.tired():
			await Rock.breath.drawn
	await Plants.sow(_density())
	_ready_for = tier
	_preparing = false


static func _shapes() -> Array:
	var lush := _lush()
	return [["land", _both_lands.bind(0)], ["lid", _both_lands.bind(1)], ["cliff", _cliff], ["bank", _bank], ["far_hills", Land.far_hills],
		["tomb_face", Tomb._face], ["tomb_chamber", Tomb._chamber], ["tomb_step", Tomb._forecourt], ["tomb_section", Tomb._section], ["linen", Tomb._linen],
		["rolling_stone", Stone._carve], ["stones", Plants.stones], ["bench", Plants.bench],
		["olive_0_%s" % lush, Olive.grow.bind(0, lush)], ["olive_1_%s" % lush, Olive.grow.bind(1, lush)], ["olive_2_%s" % lush, Olive.grow.bind(2, lush)]]


static func _lush() -> float:
	return {"high": 1.0, "medium": 0.75, "low": 0.5}[Quality.tier()]


static func _density() -> float:
	return {"high": 1.0, "medium": 0.7, "low": 0.45}[Quality.tier()]


static func _cliff() -> Mesh:
	var hill := Land.hill_line()
	return await Land.cliff(hill, func(_j: int, i: int) -> bool: return not Tomb.tomb_column(hill, i))


static func _bank() -> Mesh:
	return await Land.cliff(Land.bank_line())


static func _both_lands(which: int) -> Mesh:
	if not _cuts.has("lands"):
		var both: Array[ArrayMesh] = await Land.ground()
		if not _cuts.has("lands"):
			_cuts["lands"] = both
	return _cuts["lands"][which]


# --- For the story ------------------------------------------------------------

## The light and air of one state (EasterLight.ORDER), over `seconds`. Unless
## `keep_stone` is set, the stone stands where that state has it.
func show_state(id: String, seconds := 0.0, keep_stone := false) -> void:
	light.show_state(id, seconds)
	if not keep_stone and Light.STATES.has(id):
		rest_stone(Light.STATES[id].open)


## The opening of the tomb. For the scene in which the angel rolls back the
## stone, and for the preview tool; never for a tap by the child.
func roll_stone_away(seconds := Stone.SECONDS) -> void:
	stone.roll_away(seconds)


## The stone at rest, closed or open, at once. Nobody is left inside: a child
## in the chamber finds themself before the doorway first.
func rest_stone(open: bool) -> void:
	if not open:
		clear_doorway()
	stone.rest(open)
	_doorway(open)


## Brings the child out of the chamber and the doorway, to the open ground
## before the tomb.
func clear_doorway() -> void:
	if world == null or world.player == null or not is_inside_tree():
		return
	var here := to_local(world.player.global_position)
	if here.z < -8.35 and absf(here.x) < 4.5:
		world.player.stop()
		world.move_player_to_anchor("resurrection_before_tomb")


## What a save would need to remember of this garden, and nothing else.
func presentation() -> Dictionary:
	return {"state": light.state, "open": stone.rested_open}


## Back to a remembered presentation. A scene that was broken off comes back to
## its last place of rest, never to a half-open tomb.
func restore(saved: Dictionary) -> void:
	var id := str(saved.get("state", "open_garden"))
	if not Light.STATES.has(id):
		id = "open_garden"
	light.show_state(id)
	rest_stone(bool(saved.get("open", Light.STATES[id].open)))


## Where somebody in the story may stand, in the world.
func mark(id: String) -> Transform3D:
	return (_marks[id] as Marker3D).global_transform


## Looks at one of the prepared pictures until release_frame().
func frame(shot: String) -> void:
	var s: Array = SHOTS[shot]
	if world:
		world.rig.focus_on(to_global(s[0]), s[1], s[2], s[3])


func release_frame() -> void:
	if world:
		world.rig.release_focus()


## The child has come in, or has gone. Nothing is left half done.
func arrive(child: Node3D) -> void:
	wonders.watch(child)
	wonders.rest()
	light.match_quality()
	for use: Interactable in find_children("*", "Interactable", true, false):
		Interaction.register(use)


func leave() -> void:
	stone.settle_back()
	light.show_state(light.state)
	_open_view(false)


# --- Putting it together --------------------------------------------------------

func _grow() -> void:
	var lush := _lush()
	for t: Array in OLIVES:
		var tree := Rock.show(self, cut("olive_%d_%s" % [t[0], lush], Olive.grow.bind(t[0], lush)), "Olive")
		tree.transform = Transform3D(Basis(Vector3.UP, t[4]).scaled(Vector3.ONE * t[3]), Vector3(t[1], Land.land_at(t[1], t[2]) - t[5], t[2]))
	for i in CYPRESSES.size():
		var c: Array = CYPRESSES[i]
		var tall := Rock.show(self, cut("cypress", Olive.cypress.bind(1)), "Cypress", false)
		tall.transform = Transform3D(Basis(Vector3.UP, i * 2.0).scaled(Vector3.ONE * c[2]), Vector3(c[0], Land.land_at(c[0], c[1]) - 0.2, c[1]))
	Rock.show(self, cut("stones", Plants.stones), "Stones", bool(Quality.value("small_shadows")))
	var bench := Rock.show(self, cut("bench", Plants.bench), "Bench")
	bench.transform = Transform3D(Basis(Vector3.UP, BENCH_TURN), BENCH + Vector3.UP * Land.floor_at(BENCH.x, BENCH.z))
	Plants.fill(self, cut, _density())


## What stops a foot. The rock at the back of the garden, which the camera always
## faces, is solid to a finger as well: a tap on it leads to its foot. Everything
## else is on the invisible layer, where the camera's arm cannot catch on it.
func _solids() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = MeshKit.LAYER_GROUND
	body.collision_mask = 0
	var faces := PackedVector3Array()
	const CELL := 1.0
	for i in range(-16, 24):
		for j in range(-14, 13):
			var a := Vector3(i, 0, j)
			var b := Vector3(i + CELL, 0, j)
			var c := Vector3(i + CELL, 0, j + CELL)
			var d := Vector3(i, 0, j + CELL)
			var corners: Array[Vector3] = [a, b, c, d]
			# Under the hill there is no ground, except in the tomb.
			if j < -9 and (i < -3 or i > 2):
				continue
			for k in 4:
				corners[k].y = Land.floor_at(corners[k].x, corners[k].z)
			faces.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var held := CollisionShape3D.new()
	held.shape = shape
	body.add_child(held)
	add_child(body)
	var wall := StaticBody3D.new()
	wall.name = "Edges"
	wall.collision_layer = MeshKit.LAYER_INVISIBLE
	wall.collision_mask = 0
	add_child(wall)
	_face.name = "RockFace"
	_face.collision_layer = MeshKit.LAYER_OBSTACLE
	_face.collision_mask = 0
	add_child(_face)
	# Along the foot of the rock, a hand's breadth out.
	for line: PackedVector3Array in [Land.hill_line(), Land.bank_line()]:
		var i := 0
		while i < line.size() - 1:
			var n := mini(i + 4, line.size() - 1)
			if not (line[i].z < -8.0 and line[n].x > -1.7 and line[i].x < 4.1):
				_edge(_face if maxf(line[i].z, line[n].z) < -2.0 else wall, line[i], line[n], 0.8, 0.14)
			i = n
	# The sunny side is open to the eye, and closed to the foot by a low edge.
	var rim: Array[Vector3] = [Vector3(10.5, 0, 9.6), Vector3(6.5, 0, 10.4), Vector3(1.0, 0, 10.9), Vector3(-6.0, 0, 10.8), Vector3(-12.0, 0, 9.8), Vector3(-15.8, 0, 6.6)]
	for k in rim.size() - 1:
		_edge(wall, rim[k], rim[k + 1], 0.4, 0.0)
	_edge(wall, Vector3(22.4, 0, 1.4), Vector3(22.4, 0, 9.0), 0.4, 0.0) # the way back out
	# The tomb: beside the doorway, the channel, and the room inside.
	var half := Tomb.DOOR_HALF + 0.01
	for box: Array in [
		[Vector3(-2.7, 0, Tomb.INNER_Z - 0.1), Vector3(-half, 2.3, -8.36)], [Vector3(half, 0, Tomb.INNER_Z - 0.1), Vector3(5.0, 2.3, -8.36)],
	]:
		_box(_face, box[0], box[1])
	for box: Array in [
		[Vector3(-2.7, 0, -13.6), Vector3(-2.0, 2, Tomb.INNER_Z)], [Vector3(1.8, 0, -13.6), Vector3(2.5, 2, Tomb.INNER_Z)],
		[Vector3(-2.7, 0, -13.6), Vector3(2.5, 2, Tomb.WALL_Z + 0.12)],
	]:
		_box(wall, box[0], box[1])
	# Tree trunks, boulders and the bench.
	for t: Array in OLIVES:
		if t[2] > -8.0 and t[2] < 9.0 and t[1] < 12.0:
			_box(wall, Vector3(t[1] - 0.42 * t[3], 0, t[2] - 0.42 * t[3]), Vector3(t[1] + 0.42 * t[3], 2, t[2] + 0.42 * t[3]))
	for b: Array in Plants.BOULDERS:
		if b[2] > 0.3:
			_box(wall, Vector3(b[0] - b[2], 0, b[1] - b[2] * 0.85), Vector3(b[0] + b[2], 1.2, b[1] + b[2] * 0.85))
	MeshKit.solid(self, Vector3(1.7, 0.8, 0.5), BENCH + Vector3.UP * 0.4, BENCH_TURN, MeshKit.LAYER_INVISIBLE)
	_door.name = "Doorway"
	_door.collision_layer = MeshKit.LAYER_INVISIBLE
	_door.collision_mask = 0
	add_child(_door)
	_box(_door, Vector3(-half, 0, Tomb.INNER_Z), Vector3(half, 2, -8.36))


static func _box(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = b - a
	var held := CollisionShape3D.new()
	held.shape = shape
	held.position = (a + b) * 0.5
	body.add_child(held)


## An upright wall from `a` to `b`. `out` moves its face towards the garden.
static func _edge(body: StaticBody3D, a: Vector3, b: Vector3, thick: float, out: float) -> void:
	var along := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := Vector3(-along.z, 0, along.x).normalized()
	var shape := BoxShape3D.new()
	shape.size = Vector3(along.length() + thick * 0.5, 3.6, thick)
	var held := CollisionShape3D.new()
	held.shape = shape
	held.position = Vector3((a.x + b.x) * 0.5, 1.2, (a.z + b.z) * 0.5) + side * (out - thick * 0.5)
	held.rotation.y = atan2(-along.z, along.x)
	body.add_child(held)


## Two walking maps are baked together from the same solids: one stops at the
## tomb, the other goes in. The stone says which is in use.
func _walking_ground() -> void:
	var walk := NavigationMesh.new()
	walk.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	walk.geometry_collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	walk.agent_height = 1.25
	walk.agent_radius = 0.25
	walk.agent_max_climb = 0.25
	walk.filter_baking_aabb = AABB(Vector3(-16, -1, -13.5), Vector3(39, 4, 24.5))
	var layer := _door.collision_layer
	_door.collision_layer = 0
	var solids := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(walk, solids, self)
	_door.collision_layer = layer
	NavigationServer3D.bake_from_source_geometry_data(walk, solids)
	WalkMesh.tidy(walk)
	var outside: NavigationMesh = walk.duplicate()
	outside.filter_baking_aabb = AABB(Vector3(-16, -1, -8.25), Vector3(39, 4, 19.25))
	NavigationServer3D.bake_from_source_geometry_data(outside, solids)
	WalkMesh.tidy(outside)
	_way_in = _walk("WayIn", walk)
	_way_out = _walk("WayOut", outside)


func _walk(called: String, mesh: NavigationMesh) -> NavigationRegion3D:
	var nav := NavigationRegion3D.new()
	nav.name = called
	nav.navigation_mesh = mesh
	if ground.is_valid():
		nav.set_navigation_map(ground)
	add_child(nav)
	return nav


func _doorway(open: bool) -> void:
	_door.collision_layer = 0 if open else MeshKit.LAYER_INVISIBLE
	if _way_in.enabled != open or _way_out.enabled == open:
		_way_in.enabled = open
		_way_out.enabled = not open


func _places() -> void:
	for id: String in MARKS:
		var at: Vector3 = MARKS[id][0]
		if at.y == 0.0:
			at.y = Land.floor_at(at.x, at.z)
		_marks[id] = add_anchor("resurrection_" + id, at, deg_to_rad(MARKS[id][1]))
	# A quiet air: no letters, no rain, soft footsteps, the chapel's stillness.
	whole = add_interior("chapel", WHOLE.get_center(), WHOLE.size, [])
	whole.player_entered.connect(func() -> void: Discovery.enter(ID, false))
	whole.player_exited.connect(func() -> void: Discovery.leave(ID))
	# The lane looks west; round the bend the view turns to the tomb.
	add_camera_zone(Vector3(18.2, 2, 4.8), Vector3(12.0, 8, 9.5), {"yaw": 82.0, "pitch": 15.5, "distance": 7.4, "height": 1.75})
	add_camera_zone(Vector3(10.2, 2, 2.0), Vector3(4.1, 8, 20.0), {"yaw": 54.0, "pitch": 15.0, "distance": 7.6, "height": 1.8})
	add_camera_zone(Vector3(-4.4, 2, 1.8), Vector3(25.2, 8, 21.0), {"yaw": 0.0, "pitch": 14.5, "distance": 8.9, "height": 1.85})
	chamber = add_camera_zone(CHAMBER.get_center(), CHAMBER.size, {"yaw": 0.0, "pitch": 47.0, "distance": 7.3, "height": 0.85, "fov": 47.0})
	chamber.player_entered.connect(_open_view.bind(true))
	chamber.player_exited.connect(_open_view.bind(false))
	var high := Land.floor_at(BENCH.x, BENCH.z)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, BENCH_TURN)
	seat = RestSpots.offer(self, BENCH + Vector3.UP * (high + 0.365), BENCH_TURN, "Sit on the stone bench",
		BENCH + forward * 2.6 + Vector3.UP * 1.35, 7.6, 13.0, rad_to_deg(BENCH_TURN) + 5.0, 0.7)
	seat.round_thing(BENCH + Vector3.UP * (high + 0.2), Vector2(1.7, 0.42))


## The front of the tomb lifts away while the child is inside, for the eye and
## for the camera's arm.
func _open_view(inside: bool) -> void:
	tomb.lift(inside)
	_face.collision_layer = MeshKit.LAYER_INVISIBLE if inside else MeshKit.LAYER_OBSTACLE


func _on_setting(key: String) -> void:
	if key == "reduced_motion":
		_still = Settings.get_value(key)
		light.still = _still
		light.set_drift()
		wonders.still = _still
		stone.still = _still
		if _still:
			wonders.rest()
			light.show_state(light.state)
			if stone.is_moving():
				stone.seek(1.0)
	elif key == "scenery_quality" and is_inside_tree():
		light.match_quality.call_deferred()
