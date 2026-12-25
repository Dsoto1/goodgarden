extends "res://scripts/world/finds/find.gd"
## A row of icicles on the fishermen's net rack by the river. They ring like
## little bells, one after the other, and never twice the same way.

const RACK := Vector3(17.8, 0, -8.99)
const TURN := -0.15
const NOTES := [72, 74, 76, 79, 81]
const LONG := [0.62, 0.54, 0.46, 0.38, 0.30]
const TUNES := [[0, 1, 2, 3, 4], [4, 3, 2, 1, 0], [0, 2, 4, 2, 0], [2, 3, 4, 3, 1], [0, 0, 3, 3, 4]]
const BEAT := 0.24

var _ice: Array[Node3D] = []
var _rang := PackedFloat32Array()
var _tune: Array = []
var _next := 0
var _wait := 0.0
var _which := -1


func _build() -> void:
	position = RACK
	rotation.y = TURN
	for i in LONG.size():
		var one := joint(self, Vector3(-0.72 + i * 0.36, 1.57, 0.06))
		var tall: float = LONG[i]
		MeshKit.cone(one, 0.052, tall, Vector3(0, -tall * 0.5, 0), "glass_blue" if i % 2 else "white", 7).rotation.x = PI
		ball(one, Vector3(0, 0.0, 0), Vector3(0.075, 0.04, 0.055), "white", 8)
		for m in one.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = Style.flat(Color("cfe6f7"), {"emission_color": Color("2c4058")})
		StaticBatch.bake_accessories(one)
		_ice.append(one)
	_rang.resize(LONG.size())
	_rang.fill(9.0)
	offer(self, "Ring the icicles", "note", Vector2(1.9, 0.9), Vector3(0, 1.3, 0.06))


func _settle() -> void:
	_tune = []
	_rang.fill(9.0)
	for one in _ice:
		one.rotation = Vector3.ZERO


func touched() -> void:
	if not _tune.is_empty():
		return
	_which = (_which + 1) % TUNES.size()
	_tune = TUNES[_which]
	_next = 0
	_wait = 0.0
	if _still or not is_processing():
		_ring_quietly()


func stir() -> void:
	touched()


## The same tune, with nothing swinging.
func _ring_quietly() -> void:
	for i: int in _tune:
		ToyPiano.play_note(get_tree(), NOTES[i], "bells")
		await get_tree().create_timer(BEAT).timeout
		if not is_instance_valid(self):
			return
	_tune = []


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	if not _tune.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = BEAT
			var i: int = _tune[_next]
			ToyPiano.play_note(get_tree(), NOTES[i], "bells")
			_rang[i] = 0.0
			_next += 1
			if _next >= _tune.size():
				_tune = []
	for i in _ice.size():
		_rang[i] += delta
		var swing := 0.34 * exp(-_rang[i] * 2.0) * sin(_rang[i] * 13.0)
		_ice[i].rotation = Vector3(swing + 0.012 * sin(_t * 1.3 + i), 0, swing * 0.35)
