extends "res://scripts/world/finds/find.gd"
## Three frogs on the lily pads, and a fourth pad left free. Each has a note
## of its own. A touch, and it sings and hops over to the empty pad, so every
## tune comes out a little different.

const WaterRipples := preload("res://scripts/world/water_ripples.gd")
const POND := Vector3(-25.0, 0, 7.0)
const PADS := [Vector3(1.75, 0.075, 0.85), Vector3(0.55, 0.075, 1.35), Vector3(1.35, 0.075, -0.35), Vector3(-0.15, 0.075, 0.35)]
const NOTES := [60, 64, 67]
const SIZES := [1.25, 1.05, 0.86]
const HOP := 0.55

const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const BELLY := Color("f3eccb")
## Back, spots and stripe of each.
const COATS := [[Color("6fb544"), Color("3f7f34"), Color("b9dd6a")], [Color("4b9c74"), Color("2c6a53"), Color("93d3a6")], [Color("a5a845"), Color("6e7030"), Color("dcd785")]]

var _frogs: Array[Node3D] = []
var _throats: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _on := [0, 1, 2] # the pad each frog sits on
var _free := 3
var _hop := [-1.0, -1.0, -1.0]
var _from := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _sing := [-1.0, -1.0, -1.0]
var _pads: Array[Node3D] = []


func _build() -> void:
	position = POND
	for at: Vector3 in PADS:
		var pad := joint(self, at)
		Sculpt.place(pad, "lily_pad", _leaf)
		pad.rotation.y = _pads.size() * 1.9 + 0.4
		_pads.append(pad)
		WaterRipples.place(self, at - Vector3(0, 0.018, 0))
	for i in 3:
		_frog(i)
	use = _uses[0]


func _frog(i: int) -> void:
	var frog := joint(self, PADS[i])
	Sculpt.place(frog, "frog_%d" % i, _skin.bind(i))
	var throat := joint(frog, Vector3(0, 0.122, 0.112))
	Sculpt.place(throat, "frog_throat", _throat)
	_throats.append(throat)
	frog.scale = Vector3.ONE * SIZES[i]
	frog.rotation.y = [1.1, 0.6, 1.5][i]
	_frogs.append(frog)
	var hello := touchable(frog, "Sing with the frogs", "note", 4.2, sing.bind(i)) # 4.2: from the bank
	hello.set_shape(0.3, 0.8)
	hello.round_thing(Vector3(0, 0.15, 0), Vector2(0.6, 0.5))
	_uses.append(hello)


## Everything that is drawn ahead (tools/bake_sculpts.gd).
static func pieces() -> Dictionary:
	return {"frog_0": _skin.bind(0), "frog_1": _skin.bind(1), "frog_2": _skin.bind(2), "frog_throat": _throat, "lily_pad": _leaf}


static func _throat() -> Sculpt:
	var art := Sculpt.new()
	art.ball(Vector3.ZERO, Vector3(0.060, 0.046, 0.046), BELLY, 12)
	return art


## A water-lily leaf: round, with the cut that runs to its stalk, ribs, and a
## margin that turns up.
static func _leaf() -> Sculpt:
	const SPOKES := 26
	const TOP := Color("5aa544")
	const RIB := Color("9ccf6a")
	const RIM := Color("3c7f3c")
	var art := Sculpt.new()
	var edge := []
	for k in SPOKES + 1:
		var a := 0.13 + (TAU - 0.26) * k / SPOKES
		edge.append([Vector3(sin(a), 0, cos(a)), 0.355 + 0.008 * sin(a * 5.0)])
	for k in SPOKES:
		var a: Array = edge[k]
		var b: Array = edge[k + 1]
		var rib_a := TOP.lerp(RIB, 0.75 if k % 3 == 0 else 0.0)
		var rib_b := TOP.lerp(RIB, 0.75 if (k + 1) % 3 == 0 else 0.0)
		var hub := Vector3(0, 0.010, 0.0)
		var inner := [hub + a[0] * a[1] * 0.80, hub + b[0] * b[1] * 0.80]
		var outer := [a[0] * a[1] + Vector3.UP * 0.030, b[0] * b[1] + Vector3.UP * 0.030]
		var under := [a[0] * a[1] * 0.94 - Vector3.UP * 0.018, b[0] * b[1] * 0.94 - Vector3.UP * 0.018]
		art.tri([hub, inner[0], inner[1]], [Vector3.UP, Vector3.UP, Vector3.UP], [RIB, rib_a, rib_b])
		var tilt_a: Vector3 = (Vector3.UP - (a[0] as Vector3) * 0.35).normalized()
		var tilt_b: Vector3 = (Vector3.UP - (b[0] as Vector3) * 0.35).normalized()
		art.tri([inner[0], outer[0], outer[1]], [tilt_a, tilt_a, tilt_b], [rib_a, RIM, RIM])
		art.tri([inner[0], outer[1], inner[1]], [tilt_a, tilt_b, tilt_b], [rib_a, RIM, rib_b])
		art.tri([outer[0], under[0], under[1]], [a[0], a[0], b[0]], [RIM, RIM, RIM])
		art.tri([outer[0], under[1], outer[1]], [a[0], b[0], b[0]], [RIM, RIM, RIM])
	return art


