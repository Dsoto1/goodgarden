extends Node3D
## Summer. A golden fish lives in the village fountain. A finger on the water
## makes a ring, and the fish comes to see what that was: it noses about, and
## dives. Another touch and it follows, all the way round if one likes. Some
## while after it has gone down it may be back, with a friend.
##
## It keeps no count and no place in the garden's memory. Nothing here works
## while the fish is down (docs/review/VALLEY_WONDERS.md).

const Plaything := preload("res://scripts/world/wonders/plaything.gd")
const Lean := preload("res://scripts/world/wonders/lean.gd")
const Rings := preload("res://scripts/world/wonders/water_rings.gd")
const Art := preload("res://scripts/world/wonders/little_fish.gd")
const SEASON := "Summer"

# The pool, in metres from its middle (VillageFountain).
const WATER := .50
const STONE := .56
const RIM := 1.51
const INNER := .74 # as near to the stone, and to the rim, as a fish will go
const OUTER := 1.25
const MIDDLE := 1.02

const GONE := .40 # so far under, nobody sees it
const PATIENCE := 3.4 # seconds it looks about after the last ring
const LIVELY := 1.0 # touches closer together than this make it hurry
const GRAVITY := 5.4
const LEAP := 1.72
const VIEW := {"pitch": 38.0, "distance": 5.4}
const VIEW_FROM := 3.9 # how near a child stands for the view to lean in
const LOOK_AGAIN := 25.0 # seconds before it swims past by itself again

enum {AWAY, COMES, LOOKS, LEAVES, TOGETHER, PASSES}

var use: Plaything
var mood := AWAY
var touches := 0
var fish: Array[Swimmer] = [Swimmer.new(.50), Swimmer.new(.40)]
var rings := Rings.new()
var lean := Lean.new()

var _bodies := MultiMeshInstance3D.new()
var _spot := Vector2.ZERO # where the water was touched
var _new_spot := false
var _clock := 0.0
var _last_touch := -INF
var _lively := 0 # touches in quick succession
var _patience := 0.0
var _circle := 0.0
var _nibble := 0.0
var _lap := 0.0
var _side := 1.0 # which way round
var _returning := INF
var _alone := 0 # visits since it last brought its friend
var _called := false # by a finger, since it was last here: only then does it come back
var _rest_until := 0 # msec, before it swims past by itself again
var _still := false


