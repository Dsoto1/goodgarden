extends "res://scripts/world/wonders/wonder.gd"
## Summer. Flat stones lie on a rock by the lake, beside the bench. Touch them:
## the child takes one and sends it out over the water, where it skips, near
## or far, straight or round in a curve, and leaves a ring at every touch.
## While the view is over the water, a finger there says which way. Now and
## then the drake comes to see what that was. Nothing is counted, and no stone
## ever comes near him.

const Rings := preload("res://scripts/world/wonders/water_rings.gd")
const Duck := preload("res://scripts/world/wonders/lake_duck.gd")
const Work := preload("res://scripts/world/work_poses.gd")

# From the edge of the bank before the child: x out over the lake, z along it.
const STAND := Vector3(-1.90, 0, 0)
const ROCK := Vector3(-1.26, 0, 0.62)
const TOP := 0.195 # of the rock
const ALONG := 4.5 # its place along the shore
const EDGE := 1.55 # the lake begins so far beyond the bank
const VIEW := {"pitch": 25.0, "distance": 8.4, "fov": 43.0}
const LOOKS_AT := Vector3(3.0, -0.6, 0.35)

const HEAP := 9 # stones on the rock; a few always stay
const STAYS := 3
const IN_AIR := 4
const GRAVITY := 7.5
const FAN := Vector2(-0.20, 0.30) # radians to the left and right of straight out
const RUN := Vector2(6.8, 11.0) # metres from the hand to where it goes under
const FIRST := Vector2(4.5, 5.6) # and to where it first touches
# Lily pads and the rowboat: where they float (x, z), and how wide (y).
const PADS := [Vector3(3.0, 0.62, 0.7), Vector3(4.8, 0.62, 2.9), Vector3(6.6, 0.62, -1.5), Vector3(5.0, 1.45, -1.9)]

# How long the parts of a throw take: down to the stone, back, and out.
const TAKES := 0.26
const BACK := 0.46
const GOES := 0.58
const DONE := 1.05

enum {AT_HOME, LISTENS, COMES, DABBLES, NEARER, WATCHES, GOES_HOME}

const CLEAR := 1.25 # metres round the drake, and round where he is going
const HOME := Vector3(11.4, 0, -4.5) # beside the other two
const NEAR := Vector3(4.3, 0, 1.25) # and between the lily pads, close to the child

const FLAT := Vector3(0.088, 0.030, 0.070) # half a stone
const LIES := [Vector3(-0.15, 0.03, -0.05), Vector3(0.02, 0.03, -0.13), Vector3(0.16, 0.03, 0.0), Vector3(-0.08, 0.03, 0.11), Vector3(0.08, 0.03, 0.12), Vector3(-0.06, 0.085, -0.02), Vector3(0.09, 0.085, -0.04), Vector3(0.02, 0.085, 0.08), Vector3(0.02, 0.14, 0.01)]

var touches := 0
var water := -1.3
var rings := Rings.new(14, 2.6)
var drake := Duck.new()
var mood := AT_HOME
var throws := [] # what is in the air: {"legs", "t", "leg", "spin"}

var _stones := MultiMeshInstance3D.new()
var _lake := Node3D.new()
var _wake: Node3D
var _held := false # a stone is in the child's hand
var _heap := HEAP
var _arm := -1.0 # seconds into the throw, or below nothing
var _again := false # touched once more meanwhile
var _aim: Variant = null # the touched place on the water
var _next_aim: Variant = null
var _way := 0.0
var _mood_for := 0.0
var _dips := 0
var _spot := Vector3.ZERO # where the last stone went under
var _ring_at := Vector3.ZERO # and where one last touched
var _drake_due := 2
var _plain := 0 # throws since one just went plop
var _rest_until := 0
var _plip := AudioStreamPlayer3D.new()
var _plipped := 0.0
var _clock := 0.0


