extends RefCounted
## What the family's own cat makes of the light on the rug (see Sunspot): it
## turns an ear, creeps up, wiggles and pounces, and looks under one paw. It is
## always the cat that is in the room already, in its own coat: nobody calls it
## in from outside, and there is never a second one.
##
## In the morning it stretches, lies down in its basket again and stays until
## the child goes out, so that whoever reads the letter first finds it there.
##
## While it plays, its walk to the door, its drink at the bowl or its place
## behind the child waits. Anything else the child does ends the game, and the
## cat goes on with its morning from where it stands. Its joints (KittenJoints)
## stay on until it has straightened up, so nothing about it jumps.

const Joints := preload("res://scripts/world/kitten_joints.gd")
const REACH := 0.43 # metres from the middle of the cat to its paws on the light
const SPRING := 0.98 # and to the light it is about to spring at
const TROT := 1.7
const BERTH := 0.55 # metres it keeps from the middle of the child as it goes by
const BASKET_RIM := 0.8 # from the middle of its basket to clear of the edge
const WAKING := [[0.0, "doze"], [0.3, "loaf"], [0.62, "bow"], [1.36, "rock"], [1.86, "alert"], [2.3, "stand"]]

var cat: Wanderer
var joints: Joints
var phase := "" # what it is doing; "along" while it walks where it was going anyway, "stay" in its basket

var _spot: Node3D # the Sunspot
var _home_cat: Wanderer
var _follower: PetFollower
var _t := 0.0 # seconds of this phase
var _round := 0 # how many times it has set out after the light
var _again := false # the light has moved on while the cat was in the air
var _on_its_way := false # out for the day (PetFollower's morning walk)
var _pace := 0.0
var _aim := Vector3.INF # the light it is after
var _lair := Vector3.ZERO # where it means to crouch
var _way := PackedVector3Array() # the corners on the way there
var _feet := Vector3.INF # and where the child stood when it chose that way
var _from := Vector3.ZERO # a leap
var _to := Vector3.ZERO
var _high := 0.3
var _long := 0.36
var _dabs := 0
var _left_paw := false
var _slipped := false
var _waking := -1
var _was := Vector3.ZERO
var _flying := false
var _idle := 0.0


func _init(spot: Node3D, home_cat: Wanderer) -> void:
	_spot = spot
	_home_cat = home_cat


func is_busy() -> bool:
	return not phase.is_empty()


## Whether it is after the light, or lying in it.
func is_playing() -> bool:
	return is_busy() and phase not in ["along", "stay"]


## Lying still in its basket: nothing moves until something happens.
func is_settled() -> bool:
	return phase == "stay" and _waking < 0 and _t > 2.0 and cat._face_player <= 0.0


## The child has touched the drop. Returns false when there is no cat to see it.
func notice(sunny: bool) -> bool:
	if not is_playing():
		var who := _in_the_room()
		if who == null:
			return false
		_take(who)
	_round += 1
	if not sunny:
		_enter("watch")
	elif joints.still:
		_enter("attend")
	elif phase in ["down", "leap"]:
		_again = true # lands first
	else:
		_enter("notice")
	return true


## The family's cat, if it is in the room: at the child's heels, or the one at
## home. While the child pets it, it has better things to do.
func _in_the_room() -> Wanderer:
	_follower = _spot.get_tree().get_first_node_in_group("pet_follower") as PetFollower
	var walks: Wanderer = _follower if _follower and _follower.kind == "cat" else null
	for who: Wanderer in [walks, _home_cat]:
		if is_instance_valid(who) and is_instance_valid(who.model) and who.is_visible_in_tree() and who._face_player <= 0.0 and _spot.in_room(who.global_position):
			return who
	return null


