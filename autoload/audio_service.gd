extends Node
## AudioService: ambience, gentle interface sounds, footsteps, sounds placed
## in the world, and read-aloud narration.
##
## Recorded sounds (CC0, see assets/third_party/audio/) are used where they
## exist; anything else is synthesized at runtime, so a missing file is never
## silent. Ambience crossfades between places; the Chapel keeps its own quiet
## synthesized pad so it is aurally distinct from task gameplay. Narration uses
## the platform text-to-speech voice when read-aloud is on; captions always show.
## Only a voice that runs on this device is used (see _pick_voice).

## Every request to read something aloud, voiced or not (tests check that a
## name the child typed is never among them).
signal asked_to_narrate(text: String)
signal narration_unavailable
signal reading_changed(enabled: bool)

const VoiceRanking := preload("res://scripts/voice/voice_ranking.gd")
const MIX_RATE := 22050
const INSTRUMENTS := "Instruments"
const BUSES := ["Ambience", "Effects", "Voice", "Music", INSTRUMENTS]
const AUDIO_DIR := "res://assets/third_party/audio/"
## Recorded sounds by name. A name with several files picks one at random each
## time, so repeated sounds (placing pieces, footsteps) don't sound mechanical.
const FILES := {
	"place": ["kenney/place_1", "kenney/place_2", "kenney/place_3", "kenney/place_4", "kenney/place_5"],
	"return": ["kenney/return"],
	"step": ["kenney/step_done"],
	"page": ["freesound/page_1", "freesound/page_2"],
	"outdoor": ["freesound/amb_meadow"],
	"interior": ["freesound/amb_stove"],
	"foot_grass": ["kenney/foot_grass_1", "kenney/foot_grass_2", "kenney/foot_grass_3", "kenney/foot_grass_4", "kenney/foot_grass_5"],
	"foot_wood": ["kenney/foot_wood_1", "kenney/foot_wood_2", "kenney/foot_wood_3", "kenney/foot_wood_4", "kenney/foot_wood_5"],
	"foot_stone": ["kenney/foot_stone_1", "kenney/foot_stone_2", "kenney/foot_stone_3", "kenney/foot_stone_4", "kenney/foot_stone_5"],
	"river": ["freesound/loop_river"],
	"waterfall": ["freesound/loop_waterfall"],
	"fountain": ["freesound/loop_fountain"],
	"sheep": ["freesound/sheep_1", "freesound/sheep_2", "freesound/sheep_3", "freesound/sheep_4"],
	"hens": ["freesound/hen_1", "freesound/hen_2"],
	"cow": ["freesound/cow_1"],
	"pig": ["freesound/pig_1"],
	"horse": ["freesound/horse_1"],
	"dog": ["freesound/dog_1", "freesound/dog_2"],
	"purr": ["freesound/cat_purr_1"],
	"meow": ["freesound/cat_meow_1"],
}
## How loud each recorded sound plays (dB), so they sit gently together.
const LEVELS := {"place": -6.0, "return": -9.0, "step": -8.0, "page": -6.0, "foot_grass": -17.0, "foot_wood": -15.0, "foot_stone": -18.0}
## Seconds of near silence at the front of a recording. Out in the valley an
## animal may draw breath first. A pad or a page a child touches answers at once.
const BREATH := {"cow_1": 0.14, "sheep_4": 0.13, "hen_2": 0.14, "horse_1": 0.12, "page_1": 0.05, "page_2": 0.04}
## World sounds that are synthesized when there is no recording, because
## they synthesize well: a cat's purr, and the Sunday bells.
const SYNTH_WORLD := ["purr", "bells"]
## Looping sounds, so their streams repeat seamlessly.
const LOOPS := ["outdoor", "interior", "river", "waterfall", "fountain"]
## Browsers fill their list of voices a moment after the page opens, so a
## missing voice is looked for again, at most this often.
const VOICE_RECHECK_MSEC := 2000

