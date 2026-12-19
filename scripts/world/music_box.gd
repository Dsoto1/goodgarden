class_name MusicBox
extends Node
## Gentle music, made from the toy piano's own notes (see ToyPiano): a short
## tune now and then with long quiet gaps between, so the valley's own
## sounds stay in front. Every tune is written for this game. The "Music"
## bus has its own volume in Settings.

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
	# Two notes uncurl, then reach higher on the second pass.
	"garden": [88.0, 3, [
		[64, 1], [67, 1], [-1, 1], [65, 1], [69, 1], [-1, 1],
		[67, 1], [72, 2], [71, 1], [69, 1], [67, 1],
		[64, 1], [69, 1], [-1, 1], [65, 1], [72, 2],
		[71, 1], [74, 1], [67, 1], [72, 2], [-1, 1]],
		[48, 53, 48, 55, 45, 53, 55, 48]],
	# A lilting, two-step walk across the fields.
	"meadow": [140.0, 6, [
		[65, 2], [67, 1], [69, 3], [70, 2], [69, 1], [65, 3],
		[64, 2], [65, 1], [67, 2], [64, 1], [62, 3], [-1, 3],
		[65, 2], [67, 1], [69, 2], [72, 1], [74, 2], [72, 1], [70, 3],
		[69, 2], [67, 1], [64, 3], [65, 5], [-1, 1]],
		[41, 46, 48, 50, 41, 46, 48, 41]],
	# An answering call between the trees.
	"grove": [78.0, 4, [
		[69, 1], [72, 1], [76, 2], [-1, 1], [74, 1], [72, 2],
		[69, 2], [67, 1], [64, 1], [69, 3], [-1, 1],
		[72, 1], [76, 1], [74, 2], [-1, 1], [72, 1], [69, 2],
		[67, 2], [71, 1], [74, 1], [72, 3], [-1, 1]],
		[45, 48, 53, 45, 50, 53, 55, 48]],
	# Rising ripples, then the same notes in reverse.
	"water": [84.0, 3, [
		[67, 1], [71, 1], [74, 1], [-1, 1], [71, 2],
		[69, 1], [72, 1], [76, 1], [-1, 1], [72, 2],
		[74, 1], [71, 1], [67, 1], [69, 2], [-1, 1],
		[72, 1], [69, 1], [66, 1], [67, 2], [-1, 1]],
		[43, 47, 45, 48, 43, 50, 50, 43]],
	# At dusk the opening of Morning stretches out over a falling bass.
	"evening": [70.0, 3, [
		[67, 2], [64, 1], [62, 2], [-1, 1], [64, 1], [67, 2], [62, 3],
		[65, 2], [69, 1], [67, 2], [-1, 1], [64, 1], [62, 2], [60, 2], [-1, 1]],
		[48, 47, 45, 43, 41, 48, 55, 48]],
	# The market changes from a march to a quiet waltz as the lanterns glow.
	"lanterns": [80.0, 3, [
		[67, 1], [71, 2], [74, 2], [-1, 1], [72, 1], [71, 1], [69, 1], [67, 3],
		[67, 1], [72, 2], [71, 2], [67, 1], [69, 1], [66, 2], [67, 2], [-1, 1]],
		[43, 47, 48, 43, 48, 47, 50, 43]],
	# Let the insects answer the pairs of high, light notes.
	"fireflies": [72.0, 4, [
		[-1, 1], [72, 1], [76, 2], [-1, 2], [74, 1], [72, 1],
		[69, 3], [-1, 1], [67, 2], [-1, 2],
		[-1, 1], [69, 1], [72, 2], [-1, 2], [71, 1], [67, 1],
		[64, 1], [67, 1], [72, 2], [-1, 4]],
		[48, 55, 53, 48, 53, 55, 48, 48]],
}
## Seconds of quiet between tunes.
const GAP := Vector2(55.0, 110.0)
## The first tune comes a little while after the world opens.
const FIRST_GAP := 6.0
const SETTLE := 2.0
const DUSK_TUNES := ["evening", "lanterns", "fireflies"]

var _here := ""
var _arriving := ""
var _settle := 0.0
var _day := 0

## Sitting on a bench is a chance to listen. Prayer and the chapel still
## have a quiet score, and other kinds of reflection keep their own sound.
var seated := false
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
	GameState.mode_changed.connect(_on_mode)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_players.append(p)
	_prepare_all()


## Load the shared score before play, then spend a little time per frame
## on special effects and the remaining notes of the child's keyboard.
func _prepare_all() -> void:
	var order := TUNES.keys()
	order.erase("lullaby")
	order.push_front("lullaby")
	for tune: String in order:
		for n: Array in notes_of(tune):
			await ToyPiano.prepare_note(get_tree(), n[0], n[1])
	for sound: String in ["plop", "giggle", "clap", "drum", "splash", "whistle"]:
		ToyPiano._fun(sound)
		await get_tree().process_frame
	for midi in range(60, 73):
		for voice: String in ["piano", "bells"]:
			await ToyPiano.prepare_note(get_tree(), midi, voice)
	for bird_note in [84, 88]:
		await ToyPiano.prepare_note(get_tree(), bird_note, "bells")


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