func _take(who: Wanderer) -> void:
	var stays := phase == "stay" and cat == who
	_fit(who)
	_on_its_way = _follower != null and (stays or _follower.hold_morning(who))
	who.set_process(false)
	PetMoments.stand_up(who.model) # it may still lie curled up beside a chair
	who.model.position = Vector3.ZERO
	who.model.rotation = Vector3.ZERO
	_waking = -1
	_round = 0
	_again = false
	_pace = 0.0


func _fit(who: Wanderer) -> void:
	if joints and cat == who and joints.model == who.model:
		return
	drop()
	cat = who
	# A finger finds the cat as it stands (an animal is measured only once).
	for pat: Interactable in who.find_children("*", "Interactable", false, false):
		pat._body_box(who.model)
	joints = Joints.new(who.model, Pets.look("cat"))
	joints.still = Settings.get_value("reduced_motion")
	_was = who.global_position
	_flying = false


## In its basket it has been given another coat or collar.
func _fit_again() -> void:
	phase = ""
	_fit(cat)
	_lie_down()
	joints.settle()


## Ends the game: the cat goes on with what it was doing, from where it is.
func stop() -> void:
	if not is_playing():
		return
	if not _is_here():
		drop()
		return
	_spot.press(false)
	_hand_back()


## At once, joints and all: the day is over, or this cat is not here any more.
func drop() -> void:
	if joints:
		joints.let_go()
		joints = null
	if is_playing() and is_instance_valid(cat) and cat.is_inside_tree():
		if _on_its_way and is_instance_valid(_follower) and cat.is_visible_in_tree():
			_follower.go_out(cat)
		else:
			cat.set_process(true)
	elif phase == "stay" and is_instance_valid(cat):
		if cat != _follower and cat.global_position.is_equal_approx(_was) and _follower:
			_follower.put_out(cat)
		cat.set_process(true)
	_on_its_way = false
	phase = ""
	cat = null


func _hand_back() -> void:
	joints.pose("stand")
	joints.look_at(null)
	joints.listen_to(null)
	joints.still = Settings.get_value("reduced_motion")
	if _on_its_way and _spot.at_home and _apart(cat.global_position, _spot.home.to_global(PetFollower.BASKET)) < 0.05:
		_lie_down() # it never left its basket
		return
	phase = "along"
	_t = 0.0
	_idle = 0.0
	_was = cat.global_position
	_flying = false
	var ground := _floor(cat.global_position)
	if cat.global_position.y - ground < 0.3: # not back into its basket
		cat.global_position.y = ground
	if _on_its_way and is_instance_valid(_follower):
		_follower.go_out(cat)
	else:
		cat.set_process(true)
		cat._target = cat.home
		cat._wait = 0.4
	_on_its_way = false
	_spot.wake()


## The same cat, and still in sight.
func _is_here() -> bool:
	return is_instance_valid(cat) and cat.is_inside_tree() and cat.is_visible_in_tree() \
			and joints != null and is_instance_valid(joints.model) and cat.model == joints.model


# --- Its own way -----------------------------------------------------------------

## The start of the day. The cat wakes in its basket and stretches, one ear on
## the light. Then it lies down again and stays until the child goes out. With
## Less motion it just lies there.
func wake_up(who: Wanderer) -> void:
	drop()
	_follower = _spot.get_tree().get_first_node_in_group("pet_follower") as PetFollower
	_fit(who)
	_lie_down()
	if not joints.still:
		_waking = 0
		joints.pose(WAKING[0][1])
	joints.settle()


## The child goes out, and so does the cat.
func go_too() -> void:
	if phase != "stay":
		return
	if not _is_here():
		drop()
		return
	cat._face_player = 0.0
	_on_its_way = true
	_hand_back()


func _lie_down() -> void:
	phase = "stay"
	_t = 0.0
	_waking = -1
	_on_its_way = false
	_was = cat.global_position
	joints.pose("loaf")
	joints.look_at(null)
	joints.listen_to(null)
	for pat: Interactable in cat.find_children("*", "Interactable", false, false):
		if not pat.triggered.is_connected(_spot.wake):
			pat.triggered.connect(_spot.wake)
	_spot.wake()


