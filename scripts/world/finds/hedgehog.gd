extends "res://scripts/world/finds/find.gd"
## A hedgehog snuffles about beside the path. A touch, and it rolls up tight.
## After a while the nose comes out, then the rest of it, and off it goes to
## look somewhere else.

const PLACES := [Vector3(-12.6, 0, 7.7), Vector3(-11.3, 0, 8.6), Vector3(-13.9, 0, 8.7)]
const ROLLED := 2.6 # seconds it stays shut
const OPENS := 1.1
const PACE := 0.42 # metres a second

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
	ball(_body, Vector3(0, 0, -0.03), Vector3(0.165, 0.135, 0.215), "hair_dark", 12)
	# Spines in rings, all leaning back.
	for ring in 7:
		var along := lerpf(0.13, -0.23, ring / 6.0)
		var girth := sqrt(maxf(0.05, 1.0 - pow((along + 0.03) / 0.235, 2.0)))
		var count := 7 + ring % 2
		for k in count:
			var a := lerpf(-1.75, 1.75, (k + 0.5 * (ring % 2)) / (count - 0.5))
			var out := Vector3(sin(a), cos(a), 0)
			var root := Vector3(out.x * 0.155 * girth, out.y * 0.125 * girth, along)
			var lean := (out + Vector3(0, 0.1, -0.95)).normalized()
			var spine := MeshKit.cone(_body, 0.017, 0.12, root + lean * 0.035, "bread" if (ring + k) % 3 else "cloth_cream", 5)
			spine.quaternion = Quaternion(Vector3.UP, lean)
	sew(_body)
	_face = joint(self, Vector3(0, 0.125, 0.14))
	ball(_face, Vector3(0, 0.005, 0.0), Vector3(0.105, 0.09, 0.085), "dough")
	ball(_face, Vector3(0, -0.022, 0.085), Vector3(0.05, 0.042, 0.085), "dough")
	ball(_face, Vector3(0, -0.008, 0.172), Vector3(0.024, 0.021, 0.019), "hair_black", 8)
	for s: float in [-1.0, 1.0]:
		ball(_face, Vector3(0.055 * s, 0.025, 0.066), Vector3(0.0175, 0.021, 0.014), "hair_black", 8)
		ball(_face, Vector3(0.057 * s - 0.004, 0.033, 0.079), Vector3.ONE * 0.0056, "white", 6)
		ball(_face, Vector3(0.082 * s, 0.062, -0.015), Vector3(0.032, 0.035, 0.016), "bread", 8)
		ball(_face, Vector3(0.062 * s, -0.016, 0.071), Vector3(0.02, 0.012, 0.009), "cheek", 6)
	sew(_face)
	for i in 4:
		var foot := joint(self, Vector3(0.085 * (1 if i % 2 else -1), 0.025, 0.1 if i < 2 else -0.13))
		ball(foot, Vector3(0, 0, 0.014), Vector3(0.034, 0.024, 0.05), "dough", 8)
		sew(foot)
		_feet.append(foot)
	offer(self, "Say hello to the hedgehog", "wonder", Vector2(0.62, 0.5), Vector3(0, 0.2, 0))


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
	_body.rotation = Vector3(-0.35 * s, 0.0, rock + waddle * 0.05)
	_body.position.y = 0.15 + 0.012 * s
	_face.position = Vector3(0, 0.125 + 0.012 * s, 0.14 - 0.17 * s)
	_face.scale = Vector3.ONE * (1.0 - 0.72 * s)
	_face.rotation = Vector3(0.18 + 0.12 * snuffle - 0.5 * tickle, 0.10 * snuffle, 0.0)
	for i in _feet.size():
		var gait := sin(_t * 11.0 + (0.0 if i in [0, 3] else PI))
		_feet[i].position.z = (0.1 if i < 2 else -0.13) * (1.0 - 0.6 * s) + 0.035 * gait * absf(waddle) * (1.0 if step > 0.0 else 0.0)
		_feet[i].position.y = 0.025 + 0.055 * s + (0.018 * maxf(0.0, gait) if step > 0.0 else 0.0)
