extends "res://scripts/world/finds/find.gd"
## A hedgehog snuffles about beside the path. A touch, and it rolls up tight.
## After a while the nose comes out, then the rest of it, and off it goes to
## look somewhere else.

const PLACES := [Vector3(-12.6, 0, 7.7), Vector3(-11.3, 0, 8.6), Vector3(-13.9, 0, 8.7)]
const ROLLED := 2.6 # seconds it stays shut
const OPENS := 1.1
const PACE := 0.42 # metres a second

const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const FUR := Color("b98b5e")
const PALE := Color("ead2a8")
const MASK := Color("7c573c")
const PAW := Color("8f6748")
const SPINES := 250

var _body: Node3D
var _face: Node3D
var _feet: Array[Node3D] = []
var _shut := 0.0 # 0 walking about, 1 a ball
var _wait := -1.0
var _at := 0
var _sneeze := -1.0


func _build() -> void:
	grown = 1.55
	position = PLACES[0]
	_body = joint(self, Vector3(0, 0.15, 0))
	Sculpt.place(_body, "hedgehog_coat", _coat)
	_face = joint(self, Vector3(0, 0.125, 0.14))
	Sculpt.place(_face, "hedgehog_face", _snout)
	for i in 4:
		var foot := joint(self, Vector3(0.085 * (1 if i % 2 else -1), 0.025, 0.1 if i < 2 else -0.13))
		Sculpt.place(foot, "hedgehog_foot", _paw)
		_feet.append(foot)
	offer(self, "Say hello to the hedgehog", "wonder", Vector2(0.62, 0.5), Vector3(0, 0.2, 0))


## Everything that is drawn ahead (tools/bake_sculpts.gd).
static func pieces() -> Dictionary:
	return {"hedgehog_coat": _coat, "hedgehog_face": _snout, "hedgehog_foot": _paw}


static func _paw() -> Sculpt:
	var art := Sculpt.new()
	art.ball(Vector3(0, 0.004, 0.004), Vector3(0.03, 0.026, 0.04), PAW, 8)
	for k in 3:
		art.ball(Vector3((k - 1) * 0.017, -0.006, 0.042 - 0.006 * absf(k - 1.0)), Vector3(0.0105, 0.012, 0.017), PAW.lightened(0.12), 6)
	return art


## Soft fur below, and on top a thick coat of spines that all lie back.
static func _coat() -> Sculpt:
	var art := Sculpt.new()
	var shape := Sculpt.Shape.new([[Vector3(0, -0.035, -0.255), 0.012, 0.012], [Vector3(0, -0.022, -0.23), 0.075, 0.066], [Vector3(0, -0.006, -0.16), 0.138, 0.112], [Vector3(0, 0, -0.06), 0.168, 0.136], [Vector3(0, 0, 0.04), 0.158, 0.130], [Vector3(0, 0, 0.12), 0.118, 0.106], [Vector3(0, -0.004, 0.165), 0.06, 0.066]])
	art.skin(shape, func(_v: float, a: float) -> Color: return Color("54382a").lerp(FUR, smoothstep(1.45, 1.75, absf(a))).lerp(PALE, smoothstep(2.1, 2.8, absf(a)) * 0.6), 14, 20)
	for k in 26: # the edge of the fur, over the feet
		var a := (1.66 + 0.10 * (k % 2)) * (1.0 if k % 4 < 2 else -1.0)
		var v := 0.16 + 0.70 * (k / 25.0)
		art.feather(shape.at(v, a), shape.out(v, a), Vector3(0, -1, -0.5), 0.062, 0.05, FUR, PALE, 0.12)
	for k in SPINES:
		var v := 0.05 + 0.90 * (k + 0.5) / SPINES
		var a := (fposmod(k * 0.61803, 1.0) * 2.0 - 1.0) * (1.62 + 0.75 * smoothstep(0.8, 0.95, v)) # and down over the chest, for when it rolls up
		var out := shape.out(v, a)
		var shade := 0.5 + 0.5 * sin(k * 12.9898)
		var way := out + Vector3(0.10 * sin(k * 3.7), 0.05, -0.78 + 0.5 * smoothstep(0.8, 1.0, v))
		art.spine(shape.at(v, a) - out * 0.006, way, 0.062 + 0.018 * shade, 0.0085, Color("4a3125").lerp(Color("7a5236"), shade), Color("f0d9ab").lerp(Color("d9a96a"), 1.0 - shade))
	return art


