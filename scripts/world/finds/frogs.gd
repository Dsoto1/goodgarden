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
		MeshKit.cylinder(pad, 0.36, 0.34, 0.035, Vector3.ZERO, "pine", 14)
		MeshKit.cylinder(pad, 0.30, 0.30, 0.012, Vector3(0, 0.022, 0), "leaf", 14)
		sew(pad)
		_pads.append(pad)
		WaterRipples.place(self, at - Vector3(0, 0.018, 0))
	for i in 3:
		_frog(i)
	use = _uses[0]


func _frog(i: int) -> void:
	var frog := joint(self, PADS[i])
	var skin: String = ["leaf_light", "cloth_green", "leaf"][i]
	ball(frog, Vector3(0, 0.105, 0), Vector3(0.115, 0.095, 0.13), skin)
	ball(frog, Vector3(0, 0.155, 0.075), Vector3(0.105, 0.068, 0.08), skin)
	ball(frog, Vector3(0, 0.095, 0.05), Vector3(0.093, 0.075, 0.1), "cloth_cream")
	for s: float in [-1.0, 1.0]:
		ball(frog, Vector3(0.062 * s, 0.215, 0.07), Vector3(0.037, 0.039, 0.035), skin, 8)
		ball(frog, Vector3(0.066 * s, 0.22, 0.094), Vector3(0.026, 0.028, 0.017), "white", 8)
		ball(frog, Vector3(0.067 * s, 0.219, 0.108), Vector3(0.0125, 0.019, 0.007), "hair_black", 8)
		ball(frog, Vector3(0.112 * s, 0.06, -0.045), Vector3(0.052, 0.062, 0.098), skin, 8).rotation.y = -0.5 * s
		ball(frog, Vector3(0.128 * s, 0.022, 0.03), Vector3(0.05, 0.017, 0.062), skin, 8).rotation.y = 0.6 * s
		ball(frog, Vector3(0.072 * s, 0.055, 0.108), Vector3(0.022, 0.055, 0.024), skin, 8)
		ball(frog, Vector3(0.079 * s, 0.018, 0.13), Vector3(0.034, 0.012, 0.035), skin, 8)
		ball(frog, Vector3(0.07 * s, 0.147, 0.137), Vector3(0.016, 0.009, 0.008), "cheek", 6)
	sew(frog)
	var throat := joint(frog, Vector3(0, 0.115, 0.115))
	ball(throat, Vector3.ZERO, Vector3(0.062, 0.052, 0.052), "cloth_cream")
	sew(throat)
	_throats.append(throat)
	frog.scale = Vector3.ONE * SIZES[i]
	frog.rotation.y = [1.1, 0.6, 1.5][i]
	_frogs.append(frog)
	var hello := touchable(frog, "Sing with the frogs", "note", 4.2, sing.bind(i)) # 4.2: from the bank
	hello.set_shape(0.3, 0.8)
	hello.round_thing(Vector3(0, 0.15, 0), Vector2(0.6, 0.5))
	_uses.append(hello)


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
