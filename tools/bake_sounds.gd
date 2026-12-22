extends Node
## Keeps ready the game's own sounds that take a while to work out, so that
## none is made while a child plays: AudioService.KEPT, and the high bells of
## Celebrate and the guide bird. Run res://tools/bake_sounds.tscn after
## changing how one of them is made. It needs FFmpeg.
const HIGH_BELLS := [79, 81, 84, 88]


func _ready() -> void:
	var ok := true
	for sound: String in AudioService.KEPT:
		ok = _keep(AudioService._synthesize(sound), "res://assets/soundscapes/%s.ogg" % sound) and ok
	for midi: int in HIGH_BELLS:
		var length := ToyPiano._note_length("bells")
		var data := PackedByteArray()
		data.resize(length * 2)
		ToyPiano._fill(data, midi, "bells", 0, length)
		ok = _keep(ToyPiano._store("bells%d" % midi, data), "res://assets/instruments/bells%d.ogg" % midi) and ok
	get_tree().quit(0 if ok else 1)


## The same settings as the other renders in assets/instruments.
static func _keep(sound: AudioStreamWAV, path: String) -> bool:
	var wav := ProjectSettings.globalize_path("user://bake.wav")
	sound.save_to_wav(wav)
	return OS.execute("ffmpeg", ["-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", ProjectSettings.globalize_path(path)]) == 0
