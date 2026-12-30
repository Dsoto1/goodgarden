extends RefCounted
## The judgement half of docs/design/LEARNING_CONTRACT.md: what one child's
## garden can honestly say about their learning. It is worked out each time
## from the record and the garden's notes. Nothing is stored or changed.
##
## Finishing work and showing a skill are kept apart. A board that hands back
## every wrong piece can always be finished, so finishing it alone doesn't
## show the skill by itself. Every state comes with the occasions behind it,
## and what the garden can't know is listed as unknown, never rounded up.
## Bible stories stop at "encountered", and prayers aren't read at all.
##
##   var learner := Learner.new(Curriculum.open())
##   learner.read(garden, LearningRecord.read(garden.world))   # any child
##   learner.add_home(LearningPlan.papers(child).get("items", []))   # a parent's words, kept apart
##   Observations.recorded.connect(learner.feed)   # while a page stays open

signal changed(skill_ids: Array)

const ALONE := "independent"
const OWN_WAY := "finished, with the board's help or in their own way"

var curriculum: Curriculum
var day := 1
var _skills := {} # skill -> {first: {state: day}, last, alone_days, alone_at_least, contexts, occasions, home, unsure, unknown}
var _lessons := {} # lesson -> {started, times, alone, days, first, last, known, minutes, home}
var _now := {} # the work open at the moment
var _touched := {} # skills changed since the last signal
var _sure_of := {} # what is sure of a lesson, by its level and days: see _sure


func _init(map: Curriculum) -> void:
	curriculum = map


## Read a garden in the shape SaveService.garden_data() gives, with the record
## as LearningRecord.read() gives it: {lesson: {times, alone, level, first,
## last, days, known}}. Without a record only the garden's own notes count.
func read(garden: Dictionary, record := {}) -> void:
	_skills.clear()
	_lessons.clear()
	_sure_of.clear()
	_now = {}
	day = int(garden.get("days", {}).get("current_day", 1))
	for entry: Variant in garden.get("observations", []):
		if entry is Dictionary:
			_take(entry)
	var facts: Dictionary = garden.get("world", {}) if garden.get("world") is Dictionary else {}
	for lesson: Variant in record:
		if lesson is String and record[lesson] is Dictionary:
			_take_row(lesson, record[lesson])
	_older_work(facts)
	_met_things(facts, garden.get("journal", []))
	_tell()


## One new entry from Observations.recorded.
func feed(entry: Dictionary) -> void:
	day = maxi(day, int(entry.get("day", day)))
	_take(entry)
	_tell()


## For the Parent Academy's `evidence`: what this map can add to each lesson
## of a child. {lesson: {states, known, shows}}.
func for_child(facts: Dictionary, observations: Array, record := {}) -> Dictionary:
	var one: RefCounted = get_script().new(curriculum)
	one.read({"world": facts, "observations": observations}, record)
	var out := {}
	for id: String in one.lessons_met():
		var said: Dictionary = one.lesson(id)
		out[id] = {"states": said["states"], "known": said["known"], "shows": one.shown_by(id)}
	return out


func _tell() -> void:
	if not _touched.is_empty():
		var ids := _touched.keys()
		_touched = {}
		changed.emit(ids)


# --- The garden's notes -------------------------------------------------------

func _take(entry: Dictionary) -> void:
	var id := str(entry.get("activity", ""))
	var kind := str(entry.get("kind", ""))
	var on := int(entry.get("day", 0))
	var def := Content.get_activity(id)
	if def == null or def.prayer:
		return
	if kind == "activity_started" or _now.get("lesson", "") != id:
		# Old entries are trimmed from the front, so the first may lack its start.
		_now = {"lesson": id, "help": 0, "put_back": 0}
		_seen(id, on)
		_lesson(id)["started"] += 1
		for touch in _sure(id, "", on):
			_mark(touch["skill"], "encountered", on, id, touch, "opened")
	var extra: Dictionary = entry.get("data", {}) if entry.get("data") is Dictionary else {}
	match kind:
		"help_requested": _now["help"] += 1
		"self_correction": _now["put_back"] += 1
		"retold": _lesson(id)["seconds"] += int(extra.get("seconds", 0))
		"activity_completed":
			var l := _lesson(id)
			l["times"] += 1
			if on not in l["days"]:
				l["days"].append(on)
			if _now["help"] == 0:
				l["alone"] += 1
			else:
				l["helped"] = true
			if not def.is_reflection():
				_finished(id, on, extra)
			_now = {}
		"activity_set_aside":
			# Opened and left is only met. Signs of work make it tried.
			if _now["help"] + _now["put_back"] > 0 and not def.is_reflection():
				for touch in _sure(id, "", on):
					if touch["as"] != "met":
						_mark(touch["skill"], "attempted", on, id, touch, "set aside")
			_now = {}


