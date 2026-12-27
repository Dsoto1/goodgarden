class_name ToyPiano
extends RefCounted
## The sound of the children's keyboard and the floor piano: notes are made
## in code (no recordings), in two voices, "piano" (a bright, quickly fading
## tone) and "bells" (a pure ring that lasts), plus a few fun sounds: a drum,
## a clap and a whistle, and the animals' own voices from AudioService.
## Every one a child can play is kept ready made (tools/bake_sounds.tscn).
## Songs are traditional tunes and original village melodies, given as note numbers (MIDI).

const RATE := 22050
## Samples made per frame while preparing a note ahead of time.
const PREPARE_CHUNK := 2500
const SONGS := {
	"Twinkle, Twinkle": [60, 60, 67, 67, 69, 69, 67, 65, 65, 64, 64, 62, 62, 60],
	"Mary Had a Little Lamb": [64, 62, 60, 62, 64, 64, 64, 62, 62, 62, 64, 67, 67],
	"Frère Jacques": [60, 62, 64, 60, 60, 62, 64, 60, 64, 65, 67, 64, 65, 67],
	"Hot Cross Buns": [64, 62, 60, 64, 62, 60, 60, 60, 60, 60, 62, 62, 62, 62, 64, 62, 60],
	"Row Your Boat": [60,60,60,62,64,64,62,64,65,67,72,72,72,67,67,67,64,64,64,60,60,60,67,65,64,62,60],
	"Ode to Joy": [64,64,65,67,67,65,64,62,60,60,62,64,64,62,62],
	"London Bridge": [67,69,67,65,64,65,67,62,64,65,64,65,67,67,69,67,65,64,65,67,62,67,64,60],
	"Jingle Bells": [64,64,64,64,64,64,64,67,60,62,64,65,65,65,65,65,64,64,64,64,62,62,64,62,67],
	"Bluebird’s Hello": [67,72,71,67,64,67,65,62,64,67,72,67,64,62,60],
	"The Lamb’s Waltz": [60,64,67,62,65,69,64,67,72,71,69,67,65,62,60],
	"Chapel Chimes": [72,67,64,60,65,69,67,64,62,67,71,72],
	"Festival March": [60,64,67,65,69,71,72,72,67,69,67,64,60,62,64,65,67,71,72],
}
const SONG_ART := ["wonder", "sheep", "moon", "bun", "boat", "sun", "bridge", "bells", "bird", "waltz", "chapel", "flag"]
## Half-beats for Listen only. The child can take as long as they want.
const RHYTHMS := {
	"Twinkle, Twinkle": "22222242222224",
	"Mary Had a Little Lamb": "2222224224224",
	"Frère Jacques": "22222222224224",
	"Hot Cross Buns": "22422411111111224",
	"Row Your Boat": "332132133111111111111213213",
	"Ode to Joy": "222222222222314",
	"London Bridge": "312222422422431222242244",
	"Jingle Bells": "2242242222611112222112244",
	"Bluebird’s Hello": "132213221322224",
	"The Lamb’s Waltz": "222222222222224",
	"Chapel Chimes": "222422242224",
	"Festival March": "2222114221122222114",
}
const SONG_FACT := "music.songs."


static func learned(index: int) -> bool:
	return WorldState.get_fact(SONG_FACT + str(index), false) == true


static func available() -> int:
	var n := 4
	for i in SONGS.size():
		if i < n and learned(i):
			n += 1
	return mini(SONGS.size(), n)