func _stay(delta: float) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	if still != joints.still:
		joints.still = still
		_lie_down()
	if cat._face_player > 0.0:
		_waking = -1
		_be_petted(delta)
		if cat._face_player <= 0.0:
			_lie_down()
	elif _waking >= 0:
		_stretch()


func _stretch() -> void:
	while _waking + 1 < WAKING.size() and _t >= float(WAKING[_waking + 1][0]):
		_waking += 1
		joints.pose(WAKING[_waking][1])
		var lit: bool = _spot.is_shining()
		joints.listen_to(_spot.light_goal() if lit and _waking in [2, 3, 4] else null)
		joints.look_at(_spot.light_goal() if lit and _waking == 4 else null)
	if _waking == WAKING.size() - 1:
		_lie_down()


## Joints for a walk that something else steers.
func _go_along(delta: float) -> void:
	var here := cat.global_position
	var moved := here - _was
	_was = here
	# Out of the basket in one hop (PetFollower lifts it).
	var up := here.y - _floor(here)
	var flies := absf(moved.y) > 0.25 * delta and up > 0.05 and up < 0.7
	if flies:
		joints.pose("spring" if moved.y > 0.0 else "dive")
	elif _flying:
		joints.pose("stand")
		joints.land(0.6)
	_flying = flies
	# Done once it stands about again, and stands straight.
	_idle = 0.0 if Vector2(moved.x, moved.z).length() > 0.05 * delta else _idle + delta
	if joints.still or _idle > 0.25 and joints.is_square() or _idle > 1.5 or _t > 14.0:
		drop()


# --- The game --------------------------------------------------------------------

func step(delta: float) -> void:
	if phase.is_empty():
		return
	if phase == "stay" and is_instance_valid(cat) and not cat.global_position.is_equal_approx(_was):
		drop() # called to its bowl
		return
	if not _is_here():
		var new_coat := phase == "stay" and is_instance_valid(cat) and cat.is_visible_in_tree() and str(cat.get_meta(&"pet_kind", "")) == "cat"
		if not new_coat:
			drop()
			return
		_fit_again()
	_t += delta
	if phase == "along":
		_go_along(delta)
	elif phase == "stay":
		_stay(delta)
	else:
		# The child is coming to pet it, and that is nicer still.
		if cat._face_player > 0.0 and phase not in ["petted", "down", "leap"]:
			_enter("petted")
		_play(delta)
	if joints:
		joints.step(delta)


func _enter(next: String) -> void:
	phase = next
	_t = 0.0
	_way.clear()
	match next:
		"notice":
			joints.pose("alert")
			joints.look_at(_spot.light_now())
			joints.listen_to(_spot.light_goal())
			_aim = Vector3.INF
			_dabs = 0
		"after":
			joints.pose("stand")
		"crouch":
			joints.pose("crouch")
		"wiggle":
			joints.wiggle(0.62)
		"caught":
			joints.pose("caught", not _roomy_side())
			joints.look_at(null)
			joints.listen_to(null)
			joints.land()
			_spot.press(true)
			SoundSpot.once(cat, "foot_wood", Vector3.ZERO, 14.0, -6.0)
		"peek":
			_slipped = false
			_left_paw = _roomy_side()
			joints.pose("peek", not _left_paw)
		"wonder":
			joints.pose("alert")
		"amble":
			joints.pose("stand")
		"rest":
			joints.pose("rest")
			SoundSpot.once(cat, "purr", Vector3(0, 0.2, 0), 10.0, -9.0)
		"loaf":
			joints.pose("loaf")
		"doze":
			joints.look_at(null)
			joints.listen_to(null)
			joints.pose("doze", _camera_side() > 0.0)
		"rise":
			joints.pose("bow")
			joints.look_at(null)
		"watch", "attend":
			joints.pose("rest" if next == "attend" else "alert")
			joints.listen_to(_spot.sight() if next == "watch" else _spot.light_goal())
		"petted":
			_spot.press(false)
			joints.pose("stand")
			joints.listen_to(null)