func _finished(id: String, on: int, extra: Dictionary) -> void:
	# A note that gives its level also says when it was practice. An older one
	# gives neither.
	var practice: Variant = extra.get("practice", false if extra.has("level") else null)
	for touch in _sure(id, str(extra.get("level", "")), on, practice):
		var skill := str(touch["skill"])
		_mark(skill, "encountered", on, id, touch, "opened")
		if touch["as"] == "met":
			continue
		_mark(skill, "attempted", on, id, touch, "finished")
		if touch["as"] == "practised":
			_occasion(skill, on, id, touch, OWN_WAY)
			continue
		if _now["help"] > 0:
			_mark(skill, "assisted", on, id, touch, "finished after asking to be shown")
			continue
		var doubt := doubt_for(touch, _now["put_back"], extra.get("heard"))
		if doubt.is_empty():
			_mark(skill, ALONE, on, id, touch, "finished without asking to be shown")
			_alone_on(skill, on)
		else:
			_occasion(skill, on, id, touch, doubt)


## Why finishing alone doesn't show the skill, or "". `put_back` is how many
## pieces came back, or -1 when that isn't known. `heard` is whether the voice
## read out words the child was asked to read, or null when that isn't known.
func doubt_for(touch: Dictionary, put_back: int, heard: Variant = null) -> String:
	if curriculum.skill(touch["skill"]).get("own_reading", false):
		if not heard is bool:
			return "the words may have been read aloud"
		if heard:
			return "some of the words were read aloud"
	if touch["as"] == "guided":
		if touch["board"] not in curriculum.notes_put_backs or put_back < 0:
			return "the board gives back pieces that don't fit, and that isn't kept"
		if put_back > 0:
			return "some pieces came back and were moved"
	return ""


## The links that hold whatever is unknown: the level when it wasn't kept, and
## the board of a repeated job when only a total is left (`on` below 0). Each
## counts at its weakest evidence. Skills that only some of them ask for are
## listed as unsure.
func _sure(id: String, level: String, on: int, practice: Variant = null) -> Array[Dictionary]:
	# Practice opens the usual board on any day, and the notes don't say which
	# it was. So on a repeated job's special morning only what both boards ask
	# for is sure, unless the note is new enough to say (_finished).
	var usual := Content.get_activity(id)
	var dates: Array[int] = [on]
	if on < 0:
		dates = curriculum.board_days(id)
	elif practice == true or usual.on_day(on) == usual:
		dates = [0]
	elif practice == null:
		dates = [0, on]
	# The same work comes up many times in a year of notes.
	var key := "%s|%s|%s" % [id, level, dates]
	if _sure_of.has(key):
		return _sure_of[key]
	var out: Array[Dictionary] = []
	_sure_of[key] = out
	var asked: Array[String] = []
	if curriculum.level_order(level) >= 0:
		asked.append(curriculum.played_level(level))
	else:
		asked = curriculum.game_levels()
	var seen := {}
	for each in asked:
		for date in dates:
			for touch: Dictionary in curriculum.touches(id, each, date):
				seen.get_or_add(touch["skill"], []).append(touch)
	for skill: String in seen:
		var found: Array = seen[skill]
		if found.size() < asked.size() * dates.size():
			_list(skill, "unsure", id)
			continue
		var how := "checked"
		for touch: Dictionary in found:
			how = Curriculum.weaker(how, touch["as"])
		out.append({"skill": skill, "as": how, "board": found[0]["board"]})
	return out


# --- The record ----------------------------------------------------------------

