extends RefCounted
## The children, as the Parent Academy sees them: who they are and what their
## gardens show they have done. It only reads. The open garden is read from
## the running game, the others from their saved files, without loading them.
##
## A child here: {key, slot, name, open, day, level, facts, progress, journal}
## `progress` is evidence, never a verdict: lesson id -> {
##   times      how often it was finished in the garden
##   last_day   the garden day it was last finished on
##   started, set_aside, help, fixed, alone   from the garden's own notebook
##   minutes    spent telling a Bible story (stories have only this and times)
##   practised  how often it was finished in direct practice (child_plan.gd)
##   again      the last visit was set aside, or asked for help }
## Finishing something is not mastering it, and nothing here says so. When the
## Learning Orchard brings its evidence, `evidence` is the place for it.

const Family := preload("res://scripts/family.gd")
const Profile := preload("res://scripts/child_profile.gd")

## Tests and the preview give their own children: a function returning
## [{slot, open, data}], where data has the shape of a garden's save.
static var roster := Callable()
## Something with `for_child(facts, observations) -> Dictionary` of lesson id
## -> Dictionary. What it returns is laid over `progress`.
static var evidence: Object


static func children() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for garden: Dictionary in roster.call() if roster.is_valid() else _gardens():
		var data: Dictionary = garden.data
		if data.has("world"):
			out.append(_child(int(garden.slot), bool(garden.get("open", false)), data))
	return out


static func _gardens() -> Array:
	var out := []
	for slot in range(1, SaveService.GARDENS + 1):
		var open := Settings.garden_active and slot == SaveService.active_slot()
		out.append({"slot": slot, "open": open, "data": SaveService.snapshot() if open else SaveService.garden_data(slot)})
	return out


static func _child(slot: int, open: bool, data: Dictionary) -> Dictionary:
	var facts: Dictionary = data.world
	var raw: Variant = facts.get("player.name", "")
	var name := Profile.clean(raw) if raw is String else ""
	var level: Variant = facts.get("family.settings.work_level", Settings.device_value("work_level") if slot == 1 else "younger")
	return {
		"key": Family.identity(slot, facts), "slot": slot, "open": open,
		"name": name if not name.is_empty() else "Garden %d" % slot,
		"icon": Family.MARKS[clampi(slot, 1, Family.MARKS.size()) - 1],
		"day": int(data.get("days", {}).get("current_day", 1)),
		"level": level if level is String else "younger",
		"facts": facts, "journal": data.get("journal", []),
		"progress": progress(facts, data.get("observations", [])),
	}


static func progress(facts: Dictionary, observations: Array) -> Dictionary:
	var out := {}
	for key: String in facts:
		if key.begins_with("activity.") and key.ends_with(".completed"):
			var id := key.trim_prefix("activity.").trim_suffix(".completed")
			if Content.get_activity(id):
				_entry(out, id).times = _whole(facts[key])
				out[id].last_day = _whole(facts.get("activity.%s.last_day" % id, 0))
	var asked := {} # lessons in which help was asked for since they were begun
	for e: Variant in observations:
		if not e is Dictionary or Content.get_activity(str(e.get("activity", ""))) == null:
			continue
		var id := str(e.activity)
		var one := _entry(out, id)
		match str(e.get("kind", "")):
			"activity_started":
				one.started += 1
				asked.erase(id)
			"help_requested":
				one.help += 1
				asked[id] = true
			"self_correction":
				one.fixed += 1
			"activity_set_aside":
				one.set_aside += 1
				one.again = true
			"activity_completed":
				one.alone += 0 if asked.has(id) else 1
				one.again = asked.has(id)
			"retold":
				var held: Variant = e.get("data")
				one.minutes += _whole(held.get("seconds", 0)) / 60.0 if held is Dictionary else 0.0
	for id: String in out:
		if Content.get_activity(id).ends_quietly():
			# A story or a prayer was chosen. That is all anybody is told.
			out[id].merge({"help": 0, "fixed": 0, "alone": 0, "set_aside": 0, "again": false}, true)
	if is_instance_valid(evidence) and evidence.has_method("for_child"):
		var more: Variant = evidence.call("for_child", facts, observations)
		for id: Variant in more if more is Dictionary else {}:
			if id is String and more[id] is Dictionary and Content.get_activity(id):
				_entry(out, id).merge(more[id], true)
	return out


static func _entry(out: Dictionary, id: String) -> Dictionary:
	return out.get_or_add(id, {"times": 0, "last_day": 0, "started": 0, "set_aside": 0, "help": 0, "fixed": 0, "alone": 0, "minutes": 0.0, "practised": 0, "again": false})


static func _whole(value: Variant) -> int:
	return int(value) if value is int or value is float else (1 if value is bool and value else 0)


## What is known about one lesson, as sentences a parent can read.
static func said(known: Dictionary, quiet := false) -> PackedStringArray:
	var out := PackedStringArray()
	var times := int(known.get("times", 0))
	if quiet:
		if times > 0:
			out.append("Chosen %s in the chapel." % often(times))
		if float(known.get("minutes", 0.0)) >= 1.0:
			out.append("About %d min spent retelling with the figures." % ceili(known.minutes))
		if int(known.get("practised", 0)) > 0:
			out.append("Opened %s from here." % often(known.practised))
		return out
	if times > 0:
		out.append("Finished %s in the garden, last on garden day %d." % [often(times), known.last_day])
	elif int(known.get("started", 0)) > 0:
		out.append("Begun, and not finished yet.")
	if int(known.get("alone", 0)) > 0:
		out.append("Finished %s without asking to be shown." % often(known.alone))
	if int(known.get("help", 0)) > 0:
		out.append("Asked to be shown %s." % often(known.help))
	if int(known.get("fixed", 0)) > 0:
		out.append("Noticed and mended something %s." % often(known.fixed))
	if int(known.get("practised", 0)) > 0:
		out.append("Practised %s from here." % often(known.practised))
	return out


static func often(n: int) -> String:
	return ["never", "once", "twice"][n] if n < 3 else "%d times" % n