func _play(delta: float) -> void:
	match phase:
		"notice":
			joints.look_at(_spot.light_now())
			if _t > 0.12:
				_turn(_spot.light_goal() - cat.global_position, delta, 5.0)
			_settle_down(delta)
			if _t > 0.36:
				if cat.global_position.y - _floor(cat.global_position) > 0.2:
					_hop_down()
				else:
					_enter("after")
		"down", "leap":
			_fly(delta)
		"after":
			_go_after(delta)
		"crouch":
			joints.look_at(_spot.light_now())
			_turn(_spot.light_goal() - cat.global_position, delta, 6.0)
			if _t > (0.16 if _dabs > 0 else 0.34):
				if _dabs > 0:
					_pounce()
				else:
					_enter("wiggle")
		"wiggle":
			joints.look_at(_spot.light_now())
			if _t > 0.6:
				_pounce()
		"dab":
			_dab(delta)
		"caught":
			if _t > 0.8:
				_enter("peek")
		"peek":
			if _t > 0.34 and not _slipped:
				_slipped = true
				_spot.press(false)
				_spot.slip_out(cat.global_basis.x * (-1.0 if _left_paw else 1.0) - cat.global_basis.z * 0.2)
			if _slipped and _t > 0.5:
				joints.look_at(_spot.light_now())
			if _t > 0.85:
				_enter("wonder")
		"wonder":
			joints.look_at(_spot.light_now())
			joints.listen_to(_spot.light_goal())
			if _t > 0.35:
				_turn(_spot.light_goal() - cat.global_position, delta, 5.0)
			if _t > 0.75:
				_enter("amble")
		"amble":
			# Into the warm spot, then round to the child's side of the room.
			joints.look_at(_spot.light_now() if _walk(_warm(), 0.9, delta) > 0.4 else null)
			if _run(_warm(), 0.0, 0.0) < 0.06 and _turn(_to_camera(), delta, 4.5) < 0.2 or _t > 4.0:
				_enter("rest")
		"rest":
			if _t > 1.3:
				_enter("loaf")
		"loaf":
			if _t > 1.3:
				_enter("doze")
		"doze":
			if _t > 3.2 or not _spot.is_shining():
				_enter("rise")
		"rise":
			if _t > 0.75:
				joints.pose("stand")
			if _t > 1.05:
				_finish(delta)
		"watch":
			joints.look_at(_spot.sight())
			_settle_down(delta)
			if _t > 2.3:
				_hand_back()
		"attend":
			_face(_spot.light_goal() - cat.global_position)
			joints.look_at(_spot.light_goal())
			if _t > 4.0:
				_hand_back()
		"petted":
			_be_petted(delta)
			if cat._face_player <= 0.0:
				_hand_back()


## Up to the light: close enough to spring, or for a paw to reach.
func _go_after(delta: float) -> void:
	var light: Vector3 = _spot.light_goal()
	if light.distance_to(_aim) > 0.02:
		_aim = light
		_lair = _choose_lair(light)
	joints.look_at(_spot.light_now())
	var left := _walk(_lair, TROT, delta)
	joints.pose("stalk" if left < 0.5 else "stand")
	if left < 0.07 or _t > 6.0:
		if _turn(light - cat.global_position, delta, 7.0) < 0.22 or _t > 6.0:
			if _round % 2 == 0:
				_dabs = 0
				_left_paw = _roomy_side() # the paw the child sees best goes first
				_enter("dab")
			else:
				_enter("crouch")