## One row of the record. It outlasts the notes, but knows less: not which
## finish was alone on which day, nor whether pieces came back.
func _take_row(id: String, row: Dictionary) -> void:
	var def := Content.get_activity(id)
	var times := int(row.get("times", 0))
	if def == null or def.prayer or times < 1:
		return
	var known := bool(row.get("known", true))
	var alone := clampi(int(row.get("alone", 0)), 0, times) if known else 0
	var last := int(row.get("last", 0))
	var first := int(row.get("first", 0)) if int(row.get("first", 0)) > 0 else last
	var l := _lesson(id)
	l["times"] = maxi(l["times"], times)
	l["alone"] = maxi(l["alone"], alone)
	l["known"] = known
	# Without a first day some finishes are from before the record. They are
	# counted, and nobody knows how they went.
	var earlier := known and int(row.get("first", 0)) == 0
	l["first_known"] = known and not earlier
	l["helped"] = known and alone < times and not (earlier and alone > 0)
	l["day_count"] = int(row.get("days", 0)) if known else 0
	_seen(id, first)
	_seen(id, last)
	if def.is_reflection():
		return
	if not known:
		_unknown(id, last)
		return
	if earlier and alone > 0 and alone < times:
		_unknown(id, last)
	elif alone < times:
		for touch in _sure(id, "", -1):
			_mark(touch["skill"], "encountered", first, id, touch, "opened")
			if touch["as"] != "met":
				_mark(touch["skill"], "attempted", first, id, touch, "finished")
			if touch["as"] in ["checked", "guided"]:
				_mark(touch["skill"], "assisted", last, id, touch, "finished after asking to be shown")
	if alone == 0:
		return
	# At most one day is lost to each finish that wasn't alone.
	var alone_days := maxi(1, int(row.get("days", 1)) - (times - alone))
	for touch in _sure(id, str(row.get("level", "")), -1):
		var skill := str(touch["skill"])
		_mark(skill, "encountered", first, id, touch, "opened")
		if touch["as"] == "met":
			continue
		_mark(skill, "attempted", first, id, touch, "finished")
		if touch["as"] == "practised":
			_occasion(skill, first, id, touch, OWN_WAY)
			continue
		var doubt := doubt_for(touch, -1)
		if not doubt.is_empty():
			_occasion(skill, last, id, touch, doubt)
			continue
		_mark(skill, ALONE, last, id, touch, "finished without asking to be shown" if alone == times else "finished without asking to be shown, on this day or before it")
		if alone == times:
			_alone_on(skill, first)
			_alone_on(skill, last)
		var e := _entry(skill)
		e["alone_at_least"] = maxi(e["alone_at_least"], alone_days)
		if alone_days > 1 and not e["first"].has("reviewed"):
			e["first"]["reviewed"] = last


## Work the garden counted before it kept a record: it was finished, and
## nobody can say how.
func _older_work(facts: Dictionary) -> void:
	for key: String in facts:
		if not (key.begins_with("activity.") and key.ends_with(".completed")):
			continue
		var id := key.trim_prefix("activity.").trim_suffix(".completed")
		var def := Content.get_activity(id)
		var times := int(facts[key])
		if def == null or def.prayer or times <= int(_lessons.get(id, {}).get("times", 0)):
			continue
		var on := int(facts.get("activity.%s.last_day" % id, 0))
		var l := _lesson(id)
		l["known"] = false
		l["first_known"] = false
		l["times"] = times
		_seen(id, on)
		if not def.is_reflection():
			_unknown(id, on)


func _unknown(id: String, on: int) -> void:
	for touch in _sure(id, "", -1):
		_mark(touch["skill"], "encountered", on, id, touch, "opened")
		if touch["as"] != "met":
			_mark(touch["skill"], "attempted", on, id, touch, "finished, and how isn't known")
			_list(touch["skill"], "unknown", id)


# --- Rooms, songs and things found ----------------------------------------------

