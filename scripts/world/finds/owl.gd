extends "res://scripts/world/finds/find.gd"
## A small owl dozes on the garden fence once the sun goes down. A touch,
## and it opens its eyes, looks all the way round behind itself and says
## hello. Then its eyes grow heavy again.

const POST := Vector3(8.0, 0.98, -4.5) # the corner of the garden fence
const LARGE := 1.45 # a picture-book owl
const AWAKE := 6.0
const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const BROWN := Color("a06a3a")
const DARK := Color("5f3b26")
const WARM := Color("c78a4c")
const FAWN := Color("d9ab74")
const CREAM := Color("f3e2c0")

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
	Sculpt.place(joint(_bird), "owl_body", _body)
	for s: float in [-1.0, 1.0]:
		var wing := joint(_bird, Vector3(0.115 * s, 0.25, -0.01))
		Sculpt.place(wing, "owl_wing_%d" % s, _wing.bind(s))
		_wings.append(wing)
	_head = joint(_bird, Vector3(0, 0.345, 0.005))
	Sculpt.place(_head, "owl_face", _face)
	for s: float in [-1.0, 1.0]:
		var lid := joint(_head, Vector3(0.053 * s, 0.052, 0.112))
		Sculpt.place(lid, "owl_lid", _lid)
		_lids.append(lid)
	offer(self, "Say hello to the owl", "moon", Vector2(0.75, 0.9), Vector3(1.0, POST.y + 0.33, 0), 1.9)


## Everything that is drawn ahead (tools/bake_sculpts.gd).
static func pieces() -> Dictionary:
	return {"owl_body": _body, "owl_wing_-1": _wing.bind(-1.0), "owl_wing_1": _wing.bind(1.0), "owl_face": _face, "owl_lid": _lid}


static func _lid() -> Sculpt:
	var art := Sculpt.new()
	art.ball(Vector3(0, -0.044, 0.006), Vector3(0.047, 0.047, 0.026), FAWN, 12)
	art.limb([Vector3(-0.036, -0.066, 0.024), Vector3(0, -0.076, 0.030), Vector3(0.036, -0.066, 0.024)], [0.003, 0.004, 0.003], DARK, 5, Vector3.BACK)
	return art


## Pear-shaped, cream in front with a bar on every feather, brown behind.
static func _body() -> Sculpt:
	var art := Sculpt.new()
	var shape := Sculpt.Shape.new([[Vector3(0, 0.004, 0), 0.02, 0.02], [Vector3(0, 0.025, 0), 0.082, 0.075], [Vector3(0, 0.09, 0.004), 0.122, 0.112], [Vector3(0, 0.16, 0.004), 0.136, 0.126], [Vector3(0, 0.23, 0), 0.128, 0.118], [Vector3(0, 0.30, 0), 0.104, 0.098], [Vector3(0, 0.35, 0), 0.06, 0.06]], Vector3.BACK)
	art.skin(shape, func(v: float, a: float) -> Color: return CREAM.darkened(0.08 * v) if absf(a) < 1.05 else BROWN, 12, 18)
	for row in 7: # each lies over the one below it
		var v := 0.20 + row * 0.095
		for k in 7 - row % 2:
			var a := (k - (6 - row % 2) / 2.0) * 0.30
			art.feather(shape.at(v, a), shape.out(v, a), Vector3.DOWN, 0.058, 0.046, CREAM, WARM if row % 2 else BROWN, 0.10)
		for k in 8:
			var a := PI + (k - 3.5 + 0.5 * (row % 2)) * 0.40
			art.feather(shape.at(v, a), shape.out(v, a), Vector3.DOWN, 0.07, 0.06, BROWN if (k + row) % 3 else DARK, WARM, 0.12)
	for k in 5: # the tail, over the edge of the post
		art.feather(Vector3((k - 2) * 0.022, 0.075, -0.085 - 0.006 * absf(k - 2.0)), Vector3(0, 0.5, -1).normalized(), Vector3((k - 2) * 0.12, -1, -0.62), 0.17, 0.045, DARK if k % 2 else BROWN, FAWN, 0.02)
	for s: float in [-1.0, 1.0]:
		art.ball(Vector3(0.052 * s, 0.028, 0.055), Vector3(0.034, 0.03, 0.036), CREAM, 8)
		for k in 3:
			var toe := Vector3(0.052 * s + (k - 1) * 0.026, 0.012, 0.09 - 0.006 * absf(k - 1.0))
			art.limb([Vector3(0.052 * s + (k - 1) * 0.012, 0.018, 0.06), toe, toe + Vector3(0, -0.006, 0.016)], [0.010, 0.0115, 0.007], Color("e0a93c"), 6)
			art.spine(toe + Vector3(0, 0, 0.018), Vector3(0, -0.6, 1), 0.017, 0.005, DARK, DARK)
	return art