static func _skin(i: int) -> Sculpt:
	var back: Color = COATS[i][0]
	var spot: Color = COATS[i][1]
	var stripe: Color = COATS[i][2]
	var art := Sculpt.new()
	var shape := Sculpt.Shape.new([[Vector3(0, 0.050, -0.140), 0.014, 0.012], [Vector3(0, 0.062, -0.120), 0.068, 0.044], [Vector3(0, 0.088, -0.065), 0.102, 0.072], [Vector3(0, 0.116, 0.0), 0.108, 0.084], [Vector3(0, 0.143, 0.055), 0.106, 0.074], [Vector3(0, 0.155, 0.105), 0.092, 0.054], [Vector3(0, 0.152, 0.142), 0.060, 0.034], [Vector3(0, 0.149, 0.158), 0.012, 0.010]])
	art.skin(shape, func(v: float, a: float) -> Color:
		var on := absf(a)
		var skin := back.lerp(stripe, (1.0 - smoothstep(0.05, 0.22, absf(on - 0.62))) * 0.8 * (1.0 - smoothstep(0.62, 0.72, v)))
		var blot := sin(v * 21.0 + i * 1.7) * sin(a * 4.0 + i * 2.1 + v * 7.0)
		skin = skin.lerp(spot, smoothstep(0.45, 0.62, blot) * 0.85)
		return skin.lerp(BELLY, smoothstep(1.72, 1.95, on)), 20, 18)
	# A wide, pleased mouth.
	var smile := []
	for k in 9:
		var a := lerpf(-1.05, 1.05, k / 8.0)
		smile.append(Vector3(sin(a) * 0.089, 0.139 + 0.020 * pow(absf(a), 2.0), 0.074 + cos(a) * 0.083))
	art.limb(smile, [0.001, 0.0035, 0.0035, 0.0035, 0.0035, 0.0035, 0.0035, 0.0035, 0.001], spot.darkened(0.35), 5, Vector3.UP, 1)
	for s: float in [-1.0, 1.0]:
		art.ball(Vector3(0.060 * s, 0.200, 0.066), Vector3(0.038, 0.038, 0.036), back, 10)
		art.ball(Vector3(0.067 * s, 0.206, 0.083), Vector3(0.029, 0.030, 0.023), Color("f2c84b"), 10)
		art.ball(Vector3(0.071 * s, 0.206, 0.101), Vector3(0.019, 0.013, 0.007), Trimmings.COAL, 8)
		art.ball(Vector3(0.071 * s - 0.006, 0.213, 0.106), Vector3.ONE * 0.0048, Color.WHITE, 6)
		art.ball(Vector3(0.020 * s, 0.176, 0.140), Vector3(0.004, 0.003, 0.003), spot.darkened(0.4), 5)
		art.ball(Vector3(0.078 * s, 0.146, 0.122), Vector3(0.014, 0.009, 0.008), Color("efa58a"), 7)
		# Folded to jump: thigh forward, shin back, a long foot.
		art.limb([Vector3(0.066 * s, 0.070, -0.095), Vector3(0.112 * s, 0.092, -0.050), Vector3(0.142 * s, 0.092, 0.012), Vector3(0.146 * s, 0.074, 0.034)], [0.030, 0.046, 0.034, 0.018], back, 8)
		art.limb([Vector3(0.148 * s, 0.078, 0.026), Vector3(0.150 * s, 0.050, -0.030), Vector3(0.136 * s, 0.026, -0.078)], [0.022, 0.027, 0.015], back.lerp(spot, 0.35), 7)
		for k in 3:
			var toe := Vector3((0.176 + 0.020 * (k - 1)) * s, 0.012, 0.030 - 0.022 * absf(k - 1.0))
			art.limb([Vector3(0.138 * s, 0.022, -0.074), Vector3((0.160 + 0.010 * (k - 1)) * s, 0.018, -0.020), toe], [0.012, 0.009, 0.006], back, 5, Vector3.UP, 2)
			art.ball(toe, Vector3(0.011, 0.008, 0.011), stripe, 5)
		art.limb([Vector3(0.076 * s, 0.105, 0.070), Vector3(0.100 * s, 0.066, 0.092), Vector3(0.084 * s, 0.020, 0.118)], [0.024, 0.020, 0.013], back, 7)
		for k in 3:
			var toe := Vector3((0.084 + 0.021 * (k - 1)) * s, 0.010, 0.150 - 0.008 * absf(k - 1.0))
			art.limb([Vector3(0.084 * s, 0.020, 0.116), toe], [0.010, 0.006], back, 5, Vector3.UP, 2)
			art.ball(toe, Vector3(0.0095, 0.007, 0.0095), stripe, 5)
	return art