## The note names a child sees on the keys (C major, from middle C).
const NAMES := {60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B", 72: "C"}
## Each white key's colour, like a toy rainbow keyboard.
const KEY_COLORS := {60: Color("f28b82"), 62: Color("fbbc6a"), 64: Color("fde68a"), 65: Color("a8e6a3"), 67: Color("8fd3f4"), 69: Color("a8b8f8"), 71: Color("d7a6f2"), 72: Color("f28b82")}

## The fun sounds made here, and how long each one lasts.
const FUN := {"drum": 0.5, "clap": 0.25, "whistle": 0.7, "giggle": 0.8, "plop": 0.3, "splash": 0.7, "ribbit": 0.42, "hoot": 1.5}
## So many notes can ring at once: a child drums with both hands.
const VOICES := 16

const KEYS := preload("res://assets/instruments/keys.res")
static var _cache := {}
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0


## Plays note `midi` in `voice` ("piano" or "bells").
static func play_note(tree: SceneTree, midi: int, voice := "piano", bus := "Effects") -> void:
	_play(tree, _note(midi, voice), 0.0 if voice == "piano" else -6.0, bus)


## A note from somewhere in the garden: a piano behind a window.
static func note_at(where: Node3D, midi: int, voice: String, at := Vector3.ZERO, unit_size := 6.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _note(midi, voice)
	p.bus = "Effects"
	p.unit_size = unit_size
	p.position = at
	where.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A family can turn down footsteps, chimes and background music and
## still play both keyboards. Keep the animal buttons on the same voices.
static func play_key(tree: SceneTree, midi: int, voice := "piano") -> void:
	play_note(tree, midi, voice, AudioService.INSTRUMENTS)


static func play_pad(tree: SceneTree, sound: String) -> void:
	if FUN.has(sound):
		_play(tree, _fun(sound), -6.0, AudioService.INSTRUMENTS)
	else:
		_play(tree, AudioService.world_stream(sound), 0.0, AudioService.INSTRUMENTS)


## Plays one of the fun sounds: "drum", "clap", "whistle", or an animal
## ("dog", "meow", "sheep", "cow", "hens", "pig").
static func play_fun(tree: SceneTree, sound: String) -> void:
	if FUN.has(sound):
		_play(tree, _fun(sound))
	else:
		AudioService.play(sound)


## Plays a fun sound from a spot in the world (a giggle from a hiding place).
static func play_at(where: Node3D, sound: String, unit_size := 6.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _fun(sound)
	p.pitch_scale = pitch
	p.bus = "Effects"
	p.unit_size = unit_size
	where.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Both keyboards use the same ready voices, even when the garden changes.
static func prepare_players(tree: SceneTree) -> void:
	if _players.is_empty() or not is_instance_valid(_players[0]):
		_players.clear()
		for i in VOICES:
			var p := AudioStreamPlayer.new()
			p.bus = "Effects"
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			tree.root.add_child(p)
			_players.append(p)


static func _play(tree: SceneTree, stream: AudioStream, level := -6.0, bus := "Effects") -> void:
	prepare_players(tree)
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.bus = bus
	p.volume_db = level
	p.play(AudioService.ready_at(stream))


## The score uses just 23 notes. Load their small renders once. Building
## hundreds of chunks across hundreds of frames can delay the first tune
## for a long time on a tablet. Other keyboard notes still use the synth.
static func _load_note(key: String) -> bool:
	if _cache.has(key):
		return true
	if KEYS.has_meta(key):
		_cache[key] = KEYS.get_meta(key)
		return true
	var path := "res://assets/instruments/" + key + ".ogg"
	if not ResourceLoader.exists(path):
		return false
	var sample := load(path) as AudioStreamOggVorbis
	if sample == null:
		return false
	_cache[key] = sample
	return true


static func _note(midi: int, voice: String) -> AudioStream:
	var key := "%s%d" % [voice, midi]
	if _load_note(key):
		return _cache[key]
	var data := PackedByteArray()
	data.resize(_note_length(voice) * 2)
	_fill(data, midi, voice, 0, _note_length(voice))
	return _store(key, data)


## True once note `midi` in `voice` is made and ready to play at once.
static func has_note(midi: int, voice: String) -> bool:
	return _cache.has("%s%d" % [voice, midi])


## Makes a note a little at a time (a few thousand samples a frame), so a
## slow tablet never stalls while a tune or the keyboard gets ready.
static func prepare_note(tree: SceneTree, midi: int, voice: String) -> void:
	var key := "%s%d" % [voice, midi]
	if _load_note(key):
		return
	var n := _note_length(voice)
	var data := PackedByteArray()
	data.resize(n * 2)
	var from := 0
	while from < n:
		var to := mini(from + PREPARE_CHUNK, n)
		_fill(data, midi, voice, from, to)
		from = to
		await tree.process_frame
	if not _cache.has(key):
		_store(key, data)


static func _note_length(voice: String) -> int:
	return int(RATE * (1.4 if voice == "piano" else 2.2))


static func _fill(data: PackedByteArray, midi: int, voice: String, from: int, to: int) -> void:
	var freq := 440.0 * pow(2.0, (midi - 69) / 12.0)
	for i in range(from, to):
		var t := float(i) / RATE
		var v := 0.0
		if voice == "piano":
			var env := minf(t * 200.0, 1.0) * exp(-t * 3.2)
			v = (sin(TAU * freq * t) + 0.45 * sin(TAU * freq * 2.0 * t) * exp(-t * 4.0) + 0.2 * sin(TAU * freq * 3.0 * t) * exp(-t * 6.0)) * env * 0.42
		else:
			var env := minf(t * 300.0, 1.0) * exp(-t * 1.6)
			v = (sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 4.0 * t) * exp(-t * 3.0)) * env * 0.45
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))