## One fish: where it is, where it is going, and how it gets there.
class Swimmer:
	var long: float
	var at := Vector2.ZERO # x and z in the pool
	var way := 0.0 # its heading
	var speed := 0.0
	var turning := 0.0
	var under := GONE
	var sinking := 0.0
	var beat := 0.0
	var effort := 0.0
	var goal := Vector2.ZERO
	var pace := .8
	var depth := GONE
	var gently := false # going down for good, and in no hurry
	var leaping := false
	var landed := false # just now

	func _init(size: float) -> void:
		long = size

	func shown() -> bool:
		return under < GONE - .01

	func nose() -> Vector2:
		return at + Vector2.from_angle(way) * long * .46

	func tail() -> Vector2:
		return at - Vector2.from_angle(way) * long * .42

	## Under the water at `place`, going round to one side.
	func wait_at(place: Vector2, side: float) -> void:
		at = place
		way = place.angle() + side * PI / 2.0
		speed = pace * .7
		turning = 0.0
		under = GONE
		sinking = 0.0
		leaping = false
		gently = false

	func swim(dt: float) -> void:
		landed = false
		if leaping:
			sinking += GRAVITY * dt
			under += sinking * dt
			at += Vector2.from_angle(way) * speed * dt
			_stay_in()
			if under > 0.0 and sinking > 0.0:
				leaping = false
				landed = true
				sinking = minf(sinking, .9)
			return
		# The column stands in the middle: go round it, not through.
		var aim := goal
		var about := angle_difference(at.angle(), goal.angle())
		if absf(about) > .75:
			aim = Vector2.from_angle(at.angle() + signf(about) * .66) * MIDDLE
		var to := aim - at
		var off := angle_difference(way, to.angle())
		var bend := clampf(off * 5.0, -4.6, 4.6) * clampf(to.length() / .12, .25, 1.0)
		turning += (bend - turning) * (1.0 - exp(-10.0 * dt))
		way = wrapf(way + turning * dt, -PI, PI)
		# It slows for a sharp turn and as it arrives, and glides between strokes.
		var wanted := pace * clampf(goal.distance_to(at) / .34, .16, 1.0) * (1.0 - .45 * clampf(absf(off) / 1.6, 0.0, 1.0))
		var push := wanted - speed
		speed += push * (1.0 - exp((-4.4 if push > 0.0 else -2.2) * dt))
		at += Vector2.from_angle(way) * speed * dt
		_stay_in()
		effort += (clampf(.22 + push * 1.5 + speed * .34 + absf(turning) * .05, .12, 1.0) - effort) * (1.0 - exp(-6.0 * dt))
		beat = fposmod(beat + dt * (4.0 + 15.0 * effort), TAU * 2.0)
		sinking += ((depth - under) * (5.0 if gently else 30.0) - sinking * (4.4 if gently else 9.0)) * dt
		under += sinking * dt

	func _stay_in() -> void:
		var out := at.length()
		if out < INNER or out > OUTER:
			at = at.normalized() * clampf(out, INNER, OUTER)

	## There is room ahead for a jump: it would come down in the pool.
	func can_leap() -> bool:
		var there := at + Vector2.from_angle(way) * .78
		var half := at + Vector2.from_angle(way) * .39
		return not leaping and under < .12 and there.length() > INNER and there.length() < OUTER and half.length() > INNER

	func leap() -> void:
		leaping = true
		under = 0.0
		sinking = -LEAP
		speed = 1.22

	func pose() -> Transform3D:
		var yaw := atan2(-cos(way), -sin(way))
		var up := clampf(atan2(-sinking, maxf(speed, .45)), -1.0, .9)
		var turned := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, up) * Basis(Vector3.BACK, clampf(turning * .07, -.3, .3))
		return Transform3D(turned * Basis.from_scale(Vector3.ONE * long), Vector3(at.x, -under, at.y))

	func swimming() -> Color:
		return Color(beat, .045 + .15 * effort * (1.6 if leaping else 1.0), clampf(-turning * .062, -.24, .24), 0)


func _init() -> void:
	name = "FountainFish"
	set_process(false)


func _ready() -> void:
	position.y = WATER
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/little_fish.gdshader")
	look.set_shader_parameter("water", global_position.y)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = Art.mesh()
	many.instance_count = fish.size()
	for i in fish.size():
		many.set_instance_color(i, Color.WHITE)
	_bodies.name = "Fish"
	_bodies.multimesh = many
	_bodies.material_override = look
	_bodies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bodies.custom_aabb = AABB(Vector3(-1.6, -.6, -1.6), Vector3(3.2, 1.3, 3.2))
	_bodies.visible = false
	_bodies.add_to_group(DrawAhead.GROUP)
	add_child(_bodies)
	rings.position.y = .004
	add_child(rings)
	rings.keep_within(RIM, STONE)
	add_child(lean)
	use = Water.new()
	use.prompt = "Touch the water"
	use.action = call_fish
	add_child(use)
	use.set_shape(.4, 1.0)
	# Three boxes for a round pool, and one for what stands in it.
	for size: Vector3 in [Vector3(3.0, .1, 1.1), Vector3(2.2, .1, 2.2), Vector3(1.1, .1, 3.0)]:
		use.tap_box(Vector3(0, .02, 0), size)
	use.tap_box(Vector3(0, .85, 0), Vector3(1.3, 1.6, .3))
	use.beside = 2.5
	use.reach = use.beside
	use.landed.connect(_wet_finger)
	var near := Zone.create(self, Vector3(0, .5, 0), Vector3(11, 3, 11))
	near.player_entered.connect(beckon)
	Days.day_started.connect(_morning.unbind(1))
	Settings.changed.connect(_setting)
	_still = Settings.get_value("reduced_motion")
	_morning()


