class_name MusicBox
extends Node
## Gentle music, made from the toy piano's own notes (see ToyPiano): a short
## tune now and then with long quiet gaps between, so the valley's own
## sounds stay in front. The tune suits the moment: a morning tune about
## home and the valley, a busier one in the village, a slow one on Sundays,
## and a lullaby at bedtime (`play_now`). All four tunes are written for
## this game. The "Music" bus has its own volume in Settings.

## name: [beats per minute, beats per bar, melody [[midi or -1, beats]...], bass (one note per bar)].
const TUNES := {
	"morning": [96.0, 3, [
		[67, 2], [64, 1], [65, 1], [67, 1], [69, 1], [67, 2], [64, 1], [62, 3],
		[64, 2], [65, 1], [67, 1], [69, 1], [71, 1], [72, 2], [67, 1], [67, 3],
		[69, 2], [67, 1], [65, 1], [64, 1], [62, 1], [64, 2], [60, 1], [62, 3],
		[67, 2], [64, 1], [65, 1], [62, 1], [59, 1], [60, 3], [-1, 3]],
		[48, 53, 48, 55, 48, 53, 57, 55, 53, 48, 48, 55, 48, 55, 48, 48]],
	"village": [112.0, 4, [
		[67, 1], [71, 1], [74, 1], [71, 1], [72, 1], [71, 1], [69, 2], [67, 1], [69, 1], [71, 1], [67, 1], [69, 3], [-1, 1],
		[67, 1], [71, 1], [74, 1], [76, 1], [74, 1], [72, 1], [71, 2], [69, 1], [71, 1], [72, 1], [69, 1], [67, 3], [-1, 1],
		[71, 1], [72, 1], [74, 2], [76, 1], [74, 1], [72, 2], [71, 1], [69, 1], [67, 1], [69, 1], [71, 3], [-1, 1],
		[72, 1], [71, 1], [69, 1], [67, 1], [66, 1], [67, 1], [69, 2], [71, 1], [69, 1], [66, 1], [62, 1], [67, 4]],
		[43, 48, 43, 50, 43, 48, 50, 43, 43, 48, 43, 47, 48, 50, 50, 43]],
	"sunday": [76.0, 4, [
		[65, 2], [69, 2], [72, 2], [70, 1], [69, 1], [67, 2], [69, 1], [70, 1], [69, 4],
		[72, 2], [74, 1], [72, 1], [70, 2], [69, 2], [67, 1], [65, 1], [67, 2], [65, 4]],
		[41, 46, 48, 41, 45, 46, 48, 41]],
	"lullaby": [66.0, 3, [
		[69, 2], [67, 1], [65, 3], [67, 1], [69, 1], [70, 1], [69, 3],
		[72, 2], [70, 1], [69, 1], [67, 1], [65, 1], [67, 3], [-1, 3],
		[69, 2], [67, 1], [65, 2], [62, 1], [64, 1], [65, 1], [67, 1], [69, 3],
		[70, 2], [67, 1], [65, 1], [64, 1], [67, 1], [65, 3], [-1, 3]],
		[41, 46, 48, 41, 46, 41, 48, 48, 41, 46, 48, 41, 46, 48, 41, 41]],
}
## Seconds of quiet between tunes.
const GAP := Vector2(55.0, 110.0)
## The first tune comes a little while after the world opens.
const FIRST_GAP := 18.0

var playing := ""
var _events: Array = [] # [time, midi, voice, volume_db], sorted by time
var _t := 0.0
var _end := 0.0
var _gap := FIRST_GAP
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("music")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_players.append(p)
	_prepare_all()


## Makes every tune's notes, then the keyboard's, a little each frame, so
## nothing stalls when a tune starts or a key is first pressed.
func _prepare_all() -> void:
	# The short fun sounds first (the stone's plip, a hiding friend's giggle).
	for sound: String in ["plop", "giggle", "clap", "drum", "splash", "whistle"]:
		ToyPiano._fun(sound)
		await get_tree().process_frame
	for tune: String in ["lullaby", "morning", "village", "sunday"]:
		for n: Array in notes_of(tune):
			await ToyPiano.prepare_note(get_tree(), n[0], n[1])
	for midi in range(48, 85):
		for voice: String in ["piano", "bells"]:
			await ToyPiano.prepare_note(get_tree(), midi, voice)


## The distinct [midi, voice] notes a tune uses.
static func notes_of(tune: String) -> Array:
	var t: Array = TUNES[tune]
	var out := []
	for note: Array in t[2]:
		if int(note[0]) > 0 and not out.has([int(note[0]), "bells"]):
			out.append([int(note[0]), "bells"])
	for midi in t[3]:
		if not out.has([int(midi), "piano"]):
			out.append([int(midi), "piano"])
	return out


## True when all of a tune's notes are made (so it can start without a stall).
static func ready_to_play(tune: String) -> bool:
	return notes_of(tune).all(func(n: Array) -> bool: return ToyPiano.has_note(n[0], n[1]))


func _process(delta: float) -> void:
	if playing.is_empty():
		_gap -= delta
		if _gap <= 0.0:
			var tune := choose()
			if tune.is_empty() or not ready_to_play(tune):
				_gap = 10.0
			else:
				start(tune)
		return
	_t += delta
	while not _events.is_empty() and _events[0][0] <= _t:
		var e: Array = _events.pop_front()
		var p := _players[_next]
		_next = (_next + 1) % _players.size()
		p.stream = ToyPiano._note(e[1], e[2])
		p.volume_db = e[3]
		p.play()
	if _t >= _end:
		playing = ""
		_gap = _rng.randf_range(GAP.x, GAP.y)


## The tune for now, or "" when it should stay quiet (the chapel's quiet
## time, or the child busy at a board with something to listen to).
func choose() -> String:
	if GameState.mode() in [GameState.Mode.REFLECTION, GameState.Mode.TITLE, GameState.Mode.TRANSITION]:
		return ""
	if Days.is_sunday():
		return "sunday"
	if Discovery.current == "village":
		return "village"
	return "morning"


## Plays `tune` from the start (stopping any other).
func start(tune: String) -> void:
	stop()
	var t: Array = TUNES[tune]
	var beat := 60.0 / float(t[0])
	var bar := int(t[1])
	var time := 0.6
	for note: Array in t[2]:
		if int(note[0]) > 0:
			_events.append([time, int(note[0]), "bells", -9.0])
		time += float(note[1]) * beat
	for b in (t[3] as Array).size():
		_events.append([0.6 + b * bar * beat, int(t[3][b]), "piano", -15.0])
	_events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_end = time + 2.0
	_t = 0.0
	playing = tune


## Starts `tune` now (the lullaby at bedtime).
func play_now(tune: String) -> void:
	start(tune)


func stop() -> void:
	_events.clear()
	playing = ""
	for p in _players:
		p.stop()
	_gap = _rng.randf_range(GAP.x, GAP.y)


## Total beats in a tune's melody and its bars of bass, for the tests.
static func beats(tune: String) -> Array:
	var t: Array = TUNES[tune]
	var total := 0.0
	for note: Array in t[2]:
		total += float(note[1])
	return [total, (t[3] as Array).size() * int(t[1])]