static func _store(key: String, data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	_cache[key] = s
	return s


static func _fun(sound: String) -> AudioStream:
	return _cache[sound] if _load_note(sound) else _make_fun(sound)


static func _make_fun(sound: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = sound.hash()
	var n := int(RATE * float(FUN[sound]))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		match sound:
			"drum":
				var f := 120.0 * exp(-t * 9.0) + 55.0
				v = sin(TAU * f * t) * exp(-t * 7.0) * 0.9 + rng.randf_range(-1, 1) * exp(-t * 40.0) * 0.25
			"clap":
				v = rng.randf_range(-1, 1) * exp(-t * 28.0) * 0.7
			"whistle":
				var f := 900.0 + 500.0 * sin(t * 9.0)
				v = sin(TAU * f * t) * minf(t * 30.0, 1.0) * exp(-t * 2.5) * 0.35
			"giggle":
				# "Hee-hee-hee": three short bright syllables, each a little lower.
				var k := int(t / 0.22)
				var u := t - k * 0.22
				var f := (820.0 - k * 70.0) * (1.0 + 0.04 * sin(TAU * 28.0 * u)) - u * 500.0
				var env := minf(u * 60.0, 1.0) * maxf(0.0, 1.0 - u / 0.15)
				v = (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.0 * t) + 0.25 * sin(TAU * f * 3.0 * t)) * env * 0.3
			"plop":
				# A drop into still water: a quick rising "plip".
				var f := 260.0 + 1400.0 * t
				v = sin(TAU * f * t) * minf(t * 200.0, 1.0) * exp(-t * 16.0) * 0.6
			"ribbit":
				# A small frog: two short runs of soft clicks, the second one higher.
				var second := t >= 0.17
				var u := t - (0.17 if second else 0.0)
				var env := minf(u * 45.0, 1.0) * maxf(0.0, 1.0 - u / (0.22 if second else 0.13))
				var click := pow(0.5 + 0.5 * sin(TAU * (34.0 if second else 28.0) * t), 3.0)
				var f := (560.0 if second else 410.0) + 420.0 * u
				v = (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * click * env * 0.42
			"hoot":
				# "Hoo... hoo-hoo": breathy and low, each one falling a little.
				for note: Vector2 in [Vector2(0.0, 0.5), Vector2(0.72, 0.22), Vector2(1.0, 0.45)]:
					var u := t - note.x
					if u >= 0.0 and u < note.y:
						var env := sin(PI * u / note.y)
						var turns := 372.0 * u - 34.0 * u * u / note.y
						v = (sin(TAU * turns) + 0.18 * sin(TAU * turns * 2.0) + rng.randf_range(-1, 1) * 0.035) * env * 0.46
			"splash":
				v = rng.randf_range(-1, 1) * minf(t * 40.0, 1.0) * exp(-t * 6.0) * 0.35 + sin(TAU * (300.0 + 900.0 * t) * t) * exp(-t * 14.0) * 0.3
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _store(sound, data)