static func place(lake: Region, shore: float) -> void:
	var stones := new()
	stones.position = Vector3(shore, 0, ALONG)
	stones.water = Terrain.LAKE_LEVEL - lake.position.y
	Props.place(lake, "rock_flat", stones.position + ROCK - Vector3(0.08, 0.01, 0.05), 0.35, 1.45)
	lake.add_clearing(stones.position + Vector3(-1.3, 0, 0.3), Vector2(2.0, 2.0))
	lake.add_child(stones)


func _init() -> void:
	name = "LakeStones"
	season = "Summer"
	middle = Vector3(2.5, -0.8, 0)
	across = 4.0


func _ready() -> void:
	# Everything on the water is in a space of its own, with the water at 0.
	_lake.name = "Lake"
	_lake.position.y = water
	add_child(_lake)
	rings.position = Vector3(6.0, 0.012, 0)
	_lake.add_child(rings)
	rings.reaches(11.0)
	rings.keep_within(Terrain.LAKE_RADIUS + 1.45, 0.0, Terrain.LAKE)
	_lake.add_child(drake)
	preload("res://scripts/world/water_ripples.gd").place(_lake, HOME + Vector3.UP * 0.01)
	_wake = _lake.get_node("Wake")
	_heap_up()
	_plip.stream = ToyPiano._fun("plop")
	_plip.bus = "Effects"
	_plip.unit_size = 9.0
	_plip.max_polyphony = 5
	_lake.add_child(_plip)
	use = Plaything.new()
	use.prompt = "Skip a stone"
	use.action = skip
	use.stand = STAND
	use.position = STAND + Vector3(0.34, 0, 0.02)
	add_child(use)
	use.set_shape(0.4, 0.8)
	use.tap_box(ROCK + Vector3(0, TOP + 0.04, 0), Vector3(0.62, 0.26, 0.56))
	use.beside = 0.8
	use.far = 0.8
	use.reach = use.beside
	use.in_play.append(AABB(Vector3(EDGE, water, -3.4), Vector3(9.6, 0.02, 7.4)))
	Zone.create(self, Vector3(-3.6, 1.0, 0), Vector3(8, 3, 10)).player_entered.connect(stir)
	begin()


func _heap_up() -> void:
	_stones.name = "Stones"
	var stone := SphereMesh.new()
	stone.radius = 1.0
	stone.height = 2.0
	stone.radial_segments = 10
	stone.rings = 5
	_stones.multimesh = MultiMesh.new()
	_stones.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_stones.multimesh.use_colors = true
	_stones.multimesh.mesh = stone
	_stones.multimesh.instance_count = HEAP + IN_AIR + 1
	for i in _stones.multimesh.instance_count:
		_stones.multimesh.set_instance_color(i, Color(["b5aa99", "8f9499", "a88a70", "c9bfae", "9a9388"][i % 5]))
	_stones.material_override = Style.material("solid", {"use_vertex_color": true, "snow_cover": 0.0, "wrap": 0.5})
	_stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stones.custom_aabb = AABB(Vector3(-3, -1.6, -5), Vector3(15, 5, 10))
	_stones.visibility_range_end = 34.0
	add_child(_stones)


## The drake lives here all year. Only in summer do the stones lie ready.
func morning() -> void:
	super()
	visible = true
	_stones.visible = at_home()
	_drake_due = 2
	_plain = 0
	_rest_until = 0


# --- A stone in the hand --------------------------------------------------------

func skip() -> void:
	touches += 1
	var spot: Variant = use.spot_on(Plane(Vector3.UP, global_position.y + water))
	if spot != null:
		spot = _lake.to_local(spot)
		if spot.x < EDGE + 0.3 or use.misses(to_global(ROCK + Vector3.UP * TOP)) < 0.5:
			spot = null # that was the stones themselves, or the bank
	_look_out(7.0)
	if spot != null and mood != GOES_HOME and spot.distance_to(drake.position) < 0.8:
		_nudge() # not at him! He has seen the finger, too
		return
	if still:
		_lie_there(spot)
		return
	if _arm >= 0.0 and _arm < GOES + 0.16:
		_again = true # one more as soon as the arm is free
		_next_aim = spot
	else:
		_begin(spot, 0.0 if _arm < 0.0 else 0.12)
	set_process(true)


