extends RefCounted
## What a grown-up's chosen interests point to in this garden: two or three
## real pieces of work at the child's work level, when they come and where to
## find them. It only reads the day plan and the job spots, so letters, days
## and the order of work stay exactly as they are. Bible stories and prayers
## are never suggested as things to practise.

const INTERESTS := "family.controls.interests"
## How far ahead the plan looks for work that comes with a later letter.
const LOOKAHEAD := 14
const BoardSkills := preload("res://scripts/learning/board_skills.gd")

## [id, label, icon, words that mark it in an activity's concepts and title]
const KINDS := [
	["counting", "Counting and numbers", "egg", ["count", "number", "numeral", "equal group", "division", "divid", "sharing equally", "remainder", "fraction", "add", "subtract", "fives", "tens", "pairs", "one-to-one", "doubl", "sets"]],
	["reading", "Reading and writing", "letters", ["read", "word", "sentence", "letter", "spell", "sounds", "label", "list", "writing", "story", "sequenc", "rhym", "name"]],
	["maps", "Maps and directions", "map", ["map", "direction", "compass", "north", "position", "route", "left and right", "grid", "path"]],
	["nature", "Plants and animals", "seedling", ["plant", "seed", "grow", "habitat", "leaf", "leaves", "flower", "animal", "insect", "bee", "bird", "season", "weather", "life cycle", "observ", "garden", "hay", "egg", "fish"]],
	["measuring", "Measuring and weighing", "scales", ["measur", "weigh", "balance", "length", "height", "liquid", "capacity", "time", "clock", "heavier", "longer", "taller", "comparing"]],
	["shapes", "Shapes and patterns", "shapes", ["shape", "pattern", "symmetr", "turning", "tiling", "repeating", "geometry", "angles", "border"]],
	["money", "Money and the market", "coin", ["money", "coin", "change", "price", "pay", "buy", "sell", "market", "cost"]],
	["making", "Cooking and making", "bread", ["bake", "baking", "cook", "recipe", "bread", "build", "mend", "sew", "paint", "craft", "make", "making", "pour", "table", "jam"]],
]

## The core places, said the way a grown-up would tell a child.
const PLACES := {
	"home": "at home", "garden": "in Miss Miriam's garden", "village": "in the village",
	"chapel": "at the chapel", "valley": "out in the valley",
}


static func chosen() -> PackedStringArray:
	var out := PackedStringArray()
	var saved: Variant = WorldState.get_fact(INTERESTS, [])
	if saved is Array:
		for id: Variant in saved:
			if id is String and kind(id).size() > 0 and not out.has(id):
				out.append(id)
	return out


static func set_chosen(ids: PackedStringArray) -> void:
	var clean: Array[String] = []
	for k: Array in KINDS:
		if ids.has(str(k[0])):
			clean.append(str(k[0]))
	var saved: Variant = WorldState.get_fact(INTERESTS, null)
	if not (saved is Array) or clean != Array(chosen()):
		preload("res://scripts/family_controls/playtime_limit.gd").store(INTERESTS, clean)


static func toggle(id: String, on: bool) -> void:
	var ids := chosen()
	if on and not ids.has(id):
		ids.append(id)
	elif not on:
		var at := ids.find(id)
		if at >= 0:
			ids.remove_at(at)
	set_chosen(ids)


static func kind(id: String) -> Array:
	for k: Array in KINDS:
		if str(k[0]) == id:
			return k
	return []


## What the work asks at this level. First what its boards ask, then the notes
## in its file: "(older)" ideas only for older children, and "comparing amounts
## (older: fractions)" read the right way for each. The notes on
## numbers were written for the first two levels, so work with a part of its own at
## the third leaves them out.
static func practises(def: ActivityDefinition, at_level: String) -> PackedStringArray:
	var out := BoardSkills.of(def.at_level(at_level).steps)
	var own := at_level == "oldest" and def.steps.any(func(cfg: Dictionary) -> bool: return cfg.has("oldest") or cfg.get("levels", []) == ["oldest"])
	var math := str(def.readiness.get("math", ""))
	var lines := PackedStringArray()
	if not own and not math.is_empty() and math != "none":
		lines.append_array(math.split(";", false))
	lines.append_array(def.concepts)
	for raw in lines:
		var text := raw.strip_edges()
		var older_at := text.find("(older:")
		if own and "(older" in text:
			continue
		if older_at >= 0:
			text = text.substr(older_at + 7).trim_suffix(")").strip_edges() if at_level != "younger" else text.left(older_at).strip_edges()
		elif text.ends_with("(older)"):
			if at_level == "younger":
				continue
			text = text.trim_suffix("(older)").strip_edges()
		if not text.is_empty() and not out.has(text) and not out.has(text.to_lower()):
			out.append(text)
	return out


static func fits_level(def: ActivityDefinition, at_level: String) -> bool:
	var ages: Array = def.readiness.get("ages", [5, 10])
	if ages.size() < 2:
		return true
	return int(ages[0]) <= 7 if at_level == "younger" else int(ages[1]) >= 8


## How many of the chosen interests this work touches.
static func matches(def: ActivityDefinition, interests: PackedStringArray, at_level := "younger") -> PackedStringArray:
	var text := (def.title + " | " + " | ".join(practises(def, at_level))).to_lower()
	var hit := PackedStringArray()
	for id in interests:
		for word: String in kind(id)[3]:
			if text.contains(word):
				hit.append(id)
				break
	return hit