## The same place key the ambience uses. An arrival is only a suggestion
## until the child lingers. The chapel makes room for quiet right away.
func set_place(place: String, evening: float) -> void:
	var tune := theme_for(place, evening, Days.is_sunday())
	if _day != Days.current_day:
		_day = Days.current_day
		if playing != "lullaby":
			_release()
		_arriving = tune
		_here = tune
		_gap = FIRST_GAP
	elif tune != _arriving:
		_arriving = tune
		_settle = SETTLE
		if tune.is_empty():
			_arrive()


static func theme_for(place: String, evening: float, sunday: bool) -> String:
	var dusk := evening >= preload("res://scripts/world/firefly_clearings.gd").DUSK
	match place:
		"chapel", "chapel_hall", "prayer_garden", "atrium", "library", "floor_piano":
			return ""
		"village", "city", "bellhaven", "village_bakery", "village_workshop":
			return "lanterns" if dusk else "village"
		"garden":
			return "fireflies" if dusk else "garden"
		"river", "fishing_spot", "lake", "coast", "ship_cabin", "road_coast", "road_lake":
			return "fireflies" if dusk else "water"
		"grove", "mountains", "wilderness":
			return "fireflies" if dusk else "grove"
		"monastery", "scriptorium", "city_library":
			return "evening" if dusk else "sunday"
	if dusk:
		return "evening"
	if sunday:
		return "sunday"
	return "morning" if place == "home" else "meadow"


func _arrive() -> void:
	_here = _arriving
	if playing != "lullaby":
		_release()
	_gap = 1.2


func _on_mode(mode: GameState.Mode) -> void:
	# Menus hold the playhead, including the gap between tunes. Closing
	# Settings or the child's keyboard resumes the same phrase.
	if mode == GameState.Mode.MENU or (mode == GameState.Mode.REFLECTION and (seated or playing == "lullaby")):
		return
	if mode == GameState.Mode.TITLE:
		_day = 0
		_here = ""
		_arriving = ""
	if mode != GameState.Mode.EXPLORE or playing == "lullaby":
		_release()


## Drop only future notes. The notes already struck have their own soft
## decay, so they ring out without hard cuts or fighting the volume slider.
func _release() -> void:
	if playing.is_empty():
		return
	_events.clear()
	playing = ""
	_gap = _rng.randf_range(GAP.x, GAP.y)


func _process(delta: float) -> void:
	if not GameState.is_exploring() and not (GameState.mode() == GameState.Mode.REFLECTION and (seated or playing == "lullaby")):
		return
	if _arriving != _here and playing != "lullaby":
		_settle -= delta
		if _settle <= 0.0:
			_arrive()
			return
	if playing.is_empty():
		if _here.is_empty() or _arriving != _here:
			return
		_gap -= delta
		if _gap <= 0.0:
			if ready_to_play(_here):
				start(_here)
			else:
				_gap = 1.0
		return
	_t += delta
	while not _events.is_empty() and _events[0][0] <= _t:
		var e: Array = _events[0]
		# An early bedtime can beat the note preparation on a slow tablet.
		if not ToyPiano.has_note(e[1], e[2]):
			_t = e[0]
			break
		_events.pop_front()
		var p := _players[_next]
		_next = (_next + 1) % _players.size()
		p.stream = ToyPiano._note(e[1], e[2])
		p.volume_db = e[3]
		p.play()
	if _t >= _end:
		_release()


## Replaces the remaining score. The first notes enter after a short breath.
func start(tune: String) -> void:
	_events.clear()
	var level := -5.0 if tune in DUSK_TUNES else 0.0
	var t: Array = TUNES[tune]
	var beat := 60.0 / float(t[0])
	var bar := int(t[1])
	var time := 0.6
	for note: Array in t[2]:
		if int(note[0]) > 0:
			_events.append([time, int(note[0]), "bells", -9.0 + level])
		time += float(note[1]) * beat
	for b in (t[3] as Array).size():
		_events.append([0.6 + b * bar * beat, int(t[3][b]), "piano", -15.0 + level])
	_events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_end = time + 2.0
	_t = 0.0
	playing = tune


## Starts `tune` now (the lullaby at bedtime).
func play_now(tune: String) -> void:
	start(tune)


func stop() -> void:
	_release()
	for p in _players:
		p.stop()


## Total beats in a tune's melody and its bars of bass, for the tests.
static func beats(tune: String) -> Array:
	var t: Array = TUNES[tune]
	var total := 0.0
	for note: Array in t[2]:
		total += float(note[1])
	return [total, (t[3] as Array).size() * int(t[1])]
