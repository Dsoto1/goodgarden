extends Node
## Run res://tools/bake_tablet.tscn with Godot 4.3 after changing Terrain
## or ToyPiano's synthesis. Neither cache contains garden-specific data.
func _ready() -> void:
	Terrain._grid_cache.resize(0)
	Terrain.build_patches()
	var land := Resource.new()
	land.set_meta("heights", Terrain._grid_cache)
	var bank := Resource.new()
	for voice: String in ["piano", "bells"]:
		for midi in range(60, 73):
			var key := "%s%d" % [voice, midi]
			if ResourceLoader.exists("res://assets/instruments/" + key + ".ogg"):
				continue
			var length := ToyPiano._note_length(voice)
			var data := PackedByteArray()
			data.resize(length * 2)
			ToyPiano._fill(data, midi, voice, 0, length)
			bank.set_meta(key, ToyPiano._store(key, data))
	var ok := ResourceSaver.save(land, "res://assets/land_grid.res", ResourceSaver.FLAG_COMPRESS) == OK
	ok = ok and ResourceSaver.save(bank, "res://assets/instruments/keys.res", ResourceSaver.FLAG_COMPRESS) == OK
	get_tree().quit(0 if ok else 1)
