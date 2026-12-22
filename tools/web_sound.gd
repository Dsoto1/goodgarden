extends SceneTree
## Mends two faults of Godot 4.3's sound code for browsers in an exported
## index.js. tools/build_web.sh runs it after every export:
##   godot --headless --path . --script res://tools/web_sound.gd -- index.js
##
## The engine copied a whole sound for everyone who played it (30 MB for the
## river, in ten places along its banks). And it played a loop as one long
## sound: at its end it was copied and started once more, from wherever it had
## first begun, so a loop begun near its end came round every few seconds.
## Together that was a gigabyte of copies in half a minute, each a stumble.
##
## A browser lets any number of players share one copy, and goes round a loop
## by itself, without a gap.
const CHANGES := [
	["getAudioBuffer(){return this._duplicateAudioBuffer()}", 1,
		"getAudioBuffer(){return this._audioBuffer}"],
	["this._source.buffer=this.getSample().getAudioBuffer();", 2,
		"this._source.buffer=this.getSample().getAudioBuffer();this._source.loop=this.getSample().loopMode===\"forward\";"],
	# After a pause: a loop may have gone round many times by then.
	["this._source.start(this.startTime,this.offset+pauseTime)", 1,
		"const at=this.offset+pauseTime;this._source.start(this.startTime,this._source.loop?at%this._source.buffer.duration:at)"],
]


func _initialize() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var text := FileAccess.get_file_as_string(path)
	for change: Array in CHANGES:
		if text.count(change[0]) != change[1]:
			printerr("%s isn't the Godot 4.3 page this mends: %s" % [path, change[0]])
			quit(1)
			return
		text = text.replace(change[0], change[2])
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Sounds share one copy and loop by themselves in ", path)
	quit()
