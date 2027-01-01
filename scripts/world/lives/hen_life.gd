extends "res://scripts/world/lives/life.gd"
## A hen's day: she struts with her head going back and forth, scratches the
## ground with one foot and the other, steps back to see what turned up, and
## pecks. She likes to go after a friend. In the evening the hens of a yard
## sit down side by side and tuck their heads in.
##
## No two are quite alike: some are great scratchers, some only follow.

const Joints := preload("res://scripts/world/lives/joints.gd")
const BESIDE := 0.40 # metres behind the one she follows
const SITS := -0.105
const WAKES := 2.4 # metres

var joints: Joints
var friend: Wanderer # whom she likes to go after
var perch := Vector3.INF # where she sits in the evening, in her region's space
var perch_turn := 0.0
var scratcher := 0.5

var _last := Vector3.ZERO
var _stride := 0.0
var _going := 0.0
var _next := 1.0
var _side := 1.0
var _down := 0.0 # sitting: 0 to 1
var _nod := 0.0 # the head, down to the ground: 0 to 1
var _look := 0.0
var _look_to := 0.0
var _look_in := 0.0
var _blinking := false
var _asleep := 0.0 # the head under a wing: 0 to 1


func take_up() -> void:
	joints = Joints.new(who.model, "chicken")
	who.posed = true
	who.model.position.y = 0.0
	who.model.rotation = Vector3.ZERO
	_last = who.position
	_next = luck.randf_range(0.4, 2.5)


func put_down() -> void:
	who.posed = false
	who.model.position.y = 0.0
	who.model.rotation = Vector3.ZERO
	if _blinking:
		preload("res://scripts/world/pet_bond.gd").expression(who.model, false)
		_blinking = false
	joints.let_go()


func live(delta: float) -> bool:
	var gone := Vector2(who.position.x - _last.x, who.position.z - _last.z).length()
	_last = who.position
	_going = lerpf(_going, clampf(gone / maxf(delta, 0.001), 0.0, 2.0), minf(delta * 12.0, 1.0))
	_stride += gone * 21.0
	var mine := false
	if called():
		doing = ""
	elif lives.resting() and perch != Vector3.INF:
		mine = _go_to_rest(delta)
	elif doing == "sit":
		stop()
	elif doing != "":
		mine = _go_on(delta)
	elif not still and who._wait > 0.0:
		_next -= delta
		if _next <= 0.0:
			_choose()
	_down = move_toward(_down, 1.0 if doing == "sit" else 0.0, delta * (1.6 if not still else 99.0))
	# Head under a wing after a while. Somebody close by, and it comes out again.
	var sleeps := doing == "sit" and _down >= 1.0 and away() > WAKES
	_asleep = move_toward(_asleep, 1.0 if sleeps else 0.0, delta * (0.35 if sleeps else 1.4) * (1.0 if not still else 99.0))
	if seen:
		_pose(delta)
	return mine


func _choose() -> void:
	_next = luck.randf_range(1.5, 4.5)
	if friend and luck.randf() < 0.5 and friend.position.distance_to(who.position) < 3.2 and not (friend.routine and friend.routine.get("doing") == "follow"):
		start("follow", luck.randf_range(6.0, 11.0))
	elif luck.randf() < scratcher:
		start("scratch", 3.6)
		_side = 1.0 if luck.randf() < 0.5 else -1.0
	else:
		start("peck", luck.randf_range(1.2, 2.6))


func _go_on(delta: float) -> bool:
	left -= delta
	if left <= 0.0:
		stop()
		return true
	if doing == "follow":
		if not is_instance_valid(friend) or friend.is_visiting():
			stop()
			return true
		var behind := friend.position + friend.transform.basis.z * BESIDE
		if behind.distance_to(who.position) > 0.09:
			walk(behind, who.speed * (1.15 if behind.distance_to(who.position) < 0.5 else 1.9), delta)
		elif friend.routine and friend.routine.get("doing") == "scratch":
			start("peck", 1.8) # something may have turned up
	elif doing == "scratch":
		# Two kicks, two with the other foot, and back to see.
		var at := 3.6 - left
		if at > 1.7 and at < 2.1:
			who.position += who.transform.basis.z * 0.28 * delta
	return true


func _go_to_rest(delta: float) -> bool:
	if doing == "sit":
		return true
	if still:
		who.position = perch
		who.rotation.y = perch_turn
		start("sit", 0.0)
		return true
	doing = "home"
	if walk(perch, who.speed * 0.9, delta):
		who.rotation.y = rotate_toward(who.rotation.y, perch_turn, delta * 2.2)
		if absf(angle_difference(who.rotation.y, perch_turn)) < 0.02:
			start("sit", 0.0)
	return true