func _look_out(seconds: float) -> void:
	lean.over(to_global(LOOKS_AT), VIEW.pitch, VIEW.distance, seconds, {"fov": VIEW.fov})


func _begin(aim: Variant, at: float) -> void:
	_again = false
	_aim = aim
	_arm = at
	_held = false
	_way = 0.0 if aim == null else clampf(atan2(aim.z - STAND.z, aim.x - STAND.x), FAN.x, FAN.y)


func _throw(dt: float) -> void:
	if _arm < 0.0:
		return
	var who := child()
	if who == null or who.velocity.length() > 0.5 or who.walk_goal() != null or not GameState.is_exploring():
		_let_it_be()
		return
	var before := _arm
	_arm += dt
	who.rotation.y = lerp_angle(who.rotation.y, atan2(-cos(_way), -sin(_way)), 1.0 - exp(-13.0 * dt))
	if before < TAKES and _arm >= TAKES:
		_held = true
		_heap = maxi(_heap - 1, STAYS)
		AudioService.play("place")
	if before < GOES and _arm >= GOES:
		_swing_arm(who) # or it would leave a hand that hangs down
		_held = false
		_send(_lake.to_local(_hand(who)), _aim)
		notice(_lake.to_global(_landing()), 2.4)
	if _arm >= DONE:
		_arm = -1.0
	if _again and (_arm < 0.0 or _arm > GOES + 0.16):
		_begin(_next_aim, 0.10)


## The child walks off with the stone still in hand: it is back on the heap.
func _let_it_be() -> void:
	_arm = -1.0
	_again = false
	if _held:
		_heap += 1
	_held = false


## With a bunch of flowers or a basket in the right hand, it is the left one.
func _left_hand(who: Player) -> bool:
	return who.model._carrying or who.model._flowers or who.model._held != null


func _hand(who: Player) -> Vector3:
	var bone := Work.B.L_HAND if _left_hand(who) else Work.B.R_HAND
	var sk: Skeleton3D = who.model._skeleton
	return sk.to_global(sk.get_bone_global_pose(bone) * Vector3(0, -0.05, -0.03))


## Down to the stone, back past the hip, and out flat over the water.
func _swing_arm(who: Player) -> void:
	var model := who.model
	var tall: float = model._height
	var side := -1.0 if _left_hand(who) else 1.0
	var stone := model.to_local(to_global(ROCK + Vector3(0, TOP + 0.10, 0)))
	var back := Vector3(side * 0.44, 0.80, 0.34) * tall
	var past := Vector3(side * 0.56, 0.92, -0.10) * tall
	var out := Vector3(side * 0.08, 1.02, -0.52) * tall
	var over := Vector3(-side * 0.24, 1.00, -0.36) * tall
	var hand := stone
	var turn := 0.0
	var bend := 0.0
	var much := 1.0
	if _arm < TAKES:
		var u := smoothstep(0.0, TAKES, _arm)
		much = u
		bend = 0.62 * u
		turn = -0.20 * u
	elif _arm < BACK:
		var u := smoothstep(TAKES, BACK, _arm)
		hand = stone.lerp(back, u)
		bend = lerpf(0.62, 0.06, u)
		turn = lerpf(-0.20, -0.62, u)
	elif _arm < GOES:
		var u := (_arm - BACK) / (GOES - BACK)
		u = u * u * (1.6 - 0.6 * u)
		hand = back.lerp(past, u).lerp(past.lerp(out, u), u)
		turn = lerpf(-0.62, 0.36, u)
		bend = lerpf(0.06, 0.16, u)
	else:
		var u := smoothstep(GOES, GOES + 0.16, _arm)
		much = 1.0 - smoothstep(GOES + 0.14, DONE, _arm)
		hand = out.lerp(over, u)
		turn = lerpf(0.36, 0.50, u) * much
		bend = 0.16 * much
	model._pose(Work.B.SPINE, Vector3(-bend * 0.7, side * turn * 0.4, 0))
	model._pose(Work.B.CHEST, Vector3(-bend * 0.3, side * turn * 0.6, 0))
	Work.reach(model, side > 0.0, hand, much)


