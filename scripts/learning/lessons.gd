extends RefCounted
## Choosing what to do next, finding practice for a skill and gathering a
## unit. Everything here is a suggestion for a grown-up to look through. It
## starts nothing, locks nothing and changes no letter, day or job.
##
## `where` describes the garden in question:
##   {"day": 12, "facts": {...}, "placement": {"math": "older", "": "younger"}}
## Placement is by subject or by the parents' shelf; "" is for the rest. Left
## out, it is what the parents chose in the Academy, and where they chose
## nothing the garden's one work level counts.

const YEAR := Curriculum.YEAR


## The garden open now, or one read from a slot, as `where` needs it.
static func garden(data := {}, placement := {}) -> Dictionary:
	if data.is_empty():
		return {"day": Days.current_day, "facts": WorldState.to_save(), "placement": placement if not placement.is_empty() else LearningPlan.placement()}
	var facts: Dictionary = data.get("world", {}) if data.get("world") is Dictionary else {}
	return {"day": int(data.get("days", {}).get("current_day", 1)), "facts": facts, "placement": placement if not placement.is_empty() or facts.is_empty() else LearningPlan.placement(facts)}


## The level wanted in a subject, and the one the game can play today:
## {"wanted": "oldest", "played": "older"}.
static func level_in(map: Curriculum, subject: String, where: Dictionary) -> Dictionary:
	var placement: Dictionary = where.get("placement", {})
	var wanted := str(placement.get(subject, placement.get(Curriculum.SHELVES.get(subject, ""), placement.get("", _garden_level(where)))))
	if map.level_order(wanted) < 0:
		wanted = str(map.levels[0]["id"])
	return {"wanted": wanted, "played": map.played_level(wanted)}


## The same for one lesson, which may belong to several subjects: the first of
## them that has a level of its own decides. A story has none.
static func level_of(map: Curriculum, lesson: String, where: Dictionary) -> Dictionary:
	var placement: Dictionary = where.get("placement", {})
	var def := Content.get_activity(lesson)
	if def and not def.ends_quietly() and not placement.is_empty():
		for subject in map.all_subjects_of(lesson):
			if placement.has(subject) or placement.has(Curriculum.SHELVES.get(subject, "")):
				return level_in(map, subject, where)
	return level_in(map, "", where)


static func _garden_level(where: Dictionary) -> String:
	return str(where.get("facts", {}).get("family.settings.work_level", Settings.get_value("work_level")))


# --- Is it there now? ---------------------------------------------------------

## Whether a material can be begun today, and if not, why:
##   now       it is waiting there
##   later     its day hasn't come ("from_day")
##   passed    its week is over, and it doesn't come back
##   done      it is offered once, and was done
##   today     done already today; tomorrow it is back
##   needs     other work comes first ("needs" holds the conditions)
##   season    it comes back in another season
##   home      something for home, any time
##   nowhere   no way to it was found
## "practise" says that ActivityRunner.practise() could open its board from a
## page whatever the day (docs/design/LEARNING_CONTRACT.md). Stories and
## prayers are never practice.
static func now(map: Curriculum, material: String, where: Dictionary) -> Dictionary:
	var on := int(where.get("day", 1))
	if material.begins_with("offline."):
		return {"now": true, "is": "home", "at": {}, "practise": false}
	var board := Curriculum.is_activity(material) and not Content.get_activity(material).ends_quietly()
	var openings := map.openings(material)
	if openings.is_empty():
		return {"now": false, "is": "nowhere", "at": {}, "practise": board}
	var at: Dictionary = {}
	var state := "passed"
	for o: Dictionary in openings:
		if on < o["from_day"]:
			if state == "passed" or (state == "later" and o["from_day"] < at["from_day"]):
				state = "later"
				at = o
		elif o["until_day"] == 0 or on <= o["until_day"]:
			state = "now"
			at = o
			break
		elif at.is_empty() or (state == "passed" and o["until_day"] > at["until_day"]):
			at = o
	var out := {"now": false, "is": state, "at": at, "practise": board}
	if Curriculum.is_activity(material):
		var id := material
		var def := Content.get_activity(id)
		var facts: Dictionary = where.get("facts", {})
		if def.replay == "once" and facts.has(ActivityRunner.completion_fact(id)):
			out["is"] = "done"
		elif state == "now" and not matches(def.prerequisites, where):
			var today: bool = int(facts.get("activity.%s.last_day" % id, 0)) == on
			out["is"] = "today" if today and def.replay == "free" else "needs"
			out["needs"] = def.prerequisites.filter(func(c: Dictionary) -> bool: return not matches([c], where))
	elif state == "now":
		var seasons: Array = map.materials.get(material, {}).get("seasons", [])
		if not seasons.is_empty() and str(Content.get_day(on).get("season", "Spring")) not in seasons:
			out["is"] = "season"
	out["now"] = out["is"] == "now"
	return out