const LANDSCAPES := ["wind", "shore", "boughs", "rain", "crickets", "square"]
## Sounds of the game's own that take a while to work out (half a second for
## the Sunday bells), kept ready beside the landscapes: the chapel's pad used
## to stop the game at the door, and the first animal a child petted held it
## up too. Run tools/bake_sounds.tscn after changing how one of them is made.
const KEPT := ["bells", "chapel", "bell_pull", "celebrate", "complete", "pet"]
## The longest sounds: those a garden starts with, and those of the first walk.
const LONG := ["river", "interior", "waterfall", "fountain", "boughs", "square", "hens"]
var _crossfade: Tween
var _cricket_fade: Tween
var _crickets: AudioStreamPlayer
var _cricket_level := -80.0
var _ambience_players: Array[AudioStreamPlayer] = []
var _active_ambience := 0
var _ambience_name := ""
var _pianos := {} # A child can open the keyboard while standing on the meadow keys.
var _air_gain := 1.0
var _air_fade: Tween
var _effects: Array[AudioStreamPlayer] = []
var _next_effect := 0
var _cache := {}
var _voice_id := ""
var _voice_checked_msec := -VOICE_RECHECK_MSEC
var _last_nav_msec := -10000
var _pointer_is_mouse := true
var _told_no_voice := false
## Tests set a made-up voice list (and the kind of device it came from) in
## place of the device's own; null uses the device's voices.
var test_voices: Variant = null
var test_device := "other"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name: String in BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			# In 4.3 the Web sample mixer treats add_bus()'s default -1
			# as a move ahead of Master, disconnecting the speakers.
			# Growing the array appends on both native and Web.
			AudioServer.bus_count += 1
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	if OS.has_feature("web"):
		# tools/web_sound.gd can use a single stereo gain for this bus.
		# Only the two non-spatial keyboards and their sound pads use it.
		JavaScriptBridge.get_interface("window").ggInstrumentBus = AudioServer.get_bus_index(INSTRUMENTS)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambience"
		p.volume_db = -80.0
		add_child(p)
		_ambience_players.append(p)
	_crickets = AudioStreamPlayer.new()
	_crickets.bus = "Ambience"
	_crickets.volume_db = -80.0
	add_child(_crickets)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_effects.append(p)
	Settings.changed.connect(_setting_changed)
	_apply_volumes()
	# Only look for a voice after the family opts in.
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			SpokenButton.attach(n))


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer_is_mouse = event.device != InputEvent.DEVICE_ID_EMULATION
	elif event is InputEventScreenTouch:
		_pointer_is_mouse = false
	for action: String in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_focus_next", "ui_focus_prev"]:
		if event.is_action_pressed(action):
			_last_nav_msec = Time.get_ticks_msec()


## True when the pointer is a real mouse (not a finger on a touch screen).
func pointer_is_mouse() -> bool:
	return _pointer_is_mouse


## True just after the child moved between buttons with keys or a gamepad.
func navigated_recently() -> bool:
	return Time.get_ticks_msec() - _last_nav_msec < 400


# --- Ambience -------------------------------------------------------------

## Keep the same insect chorus running as the child walks, changing only
## its distance. No insects on the title screen or after a change of day.
func set_ambience(ambience: String, seconds: float = 2.0, insects_db := -80.0) -> void:
	if insects_db != _cricket_level:
		_cricket_level = insects_db
		if _cricket_fade:
			_cricket_fade.kill()
		if insects_db > -80.0 and not _crickets.playing:
			_crickets.stream = _stream("crickets")
			_crickets.play()
		_cricket_fade = create_tween()
		_fade(_cricket_fade, _crickets, insects_db, seconds)
		if insects_db <= -80.0:
			_cricket_fade.tween_callback(_crickets.stop)
	if ambience == _ambience_name:
		return
	_ambience_name = ambience
	if _crossfade:
		_crossfade.kill()
	var old := _ambience_players[_active_ambience]
	_active_ambience = 1 - _active_ambience
	var next := _ambience_players[_active_ambience]
	_crossfade = create_tween().set_parallel(true)
	_fade(_crossfade, old, -80.0, seconds)
	if not ambience.is_empty():
		var stream := _stream(ambience)
		# Reversing at a doorway can bring back the previous loop mid-fade.
		if next.stream != stream or not next.playing:
			next.stream = stream
			next.volume_db = -80.0
			next.play()
		_fade(_crossfade, next, _ambience_level(ambience), seconds)
	else:
		next.stop()
	_crossfade.chain().tween_callback(old.stop)


