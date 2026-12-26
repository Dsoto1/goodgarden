extends RefCounted
## The strands of learning a family can ask for more of, and what each piece
## of work practises at each level. The Parent Academy's focus subjects start
## from the interests kept here. It only reads the activities.

const INTERESTS := "family.controls.interests"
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
	var out := BoardSkills.of(def.steps_at(at_level))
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