## WorldState.matches for a garden that isn't open: the same conditions, read
## from its facts and day. tests/curriculum.gd holds the two together.
static func matches(conditions: Array, where: Dictionary) -> bool:
	return conditions.all(func(c: Dictionary) -> bool: return _one(c, where))


static func _one(c: Dictionary, where: Dictionary) -> bool:
	var on := int(where.get("day", 1))
	var facts: Dictionary = where.get("facts", {})
	if c.has("any"):
		return (c["any"] as Array).any(func(sub: Dictionary) -> bool: return _one(sub, where))
	if c.has("not"):
		return not _one(c["not"], where)
	if c.has("day"):
		return on == int(c["day"])
	if c.has("day_at_least"):
		return on >= int(c["day_at_least"])
	if c.has("weekday"):
		return Days.weekday(on) == str(c["weekday"])
	if c.has("can_start"):
		var def := Content.get_activity(str(c["can_start"]))
		return def != null and not (def.replay == "once" and facts.has(ActivityRunner.completion_fact(def.id))) and matches(def.prerequisites, where)
	if not c.has("fact"):
		return false
	var key := str(c["fact"])
	var held: Variant = facts.get(key)
	if c.has("exists"):
		return facts.has(key) == bool(c["exists"])
	if c.has("equals"):
		return facts.has(key) and typeof(held) == typeof(c["equals"]) and held == c["equals"]
	if c.has("at_least"):
		return float(facts.get(key, 0)) >= float(c["at_least"])
	if c.has("is_today"):
		return (facts.has(key) and int(held) == on) == bool(c["is_today"])
	if c.has("days_since"):
		var since := int(facts.get(key, 0))
		return since > 0 and on - since >= int(c["days_since"])
	return facts.has(key)


# --- What to do next -----------------------------------------------------------

## Work for one skill at a child's level: what is there now first, then what
## shows the most. [{material, label, as, turns, is, now, at, needs, practise}]
static func practice(map: Curriculum, skill: String, where: Dictionary, limit := 0) -> Array[Dictionary]:
	var level := str(level_in(map, map.skill(skill).get("subject", ""), where)["played"])
	var out: Array[Dictionary] = []
	for row: Dictionary in map.materials_for(skill, level):
		var there := _on_its_days(now(map, row["material"], where), row["days"], int(where.get("day", 1)))
		out.append({"material": row["material"], "label": map.label(row["material"]), "as": _as_at(map, row["material"], skill, level, there["day"], row["as"]), "turns": row["turns"],
			"is": there["is"], "now": there["now"], "at": there["at"], "needs": there.get("needs", []), "practise": there["practise"]})
	var worth := func(r: Dictionary) -> int:
		return (100 if r["now"] else 0) + Curriculum.EVIDENCE.find(r["as"]) * 10 + int({"home": 5, "today": 40, "later": 30, "needs": 20}.get(r["is"], 0))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: int = worth.call(a)
		var y: int = worth.call(b)
		return x > y if x != y else a["material"] < b["material"])
	return out.slice(0, limit) if limit > 0 else out


## A repeated job may ask for a skill on some mornings only: on day 176 the
## eggs are shared out, on day 175 they are just collected.
static func _on_its_days(there: Dictionary, days: Array, on: int) -> Dictionary:
	var out := there.duplicate()
	out["day"] = on
	if days.is_empty() or (on in days and there["now"]):
		return out
	var ahead := days.filter(func(d: int) -> bool: return d > on)
	out["now"] = false
	out["is"] = "later" if not ahead.is_empty() else "passed"
	out["day"] = ahead[0] if not ahead.is_empty() else days.back()
	out["at"] = there["at"].duplicate()
	out["at"]["from_day"] = out["day"]
	out["at"]["until_day"] = out["day"]
	out["practise"] = false # practice opens the usual board, which doesn't ask for it
	return out


static func _as_at(map: Curriculum, material: String, skill: String, level: String, day: int, otherwise: String) -> String:
	for link: Dictionary in map.links_of(material, level, day):
		if link["skill"] == skill:
			return link["as"]
	return otherwise


