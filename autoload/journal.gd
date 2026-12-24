extends Node
## JournalService: the child's own record of invitations received, work done
## and optional real-world invitations. Written in the child's voice, never graded.

signal entry_added(entry: Dictionary)
signal changed

var _entries: Array[Dictionary] = []
var _text := preload("res://scripts/kept_text.gd").new()


func add(kind: String, text: String, ref: String = "", details: Dictionary = {}) -> void:
	# The same invitation or real-world prompt is only journaled once per day.
	if kind != "work" and has_entry(kind, ref, Days.current_day):
		return
	var entry := {"day": Days.current_day, "kind": kind, "text": text, "ref": ref, "tried": false}
	if not details.is_empty():
		entry["details"] = details
	_entries.append(entry)
	entry_added.emit(entry)
	changed.emit()


func has_entry(kind: String, ref: String, day: int = -1) -> bool:
	return not find_entry(kind, ref, day).is_empty()


func find_entry(kind: String, ref: String, day: int = -1) -> Dictionary:
	for e in _entries:
		if e["kind"] == kind and e["ref"] == ref and (day < 0 or e["day"] == day):
			return e
	return {}


## Children may tick a real-world invitation as tried. Not ticking it costs nothing.
func mark_tried(entry: Dictionary, tried: bool) -> void:
	if entry.get("tried") == tried:
		return
	entry["tried"] = tried
	if tried:
		Observations.record("real_world_marked", "", {"ref": entry["ref"]})
	changed.emit()


func entries() -> Array[Dictionary]:
	return _entries


func days_with_entries() -> Array[int]:
	var out: Array[int] = []
	for e in _entries:
		if not out.has(e["day"]):
			out.append(e["day"])
	out.sort()
	return out


func entries_for_day(day: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for e in _entries: # (no filter: the calendar asks some thirty times)
		if e["day"] == day:
			found.append(e)
	return found


func reset() -> void:
	_entries.clear()
	changed.emit()


func to_save() -> Array:
	return _entries.duplicate(true)


## The same as JSON (see SaveService.save_text).
func save_text() -> String:
	return _text.of(_entries)


func from_save(data: Array) -> void:
	_entries.clear()
	for e: Variant in data:
		if e is Dictionary:
			e["day"] = int(e.get("day", 0))
			_entries.append(e)
	changed.emit()