## Asleep already when the child comes.
func be_at_rest() -> void:
	if perch != Vector3.INF:
		who.position = perch
		who.rotation.y = perch_turn
		who._target = perch
		_last = perch
		start("sit", 0.0)
		_down = 1.0
		_asleep = 1.0


func _pose(delta: float) -> void:
	var walking := smoothstep(0.04, 0.2, _going)
	var swing := sin(_stride) * 0.62 * walking
	var kick := 0.0
	var lean := 0.0
	var nod := 0.0
	if doing == "scratch":
		var at := 3.6 - left
		if at < 1.7:
			kick = maxf(0.0, sin(at * TAU / 0.425)) if fposmod(at, 0.85) < 0.75 else 0.0
			lean = 0.16
			nod = 0.18
			if at > 0.85:
				_side = signf(_side) * 1.0
		elif at > 2.1:
			nod = 0.35 + 0.65 * maxf(0.0, sin((at - 2.1) * 9.0)) # she looks, and picks it up
			lean = 0.22 * nod
	elif doing == "peck" or who.is_visiting() and _going < 0.05 and not still:
		nod = maxf(0.0, sin(t * 7.5 + who.get_index())) if fposmod(t, 2.3) < 1.5 else 0.12
		lean = 0.22 * nod
	var shut := _asleep > 0.5 or (not still and nod > 0.91)
	if shut != _blinking:
		_blinking = shut
		preload("res://scripts/world/pet_bond.gd").expression(who.model, shut)
	_nod = lerpf(_nod, nod, minf(delta * 26.0, 1.0))
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = luck.randf_range(0.5, 1.8)
		_look_to = luck.randf_range(-0.9, 0.9)
	var turn := _look_to if _nod < 0.1 and walking < 0.4 and not still else 0.0
	if who._face_player > 0.0:
		turn = 0.35 * sin(t * 1.4) # one eye at a time, as hens look at people
	_look = lerpf(_look, turn * (1.0 - 0.6 * _down), minf(delta * 16.0, 1.0))
	var strut := 0.032 * walking * (1.0 if fposmod(_stride * 2.0, TAU) < 4.0 else -1.0)
	var breath := 0.0 if still else 0.012 * sin(t * (1.5 if _down > 0.5 else 2.6))
	var sit := smoothstep(0.0, 1.0, _down)
	who.model.position.y = SITS * sit + 0.012 * absf(sin(_stride)) * walking
	joints.put(&"body", Vector3(-lean, 0, 0.05 * sin(_stride) * walking), Vector3(0, 0.018 * sit, 0), Vector3(1.0 + 0.10 * sit + breath, 1.0 + breath, 1.0 + 0.03 * sit))
	var fore := Basis.from_euler(Vector3(-lean, 0, 0))
	var middle := joints.rest(&"body")
	var neck_at := fore * (joints.rest(&"neck") - middle) + middle - joints.rest(&"neck")
	# Down to the grass: the neck stretches forward and the head comes with it.
	var bow := Vector3(0, -0.20, -0.13) * _nod
	var under := smoothstep(0.0, 1.0, _asleep)
	var tuck := Vector3(0, -0.045, 0.035) * sit + Vector3(0.035, -0.02, 0.05) * under
	joints.put(&"neck", Vector3(-1.0 * _nod, _look * 0.3, 0), neck_at + bow * 0.5 + tuck * 0.5, Vector3(1, 1.0 + 0.5 * _nod, 1))
	joints.put(&"head", Vector3(-0.95 * _nod - 0.3 * under, _look * (1.0 - under) - 2.5 * under, 0), neck_at + bow + tuck + Vector3(0, 0, -strut))
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		var wing: StringName = &"wing_l" if side == 0 else &"wing_r"
		joints.put(wing, Vector3(-lean, 0, s * (0.10 * sit)), fore * (joints.rest(wing) - middle) + middle - joints.rest(wing) + Vector3(s * 0.012 * sit, 0.012 * sit, 0))
		var leg: StringName = &"leg_l" if side == 0 else &"leg_r"
		var scratching := kick * (1.0 if s == (_side if 3.6 - left < 0.85 else -_side) else 0.0)
		joints.put(leg, Vector3(swing * s - scratching * 0.95, 0, 0), Vector3(0, maxf(0.0, cos(_stride) * s) * 0.03 * walking + 0.09 * sit, 0), Vector3.ONE * (1.0 - 0.5 * sit))