## Small feathers at the shoulder and long ones down to the tail.
static func _wing(s: float) -> Sculpt:
	var art := Sculpt.new()
	art.ball(Vector3(0.010 * s, -0.09, 0), Vector3(0.032, 0.125, 0.092), DARK, 12)
	var out := Vector3(s, 0, 0)
	for k in 5: # flight feathers
		var z := 0.045 - k * 0.030
		art.feather(Vector3(0.036 * s, -0.105 - 0.008 * k, z), (out + Vector3(0, 0, 0.35 - 0.2 * k)).normalized(), Vector3(0, -1, -0.30 - 0.05 * k), 0.135 - 0.006 * absf(k - 2.0), 0.044, BROWN if k % 2 else DARK, FAWN, 0.01)
	for row in 3:
		for k in 5 - row:
			var z := (k - (4 - row) / 2.0) * 0.036
			var from := (out + Vector3(0, 0.1 + 0.25 * row, z * 6.0)).normalized()
			art.feather(Vector3((0.041 - 0.006 * absf(z * 20.0)) * s, -0.085 + 0.038 * row, z), from, Vector3(0, -1, -0.18), 0.066, 0.046, WARM if (k + row) % 2 else BROWN, CREAM, 0.05)
	return art


static func _face() -> Sculpt:
	var art := Sculpt.new()
	var shape := Sculpt.Shape.new([[Vector3(0, -0.098, 0), 0.03, 0.03], [Vector3(0, -0.075, 0.002), 0.10, 0.09], [Vector3(0, -0.02, 0.002), 0.142, 0.122], [Vector3(0, 0.04, 0), 0.136, 0.117], [Vector3(0, 0.09, -0.004), 0.095, 0.085], [Vector3(0, 0.112, -0.006), 0.02, 0.02]], Vector3.BACK)
	art.skin(shape, func(v: float, a: float) -> Color: return FAWN if absf(a) < 0.5 and v > 0.5 else BROWN, 12, 18)
	for row in 4:
		for k in 9:
			var a := PI + (k - 4 + 0.5 * (row % 2)) * 0.42
			var v := 0.30 + row * 0.16
			art.feather(shape.at(v, a), shape.out(v, a), Vector3.DOWN, 0.055, 0.056, BROWN if (k + row) % 2 else WARM, FAWN, 0.08)
	for s: float in [-1.0, 1.0]:
		var eye := Vector3(0.054 * s, 0.002, 0.092)
		art.ball(eye, Vector3(0.064, 0.068, 0.034), CREAM, 14)
		for k in 16: # the ruff round each eye
			var turn := TAU * k / 16.0
			var way := Vector3(sin(turn), cos(turn), 0)
			if way.x * s < -0.75:
				continue # the two meet at the beak
			art.feather(eye + way * 0.046 + Vector3(0, 0, 0.012), (Vector3.BACK + way * 0.35).normalized(), way - Vector3(0, 0, 0.5), 0.036, 0.026, FAWN, DARK, 0.0)
		art.ball(Vector3(0.053 * s, 0.006, 0.114), Vector3(0.042, 0.044, 0.02), Color("efb02f"), 14)
		art.ball(Vector3(0.053 * s, 0.006, 0.129), Vector3(0.027, 0.030, 0.009), Trimmings.COAL, 12)
		art.ball(Vector3(0.053 * s - 0.009, 0.018, 0.137), Vector3.ONE * 0.008, Color.WHITE, 6)
		art.ball(Vector3(0.053 * s + 0.010, -0.006, 0.137), Vector3.ONE * 0.004, Color.WHITE, 5)
		for k in 3: # the tufts
			art.feather(Vector3((0.062 + 0.014 * k) * s, 0.078 - 0.010 * k, 0.026 - 0.012 * k), Vector3(0.12 * s, 0.25, 1).normalized(), Vector3((0.45 + 0.14 * k) * s, 1, -0.18), 0.098 - 0.016 * k, 0.036, DARK if k % 2 == 0 else BROWN, WARM, 0.0)
			art.feather(Vector3((0.062 + 0.014 * k) * s, 0.078 - 0.010 * k, 0.018 - 0.012 * k), Vector3(-0.12 * s, 0.25, -1).normalized(), Vector3((0.45 + 0.14 * k) * s, 1, -0.18), 0.094 - 0.016 * k, 0.036, DARK, BROWN, 0.0)
		art.feather(Vector3(0.012 * s, 0.028, 0.118), Vector3(0, 0.3, 1).normalized(), Vector3(0.75 * s, 1, 0), 0.07, 0.028, CREAM, FAWN, 0.0) # brows
	art.limb([Vector3(0, -0.004, 0.118), Vector3(0, -0.022, 0.146), Vector3(0, -0.044, 0.150), Vector3(0, -0.058, 0.141)], [0.012, 0.0155, 0.010, 0.001], Color("e0a93c"), 8, Vector3.RIGHT)
	return art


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
