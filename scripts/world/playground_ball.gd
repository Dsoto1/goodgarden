extends MeshInstance3D
## A short game of catch, using the three friends already in the square.
## Playmates owns the clock and can give them back to Rosie at any time.
##
## A child who stands and watches is asked in, without a word: whoever has the
## ball holds it out, the others beckon, and the next throw is for the child,
## who throws it back. Walking away is always all right: then a friend gets it.

const Hands := preload("res://scripts/world/work_poses.gd")
# Tom, Rosie and Pip. Leave the road and the chalk sun clear.
const MARKS := [Vector3(-0.87, 0, 4.63), Vector3(-3.43, 0, 4.76), Vector3(-2.15, 0, 3.01)]
const CLOTH := [Color("f0493b"), Color("fff3ca"), Color("139caa"), Color("ffb42a")]

const GUEST := 3 # the child's place in the round
const ASKING := 1.7
const HOLDING := 1.15 # the child has it, and throws it back

var passes := 0
var caught := 0 # by the child, this game
## The child, while they stand and watch from near enough; else null.
var guest: Player
var asking := false
var _spot := Vector3.ZERO # where the child stood when it was thrown
var _instead := -1 # who gets it if the child has walked on
var _slip := 0.0
var _since := 0 # throws since the child last had it
var airborne := false
var _team: Array[Wanderer]
var _child: Player # the guest, from the asking until it is thrown back
var _holder := 0
var _next := 1
var _clock := 0.0
var _opening := 0.0
var _wait := 0.0
var _flight := 0.0
var _round := 0
var _last := 0


func _ready() -> void:
	hide()
	name = "PatchworkBall"


## Small panels, golden end caps and a running stitch down each seam.
func _sew() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.132
	sphere.height = 2 * sphere.radius
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh = sphere
	var cloth := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for x in cloth.get_width():
		for y in cloth.get_height():
			var color: Color = CLOTH[floori(x / 16.0) % CLOTH.size()]
			if y < 8 or y >= 56:
				color = CLOTH[3]
			elif x % 16 == 0 or y in [8, 55]:
				color = color.darkened(0.25)
			elif x % 16 in [2, 14] and y % 5 < 3:
				color = Color.WHITE
			cloth.set_pixel(x, y, color)
	cloth.generate_mipmaps()
	material_override = Style.flat(Color.WHITE, {"use_texture": true, "albedo_texture": ImageTexture.create_from_image(cloth), "wrap": 0.42})


func begin(team: Array[Wanderer]) -> void:
	if not mesh:
		_sew()
	_team = team
	passes = 0
	caught = 0
	_since = 0
	_opening = 0.0
	_round += 1
	_last = 4 + (_round + Days.current_day) % 3
	_holder = posmod(_round + Days.current_day - 2, 3)
	_pass()
	for w in _team:
		w.set_process(false)
	show()


func finish() -> void:
	if not visible:
		return
	hide()
	airborne = false
	asking = false
	_let_go()
	guest = null
	for w in _team:
		w.model.position.y = 0.0
		w.model.look_at_point(null)
		w.model.set_expression("smile")
		w.set_process(true)


func _let_go() -> void:
	if is_instance_valid(_child) and _child.in_hand.get_object() == self:
		_child.in_hand = Callable()
		_child.model.look_at_point(null)
		_child.model.set_expression("smile")
	_child = null


## Where somebody is, as the friends count it: the child belongs to the whole
## garden, they to the village.
func _place(who: Node3D) -> Transform3D:
	return (get_parent() as Node3D).global_transform.affine_inverse() * who.global_transform


func _who(i: int) -> Node3D:
	return _child if i == GUEST else _team[i]


func _model(i: int) -> CharacterModel:
	return _who(i).model


## The friend nearest to the child.
func _nearest(to: Vector3) -> int:
	var best := 0
	for i in 3:
		if _team[i].position.distance_squared_to(to) < _team[best].position.distance_squared_to(to):
			best = i
	return best


