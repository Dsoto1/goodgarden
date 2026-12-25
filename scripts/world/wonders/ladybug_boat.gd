extends "res://scripts/world/wonders/wonder.gd"
## Spring. A ladybug sits on the rim of the rain tub at the corner of the
## cottage, and a leaf lies on the water beside her. One touch and she climbs
## aboard and is off. A finger in the water sends out a ring, and when it gets
## to the leaf it pushes the boat along; a finger on the leaf itself turns it
## round. Left alone for a while she comes in to the rim and steps ashore.

const Art := preload("res://scripts/world/wonders/rain_tub.gd")
const Ladybird := preload("res://scripts/world/ladybird_art.gd")
const Rings := preload("res://scripts/world/wonders/water_rings.gd")

const TUB := Vector3(-4.85, 0, 3.0)
const STAND := Vector3(-5.62, 0, 3.98) # beside it, out of the view into it
const HER_SIDE := -1.25 # where she sits in the morning: across the water
const SMALL := 0.058 # she was drawn two metres across
const CREW := Vector3(0, 0.008, -0.012) # her place on the leaf
const FLOATS := 0.018 # the leaf, clear of the rings that run under it
const CRUISE := 0.115 # metres a second, with a breath of air behind the leaf
const RING := 1.0 # metres across, as it fades
const RING_LIFE := 1.35
const PATIENCE := 10.0 # seconds afloat after the last touch
const VIEW := {"pitch": 45.0, "distance": 2.9, "fov": 36.0}

enum {ASHORE, STROLLS, BOARDS, SAILS, COMES_IN, LANDS}

var mood := ASHORE
var touches := 0
var rings := Rings.new()

# The leaf, on the water: x and z from the middle of the tub.
var at := Vector2.ZERO
var way := 0.0 # where its tip points
var going := Vector2.ZERO
var spin := 0.0
var _tilt := Vector2.ZERO # down at the tip, and to one side
var _tilting := Vector2.ZERO
var _dip := 0.0
var _dipping := 0.0

# The ladybug.
var shore := HER_SIDE
var aboard := 0.0 # 0 on the rim, 1 on the leaf
var _facing := 0.0
var _looks := 0.0 # seconds she looks round at a ring
var _looks_at := Vector2.ZERO
var _steps := 0.0
var _busy := 0.0 # how fast her legs go
var _hop := 0.0

var _leaf := MeshInstance3D.new()
var _bug := Node3D.new()
var _legs: Array[Node3D] = []
var _spot := Vector2.ZERO
var _new_spot := false
var _waves: Array[Vector3] = [] # rings on their way: from where, and seconds left
var _clock := 0.0
var _patience := 0.0
var _side := 1.0 # which way along the rim
var _from := 0.0 # where on the rim a stroll began
var _since := 0.0
var _wake := 0.0
var _drip := 0.0
var _rest_until := 0 # msec, before she strolls by herself again
var _heard := 0 # msec, when the water last made a sound


## The tub stands there all year. The rest comes with the spring.
static func place(home: Region) -> void:
	Art.build(home, TUB)
	# The pipe that brings the rain down from the roof.
	MeshKit.box(home, Vector3(0.10, 1.5, 0.10), TUB + Vector3(0.64, 1.74, 0), "wood_dark")
	MeshKit.box(home, Vector3(0.13, 0.05, 0.13), TUB + Vector3(0.64, 2.06, 0), "stone_dark")
	MeshKit.box(home, Vector3(0.36, 0.09, 0.10), TUB + Vector3(0.50, 0.93, 0), "wood_dark").rotation.z = 0.56
	home.add_clearing(TUB, Vector2(1.5, 1.5))
	var boat := new()
	boat.position = TUB + Vector3.UP * Art.WATER
	home.add_child(boat)


func _init() -> void:
	name = "LadybugBoat"
	season = "Spring"
	across = 0.6


func _ready() -> void:
	_leaf.name = "Leaf"
	_leaf.mesh = Art.leaf()
	_leaf.material_override = Style.material("solid", {"use_vertex_color": true, "snow_cover": 0.0, "stays_whole": true, "wrap": 0.6})
	add_child(_leaf)
	_bug.name = "Ladybug"
	add_child(_bug)
	Ladybird.beetle(_bug, false)
	_bug.get_child(3).free() # its own shade is for a path: here the leaf has one
	_legs = [_bug.get_child(1), _bug.get_child(2)]
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 15.0
	rings.position.y = 0.002
	add_child(rings)
	rings.keep_within(Art.INSIDE)
	rings.reaches(Art.INSIDE)
	use = Plaything.new()
	use.prompt = "Touch the water"
	use.action = call_her
	use.stand = STAND - TUB - Vector3.UP * Art.WATER
	use.position = use.stand.lerp(Vector3.DOWN * Art.WATER, 0.35)
	add_child(use)
	use.set_shape(0.3, 0.9)
	use.tap_box(Vector3(0, -0.12, 0), Vector3(1.24, 0.5, 1.24))
	use.beside = 0.8
	use.far = 0.8
	use.reach = use.beside
	use.landed.connect(_wet_finger)
	Zone.create(self, Vector3(0, 0.6, 0.6), Vector3(7, 3, 7)).player_entered.connect(beckon)
	begin()


