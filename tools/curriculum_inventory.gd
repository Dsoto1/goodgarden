extends RefCounted
## Writes docs/design/CURRICULUM_INVENTORY.md from the game's own files, so the
## inventory can't drift from what is really there:
##   godot --headless --path . res://tools/check_curriculum.tscn -- --write

const BoardFacts := preload("res://scripts/learning/board_facts.gd")
const Rooms := preload("res://scripts/ui/visit_pages.gd")
const PATH := "res://docs/design/CURRICULUM_INVENTORY.md"
const MARK := {"checked": "C", "guided": "G", "practised": "P", "met": "m"}

static var _out := PackedStringArray()


static func write(map: Curriculum) -> void:
	_out = PackedStringArray()
	_head(map)
	_subjects(map)
	_activities(map)
	_skills(map)
	_scripture(map)
	_other(map)
	_found(map)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("\n".join(_out) + "\n")
	file.close()
	print("Wrote %s: %d lines." % [PATH, _out.size()])


static func _say(line := "") -> void:
	_out.append(line)


static func _tasks() -> Array:
	var ids := Content.activities.keys().filter(func(id: String) -> bool: return not Content.activities[id].is_reflection())
	ids.sort()
	return ids


static func _head(map: Curriculum) -> void:
	var stories := Content.activities.size() - _tasks().size()
	_say("# Curriculum inventory")
	_say()
	_say("> Generated from the game's files by `tools/check_curriculum.tscn -- --write`. Don't edit it by hand. What it means, and what is missing, is in [CURRICULUM_GAPS.md](CURRICULUM_GAPS.md).")
	_say()
	_say("**In the garden:** %d activities (%d jobs and %d Bible stories), %d rooms, %d library books, %d letters, %d other things in the world and %d invitations for home." % [
		Content.activities.size(), _tasks().size(), stories, _kind(map, "room").size(), _kind(map, "book").size(), Content.invitations.size(), _kind(map, "find").size(), _kind(map, "offline").size()])
	_say()
	_say("## How to read this")
	_say()
	_say("| Mark | Evidence | What it means |")
	_say("|---|---|---|")
	for how in ["checked", "guided", "practised", "met"]:
		_say("| **%s** | %s | %s |" % [MARK[how], how, map.evidence[how]["means"]])
	_say()
	_say("- **Size** is how many things the child places, chooses or answers. It isn't a time. The game has never recorded how long work takes, so no durations are given.")
	_say("- **When** uses garden days (day 1 is a Monday in spring). \"Days 57–61\" means the work is only there that week. \"From day 8\" means it stays.")
	_say("- Values with an arrow go from level to level: %s. One value means the board is the same at each. A dash means the level doesn't have it." % " → ".join(PackedStringArray(map.game_levels().map(func(l: String) -> String: return str(map.level(l)["label"])))))
	_say("- **↻** can be repeated on other days. **1×** is offered once.")
	_say()


static func _kind(map: Curriculum, kind: String) -> Array:
	return map.materials.keys().filter(func(id: String) -> bool: return map.materials[id]["kind"] == kind)


static func _subjects(map: Curriculum) -> void:
	_say("## Subjects at a glance")
	_say()
	_say("\"Can show\" counts skills that today's records could ever show a child doing alone.")
	_say()
	_say("| Subject | Skills in the garden | Can show | Proposed | Jobs that practise it | Longest chain |")
	_say("|---|---|---|---|---|---|")
	for id: String in map.subjects:
		var e := map.extent(id)
		if map.subjects[id].get("passages", false):
			_say("| %s | %d passages | – | %d passages | %d stories, 2 readings | – |" % [e["label"], e["existing"], e["proposed"], Content.activities.size() - _tasks().size()])
			continue
		var jobs := _tasks().filter(func(a: String) -> bool: return map.game_levels().any(func(l: String) -> bool: return id in map.subjects_of(a, l)))
		var shows := map.skills_in(id).filter(func(s: String) -> bool: return _can_show(map, s))
		_say("| %s | %d | %d | %d | %d | %d |" % [e["label"], e["existing"], shows.size(), e["proposed"], jobs.size(), e["deepest"]])
	_say()


