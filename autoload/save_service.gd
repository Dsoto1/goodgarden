extends Node
## SaveService: versioned, offline save of world facts and the child's journey.
##
## The schema is versioned from day one. When the shape changes, bump
## SCHEMA_VERSION and add a migration from the previous version; old saves are
## upgraded step by step on load rather than discarded.

signal saved(path: String)
signal loaded(path: String)
signal autosave_failed
signal browser_storage_delayed

var _browser := preload("res://scripts/web_checkpoint.gd").new()
var _revision := 0
var _warned_delay := false
var changed_elsewhere := false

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


const GARDENS := 6
## A seventh place, for a grown-up's try at any day of the year (see
## scripts/trial_garden.gd). It is never counted among the family's gardens.
const TRIAL := 7


func garden_path(slot: int) -> String:
	assert(slot >= 1 and slot <= TRIAL)
	return "user://saves/garden_%d.json" % slot


func active_slot() -> int:
	if path == DEFAULT_PATH:
		return 1
	for slot in range(2, TRIAL + 1):
		if path == garden_path(slot):
			return slot
	return 0 # tools and isolated tests


func _web_slot() -> bool:
	return OS.has_feature("web") and active_slot() > 0


## Never load a preview into game services or advance the open tab's
## checkpoint. An unreadable garden still occupies its place.
func garden_data(slot: int) -> Dictionary:
	var file := garden_path(slot)
	var quick := _browser.peek(slot) if OS.has_feature("web") else ""
	var exists := FileAccess.file_exists(file)
	if not exists and quick.is_empty():
		return {}
	var disk := _decode(FileAccess.get_file_as_string(file)) if exists else {}
	var data := _choose_snapshot(disk, _decode(quick))
	if data.is_empty():
		return {"unavailable": true}
	return data


func garden_info(slot: int) -> Dictionary:
	var data := garden_data(slot)
	if not data.has("world"):
		return data
	var nickname := preload("res://scripts/child_profile.gd").clean(str(data.world.get("player.name", "")))
	return {"name": nickname, "revision": _sequence(data), "day": int(data.get("days", {}).get("current_day", 1))}


## In the browser, calls `save` when the page is put away or closed.
func when_leaving(save: Callable) -> void:
	if OS.has_feature("web"):
		_browser.when_leaving(save)


func has_save() -> bool:
	return FileAccess.file_exists(path) or (_web_slot() and not _browser.peek(active_slot()).is_empty())


func autosave() -> void:
	if not save_game():
		autosave_failed.emit()


func save_game() -> bool:
	# Even a temporary file can trigger a sync of this tab's entire older
	# filesystem. Reject stale tabs before touching it, then check at commit.
	if _web_slot() and _browser.changed():
		changed_elsewhere = true
		return false
	# Keep the last good garden intact until the new one has been written
	# and checked. The temporary file shares its directory for the rename.
	var pending := path + ".tmp"
	var text := save_text(_revision + 1 if _web_slot() else 0)
	var bytes := text.to_utf8_buffer()
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_bytes(pending) != bytes:
		DirAccess.remove_absolute(pending)
		return false
	if _web_slot():
		var status := _browser.write(text)
		changed_elsewhere = status == "changed"
		# An older tab losing focus must not rewind another child's session.
		if changed_elsewhere or (status != "ok" and not OS.is_userfs_persistent()):
			DirAccess.remove_absolute(pending)
			return false
		if status != "ok" and not _warned_delay:
			_warned_delay = true
			browser_storage_delayed.emit()
		_revision += 1
	if not _install_file(pending):
		DirAccess.remove_absolute(pending)
		return false
	saved.emit(path)
	return true


## Web's in-memory filesystem can keep the displaced file (and its whole
## buffer) under the same name on each overwrite. Move it aside first and
## unlink it after success. Native builds keep their single atomic rename.
func _install_file(pending: String) -> bool:
	if not _web_slot() or not FileAccess.file_exists(path):
		return DirAccess.rename_absolute(pending, path) == OK
	var previous := path + ".previous"
	if DirAccess.rename_absolute(path, previous) != OK:
		return false
	if DirAccess.rename_absolute(pending, path) != OK:
		DirAccess.rename_absolute(previous, path)
		return false
	DirAccess.remove_absolute(previous)
	return true


func snapshot() -> Dictionary:
	var data := _short_parts()
	data["journal"] = Journal.to_save()
	data["observations"] = Observations.to_save()
	return data


## Everything but the two long lists.
func _short_parts() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"days": Days.to_save(),
		"world": WorldState.to_save(),
		"invitations": Invitations.to_save(),
		"discovery": Discovery.to_save(),
		"player": player_provider.call() if player_provider.is_valid() else {},
	}


## The snapshot as text for the file, letter for letter what JSON.stringify
## makes of it, but without writing out every old journal page again.
func save_text(revision := 0) -> String:
	var data := _short_parts()
	if revision > 0:
		data["revision"] = revision
	var lists := {"journal": Journal.save_text(), "observations": Observations.save_text()}
	var parts := PackedStringArray()
	for key: String in ["days", "discovery", "invitations", "journal", "observations", "player", "revision", "schema_version", "world"]:
		if lists.has(key) or data.has(key):
			parts.append("\"%s\":%s" % [key, lists[key] if lists.has(key) else JSON.stringify(data[key])])
	return "{%s}" % ",".join(parts)


func _file_data() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return _decode(FileAccess.get_file_as_string(path))


static func _decode(text: String) -> Dictionary:
	var json := JSON.new()
	if not text.is_empty() and json.parse(text) == OK and json.data is Dictionary:
		return json.data
	return {}


## Revision numbers only order snapshots. No dates or clock times are kept.
static func _sequence(data: Dictionary) -> int:
	var n: Variant = data.get("revision", 0)
	if not _number(n) or n < 0 or n > 9007199254740990 or n != int(n):
		return -1
	return int(n)


func _choose_snapshot(disk: Dictionary, quick: Dictionary) -> Dictionary:
	var best := {}
	for raw: Dictionary in [disk, quick]:
		var version: Variant = raw.get("schema_version", 0)
		# Never roll back a newer game format by falling back to an older copy.
		if _number(version) and version > SCHEMA_VERSION:
			return {}
		if raw.is_empty() or _sequence(raw) < 0 or (not best.is_empty() and _sequence(raw) <= _sequence(best)):
			continue
		var candidate := migrate(raw)
		if not candidate.is_empty():
			best = candidate
	return best


func load_game() -> bool:
	var disk := _file_data()
	var data := _choose_snapshot(disk, _decode(_browser.read(active_slot()))) if _web_slot() else migrate(disk)
	if data.is_empty():
		return false
	_revision = _sequence(data)
	changed_elsewhere = false
	restore(data)
	save_text() # writes out all the old pages once here, not at the child's first find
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
	if _web_slot():
		_browser.clear(active_slot())
		_revision = 0
	for file: String in [path, path + ".tmp", path + ".previous"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Resets every service for a brand-new garden.
func new_game() -> void:
	if _web_slot():
		# A grown-up can replace a garden. Its first save must outrank
		# any older copy still being synced by the browser.
		_revision = maxi(0, maxi(_sequence(_file_data()), _sequence(_decode(_browser.read(active_slot())))))
		changed_elsewhere = false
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