func morning() -> void:
	super()
	_rest_until = 0


# --- A finger on the water ------------------------------------------------------

## It has only just come down: the water answers first.
func _wet_finger() -> void:
	var there: Variant = use.spot_on(Plane(Vector3.UP, global_position.y))
	if there == null:
		return
	var p := to_local(there)
	_spot = Vector2(p.x, p.z).limit_length(Art.INSIDE - 0.05)
	_new_spot = true
	if not _on_leaf(_spot):
		_ring(_spot)


## A tap. She sets out; or, once she is afloat, the ring or the finger moves
## the leaf. (A key touches the water behind it.)
func call_her() -> void:
	touches += 1
	_patience = PATIENCE + randf_range(-1.0, 2.0)
	lean.over(global_position + Vector3(-0.13, -0.05, 0.04), VIEW.pitch, VIEW.distance, 12.0, {"fov": VIEW.fov})
	notice(global_position)
	if not _new_spot:
		_spot = (at - Vector2.from_angle(way + randf_range(-0.9, 0.9)) * 0.3).limit_length(Art.INSIDE - 0.05)
		_ring(_spot)
	_new_spot = false
	if still:
		_appear()
		return
	set_process(true)
	match mood:
		ASHORE, STROLLS:
			mood = BOARDS
		LANDS:
			mood = BOARDS # she turns round on the way
		_:
			if mood == COMES_IN:
				mood = SAILS
			if _on_leaf(_spot):
				_turn_leaf(_spot)
			elif _waves.size() < 6:
				_waves.append(Vector3(_spot.x, _spot.y, maxf(at.distance_to(_spot) - 0.12, 0.0) / 0.62))


func _ring(p: Vector2, size := RING, strong := 1.0) -> void:
	rings.ring(Vector3(p.x, 0, p.y), size, strong, RING_LIFE)
	if strong > 0.7 and Time.get_ticks_msec() - _heard > 110:
		_heard = Time.get_ticks_msec()
		ToyPiano.play_at(self, "plop", 2.5)


func _on_leaf(p: Vector2) -> bool:
	var r := (p - at).rotated(-way)
	return Vector2(r.x / (Art.LONG + 0.03), r.y / (Art.WIDE + 0.035)).length() < 1.0


## A fingertip on one side of the leaf: it dips there and turns away.
func _turn_leaf(p: Vector2) -> void:
	var r := (p - at).rotated(-way)
	var turn := -signf(r.y) if absf(r.y) > 0.025 else (1.0 if randf() < 0.5 else -1.0)
	spin = clampf(spin + turn * randf_range(2.3, 3.0), -4.2, 4.2)
	_tilting += Vector2(clampf(r.x * 9.0, -1.4, 1.4), clampf(r.y * 14.0, -1.6, 1.6))
	_dipping -= 0.12
	if _hop <= 0.0:
		_hop = 1.0
	_ring(at, 0.75, 0.6)


# --- Afloat ---------------------------------------------------------------------

## The leaf is as long as it is, so how near it gets to the rim depends on
## how it lies.
func _room(side: float) -> float:
	var a := side - way
	return Art.INSIDE - 0.008 - Vector2(cos(a) * Art.LONG, sin(a) * Art.WIDE).length()


## Where it lies when she is ashore: along the rim, right beside her.
func _mooring() -> Vector2:
	return Vector2.from_angle(shore) * (Art.INSIDE - 0.008 - Art.WIDE)


func step(dt: float) -> void:
	_clock += dt
	_busy = 0.0
	match mood:
		STROLLS:
			_since += dt
			shore = _from + _side * 0.26 * smoothstep(0.0, 1.0, _since / 1.3)
			_busy = 1.0 if _since < 1.2 else 0.0
			if _since >= 1.5:
				_tilting.y += 0.7 # she tries the leaf with a foot
				_ring(at, 0.6, 0.5)
				mood = ASHORE
		BOARDS:
			aboard = minf(1.0, aboard + dt / 1.15)
			_busy = 1.0
			if aboard >= 1.0:
				_cast_off()
		LANDS:
			aboard = maxf(0.0, aboard - dt / 1.15)
			_busy = 1.0
			if aboard <= 0.0:
				mood = ASHORE
		SAILS:
			_patience -= dt
			if _patience <= 0.0:
				mood = COMES_IN
				_choose_shore()
	if mood == SAILS or mood == COMES_IN:
		_float(dt)
	_rock(dt)
	_turn_her(dt)
	if _waves.size() > 0:
		_push(dt)
	if Days.raining():
		_drip -= dt
		if _drip <= 0.0:
			_drip = randf_range(0.3, 0.8)
			var p := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 0.5
			rings.ring(Vector3(p.x, 0, p.y), 0.32, 0.5, 0.8)