func _met_things(facts: Dictionary, journal: Variant) -> void:
	var refs := {} # ref -> first day
	var kinds := {}
	var tried := {}
	for e: Variant in journal if journal is Array else []:
		if not e is Dictionary:
			continue
		var on := int(e.get("day", 0))
		var ref := str(e.get("ref", ""))
		var kind := str(e.get("kind", ""))
		if kind == "found" and ref not in refs:
			refs[ref] = on
		if kind not in kinds:
			kinds[kind] = on
		if kind == "real_world" and e.get("tried", false) and ref not in tried:
			tried[ref] = on
	for id: String in curriculum.materials:
		var m: Dictionary = curriculum.materials[id]
		if m.get("private", false):
			continue
		var on := int(tried.get(id.trim_prefix("offline."), -1)) if m["kind"] == "offline" else _trace_day(m.get("trace", {}), facts, refs, kinds)
		if on < 0:
			continue
		_seen(id, on)
		for link: Dictionary in m.get("links", []):
			if link.get("turns", []).is_empty():
				_mark(str(link["skill"]), "encountered", on, id, link, "ticked by the child" if m["kind"] == "offline" else "found")
			else:
				_list(str(link["skill"]), "unsure", id)


func _trace_day(trace: Dictionary, facts: Dictionary, refs: Dictionary, kinds: Dictionary) -> int:
	if trace.has("journal_ref"):
		return int(refs.get(trace["journal_ref"], -1))
	if trace.has("journal_kind"):
		return int(kinds.get(trace["journal_kind"], -1))
	if trace.has("journal"):
		for ref: String in refs:
			if ref.begins_with(trace["journal"]):
				return int(refs[ref])
	if trace.has("fact"):
		for key: String in facts:
			if key.begins_with(trace["fact"]):
				# Most of these facts hold the day; a plain yes has no day.
				return int(facts[key]) if facts[key] is int or facts[key] is float else 0
	return -1


# --- A parent's own words ---------------------------------------------------------

## What a parent marked as done away from the screen: the "items" of
## LearningPlan.papers(child). They stand beside the garden's evidence and
## never change a state. A row may name its own "skills" when it is no lesson
## on the map (bread at Grandma's).
func add_home(items: Array) -> void:
	for item: Variant in items:
		if not item is Dictionary or item.get("by", "") != "parent" or item.get("state", "") != "done":
			continue
		var id := str(item.get("lesson", ""))
		if curriculum.materials.get(id, {}).get("private", false):
			continue
		# Real dates, as the plan keeps them. Never turned into garden days.
		if id.is_empty() and not item.get("skills") is Array:
			continue # the family's own, and nothing says what it practised
		var kept := {"lesson": id, "title": str(item.get("title", "")), "date": str(item.get("done_on", "")), "note": str(item.get("note", "")), "by": "parent"}
		if not id.is_empty():
			_lesson(id)["home"].append(kept)
		var named: Array = item.get("skills", []) if item.get("skills") is Array else []
		if named.is_empty():
			for level in curriculum.game_levels():
				for link: Dictionary in curriculum.links_of(id, level):
					if link["skill"] not in named:
						named.append(link["skill"])
		for skill: Variant in named:
			if skill is String and curriculum.skills.has(skill):
				_entry(skill)["home"].append(kept)
				_touched[skill] = true
	_tell()


# --- Keeping it --------------------------------------------------------------------

func _lesson(id: String) -> Dictionary:
	return _lessons.get_or_add(id, {"started": 0, "times": 0, "alone": 0, "helped": false, "first_known": true, "days": [], "day_count": 0, "first": -1, "last": -1, "known": true, "seconds": 0, "home": []})


func _seen(id: String, on: int) -> void:
	var l := _lesson(id)
	l["first"] = on if l["first"] < 0 else mini(l["first"], on)
	l["last"] = maxi(l["last"], on)


func _entry(skill: String) -> Dictionary:
	return _skills.get_or_add(skill, {"first": {}, "last": 0, "alone_days": [], "alone_at_least": 0, "contexts": {}, "occasions": [], "home": [], "unsure": [], "unknown": []})


func _list(skill: String, under: String, id: String) -> void:
	var ids: Array = _entry(skill)[under]
	if id not in ids:
		ids.append(id)


func _mark(skill: String, state: String, on: int, source: String, touch: Dictionary, why: String) -> void:
	var e := _entry(skill)
	e["first"][state] = mini(on, int(e["first"].get(state, on)))
	e["last"] = maxi(e["last"], on)
	_touched[skill] = true
	if state != "encountered":
		_occasion(skill, on, source, touch, why, state)
	if state != ALONE:
		return
	# Another lesson, with another board or in another place, is worth more
	# than the next pen sign.
	var def := Content.get_activity(source)
	e["contexts"]["%s|%s" % [touch.get("board", ""), def.location if def else ""]] = true
	if e["contexts"].size() > 1 and not e["first"].has("applied"):
		e["first"]["applied"] = on