# --- Over the water -------------------------------------------------------------

## Sends one off from `from`, toward `aim` if the child showed where.
func _send(from: Vector3, aim: Variant) -> void:
	if throws.size() >= IN_AIR:
		throws.pop_front()
	_plain += 1
	var legs := _plan(from, aim)
	throws.append({"legs": legs, "leg": 0, "t": 0.0, "spin": randf() * TAU, "sunk": -1.0})


## Works the whole flight out before the stone leaves the hand, so that it
## comes down on open water, and never near the drake.
func _plan(from: Vector3, aim: Variant) -> Array:
	if _plain > 4 and aim == null and randf() < 0.22: # high up, and plop
		var high := _legs(from, randf_range(-0.10, 0.04), randf_range(4.6, 6.0), 0.0, 0.0, 1.0, 1.0, 0.0, 2.7)
		if _room(high) > 0.0:
			_plain = 0
			return high
	var best := []
	var most := -INF
	for k in 120:
		var shown: bool = aim != null and k < 48 # then anywhere, if only it is open water
		var way := randf_range(-0.10, 0.10)
		var run := randf_range(RUN.x, RUN.y)
		if shown:
			way = atan2(aim.z - from.z, aim.x - from.x) + randf_range(-0.004, 0.004) * k
			run = Vector2(aim.x - from.x, aim.z - from.z).length() + randf_range(-0.02, 0.02) * k
		elif k > 24:
			way = randf_range(FAN.x, FAN.y)
		way = clampf(way, FAN.x, FAN.y)
		run = clampf(run, 5.2, RUN.y)
		var first := minf(randf_range(FIRST.x, FIRST.y), run - 0.5)
		if k > 8: # over the lilies, or down before them
			first = randf_range(FIRST.x - 1.0, minf(FIRST.y + (0.9 if k < 24 else 3.4), run - 0.3))
		var up := randf_range(1.05, 1.75)
		var keep := randf_range(0.66, 0.88)
		var slow := randf_range(0.86, 0.93)
		var hook := randf_range(-0.02, 0.02) if randf() < 0.6 else randf_range(0.05, 0.12) * (1.0 if randf() < 0.65 else -1.0)
		if shown:
			hook *= 0.35 if k < 8 else 0.12
			if k > 8 and run < 7.5: # close by: fewer hops, and shorter ones
				up *= randf_range(0.5, 1.0)
				keep *= randf_range(0.6, 1.0)
		var fast := 4.6
		var legs := _legs(from, way, first, fast, up, keep, slow, hook)
		fast *= clampf((run - first) / maxf(_far(legs) - first, 0.1), 0.35, 1.35)
		legs = _legs(from, way, first, fast, up, keep, slow, hook)
		var room := _room(legs)
		if room <= 0.0:
			room -= 20.0 # a lily, the boat or the drake: only if there is nothing else at all
		elif shown: # and it should get there
			room = minf(room, 0.9 - _end(legs.back()).distance_to(aim))
		if room > most:
			most = room
			best = legs
		if room > 0.0 or (k >= 48 and most > -10.0):
			break
	return best


## A flight as its hops: where each begins, which way, and for how long. It
## first touches `first` metres off, and goes on at `fast` metres a second.
func _legs(from: Vector3, way: float, first: float, fast: float, up: float, keep: float, slow: float, hook: float, lift := -1.0) -> Array:
	var legs := []
	var at := from
	var down := (lift + sqrt(lift * lift + 2.0 * GRAVITY * maxf(at.y, 0.1))) / GRAVITY
	var go := Vector3(cos(way), 0, sin(way)) * first / down + Vector3.UP * lift
	legs.append([at, go, down])
	at += go * down
	at.y = 0.0
	while up > 0.42 and fast > 1.4 and legs.size() < 9:
		way += hook
		go = Vector3(cos(way), 0, sin(way)) * fast + Vector3.UP * up
		down = 2.0 * up / GRAVITY
		legs.append([at, go, down])
		at += Vector3(go.x, 0, go.z) * down
		up *= keep
		fast *= slow
		hook *= 1.12
	return legs


