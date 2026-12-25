extends Node3D
## A paper pinwheel among the daisies beside the child's own beds. A tap
## blows it round: the nearest daisies bow one after another, and a butterfly
## that is already there (BloomVisits) goes up with the breeze. Another tap
## pushes it on. It coasts, rocks back a little and rests with a new colour
## on top. Nothing is saved, counted or said, and it does no work at rest.

## The breeze has come as far as the flower beds.
signal breeze

const Art := preload("res://scripts/world/pinwheel_art.gd")
## Beside the front corner post: the lane from the beds to the hens stays open
## behind it, and from the end of the path the grain bin shows above it.
const PLACE := Vector3(-5.26, 0, 11.2)
const HUB := Vector3(0, 1.06, .05)
const TILT := -.24 # it looks up a little, towards the child
const TIP := 1.05 # metres from the ground, for the stick

# Turning, in radians and seconds. A push takes a moment to be felt, then the
# wheel runs down like a toy on a pin and falls back into a balanced rest.
const PUSH := 7.2
const AGAIN := 3.4
const FASTEST := 10.5
const TAKE_UP := .17
const RUN_DOWN := 1.65
const SLOW := 1.5 # from here on it rocks to a stop
const ROCK := 4.3
const DAMP := .33
const ROCKING := 2.6 # and by then nobody can see it move
const ASLEEP := 3.0 # a frame this long means the tablet was put away

## Where each daisy stands from the stick, and how tall it is. The breeze
## reaches them in this order.
const DAISIES := [
	[Vector3(-.30, 0, .24), .50], [Vector3(.33, 0, .20), .43], [Vector3(-.60, 0, .03), .61],
	[Vector3(.05, 0, .50), .34], [Vector3(.60, 0, -.13), .55],
]
const FIRST_NOD := .16
const NEXT_NOD := .17
const REACHES_BEDS := .62
const PETAL_FALL := 2.7
const GLINT := .85
const FINGER := 7.0 # a tap from anywhere in the garden is answered at once
const BESIDE := 1.5

var use: Interactable
## How far it has turned (clockwise) and how fast it is turning.
var angle := 0.0
var speed := 0.0
var pushes := 0

var _head := Node3D.new()
var _wheel := Node3D.new()
var _shine := MeshInstance3D.new()
var _petal := MeshInstance3D.new()
var _stems := MultiMeshInstance3D.new()
var _heads := MultiMeshInstance3D.new()
var _near: Zone
var _still := false
var _sheets: Array[String] = []
# The turn now under way: where it began, how it runs, and where it will rest.
var _from := 0.0
var _with := 0.0
var _top_speed := 0.0
var _runs := RUN_DOWN
var _rest := 0.0
var _clock := INF
var _wait_beds := INF
# One spring for each stem and a softer one for its flower.
var _due := PackedFloat32Array()
var _lean := PackedVector2Array() # lean, and how fast it is leaning
var _nod := PackedVector2Array()
var _tip := Vector2.ZERO # the whole wheel gives a little on its stick
var _falling := INF
var _glinting := INF


## The stick and the leaves at its foot join the garden's permanent woodwork.
static func plant(frame: Node3D) -> void:
	MeshKit.cylinder(frame, .023, .031, TIP, PLACE + Vector3(0, TIP * .5, -.012), "wood_light", 7)
	MeshKit.cylinder(frame, .042, .058, .07, PLACE + Vector3(0, .035, 0), "wood_dark", 7)
	for i in 7:
		var a := 2.4 * i
		var p := PLACE + Vector3(cos(a) * (.13 + .062 * i), .035, .10 + sin(a) * (.08 + .042 * i))
		MeshKit.sphere(frame, .13, p, "leaf" if i % 2 else "leaf_light", Vector3(1.25, .5, .9), 6, 3).rotation = Vector3(0, a, .2)


func _init() -> void:
	name = "Pinwheel"
	position = PLACE
	set_process(false)
	_due.resize(DAISIES.size())
	_due.fill(INF)
	_lean.resize(DAISIES.size())
	_nod.resize(DAISIES.size())