## Blending amplitude avoids the deep dip in the middle of a dB tween.
static func _fade(tween: Tween, player: AudioStreamPlayer, level: float, seconds: float) -> void:
	tween.tween_method(func(gain: float) -> void:
		player.volume_db = linear_to_db(gain), db_to_linear(player.volume_db), db_to_linear(level), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func current_ambience() -> String:
	return _ambience_name


func _ambience_level(ambience: String) -> float:
	return {"outdoor": -6.0, "interior": -6.0, "chapel": -8.0, "square": -7.0, "boughs": -7.5, "shore": -8.0, "rain": -17.0}.get(ambience, -12.0)


# --- Effects --------------------------------------------------------------

## Short, soft cues: "place", "return", "page", "complete", "celebrate", "step", and
## footsteps ("foot_grass", "foot_wood", "foot_stone").
func play(effect: String) -> void:
	var p := _effects[_next_effect]
	_next_effect = (_next_effect + 1) % _effects.size()
	p.stream = _stream(effect)
	p.volume_db = LEVELS.get(effect, 0.0) if has_recording(effect) else 0.0
	# A touch of pitch variety keeps repeated taps and steps natural.
	p.pitch_scale = randf_range(0.94, 1.06) if effect == "place" or effect.begins_with("foot_") else 1.0
	if effect == "pet":
		p.pitch_scale = randf_range(0.96, 1.14) # a child petting again and again hears a little tune
	p.play(ready_at(p.stream))


## True when `sound` has a recording (rather than a synthesized stand-in).
func has_recording(sound: String) -> bool:
	return not _recorded(sound).is_empty()


## Where to begin a sound that answers a touch.
static func ready_at(stream: AudioStream) -> float:
	return BREATH.get(stream.resource_path.get_file().get_basename(), 0.0) if stream else 0.0


## A recorded stream for a sound placed in the world (river, sheep, ...), or
## null when there is no recording. Each call may pick a different variant.
func world_stream(sound: String) -> AudioStream:
	var options := _recorded(sound)
	if options.is_empty() and sound in SYNTH_WORLD:
		return _stream(sound)
	return null if options.is_empty() else options.pick_random()


## A browser unpacks the whole of a sound before its first note. For the
## longest ones that is long enough to see, so it is done while the title is up
## (HeadStart), or at the latest behind the loading picture.
func unpack_ahead() -> void:
	while not unpack_next():
		pass


## Unpacks one of them. True once there is nothing left to unpack.
func unpack_next() -> bool:
	# Both sets are already in keys.res. Register one at a time during
	# HeadStart, finishing under the cover if the child goes straight in.
	if OS.has_feature("web"):
		for voice: String in ["piano", "bells"]:
			for note in range(60, 73):
				if unpack(ToyPiano._note(note, voice)):
					return false
	for sound: String in LONG:
		for stream: AudioStream in _recorded(sound):
			if unpack(stream):
				return false
	return true


## Unpacks a sound for the browser, so that its first note is as quick as the
## others. True if there was something to do.
static func unpack(stream: AudioStream) -> bool:
	if not OS.has_feature("web") or AudioServer.is_stream_registered_as_sample(stream):
		return false
	AudioServer.register_stream_as_sample(stream)
	return true


# --- Narration ------------------------------------------------------------

func _setting_changed(key: String) -> void:
	if key.begins_with("volume_"):
		_apply_volumes()
	if key == "reading_voice":
		stop_narration()
		_voice_id = ""
		_voice_checked_msec = -VOICE_RECHECK_MSEC
	if key in ["read_aloud", "volume_voice", "volume_master"]:
		var enabled := reading_enabled()
		if not enabled:
			stop_narration()
		reading_changed.emit(enabled)


func _voice_volume() -> int:
	return int(Settings.get_value("volume_voice") * Settings.get_value("volume_master") * 100.0)


func reading_enabled() -> bool:
	return Settings.get_value("read_aloud") and _voice_volume() > 0


## A request (a card, hint or "Hear it") may explain a missing voice.
## It can never turn the voice back on, even for one word.
func narrate(text: String, requested: bool = false) -> bool:
	asked_to_narrate.emit(text)
	if not reading_enabled():
		return false
	if not has_voice():
		# Automatic speech must never replace the child's first instruction.
		# Explain a missing voice when they actually ask to hear something.
		if requested and not _told_no_voice:
			_told_no_voice = true
			narration_unavailable.emit()
		return false
	if _tts_supported():
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, _voice_id, _voice_volume())
	return true