static func _end(leg: Array) -> Vector3:
	var at: Vector3 = leg[0] + leg[1] * leg[2]
	return Vector3(at.x, 0, at.z)


static func _far(legs: Array) -> float:
	var from: Vector3 = legs[0][0]
	var to := _end(legs.back())
	return Vector2(to.x - from.x, to.z - from.z).length()


## How much room is left between where it touches and what floats there.
func _room(legs: Array) -> float:
	var room := INF
	for leg: Array in legs:
		var at := _end(leg)
		for pad: Vector3 in PADS:
			room = minf(room, Vector2(at.x - pad.x, at.z - pad.z).length() - pad.y)
		var him := Geometry3D.get_closest_point_to_segment(at, drake.position * Vector3(1, 0, 1), _his_goal())
		room = minf(room, him.distance_to(at) - CLEAR)
	return room


func _landing() -> Vector3:
	return _end(throws.back().legs[0]) if not throws.is_empty() else Vector3(5, 0, 0)


func _fly(one: Dictionary, dt: float) -> void:
	one.t += dt
	one.spin += 19.0 * dt
	if one.sunk >= 0.0:
		one.sunk += dt
		return
	while one.t >= one.legs[one.leg][2]:
		one.t -= one.legs[one.leg][2]
		_touch_down(one)
		one.leg += 1
		if one.leg >= one.legs.size():
			one.sunk = 0.0
			one.leg -= 1
			return


## One touch of the water: a ring, a few drops the way it goes, and a plip
## that is higher the shorter the hop.
func _touch_down(one: Dictionary) -> void:
	var at := _end(one.legs[one.leg])
	var last: bool = one.leg == one.legs.size() - 1
	var hop: float = 0.24 if last else one.legs[one.leg + 1][2]
	var plunge: bool = one.legs.size() == 1
	var go: Vector3 = one.legs[one.leg][1]
	var size := 3.4 if plunge else lerpf(1.1, 2.3, clampf(hop / 0.46, 0.0, 1.0))
	rings.ring(at - rings.position, size, 1.0, 2.6 if plunge else 1.4 + 0.35 * size)
	rings.splash(at - rings.position, 14 if plunge else 5 if hop > 0.2 else 3, 2.1 if plunge else 0.85 + hop, Vector3.ZERO if plunge else Vector3(go.x, 0, go.z) * 0.22)
	if _clock - _plipped > 0.09:
		_plipped = _clock
		_plip.position = at
		_plip.pitch_scale = 0.62 if plunge else clampf(1.32 - hop * 0.95, 0.86, 1.24) * randf_range(0.97, 1.03)
		_plip.play()
	_ring_at = at
	if last:
		_spot = at
		_went_under(one.legs.size())


func _went_under(skips: int) -> void:
	var who := child()
	if who and lean.is_over():
		who.model.set_expression("delighted" if skips > 5 or skips == 1 else "joy")
		notice(_lake.to_global(_spot), 1.6)
	_drake_due -= 1
	if mood == AT_HOME or mood == LISTENS:
		_feel(COMES if _drake_due <= 0 else LISTENS)
	elif mood == GOES_HOME or mood == WATCHES:
		_mood_for = minf(_mood_for, 1.0)


# --- The drake ------------------------------------------------------------------

func _feel(next: int) -> void:
	mood = next
	_mood_for = 0.0
	if next == COMES:
		_drake_due = randi_range(3, 5)
		_dips = 2 if randf() < 0.35 else 1
	set_process(true)