## The whole pool answers, and the stone and the falling water in it too.
class Water extends Plaything:
	func approach_point(from: Vector3) -> Vector3:
		var to := (from - global_position) * Vector3(1, 0, 1)
		return global_position * Vector3(1, 0, 1) + (to.normalized() if to.length() > .1 else Vector3.BACK) * 2.2


func _morning() -> void:
	settle()
	_alone = 0
	_rest_until = 0
	var home := Days.season() == SEASON
	visible = home
	use.enabled = home


func _setting(key: String) -> void:
	if key == "reduced_motion":
		_still = Settings.get_value(key)
		settle()


# --- A finger on the water ------------------------------------------------------

## It has only just come down: the water answers first.
func _wet_finger() -> void:
	var there: Variant = use.spot_on(Plane(Vector3.UP, global_position.y))
	if there == null:
		return
	var p := to_local(there)
	_spot = _in_pool(Vector2(p.x, p.z), .64, 1.42)
	_new_spot = true
	_ring(_spot, 1.0, 1.9)


## A tap: the fish has noticed. (Keys and a gamepad touch the water in front of
## the child.)
func call_fish() -> void:
	touches += 1
	if not _new_spot:
		var child := get_tree().get_first_node_in_group("player") as Node3D
		var p := to_local(child.global_position) if child else Vector3.BACK
		_spot = _in_pool(Vector2(p.x, p.z).rotated(randf_range(-.5, .5)), 1.1, 1.1)
		_ring(_spot, 1.0, 1.9)
	_new_spot = false
	_lively = _lively + 1 if _clock - _last_touch < LIVELY else 1
	_last_touch = _clock
	_returning = INF
	_called = true
	_patience = PATIENCE + randf_range(-.6, .8)
	_lean_in()
	if _still:
		_appear()
		return
	var first := fish[0]
	if not first.shown():
		# Out of the shade behind the column, if that is not too far round.
		_side = 1.0 if randf() < .5 else -1.0
		var camera := get_viewport().get_camera_3d()
		if camera:
			var behind := to_local(camera.global_position)
			var turn := angle_difference(_spot.angle(), Vector2(-behind.x, -behind.z).angle())
			if absf(turn) > .2:
				_side = -signf(turn)
		first.pace = 1.0
		first.wait_at(Vector2.from_angle(_spot.angle() - _side * randf_range(1.15, 1.5)) * MIDDLE, _side)
		first.under = .24
	mood = COMES
	for one in fish:
		one.gently = false
	first.goal = _within(_spot)
	first.pace = minf(.92 + .22 * _lively, 1.7)
	first.depth = .055
	set_process(true)


func _lean_in() -> void:
	var child := get_tree().get_first_node_in_group("player") as Node3D
	if child and child.global_position.distance_to(global_position) < VIEW_FROM:
		var side := (child.global_position - global_position) * Vector3(1, 0, 1)
		lean.over(global_position + side.normalized() * .35 + Vector3.DOWN * .1, VIEW.pitch, VIEW.distance, 9.0)


func _ring(at: Vector2, strong: float, size := 1.25) -> void:
	rings.ring(Vector3(at.x, 0, at.y), size, strong, 1.7)
	if strong > .7 and Time.get_ticks_msec() - _heard > 110: # not for every tap of a drumming hand
		_heard = Time.get_ticks_msec()
		ToyPiano.play_at(self, "plop", 4.0)


var _heard := 0


static func _in_pool(p: Vector2, nearest: float, farthest: float) -> Vector2:
	return (p.normalized() if p.length() > .01 else Vector2.DOWN) * clampf(p.length(), nearest, farthest)


static func _within(p: Vector2) -> Vector2:
	return _in_pool(p, INNER + .04, OUTER - .04)


# --- What the fish does ---------------------------------------------------------