func _pass() -> void:
	_clock = 0.0
	airborne = false
	asking = false
	_instead = -1
	_slip = 0.0
	if _holder == GUEST:
		_next = (_nearest(_place(_child).origin) + 1 + passes % 2) % 3
		_wait = HOLDING
		_flight = 0.82
		return
	_since += 1
	if guest != null and passes >= 1 and _since >= 2:
		asking = true
		_child = guest
		_next = GUEST
		_wait = ASKING
		_flight = 0.85
		for i in 3:
			_team[i].model.set_expression("joy")
		return
	_let_go()
	# Sometimes return a pass instead of going around the circle.
	var back := passes >= 3 and (passes + _round) % 3 == 1
	_next = (_holder + (2 if back else 1)) % 3
	_wait = [0.81, 0.65, 0.91][_holder]
	_flight = [0.75, 0.86, 0.68][_holder]
	for i in 3:
		_team[i].model.set_expression("joy" if i == _holder else "smile")


## Wrists meet the two sides of the same ball. Cushion the catch, tuck
## the ball in, dip and then lift it into the air with both hands.
static func _grip(model: CharacterModel, lift: float) -> Vector3:
	return Vector3(0, 0.95 + 0.24 * lift, -0.34 - 0.10 * lift) * model._height


func step(delta: float) -> bool:
	_opening += delta
	var gathered := true
	var speeds := Vector3.ZERO
	for i in 3:
		var w := _team[i]
		var move: Vector3 = (MARKS[i] - w.position).limit_length(1.65 * delta)
		if move.length_squared() > 0.000001:
			w.position += move
			speeds[i] = move.length() / delta
			gathered = false
	if gathered:
		_clock += delta
	if asking and not airborne and (guest == null or _clock >= _wait and guest.velocity.length_squared() > 0.1):
		_pass_on() # not now, then
	if _clock >= _wait + _flight:
		passes += 1
		_holder = _next if _instead < 0 else _instead
		if _holder == GUEST:
			caught += 1
			_since = 0
			_last = mini(_last + 3, 16) # it is more fun with four
			_child.model.set_expression("joy")
			ToyPiano.play_at(_team[_nearest(_place(_child).origin)], "giggle", 3.2)
		if passes == 2 and _holder != GUEST and not AudioService.is_speaking():
			ToyPiano.play_at(_team[_holder], "giggle", 3.2)
		_pass()
	var done := passes >= _last and _holder != GUEST and not asking
	if done and _clock > 0.62 and not airborne:
		return true
	var t := _clock / _wait
	var u := clampf((_clock - _wait) / _flight, 0.0, 1.0)
	if not airborne and u > 0:
		airborne = true
		asking = false
		_model(_holder).set_expression("smile")
		_model(_next).set_expression("wonder")
		if _child:
			_spot = _place(_child).origin
			_child.in_hand = _child_hands
	if airborne and _next == GUEST and _instead < 0 and _place(_child).origin.distance_to(_spot) > 0.55:
		_instead = _nearest(_place(_child).origin)
	if _instead >= 0:
		_slip = minf(1.0, _slip + delta * 2.6)
	var sender := _who(_holder)
	var catcher := _who(_next)
	var lift := (1.0 - smoothstep(0.0, 0.32, t)) if passes > 0 else 0.0
	lift += smoothstep(0.65, 1.0, t) - 0.42 * sin(PI * smoothstep(0.46, 0.88, t))
	for i in 3:
		var w := _team[i]
		var target := _place(catcher).origin if w == sender else _place(sender).origin
		if w != sender and w != catcher:
			target = _place(sender).origin.lerp(_place(catcher).origin, u)
		var aim := target - w.position
		if asking:
			aim = _place(_child).origin - w.position
		w.rotation.y = lerp_angle(w.rotation.y, atan2(-aim.x, -aim.z), 1.0 - exp(-delta * 7.5))
	var ask := smoothstep(0.25, 0.6, _clock) * (1.0 - smoothstep(_wait - 0.5, _wait - 0.2, _clock)) if asking else 0.0
	var out := Vector3(0, 0.05, -0.12) * ask # held out: for you?
	var start: Vector3 = _place(sender) * (_grip(sender.model, lift) + out)
	var end: Vector3 = _place(catcher) * _grip(catcher.model, 1.0)
	if _instead >= 0:
		var friend := _team[_instead]
		end = end.lerp(_place(friend) * _grip(friend.model, 1.0), smoothstep(0.0, 1.0, _slip))
	# A gravity arc of the chosen duration, with backspin.
	position = start.lerp(end, u) + Vector3.UP * (4.905 * _flight * _flight * u * (1.0 - u))
	if airborne:
		rotate((end - start).cross(Vector3.UP).normalized(), delta * 7.4)
	var hold := 1.0 - smoothstep(0.33, 0.61, _clock) if done else smoothstep(0, 0.28, _opening)
	scale = Vector3.ONE * maxf(0.001, hold)
	for i in 3:
		var w := _team[i]
		var model := w.model as CharacterModel
		var throwing := w == sender
		var reaching := w == catcher
		var weight := 1.0 - smoothstep(0.12, 0.76, u) if throwing else smoothstep(0.04, 0.64, u)
		model.position.y = 0.0
		if throwing and not airborne:
			model.look_at_point(catcher.global_position + Vector3.UP * (catcher.model as CharacterModel).eye_height())
		elif asking:
			model.look_at_point(_child.global_position + Vector3.UP * _child.model.eye_height())
		else:
			model.look_at_point(global_position)
		model.animate(delta, speeds[i])
		if throwing or reaching:
			Hands.lean(model, weight * (0.06 if reaching else 0.17 * maxf(0, -lift)))
			var grip := _grip(model, lift if throwing else 1.0) + (out if throwing else Vector3.ZERO)
			for side in [-1, 1]:
				Hands.reach(model, side > 0, grip + Vector3(side * 0.125, -0.038, 0.035), weight * hold)
		elif asking:
			_beckon(model, ask, _clock + i * 0.3, i != 2)
		elif airborne:
			# Pip claps, Rosie hops and Tom holds up his hands for a turn.
			var cheer := 4.0 * u * (1.0 - u)
			if i == 1:
				model.position.y = 0.105 * cheer
			for side in [-1, 1]:
				var spread := 0.04 if i == 2 else 0.27
				var hands := Vector3(side * spread, 0.78 if i == 2 else 0.97, -0.21)
				Hands.reach(model, side > 0, hands, cheer)
	return false


