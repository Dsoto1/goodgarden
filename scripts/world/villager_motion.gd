extends RefCounted
## A neighbour's physical voice. The same person keeps their cadence at work,
## at home and at the festival. No timers, tweens or extra skeletons.
const Hands := preload("res://scripts/world/work_poses.gd")

## Gesture, tempo, habitual head tilt, stride length, expression at rest.
## A longer stride takes fewer steps to cover the same patch of ground.
const MANNERS := {
	"miriam": ["petal", 0.92, 0.065, 0.96, "gentle"],
	"tobias": ["loaf", 1.12, -0.035, 1.06, "smile"],
	"ruth": ["heart", 0.83, -0.095, 0.94, "gentle"],
	"amos": ["measure", 0.96, 0.028, 1.08, "smile"],
	"greta": ["flourish", 1.16, -0.064, 0.91, "smile"],
	"elias": ["bow", 0.75, 0.038, 0.92, "gentle"],
	"mara": ["salute", 1.08, -0.027, 1.1, "smile"],
	"finn": ["catch", 0.94, 0.084, 1.02, "smile"],
	"hannah": ["welcome", 1.04, 0.044, 1.03, "smile"],
	"silas": ["listen", 0.79, -0.054, 0.98, "gentle"],
	"sam": ["draw", 1.02, 0.076, 0.97, "smile"],
	"pip": ["glasses", 1.19, -0.055, 0.93, "smile"],
	"rosie": ["flutter", 1.23, 0.099, 0.9, "smile"],
	"tom": ["cap", 1.14, -0.091, 0.96, "gentle"],
}
## The smaller parts share a gesture, with their own timing and posture.
const COMPANY := {
	"market_basket": "petal", "market_joiner": "measure", "market_runner": "flutter",
	"market_granny": "glasses", "market_scout": "cap", "woodcutter": "measure",
	"drover": "welcome", "duck_feeder": "flutter", "pedlar": "flourish",
	"pilgrim": "bow", "herder": "listen", "keeper": "salute",
	"deckhand": "salute", "rigger": "catch", "copyist": "glasses", "novice": "bow",
	"cantor": "heart", "fieldhand": "welcome",
}

var person: String
var sign: String
var tempo: float
var stride: float
var rest: String
var _tilt: float
var _offset: float
var _hello := -1.0
var _beat := 0.0
var _greeting := 0.0
var _emphasis := 0.0
var _fidget := 0.0
var nod := 0.0
var tilt := 0.0
var lean := 0.0
var lift := 0.0
var smile := 0.0
var squint := 0.0
var brow := 0.0


func _init(id: String) -> void:
	person = id
	_offset = float(id.hash() % 101) / 101.0
	var manner: Array = MANNERS.get(id, [])
	if manner.is_empty():
		sign = COMPANY.get(id, "welcome")
		tempo = 0.84 + 0.31 * _offset
		stride = 0.9 + _offset * 0.16
		_tilt = (_offset - 0.5) * 0.15
		rest = "gentle" if sign in ["bow", "heart", "listen"] else "smile"
	else:
		sign = manner[0]
		tempo = manner[1]
		_tilt = manner[2]
		stride = manner[3]
		rest = manner[4]


func greet() -> void:
	_hello = 0.0


## The gardener tries the grown-up's sign on their own, smaller skeleton.
## Look up first, trace the gesture, then dip the head with a grin.
func answer(delta: float) -> bool:
	_hello += delta
	var t := _hello * clampf(tempo, 0.95, 1.14)
	if t >= 1.4:
		return false
	var ready := smoothstep(0.0, 0.20, t)
	var grin := smoothstep(0.23, 0.61, t) * (1.0 - smoothstep(0.91, 1.4, t))
	var dip := sin(PI * smoothstep(0.52, 1.17, t))
	_emphasis = smoothstep(0.06, 0.46, t) * (1.0 - smoothstep(0.89, 1.34, t))
	_beat = sin((t - 0.42) * (14.0 if sign == "flutter" else 7.0))
	brow = 12.0 * ready * (1.0 - smoothstep(0.22, 0.65, t))
	smile = 0.6 * grin
	squint = 0.46 * dip
	lean = -dip * (0.20 if sign in ["bow", "heart"] else 0.075)
	tilt = -_tilt * _emphasis * 1.8
	nod = ready * (1.0 - smoothstep(0.24, 0.49, t)) * 0.13 - dip * 0.23
	return true