## Where to crouch: so that the child sees its face and its paws when it
## springs, and the way there is short and clear of the child's feet.
func _choose_lair(light: Vector3) -> Vector3:
	var dabs := _round % 2 == 0
	var here := cat.global_position
	var child := _child()
	var drop: Vector3 = _spot.sight()
	var best := here
	var least := INF
	for k in 18:
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 18.0) # the way it would face
		var place := light - ahead * (REACH + 0.02 if dabs else SPRING)
		var at: Vector3 = _spot.home.to_local(place)
		if not _spot.in_room(place) or at.x < -2.7:
			continue # by the window it would be in the way
		var cost := _apart(place, here)
		cost += 3.0 * maxf(0.0, 0.3 - ahead.z) # its back to the child
		cost += 0.4 * maxf(0.0, ahead.z - 0.75) # head on, a leap hardly shows
		cost += 3.0 * maxf(0.0, 0.3 - at.z) # pale in the beam from the window
		if not dabs:
			cost += maxf(0.0, 0.35 - _to_line(place, light, drop)) # or under the drop's own ray
		if child:
			cost += 6.0 * maxf(0.0, 0.5 - _to_line(child.global_position, place, light))
			var behind := child.global_position - place # out of sight, seen from the front of the house
			cost += 9.0 * maxf(0.0, 0.6 - absf(behind.x)) * smoothstep(-0.1, 0.3, behind.z) * (1.0 - smoothstep(0.9, 1.3, behind.z))
		if cost < least:
			least = cost
			best = place
	return best


## How far apart two places are, as seen from above.
static func _apart(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## How far a point is from the way between two others, as seen from above.
static func _to_line(p: Vector3, a: Vector3, b: Vector3) -> float:
	var flat := Vector2(p.x, p.z)
	return flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z)))


func _pounce() -> void:
	var light: Vector3 = _spot.light_goal()
	var way := light - cat.global_position
	way.y = 0.0
	var far := maxf(way.length() - REACH, 0.0)
	_leap("leap", cat.global_position + way.normalized() * far, 0.12 + far * 0.3, 0.27 + far * 0.18)


## Down from its basket, clear of the rim.
func _hop_down() -> void:
	var way: Vector3 = _spot.light_goal() - cat.global_position
	way.y = 0.0
	_leap("down", cat.global_position + way.normalized() * BASKET_RIM, 0.13, 0.44)


func _leap(kind: String, to: Vector3, high: float, long: float) -> void:
	_from = cat.global_position
	_to = Vector3(to.x, _floor(to), to.z)
	_high = high
	_long = long
	_face(_to - _from)
	_enter(kind)
	joints.look_at(null)
	joints.pose("spring")


func _fly(_delta: float) -> void:
	var part := clampf(_t / _long, 0.0, 1.0)
	cat.global_position = _from.lerp(_to, part) + Vector3.UP * 4.0 * _high * part * (1.0 - part)
	if part > 0.45:
		joints.pose("dive")
	if part < 1.0:
		return
	if phase == "down":
		joints.land(0.7)
		_enter("after")
	elif _again or _off_paws(_spot.light_goal()) > 0.3:
		_again = false
		joints.land()
		_enter("notice") # missed: where has it gone?
	else:
		_enter("caught")


## Whether there is more room for the light to slip out on its left, which is
## also the side the child can see.
func _roomy_side() -> bool:
	var open: Vector3 = _spot.home.to_global(Vector3(-1.2, 0, 1.3)) - cat.global_position
	return open.dot(cat.global_basis.x) < 0.0


func _off_paws(at: Vector3) -> float:
	var paws := cat.global_position - cat.global_basis.z * REACH
	return Vector2(at.x - paws.x, at.z - paws.z).length()