func _cast_off() -> void:
	mood = SAILS
	var out := Vector2.from_angle(shore)
	going = -out * 0.17 + Vector2.from_angle(way) * 0.05
	_tilting += Vector2(0.3, 1.5 * signf(Vector2.from_angle(way).cross(out)))
	_dipping -= 0.16
	_ring(at, 0.8, 0.75)


func _float(dt: float) -> void:
	var bow := Vector2.from_angle(way)
	var wish := bow * CRUISE
	var turn := 0.42 * sin(_clock * 0.61) + 0.28 * sin(_clock * 1.37 + 2.0)
	if mood == COMES_IN:
		var to := _mooring() - at
		wish = to.limit_length(0.11) * 1.5
		var along := shore + _side * PI / 2.0
		var goal := to.angle() if to.length() > 0.24 else along
		turn = clampf(angle_difference(way, goal) * 1.8, -1.3, 1.3)
		if to.length() < 0.012 and absf(angle_difference(way, along)) < 0.05:
			mood = LANDS
			_tilting.y += 0.5
	else:
		if going.length() > CRUISE * 1.5: # its tip swings round to where it is pushed
			turn += clampf(angle_difference(way, going.angle()), -1.2, 1.2) * 2.0
		# Near the rim it bears away, round and back across the middle.
		var off := angle_difference(at.angle(), way)
		var near := smoothstep(0.45, 1.0, at.length() / maxf(_room(at.angle()), 0.05))
		if absf(off) < 2.3:
			turn += near * 1.5 * (signf(off) if absf(off) > 0.02 else _side)
	going += (wish - going) * (1.0 - exp(-(2.6 if mood == COMES_IN else 0.95) * dt))
	spin += (turn - spin) * (1.0 - exp(-2.3 * dt))
	way = wrapf(way + spin * dt, -PI, PI)
	at += going * dt
	var room := _room(at.angle())
	if at.length() > room:
		var out := at.normalized()
		at = out * room
		var into := going.dot(out)
		if into > 0.0:
			going -= out * into * 1.45
			if into > 0.05: # a soft nudge, and she sways
				_tilting += Vector2(-into * 5.0, 0)
				var edge := out * (Art.INSIDE - 0.03)
				rings.ring(Vector3(edge.x, 0, edge.y), 0.4, clampf(into * 4.0, 0.3, 0.8), 0.9)
	_wake -= dt * going.length()
	if _wake <= 0.0:
		_wake = 0.11
		var stern := at - Vector2.from_angle(way) * Art.LONG * 0.8
		rings.ring(Vector3(stern.x, 0, stern.y), 0.34, 0.34, 1.2)