func _ready() -> void:
	_head.position = HUB
	_head.rotation.x = TILT
	add_child(_head)
	_head.add_child(_wheel)
	_shine.mesh = Art.glint()
	_shine.material_override = Style.material("solid", {"use_vertex_color": true, "snow_cover": 0.0, "emission_color": Color("a87a1c")})
	_shine.position = Vector3(-.02, .025, .19)
	_head.add_child(_shine)
	_petal.mesh = Art.petal()
	_petal.material_override = Art.paper()
	add_child(_petal)
	for part: MeshInstance3D in [_shine, _petal]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
	_grow(_stems, Art.stem)
	_grow(_heads, Art.head)
	use = Touch.new()
	use.prompt = "Spin the pinwheel"
	use.icon = "wonder"
	use.action = push
	add_child(use)
	use.set_shape(.34, 1.5)
	use.round_thing(HUB + Vector3.DOWN * .10, Vector2(1.06, 1.16), false)
	use.tap_box(HUB, Vector3(1.04, 1.04, .2))
	use.tap_box(Vector3(0, .32, .02), Vector3(.5, .64, .2))
	use.reach = BESIDE
	use.leaves_room = true
	_near = Zone.create(self, Vector3(1.6, 1, .6), Vector3(9.5, 3, 7))
	_near.player_entered.connect(_beckon)
	Days.day_started.connect(_morning.unbind(1))
	Settings.changed.connect(_setting)
	_still = Settings.get_value("reduced_motion")
	_morning()


func _grow(host: MultiMeshInstance3D, shape: Callable) -> void:
	var one := Node3D.new()
	shape.call(one)
	var baked := one.get_child(0) as MeshInstance3D
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = baked.mesh
	many.instance_count = DAISIES.size()
	host.multimesh = many
	host.material_override = Art.paper()
	host.cast_shadow = _shadow()
	# Room for every bow, so the bounds never have to be worked out again.
	host.custom_aabb = AABB(Vector3(-1.1, -.1, -.6), Vector3(2.2, 1.1, 1.6))
	host.visibility_range_end = 26.0
	add_child(host)
	one.free()


static func _shadow() -> GeometryInstance3D.ShadowCastingSetting:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Quality.value("small_shadows") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One sheet takes the colour of the garden's trim. It can change in mid-turn.
func paint(trim: String) -> void:
	_sheets.assign(["flower_yellow", trim, "cloth_cream", "awning_blue" if trim == "cloth_red" else "awning_red", "cloth_cream"])
	for old in _wheel.get_children():
		old.free()
	Art.wheel(_wheel, _sheets)
	var paper := _wheel.get_child(0) as MeshInstance3D
	paper.cast_shadow = _shadow()
	paper.visibility_range_end = 26.0


## Which sheet is uppermost when the wheel has turned this far.
func top(turned := angle) -> String:
	return _sheets[posmod(-roundi(turned / Art.STEP), Art.BLADES)]


func push() -> void:
	if not is_visible_in_tree():
		return
	pushes += 1
	if pushes % 2 or speed < SLOW: # not a rustle for every tap of a drumming finger
		AudioService.play("page")
	if _still:
		_turn_quietly()
		return
	var fresh := is_inf(_clock)
	_from = angle
	_with = speed
	_top_speed = clampf(maxf(speed, 0.0) + AGAIN, PUSH, FASTEST)
	_plan()
	_clock = 0.0
	_tip.y -= .9 if fresh else .45
	for i in DAISIES.size():
		if is_inf(_due[i]):
			_due[i] = FIRST_NOD + NEXT_NOD * i
	if is_inf(_wait_beds):
		_wait_beds = REACHES_BEDS
	if is_inf(_falling):
		_falling = -.35 # the breeze has to loosen it first
	set_process(true)


## Choose the resting place first: a sheet of another colour on top. Then let
## the wheel run a shade longer or shorter, so it arrives there by itself.
func _plan() -> void:
	var before := top(_rest)
	var last := _last_swing(0.0).x
	var begun := _from + TAKE_UP * (_with + _top_speed) * .5
	var goal := roundi((begun + RUN_DOWN * (_top_speed - SLOW) - last) / Art.STEP)
	while top(goal * Art.STEP) == before:
		goal += 1
	_rest = goal * Art.STEP
	_runs = (_rest + last - begun) / (_top_speed - SLOW)


## The end of a turn, `t` seconds after it has slowed: how far from its rest
## (behind it at first) and how fast. It starts where the run-down leaves off,
## with the same speed and the same slowing, so there is no seam to see.
func _last_swing(t: float) -> Vector2:
	var pull := ROCK * ROCK
	var drag := 2.0 * DAMP * ROCK
	var behind := -(drag * SLOW - SLOW / RUN_DOWN) / pull
	var beat := ROCK * sqrt(1.0 - DAMP * DAMP)
	var fade := DAMP * ROCK
	var b := (SLOW + fade * behind) / beat
	var wave := Vector2(cos(beat * t), sin(beat * t))
	var x := exp(-fade * t) * (behind * wave.x + b * wave.y)
	return Vector2(x, exp(-fade * t) * beat * (b * wave.x - behind * wave.y) - fade * x)


