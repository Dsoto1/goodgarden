extends MeshInstance3D
## A short game of catch, using the three friends already in the square.
## Playmates owns the clock and can give them back to Rosie at any time.

const Hands := preload("res://scripts/world/work_poses.gd")
# Tom, Rosie and Pip. Leave the road and the chalk sun clear.
const MARKS := [Vector3(-0.87, 0, 4.63), Vector3(-3.43, 0, 4.76), Vector3(-2.15, 0, 3.01)]
const CLOTH := [Color("f0493b"), Color("fff3ca"), Color("139caa"), Color("ffb42a")]

var passes := 0
var airborne := false
var _team: Array[Wanderer]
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
	for w in _team:
		w.model.position.y = 0.0
		w.model.look_at_point(null)
		w.model.set_expression("smile")
		w.set_process(true)


func _pass() -> void:
	_clock = 0.0
	airborne = false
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
	if _clock >= _wait + _flight:
		passes += 1
		_holder = _next
		if passes == 2 and not AudioService.is_speaking():
			ToyPiano.play_at(_team[_holder], "giggle", 3.2)
		_pass()
	var done := passes >= _last
	if done and _clock > 0.62:
		return true
	var t := _clock / _wait
	var u := clampf((_clock - _wait) / _flight, 0.0, 1.0)
	if not airborne and u > 0:
		airborne = true
		_team[_holder].model.set_expression("smile")
		_team[_next].model.set_expression("wonder")
	var sender := _team[_holder]
	var catcher := _team[_next]
	var lift := (1.0 - smoothstep(0.0, 0.32, t)) if passes > 0 else 0.0
	lift += smoothstep(0.65, 1.0, t) - 0.42 * sin(PI * smoothstep(0.46, 0.88, t))
	for i in 3:
		var w := _team[i]
		var target := catcher.position if w == sender else sender.position
		if w != sender and w != catcher:
			target = sender.position.lerp(catcher.position, u)
		var aim := target - w.position
		w.rotation.y = lerp_angle(w.rotation.y, atan2(-aim.x, -aim.z), 1.0 - exp(-delta * 7.5))
	var start := sender.transform * _grip(sender.model, lift)
	var end := catcher.transform * _grip(catcher.model, 1.0)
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
			model.look_at_point(catcher.global_position + Vector3.UP * catcher.model.eye_height())
		else:
			model.look_at_point(global_position)
		model.animate(delta, speeds[i])
		if throwing or reaching:
			Hands.lean(model, weight * (0.06 if reaching else 0.17 * maxf(0, -lift)))
			var grip := _grip(model, lift if throwing else 1.0)
			for side in [-1, 1]:
				Hands.reach(model, side > 0, grip + Vector3(side * 0.125, -0.038, 0.035), weight * hold)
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