func _alone_on(skill: String, on: int) -> void:
	var e := _entry(skill)
	if on not in e["alone_days"]:
		e["alone_days"].append(on)
	if e["alone_days"].size() > 1 and not e["first"].has("reviewed"):
		e["first"]["reviewed"] = on


## The furthest thing each lesson showed on a day. The last dozen are kept.
func _occasion(skill: String, on: int, source: String, touch: Dictionary, why: String, state := "attempted") -> void:
	var occasions: Array = _entry(skill)["occasions"]
	for one: Dictionary in occasions:
		if one["lesson"] == source and one["day"] == on:
			if state_order(state) >= state_order(one["state"]):
				one["state"] = state
				one["why"] = why
			return
	occasions.append({"day": on, "lesson": source, "as": touch.get("as", ""), "state": state, "why": why})
	if occasions.size() > 12:
		occasions.pop_front()


# --- Asking: lessons ------------------------------------------------------------------

## Everything the garden has a trace of, by id.
func lessons_met() -> Array[String]:
	var out: Array[String] = []
	for id: String in _lessons:
		if _lessons[id]["first"] >= 0:
			out.append(id)
	return out


## One lesson, by the contract's plain rules. `known` false means it was
## finished before the garden kept how: say so, and nothing more. `first` is 0
## when nobody knows the day.
func lesson(id: String) -> Dictionary:
	var l: Dictionary = _lessons.get(id, {})
	if l.is_empty() or l["first"] < 0:
		return {"lesson": id, "states": [], "times": 0, "known": true, "home": l.get("home", [])}
	var def := Content.get_activity(id)
	var reached := ["encountered"]
	if def and not def.is_reflection():
		if l["started"] > 0 or l["times"] > 0:
			reached.append("attempted")
		if l["known"]:
			if l["helped"]:
				reached.append("assisted")
			if l["alone"] > 0:
				reached.append(ALONE)
			if maxi(l["days"].size(), l["day_count"]) > 1:
				reached.append("reviewed")
	var out := {"lesson": id, "states": reached, "times": l["times"], "first": l["first"] if l["first_known"] else 0, "last": l["last"], "known": l["known"], "home": l["home"].duplicate(true)}
	if def and def.is_reflection():
		out["retold_minutes"] = ceili(l["seconds"] / 60.0)
	return out


## Skills this lesson has shown the child doing alone.
func shown_by(id: String) -> Array[String]:
	var out: Array[String] = []
	for skill: String in _skills:
		if _skills[skill]["occasions"].any(func(o: Dictionary) -> bool: return o["lesson"] == id and o["state"] == ALONE):
			out.append(skill)
	return out


## For "3 of the 7 counting lessons": the lessons that practise a skill, or a
## whole strand ("math.number"), at a level, and which of them were finished.
## Always a list a parent can open, never a part of a hundred.
func so_far(skill_or_strand: String, level := "") -> Dictionary:
	var ids: Array[String] = []
	for skill: String in curriculum.skills:
		if skill == skill_or_strand or skill.begins_with(skill_or_strand + "."):
			for row: Dictionary in curriculum.materials_for(skill, level):
				var id := str(row["material"])
				# A job that asks for it on some mornings only is left out:
				# finishing it says nothing about which morning it was.
				if Curriculum.is_activity(id) and row["as"] != "met" and row["days"].is_empty() and id not in ids:
					ids.append(id)
	ids.sort()
	return {"all": ids, "finished": ids.filter(func(id: String) -> bool: return int(_lessons.get(id, {}).get("times", 0)) > 0)}


# --- Asking: skills ----------------------------------------------------------------------

func state_order(state: String) -> int:
	for i in curriculum.states.size():
		if curriculum.states[i]["id"] == state:
			return i
	return -1


