extends Node
## Keeps ready the game's own sounds that take a while to work out, so that
## none is made while a child plays: AudioService.KEPT, the high bells of
## Celebrate and the guide bird, the fun sounds of the toy piano, and the
## answers in the Bible stories. Run res://tools/bake_sounds.tscn after changing
## how one of them is made. It needs FFmpeg. With names after "--" it makes only
## those.
const HIGH_BELLS := [79, 81, 84, 88]
const StorySounds := preload("res://scripts/activity/story_sounds.gd")


func _ready() -> void:
	var ok := true
	var only := OS.get_cmdline_user_args()
	for sound: String in AudioService.KEPT:
		if only.is_empty() or sound in only:
			ok = _keep(AudioService._synthesize(sound), "res://assets/soundscapes/%s.ogg" % sound) and ok
	for sound: String in ToyPiano.FUN:
		if only.is_empty() or sound in only:
			ok = _keep(ToyPiano._make_fun(sound), "res://assets/instruments/%s.ogg" % sound) and ok
	for midi: int in HIGH_BELLS:
		if not only.is_empty() and not "bells%d" % midi in only:
			continue
		var length := ToyPiano._note_length("bells")
		var data := PackedByteArray()
		data.resize(length * 2)
		ToyPiano._fill(data, midi, "bells", 0, length)
		ok = _keep(ToyPiano._store("bells%d" % midi, data), "res://assets/instruments/bells%d.ogg" % midi) and ok
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path((StorySounds.READY % "").get_base_dir()))
	for cue: String in StorySounds.CUES:
		var events: Array = StorySounds.CUES[cue]
		if not events.is_empty() and (only.is_empty() or cue in only):
			ok = _keep(StorySounds._phrase(events), StorySounds.READY % cue) and ok
	get_tree().quit(0 if ok else 1)


## The same settings as the other renders in assets/instruments.
static func _keep(sound: AudioStreamWAV, path: String) -> bool:
	var wav := ProjectSettings.globalize_path("user://bake.wav")
	sound.save_to_wav(wav)
	return OS.execute("ffmpeg", ["-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", ProjectSettings.globalize_path(path)]) == 0
