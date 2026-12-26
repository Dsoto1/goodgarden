extends RefCounted
## The children, as the Parent Academy sees them: who they are and what their
## gardens show they have done. It only reads. The open garden is read from
## the running game, the others from their saved files, without loading them.
##
## A child here: {key, slot, name, open, day, level, garden, facts, progress,
## journal}. `garden` has the shape of a save, and nobody changes it. known()
## adds `progress`: evidence, never a verdict. lesson id -> {
##   times      how often it was finished, in the village or as practice
##   last_day   the garden day it was last finished on
##   days       on how many garden days (0 when that wasn't kept)
##   known      false when only the times and the last day are real
##   started, set_aside, help, fixed, alone   from the garden's own notebook
##   minutes    spent telling a Bible story (stories have only this and times)
##   again      the last visit was set aside, or asked for help }
##   states     what the Learning Orchard makes of it ("reviewed", …)
##   shows      skills it has shown the child doing alone, as ids
## Finishing something is not mastering it, and nothing here says so.

const Family := preload("res://scripts/family.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Profile := preload("res://scripts/child_profile.gd")

## Tests and the preview give their own children: a function returning
## [{slot, open, data}], where data has the shape of a garden's save.
static var roster := Callable()
## Something with `for_child(facts, observations, record) -> Dictionary` of
## lesson id -> Dictionary, laid over `progress`. Without one the Learning
## Orchard's judgement is asked, when it is in the game.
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
		"garden": data, "facts": facts, "journal": data.get("journal", []),
	}


## The same child with `progress`. It takes a while to work out, so only the
## one a parent looks at gets it.
static func known(one: Dictionary) -> Dictionary:
	if not one.has("progress"):
		one["progress"] = progress(one.facts, one.garden.get("observations", []))
	return one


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
	var record := Link.record(facts)
	for id: String in record:
		if Content.get_activity(id) and int(record[id].times) > 0:
			var one := _entry(out, id)
			one.merge({"times": record[id].times, "last_day": record[id].last, "days": record[id].days, "known": record[id].known}, true)
			if record[id].known: # the notebook forgets, the record doesn't
				one.alone = record[id].alone
	for id: String in out:
		if Content.get_activity(id).ends_quietly():
			# A story or a prayer was chosen. That is all anybody is told.
			out[id].merge({"help": 0, "fixed": 0, "alone": 0, "set_aside": 0, "again": false}, true)
	var judge: Object = evidence if is_instance_valid(evidence) else Registry.judge()
	if judge and judge.has_method("for_child"):
		var more: Variant = judge.call("for_child", facts, observations, record)
		for id: Variant in more if more is Dictionary else {}:
			if id is String and more[id] is Dictionary and Content.get_activity(id):
				_entry(out, id).merge(more[id], true)
	return out


static func _entry(out: Dictionary, id: String) -> Dictionary:
	return out.get_or_add(id, {"times": 0, "last_day": 0, "started": 0, "set_aside": 0, "help": 0, "fixed": 0, "alone": 0, "minutes": 0.0, "days": 0, "again": false})


static func _whole(value: Variant) -> int:
	return int(value) if value is int or value is float else (1 if value is bool and value else 0)


## What is known about one lesson, as sentences a parent can read.
static func said(known: Dictionary, quiet := false) -> PackedStringArray:
	var out := PackedStringArray()
	var times := int(known.get("times", 0))
	if quiet:
		if times > 0:
			out.append("Chosen %s." % often(times))
		if float(known.get("minutes", 0.0)) >= 1.0:
			out.append("About %d min spent retelling with the figures." % ceili(known.minutes))
		return out
	if times > 0:
		out.append("Finished %s, last on garden day %d." % [often(times), known.last_day])
	elif int(known.get("started", 0)) > 0:
		out.append("Begun, and not finished yet.")
	if int(known.get("alone", 0)) > 0:
		out.append("Finished %s without asking to be shown." % often(known.alone))
	if int(known.get("help", 0)) > 0:
		out.append("Asked to be shown %s." % often(known.help))
	if int(known.get("fixed", 0)) > 0:
		out.append("Noticed and mended something %s." % often(known.fixed))
	if "reviewed" in known.get("states", []):
		out.append("Came back to it on another day.")
	if "applied" in known.get("states", []):
		out.append("Used the same skill in other work too.")
	if times > 0 and not known.get("known", true) and int(known.get("alone", 0)) + int(known.get("help", 0)) == 0:
		out.append("The garden didn’t keep how it went.")
	return out


static func often(n: int) -> String:
	return ["never", "once", "twice"][n] if n < 3 else "%d times" % n