## The rings that are on their way. As one gets there, the leaf goes before it.
func _push(dt: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		_waves[i].z -= dt
		if _waves[i].z > 0.0:
			continue
		var p := Vector2(_waves[i].x, _waves[i].y)
		_waves.remove_at(i)
		if mood != SAILS and mood != COMES_IN:
			continue
		var away := at - p
		var push := away.normalized() if away.length() > 0.02 else Vector2.from_angle(way)
		going = (going + push * 0.46 * clampf(1.3 - away.length(), 0.5, 1.0)).limit_length(0.5)
		var side := push.rotated(-way)
		_tilting += Vector2(side.x, side.y) * 1.25
		_looks = 1.3
		_looks_at = p


## Springs, so that the leaf rides a ring and comes to rest again.
func _rock(dt: float) -> void:
	_tilting += (-_tilt * 48.0 - _tilting * 3.6) * dt
	_tilt = (_tilt + _tilting * dt).clampf(-0.42, 0.42)
	_dipping += (-_dip * 60.0 - _dipping * 5.0) * dt
	_dip = clampf(_dip + _dipping * dt, -0.011, 0.022)
	_hop = maxf(0.0, _hop - dt / 0.34)


func _turn_her(dt: float) -> void:
	_looks = maxf(0.0, _looks - dt)
	var goal := way
	if mood == ASHORE:
		goal = shore + PI + _side * 0.35
	elif mood == STROLLS:
		goal = shore + _side * PI / 2.0 if _since < 1.2 else shore + PI
	elif mood == BOARDS:
		goal = lerp_angle(shore + PI, way, smoothstep(0.7, 1.0, aboard))
	elif mood == LANDS:
		goal = shore
	elif _looks > 0.0:
		goal = (_looks_at - at).angle()
	var off := angle_difference(_facing, goal)
	var turned := clampf(off * 7.0, -5.0, 5.0) * dt
	_facing = wrapf(_facing + (turned if absf(turned) < absf(off) else off), -PI, PI)
	_busy = maxf(_busy, clampf(absf(turned / dt) * 0.4, 0.0, 1.0) if absf(off) > 0.12 else 0.0)
	_steps = fposmod(_steps + _busy * dt * 17.0, TAU)


## The shore nearest to where it is going, on the side across from the child.
func _choose_shore() -> void:
	var goal := (at + Vector2.from_angle(way) * 0.3).angle()
	shore = clampf(wrapf(goal + PI / 2.0, -PI, PI), -1.25, 1.25) - PI / 2.0
	_side = 1.0 if absf(angle_difference(way, shore + PI / 2.0)) < PI / 2.0 else -1.0


func asleep() -> bool:
	if mood != ASHORE or absf(angle_difference(_facing, shore + PI + _side * 0.35)) > 0.02:
		return false
	return _tilt.length() + _tilting.length() * 0.1 < 0.006 and absf(_dip) + absf(_dipping) * 0.1 < 0.0006 and _hop <= 0.0


func pose() -> void:
	var lapping := 0.0 if still or mood in [ASHORE, STROLLS, LANDS, BOARDS] else 1.0
	var swell := Vector2(sin(_clock * 2.3), sin(_clock * 1.7 + 1.0)) * 0.022 * lapping
	var turned := Basis(Vector3.UP, PI / 2.0 - way) * Basis(Vector3.RIGHT, _tilt.x + swell.x) * Basis(Vector3.BACK, _tilt.y + swell.y)
	_leaf.transform = Transform3D(turned, Vector3(at.x, FLOATS + _dip + 0.0025 * swell.x / 0.022, at.y))
	# On the rim, on the leaf, or on her way between the two.
	var out := Vector2.from_angle(shore)
	var rim := Vector3(out.x * Art.TOP, Art.HIGH - Art.WATER, out.y * Art.TOP)
	var deck := _leaf.transform * CREW
	var u := smoothstep(0.0, 1.0, aboard)
	var here := rim.lerp(deck, u) + Vector3.UP * (0.022 * sin(PI * u) + 0.05 * sin(PI * _hop))
	var slope := 0.0
	if aboard > 0.0 and aboard < 1.0:
		slope = 0.62 * sin(PI * u) * (1.0 if mood == BOARDS else -1.0)
	var stands := Basis.IDENTITY.slerp(_leaf.transform.basis * Basis(Vector3.UP, PI / 2.0 - way).inverse(), u)
	_bug.transform = Transform3D(stands * Basis(Vector3.UP, PI / 2.0 - _facing) * Basis(Vector3.RIGHT, slope) * Basis.from_scale(Vector3.ONE * SMALL), here)
	for i in 2:
		var turn := _steps + PI * i
		_legs[i].position = Vector3(0, maxf(0.0, sin(turn)) * 0.13, cos(turn) * 0.13) * _busy


# --- Coming and going -----------------------------------------------------------

## As the child comes near she strolls along the rim and tries the leaf with
## one foot. That is the only invitation.
func beckon() -> void:
	if not visible or still or mood != ASHORE or is_processing() or Time.get_ticks_msec() < _rest_until or not seen():
		return
	_rest_until = Time.get_ticks_msec() + 20000
	_from = shore
	_side = -1.0 if shore > HER_SIDE else 1.0
	_since = 0.0
	mood = STROLLS
	set_process(true)


## Less motion: she is simply aboard, and the leaf lies somewhere else after
## every touch. A while after the last one she is back on the rim.
func _appear() -> void:
	if mood == ASHORE:
		at = Vector2(0.08, 0.04)
		way = 0.5
	elif _on_leaf(_spot):
		way = wrapf(way + 1.2, -PI, PI)
	else:
		var push := (at - _spot).normalized()
		way = push.angle()
		at += push * 0.24
	mood = SAILS
	aboard = 1.0
	at = at.limit_length(maxf(_room(at.angle()), 0.0))
	_facing = way
	pose()
	later(12.0, settle)


func settle() -> void:
	super()
	mood = ASHORE
	shore = HER_SIDE
	aboard = 0.0
	_side = 1.0
	way = shore + PI / 2.0
	at = _mooring()
	going = Vector2.ZERO
	spin = 0.0
	_tilt = Vector2.ZERO
	_tilting = Vector2.ZERO
	_dip = 0.0
	_dipping = 0.0
	_hop = 0.0
	_looks = 0.0
	_busy = 0.0
	_facing = wrapf(shore + PI + 0.35, -PI, PI)
	_waves.clear()
	_new_spot = false
	rings.clear()
	pose()