## Where he is going, on the water.
func _his_goal() -> Vector3:
	match mood:
		COMES:
			return Vector3(clampf(_spot.x + 0.35, 5.6, 9.6), 0, clampf(_spot.z - 0.25, -0.5, 2.6))
		NEARER, WATCHES:
			return NEAR
		GOES_HOME, AT_HOME, LISTENS:
			return HOME
	return drake.position * Vector3(1, 0, 1)


func _swim(dt: float) -> void:
	if mood == AT_HOME:
		return
	_mood_for += dt
	var flying := not throws.is_empty()
	match mood:
		LISTENS:
			drake.look(_ring_at if _mood_for < 1.7 else null, dt)
			if _mood_for > 2.6 and not flying:
				_feel(AT_HOME)
		COMES:
			drake.look(_ring_at if _mood_for < 1.2 else null, dt)
			if flying and drake.position.x < 10.0: # he lets that one go by first
				drake.turn_to(_ring_at, dt)
			elif _mood_for > 0.45 and drake.paddle(_his_goal(), 1.75, dt):
				_feel(DABBLES)
		DABBLES:
			_dabble(dt)
		NEARER:
			drake.look(_eye() if _mood_for > 1.0 else null, dt)
			if drake.paddle(NEAR, 1.25, dt):
				_feel(WATCHES)
		WATCHES:
			drake.turn_to(_ring_at if flying else _eye(), dt)
			drake.look(_ring_at if flying else _eye(), dt)
			drake.nods = 0.16 * smoothstep(1.4, 1.6, _mood_for) * (1.0 - smoothstep(2.1, 2.4, _mood_for))
			if _mood_for > 4.2:
				_feel(GOES_HOME)
		GOES_HOME:
			drake.look(null, dt)
			if drake.paddle(HOME, 1.3, dt):
				drake.turn_to(HOME + Vector3(0.3, 0, -1), dt)
				if absf(drake._off(HOME + Vector3(0.3, 0, -1))) < 0.05 and drake.speed < 0.02:
					_feel(AT_HOME)


## He looks to one side and the other, and stands on his head.
func _dabble(dt: float) -> void:
	drake.turn_to(_spot, dt * 0.6)
	var u := _mood_for
	drake.looks = lerpf(drake.looks, 0.8 * sin(u * 5.2) if u < 1.15 else 0.0, 1.0 - exp(-9.0 * dt))
	drake.nods = 0.25 * smoothstep(0.9, 1.15, u) * (1.0 - smoothstep(2.6, 2.9, u))
	var before: float = drake.under
	drake.under = smoothstep(1.15, 1.45, u) * (1.0 - smoothstep(2.6, 2.95, u))
	var at: Vector3 = drake.position * Vector3(1, 0, 1) - rings.position * Vector3(1, 0, 1)
	if before < 0.5 and drake.under >= 0.5:
		rings.ring(at, 1.5, 0.8, 1.7)
		_plop_softly(0.95)
	elif before >= 0.5 and drake.under < 0.5: # and up again: he shakes the drops off
		rings.ring(at, 1.7, 0.9, 1.8)
		rings.splash(at, 8, 1.15)
		_plop_softly(1.15)
	if u > 3.2:
		_dips -= 1
		drake.under = 0.0
		drake.nods = 0.0
		if _dips > 0:
			_mood_for = 0.5
		else:
			_feel(NEARER if lean.is_over() else GOES_HOME)


func _plop_softly(pitch: float) -> void:
	_plip.position = drake.position
	_plip.pitch_scale = pitch
	_plip.play()


## The child's face, as he sees it from the water.
func _eye() -> Vector3:
	var who := child()
	return _lake.to_local(who.global_position) if who else NEAR + Vector3.LEFT


## A finger on him, and he takes a dip.
func _nudge() -> void:
	if mood == DABBLES:
		return
	if still:
		_he_looks_at(_eye())
		return
	_spot = drake.position * Vector3(1, 0, 1)
	_feel(DABBLES)
	_dips = 1
	_mood_for = 0.9


# --- Each step ------------------------------------------------------------------