## Real work the child can do soon, best first: {id, title, when, where,
## practises, interests, day}. `today` is the garden's current day. `level` ""
## is the one each piece of work has for this child.
static func suggestions(interests: PackedStringArray, level: String, limit := 3, today := -1) -> Array[Dictionary]:
	if today < 0:
		today = Days.current_day
	var pool := _pool(today)
	var picked: Array[Dictionary] = []
	var map: Curriculum = Curriculum.open() if level.is_empty() and not LearningPlan.placement().is_empty() else null # held, so it is read once
	for entry: Dictionary in pool:
		var def := Content.get_activity(entry.id)
		if def == null or def.ends_quietly():
			continue
		var at_level := level if not level.is_empty() else LearningRecord.level_of(entry.id)
		if not fits_level(def, at_level):
			continue
		var hit := matches(def, interests, at_level)
		entry.interests = hit
		entry.title = def.title
		entry.practises = practises(def, at_level).slice(0, 3)
		entry.score = hit.size() * 10.0 - float(entry.order)
		picked.append(entry)
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.score > b.score if a.score != b.score else str(a.id) < str(b.id))
	var out: Array[Dictionary] = []
	for e in picked:
		if out.size() < limit and not (e.interests as PackedStringArray).is_empty():
			out.append(e)
	# Fewer than two matches soon: fill from the nearest other work, marked as such.
	for e in picked:
		if out.size() >= 2:
			break
		if not out.has(e):
			e.filler = true
			out.append(e)
	return out


## Every piece of work reachable from today, once each, with the earliest
## way to reach it. "order" ranks today's work before later letters.
static func _pool(today: int) -> Array[Dictionary]:
	var seen := {}
	var out: Array[Dictionary] = []
	var plan: Dictionary = Content.get_day(today)
	var first := str(plan.get("primary_activity", ""))
	if not first.is_empty() and ActivityRunner.can_start(first):
		_add(out, seen, first, today, 0, "In today's letter")
	for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
		var from_day := int(spot.get("from_day", 1))
		var until_day := int(spot.get("until_day", from_day + 5 - (from_day - 1) % 7))
		var id := str(spot.get("activity", ""))
		if today >= from_day and today <= until_day and ActivityRunner.can_start(id):
			var when := "Waiting this week, until %s" % Days.weekday_name(until_day)
			if spot.get("comes_back", false):
				when = "Waiting this week, until Saturday" if today <= from_day + 5 - (from_day - 1) % 7 else "To do again, on a free Saturday"
			_add(out, seen, id, today, 1, when)
	for id: Variant in plan.get("free_work", []):
		if ActivityRunner.can_start(str(id)):
			_add(out, seen, str(id), today, 2, "Any day")
	for d in range(today + 1, today + LOOKAHEAD):
		var later := str(Content.get_day(d).get("primary_activity", ""))
		if later.is_empty() or _finished(later):
			continue
		_add(out, seen, later, d, 3 + (d - today) / float(LOOKAHEAD), "Comes with the letter on %s (day %d)" % [Days.weekday_name(d), d])
	return out


static func _add(out: Array[Dictionary], seen: Dictionary, id: String, day: int, order: float, when: String) -> void:
	if seen.has(id) or Content.get_activity(id) == null:
		return
	seen[id] = true
	out.append({"id": id, "day": day, "order": order, "when": when, "where": where(id)})


static func _finished(id: String) -> bool:
	var def := Content.get_activity(id)
	return def != null and def.replay == "once" and WorldState.has_fact(ActivityRunner.completion_fact(id))


## Where to find it, in words a grown-up can pass on: the place, what the
## spot says, and who asks for the help.
static func where(id: String) -> String:
	var def := Content.get_activity(id)
	var parts := PackedStringArray()
	var spot := _spot(id)
	var region := str(spot.get("region", def.location if def else ""))
	var place := _place(region)
	if not spot.is_empty():
		parts.append("%s, look for “%s”." % [_cap(place), str(spot.prompt)])
	else:
		var hint := ""
		for need: Dictionary in Content.get_world("job_spots").get("first_steps", {}).values():
			if str(need.get("activity", "")) == id:
				hint = str(need.get("where", ""))
		var at := hint if not hint.is_empty() else place
		parts.append(_cap(at) + ".")
	var who := _speaker(def)
	if not who.is_empty():
		parts.append("%s asks for help." % who)
	if _on_world_map(region):
		parts.append("Travel there from the map.")
	return " ".join(parts)


static func _spot(id: String) -> Dictionary:
	var best := {}
	for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
		if str(spot.get("activity", "")) == id and (best.is_empty() or int(spot.get("from_day", 1)) > int(best.get("from_day", 1))):
			best = spot
	return best


static func _place(region: String) -> String:
	if PLACES.has(region):
		return PLACES[region]
	for r: Dictionary in Content.get_world("regions").get("regions", []):
		if str(r.get("id", "")) == region:
			var name := str(r.get("name", region))
			return "at " + ("the " + name.substr(4) if name.begins_with("The ") else name)
	return "in the valley"


static func _on_world_map(region: String) -> bool:
	for r: Dictionary in Content.get_world("regions").get("regions", []):
		if str(r.get("id", "")) == region:
			return bool(r.get("world_map", false))
	return false


static func _speaker(def: ActivityDefinition) -> String:
	if def == null:
		return ""
	var people: Dictionary = Content.get_world("characters").get("characters", {})
	for line: Variant in def.intro:
		if line is Dictionary and people.has(str(line.get("speaker", ""))):
			return str(people[line.speaker].get("name", ""))
	return ""


static func _cap(text: String) -> String:
	return text if text.is_empty() else text[0].to_upper() + text.substr(1)