## Pat, pat, pat, one paw and then the other, and the light skips aside from
## each. Then it hops after it.
func _dab(delta: float) -> void:
	const EACH := 0.34
	var light: Vector3 = _spot.light_goal()
	joints.look_at(_spot.light_now())
	_turn(light - cat.global_position, delta, 5.0)
	if _off_paws(light) > 0.06:
		_run(light - (light - cat.global_position).normalized() * REACH, 0.7, delta)
	var now := int(_t / EACH)
	if now > _dabs:
		_dabs = now
		_slipped = false
	if _dabs >= 3:
		_enter("crouch")
		return
	var part := fmod(_t, EACH) / EACH
	if part < 0.5:
		joints.pose("dab", _left_paw != (_dabs % 2 == 0))
	else:
		joints.pose("crouch")
		if part > 0.6 and not _slipped:
			_slipped = true
			var side := cat.global_basis.x * (1.0 if _left_paw == (_dabs % 2 == 0) else -1.0)
			_spot.nudge((side * 0.8 - cat.global_basis.z * 0.6) * (0.16 + 0.05 * _dabs))


func _be_petted(delta: float) -> void:
	var child := _child()
	cat._face_player = maxf(0.0, cat._face_player - delta)
	_settle_down(delta)
	if child:
		var to := child.global_position - cat.global_position
		_turn(to, delta, 6.0)
		joints.look_at(child.global_position + Vector3.UP * 0.8)
		joints.pose("pleased" if Vector2(to.x, to.z).length() < 1.7 else "alert") # near enough for a hand


## Played enough. A cat that was going out makes for the door again, and one
## that came in for a drink goes back to its bowl.
func _finish(delta: float) -> void:
	joints.pose("stand")
	if _on_its_way or cat != _follower:
		var next := cat.get_parent_node_3d().to_global(cat.home)
		if _on_its_way:
			next = _spot.home.to_global(PetFollower.DOORSTEP + PetFollower.PAST_DESK)
		var there := _on_its_way and cat.global_position.z > next.z - 0.1
		if not there and _walk(next, 1.0, delta) > 0.15 and _t < 7.0:
			return
	_hand_back()


# --- Getting about ----------------------------------------------------------------

## Walks on towards a place, round the furniture and the child. Returns how
## many metres are left once the last stretch has begun.
func _walk(place: Vector3, pace: float, delta: float) -> float:
	var child := _child()
	var last := _way.size() - 1
	if last < 0 or _way[last].distance_to(place) > 0.05 or child and child.global_position.distance_to(_feet) > 0.25:
		_feet = child.global_position if child else Vector3.INF
		_way = _way_to(place)
	while _way.size() > 1 and (_run(_way[0], 0.0, 0.0) < 0.1 or _is_free(cat.global_position, _way[1], BERTH)):
		_way.remove_at(0)
	if _way.size() == 1:
		return _run(place, pace, delta)
	_run(_way[0], pace, delta, 1.0)
	return INF


## The shortest way to a place, as the corners to walk by. The walking map
## knows the furniture but not the child, so there is a ring of stops round
## them. It likes to go by in front, where they can see it, and passes close to
## their legs only where there is no other way.
func _way_to(place: Vector3) -> PackedVector3Array:
	var here := cat.global_position
	if _is_free(here, place, BERTH):
		return PackedVector3Array([place])
	var corners := PackedVector3Array()
	var map: RID = cat.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		corners = NavigationServer3D.map_get_path(map, here, place, true)
	corners = corners.slice(0, maxi(0, corners.size() - 1)) # the first is a step off if it stands right at the table
	var child := _child()
	for berth: float in [BERTH, 0.38, 0.22]:
		var ways := AStar3D.new()
		ways.add_point(0, here)
		ways.add_point(1, place)
		for corner in corners:
			if child == null or _apart(corner, child.global_position) > berth:
				ways.add_point(ways.get_point_count(), corner)
		if child:
			for k in 8:
				var out := Vector3.BACK.rotated(Vector3.UP, TAU * k / 8.0) * berth * 1.09
				ways.add_point(ways.get_point_count(), child.global_position + out, 1.3 if out.z < -0.01 else 1.0)
		for to in ways.get_point_count():
			for from in to:
				if _is_free(ways.get_point_position(from), ways.get_point_position(to), berth):
					ways.connect_points(from, to)
		var way := ways.get_point_path(0, 1)
		if not way.is_empty():
			return way.slice(1)
	corners.append(place)
	return corners