## As the child comes to the fountain it glides past once, deep down: a bit of
## gold under the water. That is the only invitation.
func beckon() -> void:
	if not visible or _still or mood != AWAY or not is_inf(_returning) or Time.get_ticks_msec() < _rest_until or not _seen():
		return
	_rest_until = Time.get_ticks_msec() + int(LOOK_AGAIN * 1000.0)
	var camera := get_viewport().get_camera_3d()
	var front := to_local(camera.global_position)
	_side = 1.0 if randf() < .5 else -1.0
	fish[0].pace = .62
	fish[0].wait_at(Vector2.from_angle(Vector2(front.x, front.z).angle() - _side * 1.5) * MIDDLE, _side)
	mood = PASSES
	_lap = 2.7
	set_process(true)


func _process(delta: float) -> void:
	if delta > 3.0 or not _seen():
		settle()
		return
	var left := delta
	while left > 0.0:
		_step(minf(left, 1.0 / 60.0))
		left -= 1.0 / 60.0
	_pose()
	if mood == AWAY and is_inf(_returning) and not fish[0].shown() and not fish[1].shown():
		set_process(false)


func _step(dt: float) -> void:
	_clock += dt
	var first := fish[0]
	var before := first.at.angle()
	match mood:
		AWAY:
			if not is_inf(_returning):
				_returning -= dt
				if _returning <= 0.0:
					_come_together()
		COMES:
			if first.at.distance_to(first.goal) < .26:
				mood = LOOKS
				_circle = (first.at - _spot).angle()
				_nibble = .12
				if not _still and _lively >= 3 and first.can_leap():
					_leap(first)
		LOOKS:
			_look_about(dt)
		TOGETHER, PASSES:
			first.goal = Vector2.from_angle(before + _side * .7) * (MIDDLE + .10 * sin(_clock * 1.3))
			first.depth = .05 if mood == TOGETHER else .17
			if mood == TOGETHER and _lap < 3.6 and _lap > 1.2 and not first.leaping and first.can_leap() and _alone == 0:
				_alone = 1 # one jump a visit, for joy
				_leap(first)
		LEAVES:
			if not first.shown():
				_gone()
	var together := fish[1].shown() or mood == TOGETHER
	if together:
		_follow(fish[1], first)
	for one in fish:
		if one.shown() or one == first and mood != AWAY or one != first and together:
			one.swim(dt)
			if one.landed:
				_ring(one.at, .8, 1.3)
				rings.splash(Vector3(one.at.x, 0, one.at.y), 6, 1.1)
				ToyPiano.play_at(self, "splash", 2.6)
	if mood == TOGETHER or mood == PASSES:
		_lap -= absf(angle_difference(before, first.at.angle()))
		if _lap <= 0.0:
			_leave()


## Round the place where the ring was, nose up, with a nibble at the water now
## and then.
func _look_about(dt: float) -> void:
	var first := fish[0]
	_patience -= dt
	_circle += dt * 2.5 * _side
	first.goal = _within(_spot + Vector2.from_angle(_circle) * .2)
	first.pace = .55
	first.depth = .035
	_nibble -= dt
	if _nibble <= 0.0:
		_nibble = randf_range(.7, 1.25)
		first.sinking -= .16
		var nose := _in_pool(first.nose(), .62, 1.42)
		rings.ring(Vector3(nose.x, 0, nose.y), .5, .62, 1.0)
	if _patience <= 0.0:
		_leave()


func _leap(one: Swimmer) -> void:
	rings.ring(Vector3(one.at.x, 0, one.at.y), .8, .8, 1.2)
	rings.splash(Vector3(one.at.x, 0, one.at.y), 4, .8)
	one.leap()


## Down again, with a flick of the tail.
func _leave() -> void:
	var passing := mood == PASSES
	mood = LEAVES
	for one in fish:
		if not one.shown():
			continue
		one.goal = Vector2.from_angle(one.at.angle() + _side * 1.7) * (INNER + .12) # in by the stone, clear of the rim
		one.pace = .7 if passing else 1.05
		one.depth = GONE + .16
		one.gently = true
		if not passing:
			var tail := _in_pool(one.tail(), .62, 1.42)
			rings.ring(Vector3(tail.x, 0, tail.y), .9, .75, 1.3)
			rings.splash(Vector3(tail.x, 0, tail.y), 4, .75, -Vector3(cos(one.way), 0, sin(one.way)) * .5)
	if not passing:
		ToyPiano.play_at(self, "plop", 2.0)
		_alone += 1