## Where the wheel is `t` seconds after a push, and its speed there. Worked
## out rather than added up, so a slow tablet sees the same turn.
func _turn(t: float) -> Vector2:
	if t < TAKE_UP:
		var u := t / TAKE_UP
		return Vector2(_from + _with * t + (_top_speed - _with) * t * u * .5, lerpf(_with, _top_speed, u))
	t -= TAKE_UP
	var ran := _runs * log(_top_speed / SLOW)
	if t < ran:
		var now := _top_speed * exp(-t / _runs)
		return Vector2(_from + TAKE_UP * (_with + _top_speed) * .5 + _runs * (_top_speed - now), now)
	if t < ran + ROCKING:
		return _last_swing(t - ran) + Vector2(_rest, 0)
	return Vector2(_rest, 0)


func _process(delta: float) -> void:
	if delta > ASLEEP or not _seen():
		settle()
		return
	var busy := false
	if not is_inf(_clock):
		_clock += delta
		var now := _turn(_clock)
		angle = now.x
		speed = now.y
		if _clock > TAKE_UP + _runs * log(_top_speed / SLOW) + ROCKING:
			angle = fposmod(_rest, TAU)
			_rest = angle
			speed = 0.0
			_clock = INF
			_flash()
		busy = true
	if not is_inf(_wait_beds):
		_wait_beds -= delta
		if _wait_beds <= 0.0:
			_wait_beds = INF
			breeze.emit()
		busy = true
	busy = _sway(delta) or busy
	busy = _drift(delta) or busy
	if not is_inf(_glinting):
		_glinting += delta
		if _glinting >= GLINT:
			_glinting = INF
		busy = true
	_pose()
	if not busy:
		settle()


## Springs for the stems and flowers, in steps short enough to stay calm
## when a frame takes long.
func _sway(delta: float) -> bool:
	var busy := false
	var left := delta
	while left > 0.0:
		var dt := minf(left, 1.0 / 60.0)
		left -= dt
		_tip.y += (-190.0 * _tip.x - 8.0 * _tip.y) * dt
		_tip.x += _tip.y * dt
		for i in DAISIES.size():
			if not is_inf(_due[i]):
				_due[i] -= dt
				if _due[i] <= 0.0:
					_due[i] = INF
					_lean[i].y = minf(_lean[i].y + 3.7, 3.7)
			# While the wheel spins a little of its wind goes on.
			var wind := .0095 * maxf(speed, 0.0) * (1.0 + .5 * sin(_clock * 5.3 - i * 1.9)) if not is_inf(_clock) else 0.0
			var springy := 34.0 + 5.0 * (i % 3) # a tall one and a short one differ
			_lean[i].y += (springy * (wind - _lean[i].x) - 3.6 * _lean[i].y) * dt
			_lean[i].x += _lean[i].y * dt
			_nod[i].y += (52.0 * (_lean[i].x * 1.5 - _nod[i].x) - 4.4 * _nod[i].y) * dt
			_nod[i].x += _nod[i].y * dt
	for i in DAISIES.size():
		busy = busy or not is_inf(_due[i]) or _moving(_lean[i]) or _moving(_nod[i])
	return busy or _moving(_tip)


static func _moving(spring: Vector2) -> bool:
	return absf(spring.x) > .003 or absf(spring.y) > .02


## One loose petal rocks down through the air and melts into the grass.
func _drift(delta: float) -> bool:
	if is_inf(_falling):
		return false
	_falling += delta
	if _falling >= PETAL_FALL:
		_falling = INF
	return true


