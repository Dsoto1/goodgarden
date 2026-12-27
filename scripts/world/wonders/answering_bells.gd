extends "res://scripts/world/wonders/wonder.gd"
## Four bells on a little stand outside the Blue Music Room. Each has a note
## of its own. Ring a few and be still for a moment, and somebody indoors plays
## the same tune back on the piano, while the bells hum along by themselves.

const Toy := preload("res://scripts/world/toy_piano.gd")
const AT := Vector3(9.75, 0, 0.45) # in the village
const NOTES := [60, 64, 67, 72] # C, E, G and the high C
const COLOURS := [Color("c5503f"), Color("ecbb4a"), Color("4f8fc4"), Color("6fae6b")]
const SIZES := [0.30, 0.27, 0.24, 0.21]
const APART := 0.235
const BEAM := 0.98
const PATIENCE := 1.7 # seconds of quiet before the answer
const BEAT := 0.46
const LONGEST := 7 # bells it remembers
const SETTLE := 3.2

var tune: Array[int] = [] # the bells rung, waiting for an answer
var answers := 0
var _bells: Array[Node3D] = []
var _rung := PackedFloat32Array([INF, INF, INF, INF]) # seconds ago
var _hard := PackedFloat32Array([0, 0, 0, 0])
var _quiet := 0.0
var _playing := -1.0
var _played := 0
var _next := 0


static func place(village: Region) -> void:
	var stand := new()
	stand.position = AT
	stand.rotation.y = -0.12
	village.add_child(stand)
	village.add_clearing(AT, Vector2(1.4, 0.8))
	MeshKit.solid(village, Vector3(1.16, 1.0, 0.24), AT + Vector3(0, 0.5, 0), -0.12)


func _init() -> void:
	name = "AnsweringBells"
	middle = Vector3(0, 0.75, 0)
	across = 0.6


func _ready() -> void:
	const Art := preload("res://scripts/world/soul/story_art.gd")
	var art := Art.new()
	for s: float in [-1.0, 1.0]:
		art.beam(Vector3(s * 0.55, 0, 0), Vector3(s * 0.50, BEAM + 0.07, 0), 0.075, 0.075, Art.WOOD, 0.4)
		art.beam(Vector3(s * 0.55, 0.05, -0.17), Vector3(s * 0.55, 0.05, 0.17), 0.07, 0.07, Art.WOOD_DARK, 0.5)
		art.beam(Vector3(s * 0.52, BEAM - 0.17, 0), Vector3(s * 0.36, BEAM, 0), 0.04, 0.04, Art.WOOD_DARK)
		art.ball(Vector3(s * 0.50, BEAM + 0.11, 0), 0.05, Art.GOLD, Vector3.ONE, 0.3, Basis.IDENTITY, 8)
	art.beam(Vector3(-0.60, BEAM + 0.03, 0), Vector3(0.60, BEAM + 0.03, 0), 0.085, 0.10, Art.WOOD, 0.9)
	art.beam(Vector3(-0.53, 0.20, 0), Vector3(0.53, 0.20, 0), 0.05, 0.05, Art.WOOD_DARK, 0.3)
	art.finish(self, "Stand").visibility_range_end = 46.0
	for i in 4:
		var bell := Node3D.new()
		bell.position = Vector3((i - 1.5) * APART, BEAM - 0.02, 0)
		add_child(bell)
		var cup := Art.new()
		cup.stick(Vector3.ZERO, Vector3(0, -0.13, 0), 0.008, Art.ROPE, 1.0, 0.0, 5)
		cup.bell(Vector3(0, -0.10, 0), SIZES[i] * 1.35, COLOURS[i])
		var mesh := cup.finish(bell, "Bell")
		mesh.visibility_range_end = 34.0
		_bells.append(bell)
	use = Plaything.new()
	use.prompt = "Ring the bells"
	use.icon = "music"
	use.action = _arrive
	add_child(use)
	use.set_shape(0.5, 1.2)
	use.tap_box(Vector3(0, 0.72, 0), Vector3(1.08, 0.62, 0.32))
	use.beside = 1.5
	use.reach = use.beside
	Zone.create(self, Vector3(0, 1, 0), Vector3(12, 3, 12)).player_entered.connect(_get_ready)
	begin()


## Everywhere in the year; they wait out the great snow of Christmas indoors
## with everybody else's things.
func at_home() -> bool:
	return not Christmas.on()


## The notes are made before the first one is rung.
func _get_ready() -> void:
	for midi: int in NOTES:
		for voice: String in ["bells", "piano"]:
			await Toy.prepare_note(get_tree(), midi, voice)
			await get_tree().process_frame # one a frame, also when they only have to be read


func stir() -> void:
	if still or _rung.count(INF) < 4:
		return
	_swing(randi() % 4, 0.35)


func _arrive() -> void:
	var i := _next # keys: from the lowest up
	var there: Variant = use.spot_on(Plane(global_basis.z.normalized(), global_position))
	if there != null:
		i = clampi(roundi(to_local(there).x / APART + 1.5), 0, 3)
	ring(i)


func ring(i: int) -> void:
	_playing = -1.0 # they listen to the child first
	_next = (i + 1) % 4
	_quiet = 0.0
	tune.append(i)
	if tune.size() > LONGEST:
		tune.pop_front()
	Toy.play_note(get_tree(), NOTES[i], "bells")
	_swing(i, 1.0)
	set_process(true)


func _swing(i: int, hard: float) -> void:
	_rung[i] = 0.0
	_hard[i] = hard
	set_process(true)


func step(dt: float) -> void:
	for i in 4:
		_rung[i] = _rung[i] + dt if _rung[i] + dt < SETTLE else INF
	if tune.is_empty():
		return
	if _playing < 0.0:
		_quiet += dt
		if _quiet >= PATIENCE:
			_playing = 0.0
			_played = 0
			notice(to_global(Vector3(2.0, 1.3, -1.5)), BEAT * tune.size() + 1.0) # the window
		return
	_playing += dt
	if _played < tune.size() and _playing >= _played * BEAT:
		var i := tune[_played]
		_played += 1
		Toy.note_at(self, NOTES[i], "piano", Vector3(2.9, 1.2, -1.2), 7.0)
		_swing(i, 0.3)
	elif _played == tune.size():
		tune.clear()
		_playing = -1.0
		answers += 1


func pose() -> void:
	for i in 4:
		var t := _rung[i]
		_bells[i].rotation.x = 0.0 if is_inf(t) or still else 0.62 * _hard[i] * sin(t * (8.6 + i * 0.7)) * exp(-t * 1.5)


func asleep() -> bool:
	return tune.is_empty() and _rung.count(INF) == 4


func settle() -> void:
	super()
	tune.clear()
	_playing = -1.0
	_rung.fill(INF)
	pose()