## Everything known about one skill. `states` lists each one reached, in
## order; `home` holds a parent's words, kept apart; `unknown` lists lessons
## finished before the garden kept how; `unsure` lists lessons that ask for
## this at one level, turn or morning only, when that wasn't kept.
func about(skill: String) -> Dictionary:
	var e: Dictionary = _skills.get(skill, {})
	var reached := []
	for state: Dictionary in curriculum.states:
		if e.get("first", {}).has(state["id"]):
			reached.append(state["id"])
	return {"skill": skill, "states": reached, "first": e.get("first", {}).duplicate(), "last_day": e.get("last", 0),
		"occasions": e.get("occasions", []).duplicate(true), "home": e.get("home", []).duplicate(true),
		"unknown": e.get("unknown", []).duplicate(), "unsure": e.get("unsure", []).duplicate()}


func has(skill: String, state: String) -> bool:
	return _skills.get(skill, {}).get("first", {}).has(state)


func shown_alone(skill: String) -> bool:
	return has(skill, ALONE)


## Whether the child has worked at it at all, here or at home. Used only to
## order suggestions: many skills can't show more than this in the garden, and
## that must not hold anyone back.
func worked_on(skill: String) -> bool:
	return has(skill, "attempted") or not _skills.get(skill, {}).get("home", []).is_empty()


## Skills with a state, newest work first; "" gives every subject.
func skills_with(state := "encountered", subject := "") -> Array[String]:
	var out: Array[String] = []
	for skill: String in _skills:
		if has(skill, state) and (subject.is_empty() or curriculum.skill(skill).get("subject", "") == subject):
			out.append(skill)
	out.sort_custom(func(a: String, b: String) -> bool: return _skills[a]["last"] > _skills[b]["last"] if _skills[a]["last"] != _skills[b]["last"] else a < b)
	return out


## Bible passages the child has met: how often a story was opened, heard to
## the end, and minutes of retelling with the figures. "understood" is always
## "not known": the garden never asks, and what a child believes isn't its to
## say.
func scripture() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for passage: String in curriculum.passages:
		var met := {"passage": passage, "label": tr(str(curriculum.passages[passage]["label"])), "reference": curriculum.cite(passage), "opened": 0, "heard": 0, "retold_minutes": 0, "last_day": 0, "home": [], "understood": "not known"}
		for id: String in curriculum.passages[passage].get("materials", []):
			var l: Dictionary = _lessons.get(id, {})
			if not l.is_empty():
				met["opened"] += maxi(l["started"], l["times"])
				met["heard"] += l["times"]
				met["retold_minutes"] += ceili(l["seconds"] / 60.0)
				met["last_day"] = maxi(met["last_day"], l["last"])
				met["home"].append_array(l["home"].duplicate(true))
		if met["opened"] > 0 or not met["home"].is_empty():
			out.append(met)
	return out


## One or two plain sentences for a grown-up. No percentages, no levels
## reached, no comparison: what happened, how often, and what isn't known.
func words(skill: String) -> String:
	var a := about(skill)
	var e: Dictionary = _skills.get(skill, {})
	var parts := PackedStringArray()
	var states: Array = a["states"]
	var alone := maxi(e.get("alone_days", []).size(), int(e.get("alone_at_least", 0)))
	if "applied" in states:
		parts.append(tr("Did this alone on at least %d days, in more than one kind of work or place.") % alone if alone > 1 else tr("Did this alone in more than one kind of work or place."))
	elif "reviewed" in states:
		parts.append(tr("Did this alone on at least %d days.") % alone)
	elif ALONE in states:
		parts.append(tr("Did this alone on one day. Another day will tell more."))
	elif "assisted" in states:
		parts.append(tr("Finished this after asking to be shown."))
	elif not a["unknown"].is_empty():
		parts.append(tr("Has finished work with this in it. How isn't known."))
	elif "attempted" in states:
		parts.append(tr("Has worked at this. The garden can't say how much was their own."))
	elif "encountered" in states:
		parts.append(tr("Has met this."))
	if "assisted" in states and ALONE in states:
		parts.append(tr("Has also asked to be shown."))
	if not a["home"].is_empty():
		parts.append(tr("You noted this at home too.") if not parts.is_empty() else tr("You noted this at home."))
	if parts.is_empty():
		parts.append(tr("Some of their work may include this. The garden didn't keep enough to say.") if not a["unsure"].is_empty() else tr("Not met yet."))
	return " ".join(parts)