func _pose() -> void:
	_wheel.rotation.z = -angle
	_head.rotation.x = TILT + _tip.x
	_shine.visible = not is_inf(_glinting)
	if _shine.visible:
		var u := clampf(_glinting / GLINT, 0.0, 1.0)
		_shine.scale = Vector3.ONE * maxf(.27 * sin(PI * u), .01)
		_shine.rotation.z = -.5 + u
	_petal.visible = not is_inf(_falling) and _falling > 0.0
	if _petal.visible:
		var t := _falling
		var u := t / PETAL_FALL
		var start := Vector3(-.36, .55, .27) if _stems.visible else HUB + Vector3(0, .3, .1)
		var swing := sin(t * 3.4) * (.05 + .13 * u)
		_petal.position = Vector3(start.x - .42 * u + swing, lerpf(start.y + .10 * sin(PI * minf(u * 3.0, 1.0)), .05, u * u * (3.0 - 2.0 * u)), start.z + .55 * u)
		_petal.rotation = Vector3(-.9 + .4 * cos(t * 3.4), t * .8, .75 * cos(t * 3.4))
		_petal.scale = Vector3.ONE * maxf(1.0 - smoothstep(.86, 1.0, u), .01)
	if _stems.visible:
		_bow()


func _bow() -> void:
	for i in DAISIES.size():
		var at: Vector3 = DAISIES[i][0]
		var tall: float = DAISIES[i][1]
		# Away from the wheel, and towards the child who made the wind.
		var way := (at.normalized() + Vector3.BACK * .7).normalized()
		var axis := Vector3.UP.cross(way).normalized()
		var lean := Basis(axis, _lean[i].x)
		var size := .82 + tall * .5
		_stems.multimesh.set_instance_transform(i, Transform3D(lean * Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(size * .55, tall, size * .55)), at))
		var face := Basis(axis, _nod[i].x) * Basis(Vector3.UP, .22 * at.x) * Basis(Vector3.RIGHT, -.62 + .12 * (i % 3))
		_heads.multimesh.set_instance_transform(i, Transform3D(face * Basis(Vector3.BACK, i * .9) * Basis.from_scale(Vector3.ONE * size), at + lean * Vector3(0, tall + .005, 0)))


## Straight to its rest: the child has gone in, or has turned away.
func settle() -> void:
	set_process(false)
	if not is_inf(_clock):
		angle = fposmod(_rest, TAU)
		_rest = angle
	speed = 0.0
	_clock = INF
	_wait_beds = INF
	_falling = INF
	_glinting = INF
	_tip = Vector2.ZERO
	_due.fill(INF)
	_lean.fill(Vector2.ZERO)
	_nod.fill(Vector2.ZERO)
	_pose()


## Less motion: the next colour is simply on top, and the brass has caught
## the light for a moment. No turning, no nodding, nothing falls.
func _turn_quietly() -> void:
	var before := top(_rest)
	_rest += Art.STEP
	while top(_rest) == before:
		_rest += Art.STEP
	_rest = fposmod(_rest, TAU)
	angle = _rest
	_pose()
	_gleam()


## The brass flashes once as the child comes by. That is the only invitation.
func _beckon() -> void:
	if not is_visible_in_tree() or not is_inf(_clock):
		return
	if _still:
		_gleam()
	else:
		_flash()
		_glinting = -.55 # let the child arrive first
		set_process(true)


func _flash() -> void:
	_glinting = 0.0


var _gleaming := 0


func _gleam() -> void:
	_gleaming += 1
	var mine := _gleaming
	_shine.scale = Vector3.ONE * .24
	_shine.rotation.z = 0.0
	_shine.show()
	await get_tree().create_timer(1.8, false).timeout
	if mine == _gleaming and is_inf(_glinting):
		_shine.hide()


func _seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if not camera or not is_visible_in_tree() or camera.global_position.distance_squared_to(global_position) > 26.0 * 26.0:
		return false
	for corner: Vector3 in [HUB, Vector3(-.8, .3, .3), Vector3(.8, .3, .3)]:
		if camera.is_position_in_frustum(to_global(corner)):
			return true
	return false


func _morning() -> void:
	settle()
	# Like the wildflowers, the daisies sleep under the snow.
	var open := Days.season() != "Winter" and Days.snow() <= 0.0
	_stems.visible = open
	_heads.visible = open
	_pose()


func _setting(key: String) -> void:
	if key == "reduced_motion":
		_still = Settings.get_value(key)
		settle()
	elif key == Christmas.KEY:
		_morning()


## The brass says enough by itself, so nothing glows round it as the child
## comes near and no picture floats over it. It still answers a finger with
## the garden's usual light, today and every day, and a finger's reach is
## longer than an arm's: no need to walk over first.
class Touch extends Interactable:
	func set_nearby(_on: bool) -> void:
		pass

	func set_highlighted(_on: bool) -> void:
		pass

	func has_marker() -> bool:
		return false

	func done_today() -> bool:
		return false

	func answer(on: bool) -> void:
		reach = FINGER if on else BESIDE
		super(on)