func step(delta: float, t: float, walk: float, speech: float, gesture: float, still: bool, idle: bool) -> void:
	if still or speech > 0.0:
		_hello = -1.0
	_greeting = 0.0
	if _hello >= 0.0:
		_hello += delta
		var u := _hello * clampf(tempo, 0.94, 1.17)
		_greeting = smoothstep(0, 0.38, u) * (1.0 - smoothstep(0.97, 1.5, u))
		if u >= 1.5:
			_hello = -1.0
	var clock := t * tempo + _offset * 9.2
	# A small, occasional habit when waiting. No flourishes while carrying
	# tools or listening. Offsetting the clock avoids a synchronised crowd.
	var cycle := fmod(clock, 9.6)
	var habit := smoothstep(6.2, 6.86, cycle) * (1.0 - smoothstep(7.12, 7.95, cycle))
	var wanted := habit if idle and speech <= 0 and _greeting == 0.0 and gesture == 0 else 0.0
	_fidget = 0.0 if still else move_toward(_fidget, wanted, delta * 3.8)
	_emphasis = 0.0 if still else maxf(maxf(gesture, _greeting), 0.48 * _fidget)
	_beat = sin(clock * 6.2)
	var motion := 0.0 if still else 1.0
	var head := (1.0 - walk) * motion
	var dip := 0.17 if sign in ["heart", "bow", "listen"] else 0.065
	nod = -dip * _emphasis + head * (speech * _beat * 0.067 + 0.022 * sin(clock * 1.23))
	tilt = _tilt * (head + _emphasis * 1.45) + 0.022 * sin(clock * 1.67) * head
	lean = -_emphasis * (0.175 if sign == "bow" else 0.055)
	lift = 0.0
	if sign in ["loaf", "welcome", "flutter", "glasses", "cap"]:
		lift = (0.5 + 0.5 * _beat) * _emphasis * (0.032 if sign == "flutter" else 0.018)
		nod += _emphasis * 0.11
	smile = 0.53 * _greeting
	# A quiet nod, a sidelong grin or a full crinkle of the eyes.
	# Let the child still see Miriam's eyes as she turns to them.
	var crinkle := 0.14
	if sign in ["bow", "heart", "listen"]:
		crinkle = 0.25
	elif sign in ["loaf", "flutter", "welcome"]:
		crinkle = 0.39
	elif rest == "gentle":
		crinkle = 0.05
	squint = crinkle * _greeting + 0.075 * _fidget
	brow = 8.0 * _greeting + 3.4 * speech * _beat * motion


## The hands follow arcs in front of the body. Solve the elbow from each
## person's actual bones, keeping the flower, basket or tool arm available.
func pose(model: CharacterModel, occupied: bool) -> void:
	var weight := _emphasis
	if weight <= 0.001:
		return
	var side := -1.0 if occupied else 1.0
	var beat := _beat * 0.055
	var main := Vector3.ZERO
	var other := Vector3.ZERO
	match sign:
		"petal": # Miriam opens her free hand, like a flower unfolding.
			main = Vector3(0.33 + 0.16 * weight, 1.2 + beat, -0.275)
		"loaf": # Tobias cups both hands around the warm loaf.
			main = Vector3(0.15, 1.06 + beat, -0.385)
			other = main
		"heart":
			main = Vector3(0.035, 1.205 + beat * 0.25, -0.225)
		"measure": # Two marks on the same level, a careful distance apart.
			main = Vector3(0.32 + beat, 1.175, -0.34)
			other = Vector3(0.16, 1.175, -0.34)
		"flourish":
			main = Vector3(0.46 + beat, 1.32 + beat * 1.6, -0.29)
			other = Vector3(0.26, 0.92, -0.085)
		"bow":
			main = Vector3(0.033, 1.075, -0.235)
			other = Vector3(0.064, 1.015, -0.235)
		"salute":
			main = Vector3(0.195 + beat * 0.22, 1.635, -0.225)
		"catch": # Finn's fish grows a little with each telling.
			main = Vector3(0.25 + 0.26 * weight + beat, 1.195, -0.31)
			other = main
		"welcome":
			main = Vector3(0.52, 1.235 + beat, -0.28)
			other = Vector3(0.49, 1.29 - beat, -0.26)
		"listen":
			main = Vector3(0.254, 1.485 + beat * 0.4, -0.12)
		"draw":
			main = Vector3(0.115 + beat * 1.75, 1.19 + beat, -0.36)
			other = Vector3(0.135, 1.08, -0.33)
		"glasses":
			main = Vector3(0.155 + beat * 0.15, 1.55 + beat * 0.35, -0.23)
		"flutter":
			main = Vector3(0.385 + beat * 1.4, 1.52 + beat, -0.16)
			other = Vector3(0.36 - beat, 1.45 - beat, -0.24)
		"cap":
			main = Vector3(0.131 + beat * 0.32, 1.695, -0.22)
	if model._height < 0.92:
		main.y *= 0.91
		other.y *= 0.91
	main.x *= side
	Hands.reach(model, side > 0, main * model._height, weight)
	if not occupied and other != Vector3.ZERO:
		other.x *= -side
		Hands.reach(model, side < 0, other * model._height, weight)