## Whether any work could show this skill done alone with what is kept today.
static func _can_show(map: Curriculum, skill: String) -> bool:
	if map.skill(skill).get("own_reading", false):
		return false
	for row: Dictionary in map.materials_for(skill):
		for level: String in row["levels"]:
			for link: Dictionary in map.links_of(row["material"], level):
				if link["skill"] == skill and (link["as"] == "checked" or (link["as"] == "guided" and link["board"] in map.notes_put_backs)):
					return true
	return false


# --- Jobs ----------------------------------------------------------------------

static func _activities(map: Curriculum) -> void:
	_say("## Jobs, place by place")
	_say()
	var by_place := {}
	for id: String in _tasks():
		by_place.get_or_add(Content.activities[id].location, []).append(id)
	var order := by_place.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return map.region_opens(a) < map.region_opens(b) if map.region_opens(a) != map.region_opens(b) else a < b)
	for place: String in order:
		var opens := map.region_opens(place)
		_say("### %s (%d)" % [map.region_name(place), by_place[place].size()])
		_say()
		if opens > 1:
			_say("Opens on day %d." % opens)
			_say()
		_say("| Job | What the file says it teaches | Board | Size | Skills | When | Needs | Home |")
		_say("|---|---|---|---|---|---|---|---|")
		for id: String in by_place[place]:
			var def: ActivityDefinition = Content.activities[id]
			_say("| **%s**<br>`%s` %s | %s | %s | %s | %s | %s | %s | %s |" % [def.title, id, "↻" if def.replay == "free" else "1×", "; ".join(def.concepts), _boards(map, def), _by_level(map.game_levels().map(func(l: String) -> String: return str(map.moves(id, l)))), _links(map, id), _when(map, id), _needs(def), "`%s`" % def.real_world_invitation if not def.real_world_invitation.is_empty() else "–"])
		_say()


## One value for each level, or a single one when they are all alike.
static func _by_level(values: Array) -> String:
	return values[0] if values.all(func(v: String) -> bool: return v == values[0]) else " → ".join(PackedStringArray(values))


static func _boards(map: Curriculum, def: ActivityDefinition) -> String:
	var facts := _facts(map, def)
	var out := PackedStringArray()
	for step: Dictionary in def.steps:
		var here := facts.map(func(f: Dictionary) -> Array: return f.get(str(step["id"]), []))
		var boards := here.map(func(b: Array) -> String: return str(b[0]).replace("_", " ") if not b.is_empty() else "")
		var asks := here.map(func(b: Array) -> String: return _asks(b[0], b[1]) if not b.is_empty() else "–")
		var used := boards.filter(func(b: String) -> bool: return not b.is_empty())
		if used.all(func(b: String) -> bool: return b == used[0]):
			out.append("%s: %s" % [used[0] if not used.is_empty() else str(step["primitive"]).replace("_", " "), _by_level(asks)])
		else: # another board for some levels
			out.append(" → ".join(PackedStringArray(range(asks.size()).map(func(i: int) -> String: return "%s: %s" % [boards[i], asks[i]] if not boards[i].is_empty() else "–"))))
	if not def.variations.is_empty():
		out.append("%d other boards on set days" % def.variations.size())
	return "<br>".join(out)


## What each step asks, for each level: [{step id: [board, facts]}].
static func _facts(map: Curriculum, def: ActivityDefinition) -> Array:
	return map.game_levels().map(func(l: String) -> Dictionary:
		var facts := {}
		var out := {}
		for step: Dictionary in def.at_level(l).steps:
			var id := str(step["id"])
			facts[id] = BoardFacts.of(step, facts)
			out[id] = [str(step["primitive"]), facts[id]]
		return out)