## Out of sight. After a first visit alone it may fetch a friend.
func _gone() -> void:
	mood = AWAY
	for one in fish:
		one.under = GONE
		one.sinking = 0.0
		one.leaping = false
	var fetch := _alone == 1 and randf() < .45 or _alone == 2 and randf() < .7 or _alone >= 3
	if fetch and _called and lean.is_over(): # the child is still at the water
		_returning = randf_range(1.2, 2.4)
	_called = false


func _come_together() -> void:
	_returning = INF
	_alone = 0
	var camera := get_viewport().get_camera_3d()
	var front := to_local(camera.global_position) if camera else Vector3.BACK
	var back := Vector2(-front.x, -front.z).angle()
	for one in fish:
		one.pace = .95
		one.wait_at(Vector2.from_angle(back) * MIDDLE, _side)
	fish[1].at = Vector2.from_angle(back - _side * .36) * (MIDDLE + .12)
	mood = TOGETHER
	_lap = TAU * randf_range(.95, 1.25)
	fish[0].depth = .05
	fish[1].depth = .06
	_lean_in()


## The friend keeps beside the other's tail.
func _follow(one: Swimmer, first: Swimmer) -> void:
	var beside := Vector2.from_angle(first.at.angle() - _side * .30) * clampf(first.at.length() + .17 * sin(_clock * .9 + 1.0), INNER, OUTER)
	if mood == LOOKS or mood == COMES:
		beside = _within(_spot + Vector2.from_angle(_circle + PI) * .24)
	if mood == LEAVES:
		one.depth = GONE + .16
	else:
		one.depth = .06
		one.pace = first.pace + clampf(one.at.distance_to(beside) - .1, -.2, .5)
	one.goal = beside


func _pose() -> void:
	var seen := 0
	for one in fish:
		if one.shown():
			_bodies.multimesh.set_instance_transform(seen, one.pose())
			var how := one.swimming()
			how.a = 0.0 if one == fish[0] else 1.0
			_bodies.multimesh.set_instance_custom_data(seen, how)
			seen += 1
	_bodies.multimesh.visible_instance_count = seen
	_bodies.visible = seen > 0


## Less motion: the fish is simply there beside the ring, looking up at it, and
## a little later it is not. Now and then its friend is there too.
var _waiting := 0


func _appear() -> void:
	mood = LOOKS
	var two := touches % 3 == 0
	for i in 2:
		var one := fish[i]
		var place := _within(Vector2.from_angle(_spot.angle() + (.26 if i == 0 else -.24)) * clampf(_spot.length(), .9, 1.15))
		one.at = place
		one.way = (_spot - place).angle()
		one.speed = 0.0
		one.turning = 0.0
		one.effort = 0.0
		one.sinking = 0.0
		one.leaping = false
		one.under = .04 if i == 0 or two else GONE
	_pose()
	_waiting += 1
	var mine := _waiting
	await get_tree().create_timer(2.6, false).timeout
	if mine == _waiting and _still:
		_empty() # the view stays: it goes back once, not after every touch


## Everything as it was: the child has gone, or a new day begins.
func settle() -> void:
	_empty()
	_new_spot = false
	_lively = 0
	rings.clear()
	lean.let_go()


func _empty() -> void:
	set_process(false)
	mood = AWAY
	_returning = INF
	_waiting += 1
	for one in fish:
		one.under = GONE
		one.sinking = 0.0
		one.leaping = false
	_pose()


func _seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree() or camera.global_position.distance_squared_to(global_position) > 30.0 * 30.0:
		return false
	for corner: Vector3 in [Vector3.ZERO, Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		if camera.is_position_in_frustum(to_global(corner)):
			return true
	return false