func stop_narration() -> void:
	if not _voice_id.is_empty() and _tts_supported():
		DisplayServer.tts_stop()


## True while the voice is still speaking.
func is_speaking() -> bool:
	return reading_enabled() and not _voice_id.is_empty() and _tts_supported() and DisplayServer.tts_is_speaking()


func can_narrate() -> bool:
	return reading_enabled() and has_voice()


func has_voice() -> bool:
	if _voice_id.is_empty() and Time.get_ticks_msec() - _voice_checked_msec >= VOICE_RECHECK_MSEC:
		_voice_id = _pick_voice()
	return not _voice_id.is_empty()


## The family's chosen voice if this device still has it, else the best one,
## or "" when there is none (see VoiceRanking for what counts as best and why
## online voices are never used). With no voice on the device the words
## simply stay on screen.
func _pick_voice() -> String:
	_voice_checked_msec = Time.get_ticks_msec()
	var choices := voice_choices()
	if choices.is_empty():
		return ""
	var wanted := str(Settings.get_value("reading_voice"))
	for v: Dictionary in choices:
		if v.id == wanted:
			return wanted
	return choices[0].id


## The voices a grown-up can choose from, best first (VoiceRanking.rank).
func voice_choices() -> Array[Dictionary]:
	if test_voices != null:
		return VoiceRanking.rank(test_voices, test_device, "en-us")
	if not _tts_supported():
		return []
	return VoiceRanking.rank(_device_voices(), device_kind(), OS.get_locale())


## The kind of device, for download steps (VoiceRanking.device_kind).
func device_kind() -> String:
	return test_device if test_voices != null else VoiceRanking.device_kind()


## The voice now used, or "" (looks again first if there was none).
func voice_in_use() -> String:
	return _voice_id if has_voice() else ""


## Forgets the voice list so a newly downloaded voice can be found.
func refresh_voices() -> void:
	_voice_id = ""
	_voice_checked_msec = -VOICE_RECHECK_MSEC
	_told_no_voice = false


## Lets a grown-up hear one voice in the Parent Academy, even before reading
## aloud is on. Children cannot reach this: it is only behind the grown-ups'
## gate, and the reading voice's volume still applies.
func preview_voice(id: String, text: String) -> bool:
	if _voice_volume() <= 0 or not voice_choices().any(func(v: Dictionary) -> bool: return v.id == id):
		return false
	if _tts_supported():
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, id, _voice_volume())
	return true


## Every voice the device reports, in VoiceRanking's shape. In a browser,
## Godot's list leaves out where a voice runs and its fuller identifier, so
## the page asks the browser itself (Godot's voice id there is the name).
func _device_voices() -> Array:
	if not OS.has_feature("web"):
		var out := []
		for v: Dictionary in DisplayServer.tts_get_voices():
			out.append({"id": v.get("id", ""), "name": v.get("name", ""), "language": v.get("language", ""), "uri": v.get("id", ""), "local": true})
		return out
	var json: Variant = JavaScriptBridge.eval("(function () { try { return JSON.stringify(window.speechSynthesis.getVoices().map(function (v) { return {id: v.name, name: v.name, language: v.lang, uri: v.voiceURI, local: v.localService}; })); } catch (e) { return '[]'; } })()", true)
	var parsed: Variant = JSON.parse_string(json) if json is String else null
	return parsed if parsed is Array else []


func _tts_supported() -> bool:
	return DisplayServer.get_name() != "headless" and ProjectSettings.get_setting("audio/general/text_to_speech", false)


## Keep the weather and insects behind the player's notes. Adjust the mix
## after the landscape crossfade, without writing to the family's sliders.
func piano_focus(owner: Node, playing: bool) -> void:
	if playing == _pianos.has(owner):
		return
	var quiet := not _pianos.is_empty()
	if playing:
		_pianos[owner] = true
		owner.tree_exiting.connect(piano_focus.bind(owner, false), CONNECT_ONE_SHOT)
	else:
		_pianos.erase(owner)
		if owner.tree_exiting.is_connected(piano_focus.bind(owner, false)):
			owner.tree_exiting.disconnect(piano_focus.bind(owner, false))
	if quiet == (not _pianos.is_empty()):
		return
	if _air_fade:
		_air_fade.kill()
	_air_fade = create_tween()
	_air_fade.tween_method(_mix_air, _air_gain, .22 if playing else 1.0, .16 if playing else 1.15)