## Nothing to bump into between two places, and the child no nearer than this
## unless it comes from their side or goes there.
func _is_free(from: Vector3, to: Vector3, berth: float) -> bool:
	var child := _child()
	if child:
		var feet := child.global_position
		if _to_line(feet, from, to) < minf(berth, minf(_apart(feet, from), _apart(feet, to)) - 0.01):
			return false
	var half := Vector3(to.x - from.x, 0, to.z - from.z).normalized() * 0.17 # of a cat
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = MeshKit.LAYER_OBSTACLE
	ray.hit_from_inside = true
	var space := cat.get_world_3d().direct_space_state
	for side: Vector3 in [half.cross(Vector3.UP), half.cross(Vector3.DOWN)]:
		ray.from = from + side + Vector3.UP * 0.15
		ray.to = to + half + side + Vector3.UP * 0.15
		if not space.intersect_ray(ray).is_empty():
			return false
	return true


## Trots straight towards `to`, without slowing down if it is to go `further`
## from there. Returns how many metres are left.
func _run(to: Vector3, pace: float, delta: float, further := 0.0) -> float:
	var here := cat.global_position
	var way := Vector3(to.x - here.x, 0, to.z - here.z)
	var left := way.length()
	if delta <= 0.0 or left < 0.015:
		return left
	var ahead := way / left
	var off := _turn(ahead, delta, 9.0)
	var wanted := minf(pace, sqrt(9.0 * (left + further)) * 0.8 + 0.08) * (1.0 - smoothstep(0.5, 1.5, off))
	_pace = move_toward(_pace, wanted, delta * 8.0)
	var facing := -cat.global_basis.z
	here += (facing + ahead).normalized() * minf(_pace * delta, left)
	here.y = lerpf(here.y, _floor(here), minf(delta * 12.0, 1.0))
	cat.global_position = here
	return left


## Turns towards `way`, and says how far there is still to turn.
func _turn(way: Vector3, delta: float, rate: float) -> float:
	if Vector2(way.x, way.z).length() < 0.02:
		return 0.0
	var to := atan2(-way.x, -way.z) - cat.get_parent_node_3d().global_rotation.y
	cat.rotation.y = rotate_toward(cat.rotation.y, to, rate * delta)
	return absf(angle_difference(cat.rotation.y, to))


func _face(way: Vector3) -> void:
	_turn(way, 1.0, TAU)


func _settle_down(delta: float) -> void:
	var here := cat.global_position
	var ground := _floor(here)
	if here.y - ground < 0.2:
		cat.global_position.y = lerpf(here.y, ground, minf(delta * 12.0, 1.0))


## The floorboards, or the rug a thumb's breadth above them.
func _floor(at: Vector3) -> float:
	var here: Vector3 = _spot.home.to_local(at)
	var on_rug := Vector2((here.x + 0.94) / 1.62, (here.z - 0.83) / 1.12).length() < 1.0
	return _spot.home.to_global(Vector3(here.x, 0.118 if on_rug else 0.1, here.z)).y


## So that the middle of a curled-up cat lies in the middle of the light.
func _warm() -> Vector3:
	return _spot.light_goal() + _to_camera().normalized() * -0.02


## The way it faces to rest: towards the room, a little to the side it came from.
func _to_camera() -> Vector3:
	return Vector3(-0.62 if _camera_side() < 0.0 else 0.62, 0, 1.0)


func _camera_side() -> float:
	return -1.0 if -cat.global_basis.z.x < 0.0 else 1.0


func _child() -> Node3D:
	return _spot.get_tree().get_first_node_in_group("player") as Node3D