func step(dt: float) -> void:
	_clock += dt
	_throw(dt)
	for one: Dictionary in throws:
		_fly(one, dt)
	throws = throws.filter(func(one: Dictionary) -> bool: return one.sunk < 0.22)
	_swim(dt)
	if mood != AT_HOME and mood != LISTENS and mood != GOES_HOME and lean.is_over():
		lean.linger(1.6)


func asleep() -> bool:
	return _arm < 0.0 and throws.is_empty() and mood == AT_HOME


func pose() -> void:
	var gone := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i in HEAP:
		_stones.multimesh.set_instance_transform(i, _on_heap(i) if i < _heap else gone)
	for k in IN_AIR:
		_stones.multimesh.set_instance_transform(HEAP + k, _in_air(throws[k]) if k < throws.size() else gone)
	var who := child()
	if who and _arm >= 0.0:
		_swing_arm(who)
	_stones.multimesh.set_instance_transform(HEAP + IN_AIR, Transform3D(Basis.from_scale(FLAT), to_local(_hand(who))) if who and _held else gone)
	drake.pose()
	_wake.position = Vector3(drake.position.x, 0.01, drake.position.z)


func _on_heap(i: int) -> Transform3D:
	var lies: Vector3 = LIES[i]
	return Transform3D(Basis.from_euler(Vector3(0.10 * sin(i * 2.1), i * 1.7, 0.10 * cos(i * 2.9))) * Basis.from_scale(FLAT * (1.0 + 0.10 * sin(i * 1.3))), ROCK + Vector3(0, TOP, 0) + lies)


func _in_air(one: Dictionary) -> Transform3D:
	var leg: Array = one.legs[one.leg]
	var at: Vector3
	if one.sunk >= 0.0: # on, slowly, and down
		var go: Vector3 = leg[1]
		at = _end(leg) + Vector3(go.x, 0, go.z) * 0.12 * one.sunk + Vector3.DOWN * (0.02 + 1.1 * one.sunk)
	else:
		at = leg[0] + leg[1] * one.t + Vector3.DOWN * GRAVITY * 0.5 * one.t * one.t
	return Transform3D(Basis(Vector3.BACK, 0.20) * Basis(Vector3.UP, one.spin) * Basis.from_scale(FLAT), at + Vector3(0, water, 0))


# --- Coming and going -----------------------------------------------------------

## As the child comes by, something small stirs the water here.
func stir() -> void:
	if not at_home() or still or is_processing() or not rings.is_still() or Time.get_ticks_msec() < _rest_until or not seen():
		return
	_rest_until = Time.get_ticks_msec() + 25000
	rings.ring(Vector3(3.6, 0, -0.5) - rings.position, 1.3, 0.8, 2.0)


## Less motion: the rings lie on the water already, one for each touch, and
## the drake has turned his head.
func _lie_there(aim: Variant) -> void:
	var legs := _plan(Vector3(STAND.x + 0.4, 0.8 - water, STAND.z), aim)
	rings.clear()
	for leg: Array in legs:
		rings.ring(_end(leg) - rings.position, lerpf(1.1, 2.0, clampf(leg[2] / 0.46, 0.0, 1.0)), 1.0, 2.6)
	_plip.position = _end(legs[0])
	_plip.pitch_scale = 1.0
	_plip.play()
	_he_looks_at(_end(legs.back()))


## Without a paddle: he has turned his head, and after a while turns it back.
func _he_looks_at(at: Vector3) -> void:
	drake.looks = clampf(drake._off(at), -1.15, 1.15)
	pose()
	later(3.0, func() -> void:
		drake.looks = 0.0
		pose())


func settle() -> void:
	super()
	_arm = -1.0
	_again = false
	_held = false
	_heap = HEAP
	throws.clear()
	rings.clear()
	mood = AT_HOME
	drake.position = HOME
	drake.heading = -0.29
	drake.speed = 0.0
	drake.under = 0.0
	drake.looks = 0.0
	drake.nods = 0.0
	pose()