## The size of a board in a few words.
static func _asks(board: String, f: Dictionary) -> String:
	match board:
		"count_into_slots": return ("%d in %d places" % [f["total"], f["groups"]] if f["uneven"] else "%d × %d" % [f["groups"], f["per_group"]]) + (", dots" if f["dots"] else "") + (", asks" if f["asks"] != "" else "")
		"share_equally": return "%d ÷ %d%s" % [f["total"], f["shares"], (" r%d" % f["left"] if f["left"] > 0 else "") + (", asks" if f["asks"] else "")]
		"fill_order": return "%d lines to %d, %s" % [f["lines"], f["largest"], "pictures" if f["pictures"] else "words"]
		"build_word": return "%d words, %s%s" % [f["words"], "letters shown" if f["letters_shown"] else "no letters shown", ", letter pairs" if f["pairs"] else ""]
		"label_pictures": return "%d %s" % [f["words"], "first sounds" if f["first_sound"] else "words"]
		"compose_letter": return "%d choices" % f["choices"]
		"continue_pattern": return "%d in the repeat, %d long" % [f["repeat"], f["length"]]
		"fit_shapes": return "%d pieces" % f["pieces"]
		"match_to_outline": return "%d pieces" % f["pieces"]
		"follow_directions": return "%d legs, %s" % [f["legs"], "arrows" if f["arrows"] else "words only"]
		"balance_scale": return "weighs %d%s" % [f["weight"], ", two scoops" if f["mixed"] else ""]
		"measure_with_units": return "%d things to %d, %s" % [f["things"], f["tallest"], "how much taller?" if f["asks_difference"] else "which is tallest?"]
		"space_along_line": return "%d markers" % f["markers"]
		"pour_to_line": return "%d fills%s" % [f["glasses"], ", halves and quarters" if f["named_parts"] else ""]
		"sequence_cards": return "%d cards" % f["cards"]
		"sort_into_bins": return "%d into %d" % [f["pieces"], f["bins"]]
		"look_closely": return "%d questions" % f["questions"]
		"pay_with_coins": return "%d things to %d%s" % [f["things"], f["highest_price"], ", mixed coins" if f["mixed"] else ""]
		"give_change": return "%d sales, paid to %d" % [f["sales"], f["paid"]]
		"tens_and_ones": return "%s %d%s" % [{"count": "bundle", "add": "add to", "take": "take from"}.get(f["mode"], f["mode"]), f["number"], ", by %d" % f["by"] if f["changes"] else ""]
		"set_clock": return "%s, in steps of %d minutes" % [{"set": "set the hands", "read": "tell the time", "later": "what time later?", "long": "how long?"}.get(f["mode"], f["mode"]), f["rests"]]
		"share_loaf": return "%d orders, up to %d slices%s" % [f["orders"], f["parts"], ", chooses the cut" if f["chooses_cut"] else ""]
		"plant_rows": return "rows for %d" % f["total"] if f["finds_rows"] else "%d × %d%s" % [f["rows"], f["each"], ", writes the sum" if f["writes"] else ""]
		"cut_timber": return "%d cuts from %d inches%s" % [f["pieces"], f["length"], ", writes what is left" if f["writes"] else ""]
		"spend_well": return "%d coins to spend%s" % [f["purse"], ", works out the change" if f["writes"] else ""]
		"read_and_find": return "%d questions about %s" % [f["questions"], "a table" if f["table"] else "a text"]
	return "%d" % f.get("moves", 0)


static func _links(map: Curriculum, id: String) -> String:
	var seen := {}
	for level in map.game_levels():
		for link: Dictionary in map.touches(id, level):
			seen.get_or_add(link["skill"], {})[level] = MARK[link["as"]]
	var out := PackedStringArray()
	var prayer: bool = Content.activities[id].prayer
	for skill: String in seen:
		var marks: Dictionary = seen[skill]
		out.append("`%s` %s" % [skill, _by_level(map.game_levels().map(func(l: String) -> String: return str(marks.get(l, "–"))))])
	return "<br>".join(out) if not out.is_empty() else ("A prayer: never linked" if prayer else "–")


static func _when(map: Curriculum, id: String) -> String:
	var out := PackedStringArray()
	for o: Dictionary in map.openings(id):
		var days := "from day %d" % o["from_day"] if o["until_day"] == 0 else ("days %d–%d" % [o["from_day"], o["until_day"]] if o["until_day"] != o["from_day"] else "day %d" % o["from_day"])
		out.append("%s, %s<br>%s: \"%s\"" % [days, "all year" if o["seasons"].size() == 4 else " and ".join(PackedStringArray(o["seasons"])).to_lower(), o["place"], o["prompt"]])
	var guided := map.guided_days(id)
	if not guided.is_empty():
		out.append("The day's letter: day %d" % guided[0])
	return "<br>".join(out)