## A few skills a child could try next, each with a reason and real work.
## Nothing is hidden: `limit` only keeps the list short, and skills whose
## usual first steps are missing come last, not never.
## [{skill, label, can, reason, ready, still_new: [skills], work: [...]}]
static func try_next(map: Curriculum, learner: RefCounted, where: Dictionary, subject := "", limit := 6) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in map.skills:
		var sk := map.skill(id)
		if (not subject.is_empty() and sk["subject"] != subject) or sk.get("kind", "") == "experience" or map.status(id) != "existing" or learner.shown_alone(id):
			continue
		var placed := map.level_order(level_in(map, sk["subject"], where)["played"])
		var ahead := map.level_order(str(sk["level"])) - placed
		if ahead > 1:
			continue
		var work := practice(map, id, where, 3)
		if work.is_empty():
			continue
		var still_new := map.before(id).filter(func(first: String) -> bool:
			# A child placed higher isn't sent back for what came before.
			return map.level_order(str(map.skill(first)["level"])) >= placed and not learner.worked_on(first))
		var reason := "new"
		if learner.has(id, "assisted"):
			reason = "again_without_help"
		elif learner.worked_on(id):
			reason = "keep_going"
		elif not map.before(id).is_empty() and still_new.is_empty():
			reason = "follows_on"
		elif learner.has(id, "encountered"):
			reason = "met_before"
		var worth := 0
		worth += 40 if ahead == 0 else (10 if ahead > 0 else 0)
		worth += 30 if still_new.is_empty() else 0
		worth += int({"again_without_help": 25, "keep_going": 20, "follows_on": 15, "met_before": 10}.get(reason, 5))
		worth += 20 if work[0]["now"] else 0
		out.append({"skill": id, "label": map.label(id), "can": map.tr(str(sk.get("can", ""))), "reason": reason, "ready": still_new.is_empty(), "still_new": still_new, "work": work, "worth": worth})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["worth"] > b["worth"] if a["worth"] != b["worth"] else a["skill"] < b["skill"])
	for row in out:
		row.erase("worth") # an order, not a mark to show anyone
	return out.slice(0, limit) if limit > 0 else out


## The reasons above, for a grown-up.
static func why(map: Curriculum, reason: String) -> String:
	return map.tr(str({
		"again_without_help": "Finished with help before. Ready to try alone.",
		"keep_going": "Has worked at this. Another turn would help.",
		"follows_on": "Follows on from work already begun.",
		"met_before": "Has met this, but not tried it yet.",
		"new": "New. A good place to begin.",
	}.get(reason, "")))


# --- Units ---------------------------------------------------------------------