static func _snout() -> Sculpt:
	var art := Sculpt.new()
	var shape := Sculpt.Shape.new([[Vector3(0, 0, -0.05), 0.06, 0.055], [Vector3(0, 0.003, -0.03), 0.10, 0.088], [Vector3(0, 0.002, 0.02), 0.103, 0.088], [Vector3(0, -0.006, 0.065), 0.076, 0.067], [Vector3(0, -0.016, 0.105), 0.046, 0.041], [Vector3(0, -0.013, 0.145), 0.028, 0.026], [Vector3(0, -0.008, 0.172), 0.014, 0.013]])
	art.skin(shape, func(v: float, a: float) -> Color:
		var round_eyes := (1.0 - smoothstep(0.10, 0.24, absf(v - 0.52))) * (1.0 - smoothstep(0.35, 0.75, absf(absf(a) - 0.95)))
		return PALE.lerp(FUR, (1.0 - smoothstep(1.3, 2.2, absf(a))) * 0.75).lerp(MASK, round_eyes * 0.8), 16, 18)
	art.ball(Vector3(0, -0.004, 0.176), Vector3(0.023, 0.020, 0.018), Trimmings.COAL, 10)
	art.ball(Vector3(-0.007, 0.007, 0.189), Vector3(0.005, 0.004, 0.003), Color.WHITE, 5)
	for s: float in [-1.0, 1.0]:
		art.ball(Vector3(0.058 * s, 0.026, 0.060), Vector3(0.019, 0.022, 0.015), Trimmings.COAL, 10)
		art.ball(Vector3(0.060 * s - 0.004, 0.035, 0.073), Vector3.ONE * 0.0062, Color.WHITE, 6)
		art.ball(Vector3(0.080 * s, 0.064, -0.012), Vector3(0.032, 0.034, 0.013), PAW, 10)
		art.ball(Vector3(0.079 * s, 0.063, -0.002), Vector3(0.020, 0.022, 0.009), Color("e2a493"), 8)
		art.ball(Vector3(0.066 * s, -0.020, 0.060), Vector3(0.018, 0.012, 0.009), Color("e79a86"), 7)
		art.limb([Vector3(0.0, -0.036, 0.150), Vector3(0.017 * s, -0.045, 0.126), Vector3(0.036 * s, -0.040, 0.100)], [0.0025, 0.003, 0.0015], MASK.darkened(0.3), 5)
		for k in 2: # whiskers
			art.spine(Vector3(0.022 * s, -0.012 - 0.008 * k, 0.142), Vector3(s, 0.12 - 0.25 * k, 0.25), 0.055, 0.0016, MASK, PALE)
	return art


func _settle() -> void:
	_shut = 0.0
	_wait = -1.0
	_sneeze = -1.0
	_pose(0.0)


func come_out(at_once := false) -> void:
	_at = 0
	position = PLACES[0]
	position.y = Terrain.height(position.x, position.z)
	super(at_once)


func touched() -> void:
	AudioService.play("foot_grass")
	_wait = ROLLED
	if _still:
		# It is simply a ball for a while.
		_shut = 1.0
		_pose(0.0)
		await get_tree().create_timer(ROLLED).timeout
		if _still and is_instance_valid(self):
			_settle()


## It sneezes and sets off for another place to look.
func stir() -> void:
	if _still or _shut > 0.0:
		return
	AudioService.play("foot_grass")
	_sneeze = 0.0
	_at = (_at + 1) % PLACES.size()


func _process(delta: float) -> void:
	_t += delta
	if _still:
		return
	var step := 0.0
	if _wait >= 0.0:
		_shut = move_toward(_shut, 1.0, delta * 5.0)
		_wait -= delta
		if _wait < 0.0:
			_sneeze = 0.0
			_at = (_at + 1) % PLACES.size()
	elif _shut > 0.0:
		_shut = move_toward(_shut, 0.0, delta / OPENS)
	else:
		if _sneeze >= 0.0:
			_sneeze += delta
			if _sneeze > 0.9:
				_sneeze = -1.0
		var way: Vector3 = PLACES[_at] - position
		way.y = 0.0
		if way.length() > 0.05 and _sneeze < 0.0:
			rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), delta * 2.6)
			step = PACE * clampf(way.length() * 3.0, 0.3, 1.0)
			position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * minf(step * delta, way.length())
			position.y = Terrain.height(position.x, position.z)
		elif fposmod(_t, 9.0) < delta:
			_at = (_at + 1) % PLACES.size()
	_pose(step)


func _pose(step: float) -> void:
	var s := smoothstep(0.0, 1.0, _shut)
	var rock := sin(_t * 9.0) * 0.12 * s * clampf(_wait - 1.2, 0.0, 1.0)
	var waddle := sin(_t * 11.0) * (1.0 if step > 0.0 else 0.0)
	var snuffle := sin(_t * 13.0) * 0.5 * maxf(0.0, sin(_t * 1.3)) if not _still else 0.0
	var tickle := sin(clampf(_sneeze, 0.0, 0.9) / 0.9 * PI) if _sneeze >= 0.0 else 0.0
	_body.scale = Vector3(1.0 + 0.06 * s, 1.0 + 0.24 * s, 1.0 - 0.16 * s)
	_body.rotation = Vector3(0.62 * s, 0.0, rock + waddle * 0.05)
	_body.position.y = 0.15 + 0.012 * s
	_face.position = Vector3(0, 0.125 + 0.012 * s, 0.14 - 0.17 * s)
	_face.scale = Vector3.ONE * (1.0 - 0.72 * s)
	_face.rotation = Vector3(0.18 + 0.12 * snuffle - 0.5 * tickle, 0.10 * snuffle, 0.0)
	for i in _feet.size():
		var gait := sin(_t * 11.0 + (0.0 if i in [0, 3] else PI))
		_feet[i].position.z = (0.1 if i < 2 else -0.13) * (1.0 - 0.6 * s) + 0.035 * gait * absf(waddle) * (1.0 if step > 0.0 else 0.0)
		_feet[i].position.y = 0.025 + 0.055 * s + (0.018 * maxf(0.0, gait) if step > 0.0 else 0.0)
