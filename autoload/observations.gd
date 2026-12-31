extends Node
## LearningObservationService: a local, offline log of what the child chose
## and did, for grown-ups who want to observe rather than hover.
##
## Deliberately records work, not worth: activities chosen and revisited,
## self-corrections, help requested, time spent retelling. It never scores
## prayer or Scripture and never infers faith, virtue or obedience.
##
## It keeps only what the grown-ups' page shows: no clock times, no list of
## mistakes, no words attempted. Steps still report every event they notice
## (tests listen for them), but anything else is dropped here. A later
## feature that needs more adds it back, with the privacy notes
## (docs/REVIEW.md).

signal recorded(entry: Dictionary)

const MAX_ENTRIES := 2000
## Per-activity events the summary reads.
const ACTIVITY_KINDS := ["activity_started", "activity_completed", "activity_set_aside", "self_correction", "help_requested", "read_aloud_requested", "retold"]
## Events the summary counts across the whole game.
const GAME_KINDS := ["real_world_marked"]

var _entries: Array[Dictionary] = []
var _text := preload("res://scripts/kept_text.gd").new()


## True when the grown-ups' page uses this kind of event.
static func keeps(kind: String, activity_id: String) -> bool:
	return kind in GAME_KINDS or (kind in ACTIVITY_KINDS and not activity_id.is_empty())


func record(kind: String, activity_id: String = "", data: Dictionary = {}) -> void:
	if not keeps(kind, activity_id):
		return
	var entry := {
		"day": Days.current_day,
		"kind": kind,
		"activity": activity_id,
		"data": _kept_data(kind, data),
	}
	_entries.append(entry)
	if _entries.size() > MAX_ENTRIES:
		# A hundred at a time, so the text kept for the rest lasts a while.
		_entries = _entries.slice(100)
	recorded.emit(entry)


func entries() -> Array[Dictionary]:
	return _entries


func count(kind: String, activity_id: String = "") -> int:
	var n := 0
	for e in _entries:
		if e["kind"] == kind and (activity_id.is_empty() or e["activity"] == activity_id):
			n += 1
	return n


## Plain-language notes for the grown-ups' page, e.g.
## "Set the Table: completed 2 times (1 by choice after the first time)."
func summarize() -> PackedStringArray:
	var lines := PackedStringArray()
	var by_activity := {}
	for e in _entries:
		if e["activity"].is_empty():
			continue
		var stats: Dictionary = by_activity.get_or_add(e["activity"], {
			"started": 0, "completed": 0, "set_aside": 0, "self_corrections": 0,
			"help": 0, "read_aloud": 0, "retell_seconds": 0, "heard": 0, "unheard": 0,
		})
		match e["kind"]:
			"activity_started": stats["started"] += 1
			"activity_completed":
				stats["completed"] += 1
				if e["data"].get("heard") is bool:
					stats["heard" if e["data"]["heard"] else "unheard"] += 1
			"activity_set_aside": stats["set_aside"] += 1
			"self_correction": stats["self_corrections"] += 1
			"help_requested": stats["help"] += 1
			"read_aloud_requested": stats["read_aloud"] += 1
			"retold": stats["retell_seconds"] += int(e["data"].get("seconds", 0))
	for activity_id: String in by_activity:
		var s: Dictionary = by_activity[activity_id]
		var def := Content.get_activity(activity_id)
		var title: String = def.title if def else activity_id
		var parts := PackedStringArray()
		if def and def.is_reflection():
			# Report only that the material was chosen and how long it was used.
			parts.append("chosen %d time%s" % [s["started"], _plural(s["started"])])
			if s["retell_seconds"] > 0:
				parts.append("about %d min spent retelling with the figures" % ceili(s["retell_seconds"] / 60.0))
		elif s["completed"] == 0:
			parts.append("started %d time%s" % [s["started"], _plural(s["started"])])
		else:
			parts.append("completed %d time%s" % [s["completed"], _plural(s["completed"])])
			if s["completed"] > 1:
				parts.append("returned to it by choice %d time%s" % [s["completed"] - 1, _plural(s["completed"] - 1)])
			if s["self_corrections"] > 0:
				parts.append("noticed and fixed %d thing%s on their own" % [s["self_corrections"], _plural(s["self_corrections"])])
			if s["set_aside"] > 0:
				parts.append("set it aside to finish later %d time%s" % [s["set_aside"], _plural(s["set_aside"])])
		if s["help"] > 0:
			parts.append("asked to be shown %d time%s" % [s["help"], _plural(s["help"])])
		if s["read_aloud"] > 0:
			parts.append("asked to hear instructions read aloud %d time%s" % [s["read_aloud"], _plural(s["read_aloud"])])
		if s["unheard"] > 0:
			parts.append("did the reading in it without the voice %d time%s" % [s["unheard"], _plural(s["unheard"])])
		if s["heard"] > 0:
			parts.append("had some of its words read aloud %d time%s" % [s["heard"], _plural(s["heard"])])
		lines.append("%s: %s." % [title, ", ".join(parts)])
	var marked := count("real_world_marked")
	if marked > 0:
		lines.append("Marked %d real-world invitation%s as tried." % [marked, _plural(marked)])
	return lines


## For a demonstration on a longer lesson, keep only the numbered part.
## Read saved and open gardens equally cautiously.
static func help_part(data: Variant) -> int:
	var part: Variant = data.get("part") if data is Dictionary else null
	if (part is int or part is float) and part >= 1 and part <= 64 and part == int(part):
		return int(part)
	return 0


## The minutes spent retelling, and which board was finished: its work level,
## whether a grown-up opened it for practice and, where the child was asked to
## read, whether the voice read any of those words out. Yes or no, never which
## words or how often. Every other detail is dropped.
static func _kept_data(kind: String, data: Dictionary) -> Dictionary:
	if kind == "retold":
		return {"seconds": int(data.get("seconds", 0))}
	if kind == "help_requested":
		var part := help_part(data)
		return {"part": part} if part else {}
	var out := {}
	if kind == "activity_completed":
		if data.get("level") in LearningRecord.LEVELS:
			out["level"] = data["level"]
		if data.get("practice") == true:
			out["practice"] = true
		if data.get("heard") is bool:
			out["heard"] = data["heard"]
	return out


static func _plural(n: int) -> String:
	return "" if n == 1 else "s"


func reset() -> void:
	_entries.clear()


func to_save() -> Array:
	return _entries.duplicate(true)


## The same as JSON (see SaveService.save_text).
func save_text() -> String:
	return _text.of(_entries)


## Older saves also held clock times, mistakes and durations; loading keeps
## only what record() would keep now, so the next save no longer has them.
func from_save(data: Array) -> void:
	_entries.clear()
	for e: Variant in data:
		if e is Dictionary and keeps(str(e.get("kind", "")), str(e.get("activity", ""))):
			var kind := str(e["kind"])
			var data_in: Variant = e.get("data", {})
			_entries.append({
				"day": int(e.get("day", 0)),
				"kind": kind,
				"activity": str(e.get("activity", "")),
				"data": _kept_data(kind, data_in if data_in is Dictionary else {}),
			})