## Arm out, and the hand comes in again: come and play.
static func _beckon(model: CharacterModel, amount: float, t: float, right: bool) -> void:
	var pull := 0.5 + 0.5 * sin(t * 6.2)
	var side := 1.0 if right else -1.0
	var hand := Vector3(side * 0.2, 1.28 + 0.12 * pull, -0.5 + 0.25 * pull) * model._height
	Hands.reach(model, right, hand, amount)
	model.position.y = 0.03 * absf(sin(t * 6.2)) * amount


## Somebody would rather go on: the ball stays among the friends.
func _pass_on() -> void:
	asking = false
	_let_go()
	_since = 0
	_clock = 0.0
	_next = (_holder + 1) % 3
	_wait = 0.7
	_flight = 0.75


## The child's own arms, laid over whatever walk they have (Player.in_hand).
func _child_hands() -> void:
	if _child == null or not visible:
		return
	var model: CharacterModel = _child.model
	var weight := 0.0
	var lift := 1.0
	if _holder == GUEST:
		var t := _clock / _wait
		lift = 1.0 - smoothstep(0.0, 0.32, t) + smoothstep(0.65, 1.0, t) - 0.42 * sin(PI * smoothstep(0.46, 0.88, t))
		weight = 1.0 - smoothstep(0.12, 0.6, (_clock - _wait) / _flight)
	elif airborne and _next == GUEST:
		weight = smoothstep(0.04, 0.5, (_clock - _wait) / _flight) * (1.0 - _slip)
	if weight <= 0.0:
		return
	var friend := _who(_next if _holder == GUEST else _holder)
	if _child.velocity.length_squared() < 0.05:
		var to := friend.global_position - _child.global_position
		_child.rotation.y = lerp_angle(_child.rotation.y, atan2(-to.x, -to.z), 0.14)
	model.look_at_point(global_position)
	Hands.lean(model, weight * 0.17 * maxf(0.0, -lift))
	var grip := _grip(model, lift)
	for side in [-1, 1]:
		Hands.reach(model, side > 0, grip + Vector3(side * 0.125, -0.038, 0.035), weight)