## The lessons on the map in a unit. A unit may list ids, as the samples in
## units.json do, or things to do, as the Parent Academy keeps them:
## [{"lesson": id}, {"title": "Bake at home"}]. The family's own aren't here.
static func lesson_ids(unit: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for entry: Variant in unit.get("lessons", []):
		var id := str(entry.get("lesson", "")) if entry is Dictionary else str(entry)
		if not id.is_empty():
			out.append(id)
	return out


## A gathered or sample unit in the Parent Academy's shape. Only activities
## are lessons there. A room, a book or something for home goes in by title.
## Nothing is stored here.
static func for_papers(map: Curriculum, unit: Dictionary) -> Dictionary:
	return {"title": str(unit.get("title", unit.get("name", ""))), "about": str(unit.get("about", "")),
		"lessons": lesson_ids(unit).map(func(id: String) -> Dictionary: return {"lesson": id} if Curriculum.is_activity(id) else {"title": map.label(id)})}


## What is wrong with a unit, or [].
static func check_unit(map: Curriculum, unit: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var name := str(unit.get("title", unit.get("name", "")))
	if name.is_empty():
		errors.append("a unit needs a name")
	var lessons: Variant = unit.get("lessons", [])
	if not lessons is Array or lessons.is_empty():
		errors.append("unit '%s' has no lessons" % name)
		return errors
	var used := {}
	for lesson in lesson_ids(unit):
		if not exists(map, lesson):
			errors.append("unit '%s' uses unknown lesson '%s'" % [name, lesson])
		elif map.materials.get(lesson, {}).get("private", false) or _is_prayer(lesson):
			errors.append("unit '%s': '%s' is private or a prayer, and is never assigned" % [name, lesson])
		elif used.has(lesson):
			errors.append("unit '%s' has '%s' twice" % [name, lesson])
		used[lesson] = true
	for lesson: String in unit.get("why", {}):
		if not used.has(lesson):
			errors.append("unit '%s' explains '%s', which isn't in it" % [name, lesson])
	return errors


static func exists(map: Curriculum, material: String) -> bool:
	return map.materials.has(material) or Curriculum.is_activity(material)


static func _is_prayer(material: String) -> bool:
	var def := Content.get_activity(material)
	return def != null and def.prayer


## A unit looked at in one garden: which parts are there now, where, what each
## touches, and other work for the same skills when a part can't be begun.
static func look_at_unit(map: Curriculum, unit: Dictionary, where: Dictionary) -> Dictionary:
	var out := {"id": unit.get("id", ""), "name": map.tr(str(unit.get("title", unit.get("name", "")))), "about": map.tr(str(unit.get("about", ""))), "lessons": [], "subjects": [], "skills": [], "passages": [], "moves": 0, "ready_now": 0}
	var in_unit := lesson_ids(unit)
	for use: String in in_unit:
		if not exists(map, use):
			continue
		var there := now(map, use, where)
		var level := str(level_of(map, use, where)["played"])
		var row := {"lesson": use, "label": map.label(use), "why": map.tr(str(unit.get("why", {}).get(use, ""))), "is": there["is"], "now": there["now"], "at": there["at"], "practise": there["practise"], "level": level, "skills": [], "instead": []}
		for link: Dictionary in map.links_of(use, level, int(where.get("day", 0))):
			if link["as"] == "met":
				continue
			row["skills"].append(link["skill"])
			if link["skill"] not in out["skills"]:
				out["skills"].append(link["skill"])
		for subject in map.subjects_of(use, level, true):
			if subject not in out["subjects"]:
				out["subjects"].append(subject)
		var passage := map.passage_of(use)
		if not passage.is_empty():
			row["reference"] = map.cite(passage)
			out["passages"].append(passage)
		if Curriculum.is_activity(use):
			out["moves"] += map.moves(use, level, int(where.get("day", 0)))
		if there["now"]:
			out["ready_now"] += 1
		else:
			for skill: String in row["skills"]:
				for other in practice(map, skill, where, 3):
					if other["now"] and other["material"] not in in_unit and other["material"] not in row["instead"] and row["instead"].size() < 3:
						row["instead"].append(other["material"])
		out["lessons"].append(row)
	return out


## Begin a unit from a topic, a theme, some subjects or some skills:
##   {"topic": "bees"}  {"theme": "generosity"}  {"skills": [...]}
##   with "subjects": [...] to keep only some, "now": true for work that can
##   be begun today, and "limit".
##   {"passage": "good_shepherd"} or {"book": "mark", "chapter": 4}
## The result has a name and lessons for a grown-up to change as they like.
## for_papers() puts it in the shape the family's papers keep.
static func gather(map: Curriculum, wish: Dictionary, where: Dictionary) -> Dictionary:
	var found: Array[String] = []
	for material: String in map.topics.get(str(wish.get("topic", "")), {}).get("materials", []):
		found.append(material)
	var theme := str(wish.get("theme", ""))
	if not theme.is_empty():
		for id: String in Content.activities:
			if theme in Content.activities[id].formation_themes:
				found.append(id)
		for passage in map.passages_about(theme):
			for material: String in map.passages[passage].get("materials", []):
				if material not in found:
					found.append(material)
	var told: Array[String] = []
	if wish.has("passage"):
		told.append(str(wish["passage"]))
	if wish.has("book"):
		told.append_array(map.passages_in(str(wish["book"]), int(wish.get("chapter", 0))))
	for passage in told:
		for material: String in map.passages.get(passage, {}).get("materials", []):
			if material not in found:
				found.append(material)
	for skill: String in wish.get("skills", []):
		for row in practice(map, skill, where, 3):
			if row["material"] not in found:
				found.append(row["material"])
	var subjects: Array = wish.get("subjects", [])
	var ready: Array[String] = []
	var later: Array[String] = []
	for material in found:
		if not exists(map, material) or map.materials.get(material, {}).get("private", false) or _is_prayer(material):
			continue
		var there := now(map, material, where)
		if wish.get("now", false) and not (there["now"]):
			continue
		var touched := map.subjects_of(material, level_of(map, material, where)["played"], true)
		if not subjects.is_empty() and not touched.any(func(s: String) -> bool: return s in subjects):
			continue
		(ready if there["now"] else later).append(material)
	ready.append_array(later)
	var limit := int(wish.get("limit", 0))
	return {"name": str(wish.get("name", map.tr(str(map.topics.get(str(wish.get("topic", "")), {}).get("label", "My unit"))))), "lessons": ready.slice(0, limit) if limit > 0 else ready}