func _mix_air(gain: float) -> void:
	_air_gain = gain
	var level := float(Settings.get_value("volume_ambience")) * gain
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(maxf(level, .0001)))


func _apply_volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.get_value("volume_master"), 0.0001)))
	_mix_air(_air_gain)
	for pair: Array in [["Effects", "volume_effects"], [INSTRUMENTS, "volume_instruments"], ["Voice", "volume_voice"], ["Music", "volume_music"]]:
		var idx := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(Settings.get_value(pair[1]), 0.0001)))


# --- Synthesis ------------------------------------------------------------

func _stream(sound: String) -> AudioStream:
	var options := _recorded(sound)
	if not options.is_empty():
		return options.pick_random()
	if not _cache.has(sound):
		_cache[sound] = _kept(sound) if sound in KEPT else _synthesize(sound)
	return _cache[sound]


static func _kept(sound: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load("res://assets/soundscapes/" + sound + ".ogg")
	stream.loop = sound == "chapel"
	return stream


## The loaded recordings for `sound` (empty if it has none).
func _recorded(sound: String) -> Array:
	var key := "rec:" + sound
	if not _cache.has(key):
		var loaded := []
		if sound in LANDSCAPES:
			var landscape := load("res://assets/soundscapes/" + sound + ".ogg") as AudioStreamOggVorbis
			landscape.loop = true
			loaded.append(landscape)
		for f: String in FILES.get(sound, []):
			var path := AUDIO_DIR + f + ".ogg"
			if ResourceLoader.exists(path):
				var stream: AudioStream = load(path)
				if stream is AudioStreamOggVorbis:
					(stream as AudioStreamOggVorbis).loop = sound in LOOPS
				loaded.append(stream)
		_cache[key] = loaded
	return _cache[key]


func _synthesize(sound: String) -> AudioStreamWAV:
	match sound:
		"place":
			return _wav(_tone([660.0], 0.12, 0.25), false)
		"return":
			return _wav(_tone([392.0], 0.16, 0.18), false)
		"step":
			return _wav(_tone([523.25, 659.25], 0.35, 0.18), false)
		"complete":
			# Three soft rising notes: an acknowledgement, not a reward fanfare.
			var s := PackedFloat32Array()
			for f: float in [523.25, 659.25, 783.99]:
				s.append_array(_tone([f], 0.32, 0.2))
			return _wav(s, false)
		"celebrate":
			return _wav(_celebrate(), false)
		"page":
			return _wav(_noise_burst(0.18, 0.12), false)
		"outdoor":
			return _wav(_outdoor_loop(8.0), true)
		"interior":
			return _wav(_wind(6.0, 0.03), true)
		"purr":
			return _wav(_purr(2.4), false)
		"pet":
			# Petting an animal: three quick, soft, rising notes, like a smile.
			var sparkle := PackedFloat32Array()
			for f: float in [1046.5, 1318.5, 1568.0]:
				sparkle.append_array(_tone([f], 0.11, 0.09))
			sparkle.append_array(_tone([2093.0], 0.3, 0.06))
			return _wav(sparkle, false)
		"bells":
			return _wav(_bells(), false)
		"bell_pull":
			return _wav(_bells(1), false)
		"chapel":
			return _wav(_pad([110.0, 165.0, 220.0, 277.25, 330.0], 8.0), true)
	push_warning("AudioService: unknown sound '%s'" % sound)
	return _wav(PackedFloat32Array([0.0]), false)


## Finishing a piece of work: four soft bell notes climbing a major chord,
## each still ringing as the next begins, then a faint high shimmer. Short
## and cheerful, quieter than the voice.
func _celebrate() -> PackedFloat32Array:
	var notes := [783.99, 1046.5, 1318.5, 1568.0]
	var gap := 0.11
	var ring := 0.9
	var n := int((gap * notes.size() + ring + 0.3) * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in notes.size():
		var f: float = notes[k]
		var start := int(k * gap * MIX_RATE)
		for i in int(ring * MIX_RATE):
			var t := float(i) / MIX_RATE
			var env := minf(t / 0.006, 1.0) * exp(-t * 4.5)
			# A bell-like partial on top keeps it bright without being sharp.
			var v := sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.76 * t) * exp(-t * 9.0)
			out[start + i] += v * env * 0.13
	var shimmer_at := int(gap * notes.size() * MIX_RATE)
	for i in int(0.5 * MIX_RATE):
		var t := float(i) / MIX_RATE
		var env := sin(PI * t / 0.5) * 0.025
		out[shimmer_at + i] += (sin(TAU * 2093.0 * t) + sin(TAU * 2637.0 * t + 1.0)) * env * (0.6 + 0.4 * sin(TAU * 9.0 * t))
	return out


func _tone(freqs: Array, seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var env := minf(t / 0.01, 1.0) * exp(-t * 7.0 / seconds)
		var v := 0.0
		for f: float in freqs:
			v += sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)
		out[i] = v * env * amp / freqs.size()
	return out


## A cat's purr: low rumbling noise pulsing about 26 times a second, over
## two slow breaths.
func _purr(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.05)
		lp2 = lerpf(lp2, lp, 0.1)
		var breath := sin(PI * fmod(t, seconds / 2.0) / (seconds / 2.0))
		var pulse := pow(0.5 + 0.5 * sin(TAU * 26.0 * t), 3.0)
		out[i] = lp2 * pulse * breath * 2.2
	return out


## One high note at the porch, or both bells in turn on a Sunday morning.
func _bells(strikes := 6) -> PackedFloat32Array:
	var gap := 1.1
	var ring := 3.0
	var n := int((gap * (strikes - 1) + ring) * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Bell partials: the hum, the strike note and a bright, slightly sharp top.
	var partials := [[0.5, 0.35, 1.2], [1.0, 0.5, 2.0], [2.4, 0.18, 4.5]]
	for k in strikes:
		var f := 392.0 if k % 2 == 0 else 329.63
		var start := int(k * gap * MIX_RATE)
		for i in int(ring * MIX_RATE):
			if start + i >= n:
				break
			var t := float(i) / MIX_RATE
			var v := 0.0
			for p: Array in partials:
				v += sin(TAU * f * float(p[0]) * t) * float(p[1]) * exp(-t * float(p[2]))
			out[start + i] += v * minf(t / 0.004, 1.0) * 0.32
	return out


func _noise_burst(seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in n:
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.3)
		out[i] = lp * amp * sin(PI * float(i) / n)
	return out


## Soft low-passed noise with a slow swell; the loop seam is crossfaded.
func _wind(seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * MIX_RATE)
	var fade := MIX_RATE / 2
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lp := 0.0
	for i in raw.size():
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.02)
		var swell := 0.6 + 0.4 * sin(TAU * float(i) / n)
		raw[i] = lp * swell * amp * 6.0
	for i in fade:
		var w := float(i) / fade
		raw[i] = raw[i] * w + raw[n + i] * (1.0 - w)
	return raw.slice(0, n)


func _outdoor_loop(seconds: float) -> PackedFloat32Array:
	var out := _wind(seconds, 0.04)
	# A few gentle two-note bird calls at fixed points in the loop.
	for start: float in [1.1, 3.7, 6.2]:
		var call := _tone([2637.0], 0.09, 0.05)
		call.append_array(_tone([3135.96], 0.12, 0.04))
		var offset := int(start * MIX_RATE)
		for i in call.size():
			if offset + i < out.size():
				out[offset + i] += call[i]
	return out


## Sustained chord whose frequencies complete whole cycles in `seconds`, so it loops seamlessly.
func _pad(freqs: Array, seconds: float) -> PackedFloat32Array:
	var n := int(seconds * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var v := 0.0
		for k in freqs.size():
			var breathe := 0.7 + 0.3 * sin(TAU * t / seconds * (k % 2 + 1) + k)
			v += sin(TAU * freqs[k] * t) * breathe
		out[i] = v * 0.06 / freqs.size() * 3.0
	return out


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
