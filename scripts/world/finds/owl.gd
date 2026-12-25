extends "res://scripts/world/finds/find.gd"
## A small owl dozes on the garden fence once the sun goes down. A touch,
## and it opens its eyes, looks all the way round behind itself and says
## hello. Then its eyes grow heavy again.

const POST := Vector3(8.0, 0.98, -4.5) # the corner of the garden fence
const LARGE := 1.45 # a picture-book owl
const AWAKE := 6.0

var _bird: Node3D
var _head: Node3D
var _lids: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _awake := -1.0
var _side := 1.0


## It is a bird of the evening: FreeTime waits for the sunset.
func for_the_evening() -> bool:
	return true


func _build() -> void:
	position = POST + Vector3(-1.0, -POST.y, 0) # where the child stands
	_bird = joint(self, Vector3(1.0, POST.y, 0))
	_bird.scale = Vector3.ONE * LARGE
	_bird.rotation.y = -0.75 # towards the lane and the child on it
	var body := joint(_bird)
	ball(body, Vector3(0, 0.17, 0), Vector3(0.135, 0.18, 0.125), "bread", 12)
	ball(body, Vector3(0, 0.155, 0.045), Vector3(0.105, 0.145, 0.095), "dough", 12)
	for row in 3:
		for k in 4 - row % 2:
			var x := (k - (3 - row % 2) * 0.5) * 0.048
			ball(body, Vector3(x, 0.10 + row * 0.05, 0.137 - absf(x) * 0.28), Vector3(0.016, 0.02, 0.006), "bread", 6)
	ball(body, Vector3(0, 0.035, -0.10), Vector3(0.06, 0.03, 0.10), "hair_brown").rotation.x = 0.5
	for s: float in [-1.0, 1.0]:
		for k in 3:
			ball(body, Vector3(0.05 * s + (k - 1) * 0.022, 0.01, 0.085), Vector3(0.011, 0.013, 0.026), "cloth_gold", 6)
	sew(body)
	for s: float in [-1.0, 1.0]:
		var wing := joint(_bird, Vector3(0.115 * s, 0.25, -0.01))
		ball(wing, Vector3(0.012 * s, -0.10, 0), Vector3(0.035, 0.135, 0.095), "hair_brown", 10)
		sew(wing)
		_wings.append(wing)
	_head = joint(_bird, Vector3(0, 0.345, 0.005))
	ball(_head, Vector3.ZERO, Vector3(0.137, 0.115, 0.122), "bread", 12)
	for s: float in [-1.0, 1.0]:
		ball(_head, Vector3(0.055 * s, 0.0, 0.082), Vector3(0.063, 0.066, 0.045), "dough", 12)
		MeshKit.cone(_head, 0.032, 0.085, Vector3(0.088 * s, 0.115, 0.01), "hair_brown", 6).rotation.z = -0.42 * s
		ball(_head, Vector3(0.053 * s, 0.006, 0.112), Vector3(0.042, 0.044, 0.02), "cloth_gold", 10)
		ball(_head, Vector3(0.053 * s, 0.006, 0.128), Vector3(0.026, 0.029, 0.009), "hair_black", 10)
		ball(_head, Vector3(0.053 * s - 0.009, 0.017, 0.137), Vector3.ONE * 0.0075, "white", 6)
	MeshKit.cone(_head, 0.017, 0.05, Vector3(0, -0.028, 0.139), "cloth_gold", 5).rotation.x = 2.7
	sew(_head)
	for s: float in [-1.0, 1.0]:
		var lid := joint(_head, Vector3(0.053 * s, 0.052, 0.112))
		ball(lid, Vector3(0, -0.044, 0.006), Vector3(0.047, 0.047, 0.026), "dough", 10)
		sew(lid)
		_lids.append(lid)
	offer(self, "Say hello to the owl", "moon", Vector2(0.75, 0.9), Vector3(1.0, POST.y + 0.33, 0), 1.9)


func _settle() -> void:
	_awake = -1.0
	_pose()


func touched() -> void:
	if _awake >= 0.0 and _awake < 3.4:
		return
	ToyPiano.play_at(self, "hoot")
	_side = -_side
	_awake = 0.0
	if _still:
		_pose()
		await get_tree().create_timer(3.0).timeout
		if is_instance_valid(self) and _still:
			_settle()


func stir() -> void:
	touched()


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	if _awake >= 0.0:
		_awake += delta
		if _awake > AWAKE:
			_awake = -1.0
	_pose()


func _pose() -> void:
	var open := 0.0
	var turn := 0.0
	var ruffle := 0.0
	if _still:
		open = 1.0 if _awake >= 0.0 else 0.0
	elif _awake >= 0.0:
		open = smoothstep(0.0, 0.3, _awake) * (1.0 - smoothstep(AWAKE - 1.1, AWAKE, _awake))
		# All the way round and back, with a look at the child in between.
		turn = PI * 1.5 * (smoothstep(0.7, 1.7, _awake) - smoothstep(2.4, 3.3, _awake)) * _side
		ruffle = sin(clampf((_awake - 3.4) / 0.7, 0.0, 1.0) * PI)
	var doze := (0.5 + 0.5 * sin(_t * 0.9)) * (1.0 - open)
	_head.rotation = Vector3(0.24 * doze, turn, 0.16 * sin(_awake * 2.2) * open if _awake > 3.4 else 0.0)
	for i in _lids.size():
		# One eye first, then the other.
		var o := clampf(open * 1.6 - (0.6 if (i == 0) == (_side > 0.0) else 0.0), 0.0, 1.0)
		_lids[i].scale = Vector3(1.0, maxf(0.04, 1.0 - 0.96 * o), 1.0)
	for i in _wings.size():
		_wings[i].rotation.z = (0.55 * ruffle + 0.12 * ruffle * sin(_t * 34.0)) * (1.0 if i else -1.0)
	_bird.scale = Vector3(1.0 + 0.012 * sin(_t * 1.8), 1.0 + 0.016 * sin(_t * 1.8), 1.0 + 0.05 * ruffle) * LARGE