## Only what a grown-up would call "first": not the once-only and
## once-a-day bookkeeping every job has.
static func _needs(def: ActivityDefinition) -> String:
	var out := PackedStringArray()
	for c: Dictionary in def.prerequisites:
		if c.has("day_at_least"):
			continue
		if c.has("fact") and c.get("exists", c.has("equals") or c.has("at_least")) == true:
			out.append("`%s`" % c["fact"])
	return ", ".join(out) if not out.is_empty() else "–"


# --- Skills ----------------------------------------------------------------------

static func _skills(map: Curriculum) -> void:
	_say("## Skills and the work that touches them")
	_say()
	_say("Letters count the work by its strongest mark. \"Shows alone\" says whether the garden's records could show it today.")
	_say()
	for subject: String in map.subjects:
		if map.subjects[subject].get("passages", false):
			continue
		var e := map.extent(subject)
		_say("### %s" % e["label"])
		_say()
		_say("| Skill | A child who has it… | Suits | Usually after | Work | Shows alone |")
		_say("|---|---|---|---|---|---|")
		for strand: Dictionary in e["strands"]:
			for row: Dictionary in strand["skills"]:
				var sk := map.skill(row["id"])
				var after := ", ".join(PackedStringArray((row["after"] as Array).map(func(s: String) -> String: return "`%s`" % s)))
				var work := ""
				if row["status"] == "proposed":
					work = "**Proposed.** " + str(sk["proposed"])
				else:
					var counts := {}
					var names := PackedStringArray()
					for w: Dictionary in map.materials_for(row["id"]):
						counts[MARK[w["as"]]] = int(counts.get(MARK[w["as"]], 0)) + 1
						if names.size() < 3:
							names.append("`%s`" % str(w["material"]))
					var tally := PackedStringArray()
					for mark: String in ["C", "G", "P", "m"]:
						if counts.has(mark):
							tally.append("%d %s" % [counts[mark], mark])
					work = "%s: %s%s" % [", ".join(tally), ", ".join(names), "…" if row["work"] > 3 else ""]
				_say("| **%s**<br>`%s` | %s | %s | %s | %s | %s |" % [sk["label"], row["id"], sk["can"], map.level(str(sk["level"]))["label"], after if not after.is_empty() else "–", work, "–" if row["status"] == "proposed" else ("yes" if _can_show(map, row["id"]) else "no")])
		_say()


# --- Scripture, rooms and the rest -------------------------------------------------

static func _scripture(map: Curriculum) -> void:
	_say("## Scripture")
	_say()
	_say("The garden keeps that a story was opened, heard to the end and retold with the figures (in minutes). It keeps nothing about understanding or belief. Every presentation is a draft waiting for theological review. Library readings leave no record at all.")
	_say()
	_say("| Passage | Reference | Kind | Themes for gathering lessons | Where |")
	_say("|---|---|---|---|---|")
	for strand: String in map.subjects["scripture"]["strands"]:
		for id: String in map.passages:
			var p: Dictionary = map.passages[id]
			if p["strand"] == strand:
				_say("| %s | %s | %s | %s | %s |" % [p["label"], map.cite(id), p["form"], ", ".join(PackedStringArray(p["themes"])), ", ".join(PackedStringArray(p.get("materials", []).map(func(m: String) -> String: return "`%s`" % m))) if p.has("materials") else "**Proposed.** " + str(p["proposed"])])
	_say()