func come_out(at_once := false) -> void:
	super(at_once)
	for u in _uses:
		u.enabled = true


func go_in() -> void:
	super()
	for u in _uses:
		u.enabled = false


func sing(i: int) -> void:
	ToyPiano.play_at(_frogs[i], "ribbit", 6.0, [0.84, 1.0, 1.22][i])
	ToyPiano.play_note(get_tree(), NOTES[i], "bells")
	_sing[i] = 0.0
	if _hop.any(func(h: float) -> bool: return h >= 0.0):
		return # one at a time: there is only one empty pad
	_from[i] = _frogs[i].position
	var pad: int = _on[i]
	_on[i] = _free
	_free = pad
	_hop[i] = 0.0
	if _still or not is_processing():
		_sit(i)


func stir() -> void:
	sing(randi() % _frogs.size())


func _sit(i: int) -> void:
	_hop[i] = -1.0
	_frogs[i].position = PADS[_on[i]]
	ToyPiano.play_fun(get_tree(), "plop")


func _settle() -> void:
	for i in _frogs.size():
		_hop[i] = -1.0
		_sing[i] = -1.0
		_frogs[i].position = PADS[_on[i]]
		_throats[i].scale = Vector3.ONE


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	for i in _frogs.size():
		# They breathe, and now and then one of them says something quietly.
		var full := 0.5 + 0.5 * sin(_t * 5.2 + i * 2.1)
		if _sing[i] >= 0.0:
			_sing[i] += delta
			full = 1.0 + 1.5 * sin(minf(_sing[i] / 0.9, 1.0) * PI)
			if _sing[i] > 0.9:
				_sing[i] = -1.0
		_throats[i].scale = Vector3.ONE * (0.82 + 0.3 * full)
		if _hop[i] < 0.0:
			_frogs[i].position.y = PADS[_on[i]].y + 0.006 * sin(_t * 1.7 + i)
			continue
		if _sing[i] >= 0.0 and _sing[i] < 0.28:
			continue # the note first, then the leap
		_hop[i] += delta
		var to: Vector3 = PADS[_on[i]]
		var way: Vector3 = to - (_from[i] as Vector3)
		var k := clampf(_hop[i] / HOP, 0.0, 1.0)
		_frogs[i].rotation.y = lerp_angle(_frogs[i].rotation.y, atan2(way.x, way.z), minf(1.0, delta * 14.0))
		_frogs[i].position = (_from[i] as Vector3).lerp(to, k) + Vector3.UP * sin(k * PI) * 0.52
		_frogs[i].scale = Vector3(1.0, 1.0 + 0.16 * sin(k * TAU), 1.0) * SIZES[i]
		if k >= 1.0:
			_frogs[i].scale = Vector3.ONE * SIZES[i]
			_sit(i)
	for i in _pads.size():
		_pads[i].position.y = PADS[i].y + 0.006 * sin(_t * 1.7 + i * 1.3)
