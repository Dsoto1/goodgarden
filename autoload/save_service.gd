extends Node
## SaveService: versioned, offline save of world facts and the child's journey.
##
## The schema is versioned from day one. When the shape changes, bump
## SCHEMA_VERSION and add a migration from the previous version; old saves are
## upgraded step by step on load rather than discarded.

signal saved(path: String)
signal loaded(path: String)
signal autosave_failed

const SCHEMA_VERSION := 2
const DEFAULT_PATH := "user://saves/garden_1.json"

## Tests point this at a scratch file.
var path := DEFAULT_PATH
## World registers a callable returning {"position": [x,y,z], "facing": float}.
var player_provider: Callable
## Player state read from the last load, applied by World when it spawns.
var loaded_player: Dictionary = {}

## version -> Callable(Dictionary) -> Dictionary, upgrading from that version.
var _migrations := {
	0: _migrate_0_to_1,
	1: _migrate_1_to_2,
}


func has_save() -> bool:
	return FileAccess.file_exists(path)


func autosave() -> void:
	if not save_game():
		autosave_failed.emit()


func save_game() -> bool:
	# Keep the last good garden intact until the new one has been written
	# and checked. The temporary file shares its directory for the rename.
	var pending := path + ".tmp"
	var bytes := JSON.stringify(snapshot(), "\t").to_utf8_buffer()
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_bytes(pending) != bytes or DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.remove_absolute(pending)
		return false
	saved.emit(path)
	return true


func snapshot() -> Dictionary:
	var player := {}
	if player_provider.is_valid():
		player = player_provider.call()
	return {
		"schema_version": SCHEMA_VERSION,
		"days": Days.to_save(),
		"world": WorldState.to_save(),
		"invitations": Invitations.to_save(),
		"journal": Journal.to_save(),
		"observations": Observations.to_save(),
		"discovery": Discovery.to_save(),
		"player": player,
	}


func load_game() -> bool:
	if not has_save():
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return false
	var data := migrate(json.data)
	if data.is_empty():
		return false
	restore(data)
	loaded.emit(path)
	return true


func restore(data: Dictionary) -> void:
	Days.from_save(data.get("days", {}))
	WorldState.from_save(data.get("world", {}))
	Invitations.from_save(data.get("invitations", {}))
	Journal.from_save(data.get("journal", []))
	Observations.from_save(data.get("observations", []))
	Discovery.from_save(data.get("discovery", {}))
	loaded_player = data.get("player", {})


## JSON reads all numbers as floats, including the day and schema version.
static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


## Validate before changing any service. A partial save must not turn into
## an empty day-one garden which the next autosave would write over it.
static func _valid_shape(data: Dictionary, version: int) -> bool:
	if version == SCHEMA_VERSION and not data.has_all(["world", "days", "invitations", "journal", "observations", "discovery", "player"]):
		return false
	if not data.get("world", data.get("flags") if version == 0 else null) is Dictionary:
		return false
	for key: String in ["days", "invitations", "discovery", "player"]:
		if not data.get(key, {}) is Dictionary:
			return false
	var day: Variant = data.get("days", {}).get("current_day", 1 if version < SCHEMA_VERSION else null)
	if not _number(day) or day < 1 or day != int(day):
		return false
	for visited: Variant in data.get("discovery", {}).values():
		if not _number(visited):
			return false
	if not data.get("journal", []) is Array or not data.get("observations", []) is Array:
		return false
	for entry: Variant in data.get("journal", []):
		if not entry is Dictionary or not _number(entry.get("day")) or not entry.has_all(["kind", "text", "ref"]):
			return false
	var player: Dictionary = data.get("player", {})
	if player.has("position"):
		var p: Variant = player["position"]
		if not p is Array or p.size() != 3 or not _number(player.get("facing", 0)):
			return false
		for coord: Variant in p:
			if not _number(coord):
				return false
	return true


## Upgrades older saves to SCHEMA_VERSION. Returns {} for saves from the future.
func migrate(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("schema_version", 0)
	if not _number(raw) or raw < 0 or raw != int(raw):
		return {}
	var version := int(raw)
	if version > SCHEMA_VERSION:
		push_error("SaveService: save is from a newer version (%d)" % version)
		return {}
	if not _valid_shape(data, version):
		return {}
	while version < SCHEMA_VERSION:
		data = _migrations[version].call(data)
		version += 1
		data["schema_version"] = version
	return data


func delete_save() -> void:
	for file: String in [path, path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Resets every service for a brand-new garden.
func new_game() -> void:
	Days.reset()
	WorldState.reset()
	Invitations.reset()
	Journal.reset()
	Observations.reset()
	Discovery.reset()
	loaded_player = {}


## Pre-release prototype saves kept facts under "flags" and had no player block.
func _migrate_0_to_1(data: Dictionary) -> Dictionary:
	if data.has("flags") and not data.has("world"):
		data["world"] = data["flags"]
		data.erase("flags")
	if not data.has("player"):
		data["player"] = {}
	return data


## Test builds before the Monday-to-Sunday week numbered the later days
## differently, so a save past day 5 may point at the wrong letter. The world
## facts say how far the child really got: resume on the first week-2 day
## whose work isn't done yet (or the free Saturday after it all), with that
## day's letter waiting. Animals were "stroked" then; now they are petted.
func _migrate_1_to_2(data: Dictionary) -> Dictionary:
	var world: Dictionary = data.get("world", {})
	for key: String in world.keys():
		if key.begins_with("animals.") and key.ends_with(".stroked_day"):
			world[key.replace(".stroked_day", ".petted_day")] = world[key]
			world.erase(key)
	var days: Dictionary = data.get("days", {})
	if int(days.get("current_day", 1)) <= 5:
		return data
	var resume := 13 # all of week 2 done: the free Saturday
	for step: Array in [[8, "village.flour_day"], [9, "village.baked_day"], [10, "orchard.planted"], [11, "valley.pond_day"]]:
		if not world.has(step[1]):
			resume = step[0]
			break
	if resume == 13 and str(world.get("npc.ruth.card", "")) != "given":
		resume = 12
	days["current_day"] = resume
	data["days"] = days
	data["invitations"] = {"pending_id": "" if resume == 13 else "inv_day_%03d" % resume}
	return data