static func _other(map: Curriculum) -> void:
	_say("## Rooms")
	_say()
	_say("Each room has a small game with three turns. The later turns ask more, but the scrapbook keeps one page whichever turn was played. A mark in brackets belongs to the turn named.")
	_say()
	_say("| Room | Game | Skills | Door |")
	_say("|---|---|---|---|")
	for id: String in _kind(map, "room"):
		var m: Dictionary = map.materials[id]
		var o: Dictionary = map.openings(id)[0]
		_say("| %s<br>`%s` | %s | %s | %s, from day %d |" % [m["label"], id, m["mode"], "A quiet prayer: never linked" if m["private"] else _material_links(m), o["place"], o["from_day"]])
	_say()
	_say("## Books, and other things in the world")
	_say()
	_say("| What | Skills met | Where | Does the garden remember it? |")
	_say("|---|---|---|---|")
	for id: String in _kind(map, "book") + _kind(map, "find"):
		var m: Dictionary = map.materials[id]
		_say("| %s<br>`%s` | %s | %s%s | %s |" % [m["label"], id, _material_links(m), map.region_name(str(m.get("region", ""))), ", " + ", ".join(PackedStringArray(m["seasons"])).to_lower() if m.has("seasons") else "", "yes" if m.has("trace") else "no"])
	_say()
	_say("## Invitations for home")
	_say()
	_say("A child may tick one as tried. That is the child's own word, so it counts as met and nothing more.")
	_say()
	_say("| Invitation | Skills | Comes with |")
	_say("|---|---|---|")
	for id: String in _kind(map, "offline"):
		var m: Dictionary = map.materials[id]
		var from := Content.activities.keys().filter(func(a: String) -> bool: return "offline." + Content.activities[a].real_world_invitation == id)
		_say("| %s<br>`%s` | %s | %d activit%s |" % [m["label"], id, "Private: never linked" if m.get("private", false) else _material_links(m), from.size(), "y" if from.size() == 1 else "ies"])
	_say()


static func _material_links(m: Dictionary) -> String:
	var out := PackedStringArray()
	for link: Dictionary in m.get("links", []):
		var turns: Array = link.get("turns", [])
		out.append("`%s` %s" % [link["skill"], MARK[link["as"]] if turns.is_empty() else "(%s, turn %s)" % [MARK[link["as"]], " and ".join(PackedStringArray(turns.map(func(t: Variant) -> String: return str(int(t)))))]])
	return "<br>".join(out) if not out.is_empty() else "–"


# --- What the lists show -------------------------------------------------------------

static func _found(map: Curriculum) -> void:
	_say("## What the lists show")
	_say()
	var free_gone := []
	var once_gone := []
	var alike := []
	var unled := []
	for id: String in _tasks():
		var def: ActivityDefinition = Content.activities[id]
		var stays := map.openings(id).any(func(o: Dictionary) -> bool: return o["until_day"] == 0)
		if not stays:
			(free_gone if def.replay == "free" else once_gone).append(id)
		if _same(map, def):
			alike.append(id)
		if map.guided_days(id).is_empty():
			unled.append(id)
	_list("Repeatable, but gone when its week ends", "The file says `replay: free`, yet the only way in closes with the week.", free_gone)
	_list("Offered once, in one week", "If the child misses the week, the work doesn't come back in this garden. After it is done it can't be done again in the village.", once_gone)
	_list("The same board at every level", "Nothing the map can measure changes for older children. Words, hints or stories may still differ.", alike)
	_list("Never the day's own letter", "Found by exploring, or named in a letter's small jobs.", unled)
	var thin := []
	var silent := []
	for id: String in map.skills:
		if map.status(id) != "existing" or map.skill(id).get("kind", "") == "experience":
			continue
		if map.materials_for(id).filter(func(r: Dictionary) -> bool: return Curriculum.is_activity(str(r["material"])) and r["as"] != "met").size() == 1:
			thin.append(id)
		if not _can_show(map, id):
			silent.append(id)
	_list("Skills with one job only", "One missed week and the skill isn't practised in the garden at all.", thin)
	_list("Skills today's records can never show", "They stay at \"tried\" however well the child does, because of what the garden doesn't note.", silent)
	var wide := {}
	for level in map.game_levels():
		for row in map.joined_work(3, level):
			wide[row["material"]] = row["subjects"]
	_say("### Work that joins three subjects or more")
	_say()
	_say("%d jobs, counting only what the child does:" % wide.size())
	_say()
	var ids := wide.keys()
	ids.sort()
	for id: String in ids:
		_say("- `%s`: %s" % [str(id), ", ".join(PackedStringArray((wide[id] as Array).map(func(s: String) -> String: return map.label(s)))).to_lower()])


static func _same(map: Curriculum, def: ActivityDefinition) -> bool:
	var facts := _facts(map, def)
	return facts.all(func(f: Dictionary) -> bool: return str(f) == str(facts[0]))


static func _list(title: String, about: String, ids: Array) -> void:
	_say("### %s (%d)" % [title, ids.size()])
	_say()
	_say(about)
	_say()
	_say(", ".join(PackedStringArray(ids.map(func(id: String) -> String: return "`%s`" % id))) if not ids.is_empty() else "None.")
	_say()
