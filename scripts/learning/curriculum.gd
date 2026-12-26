class_name Curriculum
extends RefCounted
## The learning orchard's map: subjects, skills, what comes before what, and
## which work in the garden touches each skill. It only reads. Nothing here
## opens, closes, orders or scores anything a child does, and no skill is ever
## a gate. See docs/design/LEARNING_ORCHARD.md.
##
## docs/design/CURRICULUM_DATA.md describes the files and every answer.
##
## The files in content/curriculum are not loaded at start-up. Call open()
## when a page needs the map and let go of it when the page closes: everyone
## who has it open shares one copy, and it is freed with the last of them.

const ROOT := "res://content/curriculum"
const BoardFacts := preload("res://scripts/learning/board_facts.gd")
const Rooms := preload("res://scripts/ui/visit_pages.gd")
## Weakest first.
const EVIDENCE := ["met", "practised", "guided", "checked"]
const YEAR := 252
## Where the subjects stand on the parents' shelves. Six are easier to choose
## from than eleven, and a level for one subject is chosen by shelf.
const SHELVES := {
	"math": "math", "reading": "reading", "spelling": "reading", "writing": "reading", "scripture": "bible",
	"nature": "nature", "science": "nature", "geography": "maps", "practical": "making", "music": "making", "art": "making",
}

static var _shared: WeakRef

## Raised when an id is retired or the shape of an answer changes.
var version := 0
var subjects: Dictionary = {} # id -> subject, in planting order
var levels: Array = [] # [{id, label, ages, in_game}], youngest first
var states: Array = [] # [{id, label, means}], in order
var evidence: Dictionary = {}
var notes_put_backs: Array = []
var skills: Dictionary = {} # id -> skill, with its "subject"
var retired: Dictionary = {} # old skill id -> the one used now
var boards: Dictionary = {}
var board_notes: Dictionary = {}
var links: Array = []
var materials: Dictionary = {} # id -> {id, label, kind, region, links, trace, private...}
var scripture_books: Dictionary = {}
var passages: Dictionary = {}
var topics: Dictionary = {}
var units: Dictionary = {}
var places: Array = []
var load_errors := PackedStringArray()

var _links_by_activity := {}
var _touches := {} # "activity|level|variation" -> Array of links
## skill -> [{material, as, levels}]. Made at the first question that needs it:
## it takes thirty times as long as reading the files, and to know one
## lesson's subject nobody needs it.
var _by_skill := {}:
	get:
		if not _indexed:
			_index()
		return _by_skill
var _indexed := false
var _openings := {} # material -> Array
var _spots := {} # activity -> its job spots
var _passage_of := {} # material -> passage id
var _depth := {}


static func open() -> Curriculum:
	var kept: Curriculum = _shared.get_ref() if _shared else null
	if kept == null:
		kept = Curriculum.new()
		kept._load()
		_shared = weakref(kept)
	return kept


# --- Reading the files -------------------------------------------------------

func _load() -> void:
	var s := _read("subjects")
	for subject: Dictionary in s.get("subjects", []):
		subjects[str(subject["id"])] = subject
	version = int(s.get("version", 0))
	levels = s.get("levels", [])
	states = s.get("states", [])
	evidence = s.get("evidence", {})
	notes_put_backs = s.get("notes_put_backs", [])
	for path in Content.list_json(ROOT.path_join("skills")):
		var file := _read_path(path)
		for skill: Dictionary in file.get("skills", []):
			var id := str(skill.get("id", ""))
			if skill.has("now"):
				retired[id] = str(skill["now"])
				continue
			if skills.has(id):
				load_errors.append("%s: skill '%s' is already used" % [path, id])
			skill["subject"] = str(file.get("subject", ""))
			skills[id] = skill
	var b := _read("boards")
	boards = b.get("boards", {})
	board_notes = b.get("notes", {})
	links = _read("links").get("links", [])
	for row: Dictionary in links:
		for activity: String in row.get("activities", []):
			_links_by_activity.get_or_add(activity, []).append(row)
	places = _read("places").get("places", [])
	_load_materials(_read("materials"))
	var bible := _read("scripture")
	for book: Dictionary in bible.get("books", []):
		scripture_books[str(book["id"])] = book
	for passage: Dictionary in bible.get("passages", []):
		passages[str(passage["id"])] = passage
		for material: String in passage.get("materials", []):
			_passage_of[material] = str(passage["id"])
	var u := _read("units")
	for topic: Dictionary in u.get("topics", []):
		topics[str(topic["id"])] = topic
	for unit: Dictionary in u.get("units", []):
		units[str(unit["id"])] = unit


## Rooms are drawn from the game's own list; the file only says what each kind
## of room touches.
func _load_materials(file: Dictionary) -> void:
	var modes: Dictionary = file.get("modes", {})
	var extra: Dictionary = file.get("rooms", {})
	for n: int in Rooms.ROOMS:
		var room: Array = Rooms.ROOMS[n]
		var mode: Dictionary = modes.get(str(room[0]), {})
		var own: Array = mode.get("links", []).duplicate()
		own.append_array(extra.get(str(n), []))
		var id := "room.%d" % n
		materials[id] = {"id": id, "kind": "room", "label": str(room[2]), "mode": str(room[0]), "links": own, "private": bool(mode.get("private", false)), "trace": {"journal_ref": Rooms.REF + str(n)}}
	for m: Dictionary in file.get("materials", []):
		var id := str(m["id"])
		if materials.has(id):
			load_errors.append("materials.json: '%s' is already used" % id)
		m["kind"] = id.get_slice(".", 0)
		materials[id] = m


func _read(name: String) -> Dictionary:
	return _read_path(ROOT.path_join(name + ".json"))


func _read_path(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		load_errors.append("%s:%d %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data


## For a page with a frame to spare: makes the index before the first question.
func get_ready() -> void:
	if not _indexed:
		_index()


## Skill -> work, once, so every question after this is a look-up.
func _index() -> void:
	_indexed = true
	var played := game_levels()
	for id: String in Content.activities:
		var rows := {} # skill -> its row for this one
		var days := board_days(id)
		for level in played:
			for day in days:
				for link: Dictionary in touches(id, level, day):
					_note(rows, id, link, level, day)
	for id: String in materials:
		var rows := {}
		for link: Dictionary in materials[id].get("links", []):
			for level in played:
				_note(rows, id, link, level)
	for skill_id: String in _by_skill:
		_by_skill[skill_id].sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x := EVIDENCE.find(a["as"])
			var y := EVIDENCE.find(b["as"])
			return x > y if x != y else str(a["material"]) < str(b["material"]))


## `days` stays empty for work that always asks for the skill. A repeated job
## that only asks for it on some mornings lists them.
func _note(rows: Dictionary, material: String, link: Dictionary, level: String, day := 0) -> void:
	var found: Dictionary = rows.get(link["skill"], {})
	if found.is_empty():
		found = {"material": material, "as": str(link["as"]), "levels": [], "turns": link.get("turns", []), "days": [], "always": false}
		rows[link["skill"]] = found
		_by_skill.get_or_add(str(link["skill"]), []).append(found)
	found["as"] = stronger(found["as"], str(link["as"]))
	if level not in found["levels"]:
		found["levels"].append(level)
	if day == 0:
		found["always"] = true
		found["days"] = []
	elif not found["always"]:
		for choice: Dictionary in Content.get_activity(material).variations:
			var dates: Array = choice.get("days", []).map(func(d: Variant) -> int: return int(d))
			if day in dates:
				for date: int in dates:
					if date not in found["days"]:
						found["days"].append(date)
		found["days"].sort()


## One day for each different board of a repeated job (0 is its usual one).
func board_days(activity_id: String) -> Array[int]:
	var def := Content.get_activity(activity_id)
	var out: Array[int] = [0]
	for choice: Dictionary in def.variations if def else []:
		var dates: Array = choice.get("days", [])
		if not dates.is_empty():
			out.append(int(dates[0]))
	return out


# --- Levels ------------------------------------------------------------------

func level(id: String) -> Dictionary:
	for l: Dictionary in levels:
		if l["id"] == id:
			return l
	return {}


func level_order(id: String) -> int:
	for i in levels.size():
		if levels[i]["id"] == id:
			return i
	return -1


## The levels the game can lay out today.
func game_levels() -> Array[String]:
	var out: Array[String] = []
	for l: Dictionary in levels:
		if l.get("in_game", false):
			out.append(str(l["id"]))
	return out


## The level the game would really play for a wanted one: itself, or the
## nearest easier level it has.
func played_level(wanted: String) -> String:
	var i := level_order(wanted)
	while i > 0 and not levels[i].get("in_game", false):
		i -= 1
	return str(levels[maxi(i, 0)]["id"]) if not levels.is_empty() else "younger"


# --- Skills and how they join ------------------------------------------------

## A skill by its id. An id that was retired leads to the one used now.
func skill(id: String) -> Dictionary:
	return skills.get(retired.get(id, id), {})


func label(id: String) -> String:
	if skills.has(id):
		return tr(str(skills[id].get("label", id)))
	if subjects.has(id):
		return tr(str(subjects[id].get("label", id)))
	if is_activity(id):
		return tr(Content.get_activity(id).title)
	return tr(str(materials.get(id, {}).get("label", id)))


## Lessons are named as docs/design/LEARNING_CONTRACT.md says: an activity by
## its own id, anything else with its kind in front (room.12, book.creation,
## find.nest, offline.rw_plant_seed).
static func is_activity(lesson: String) -> bool:
	return Content.activities.has(lesson)


func skills_in(subject: String, strand := "") -> Array[String]:
	var out: Array[String] = []
	for id: String in skills:
		if skills[id]["subject"] == subject and (strand.is_empty() or skills[id]["strand"] == strand):
			out.append(id)
	return out


## "existing" when something in the garden touches the skill, else "proposed".
## Worked out from the links, never from a claim in the file.
func status(skill_id: String) -> String:
	return "existing" if _by_skill.has(skill_id) else "proposed"


## What usually comes first. A recommendation for grown-ups, never a gate.
func before(skill_id: String) -> Array:
	return skill(skill_id).get("after", [])


func leads_to(skill_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in skills:
		if skill_id in skills[id].get("after", []):
			out.append(id)
	return out


## Everything that usually comes before a skill, first things first.
func path_to(skill_id: String) -> Array[String]:
	var out: Array[String] = []
	_walk_back(skill_id, out)
	out.erase(skill_id)
	return out


func _walk_back(id: String, out: Array[String]) -> void:
	if id in out or not skills.has(id):
		return
	for first: String in before(id):
		_walk_back(first, out)
	out.append(id)


## How many steps up a branch a skill sits: 1 for one that starts a branch.
func depth(skill_id: String) -> int:
	if not _depth.has(skill_id):
		_depth[skill_id] = 1 # in case the file goes round in a circle; the checker reports that
		var d := 0
		for first: String in before(skill_id):
			d = maxi(d, depth(first))
		_depth[skill_id] = d + 1
	return _depth[skill_id]


## Where one subject leans on another: [{from, to}] skill ids.
func crossings(subject := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in skills:
		for first: String in before(id):
			if skills.has(first) and skills[first]["subject"] != skills[id]["subject"]:
				if subject in ["", skills[first]["subject"], skills[id]["subject"]]:
					out.append({"from": first, "to": id})
	return out


## How far a subject reaches: each strand with its skills in order of depth,
## what the garden has for each, and what is only proposed.
func extent(subject: String) -> Dictionary:
	var s: Dictionary = subjects.get(subject, {})
	if s.is_empty():
		return {}
	if s.get("passages", false):
		return _scripture_extent(s)
	var out := {"id": subject, "label": tr(str(s["label"])), "strands": [], "deepest": 0, "existing": 0, "proposed": 0}
	for strand: String in s["strands"]:
		var rows := []
		for id in skills_in(subject, strand):
			var sk := skill(id)
			var state := status(id)
			out[state] += 1
			out["deepest"] = maxi(out["deepest"], depth(id))
			rows.append({"id": id, "label": label(id), "can": tr(str(sk.get("can", ""))), "level": sk["level"], "status": state, "offered_at": offered_at(id), "work": materials_for(id).size(), "depth": depth(id), "after": before(id)})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["depth"] < b["depth"] if a["depth"] != b["depth"] else a["id"] < b["id"])
		out["strands"].append({"id": strand, "label": tr(str(s["strands"][strand])), "skills": rows})
	return out


func _scripture_extent(s: Dictionary) -> Dictionary:
	var out := {"id": str(s["id"]), "label": tr(str(s["label"])), "strands": [], "existing": 0, "proposed": 0}
	for strand: String in s["strands"]:
		var rows := []
		for id: String in passages:
			var p: Dictionary = passages[id]
			if p["strand"] == strand:
				var state := "proposed" if p.get("materials", []).is_empty() else "existing"
				out[state] += 1
				rows.append({"id": id, "label": tr(str(p["label"])), "reference": cite(id), "status": state, "themes": p.get("themes", []), "materials": p.get("materials", [])})
		out["strands"].append({"id": strand, "label": tr(str(s["strands"][strand])), "skills": rows})
	return out


## The levels at which the garden really offers a skill, whatever level the
## file says it suits.
func offered_at(skill_id: String) -> Array[String]:
	var out: Array[String] = []
	for level_id in game_levels():
		if not materials_for(skill_id, level_id).is_empty():
			out.append(level_id)
	return out


# --- Work and skills ---------------------------------------------------------

## What one activity touches at a level, on a day (some repeated jobs change
## their board with the date; 0 is the usual one): [{skill, as, board}].
## `board` is the kind of work that shows it.
func touches(activity_id: String, at_level := "younger", day := 0) -> Array:
	var def := Content.get_activity(activity_id)
	if def == null:
		return []
	var on_day := def.on_day(day)
	var key := "%s|%s|%d" % [activity_id, at_level, 0 if on_day == def else hash(str(on_day.steps))]
	if _touches.has(key):
		return _touches[key]
	var steps := on_day.steps_at(at_level)
	var found := {}
	if not def.ends_quietly(): # stories and prayers are never practice
		var earlier := {}
		for step: Dictionary in steps:
			var facts := BoardFacts.of(step, earlier)
			earlier[str(step.get("id", ""))] = facts
			var board := str(step.get("primitive", ""))
			for rule: Dictionary in boards.get(board, []):
				if BoardFacts.fits(rule.get("when", {}), facts):
					for skill_id: String in rule["skills"]:
						_add_touch(found, skill_id, str(rule["skills"][skill_id]), board)
	for row: Dictionary in _links_by_activity.get(activity_id, []):
		if row.has("levels") and at_level not in row["levels"]:
			continue
		if def.prayer:
			continue
		_add_touch(found, str(row["skill"]), str(row["as"]), _board_for(steps, str(row["as"])))
	_touches[key] = found.values()
	return _touches[key]


func _add_touch(found: Dictionary, skill_id: String, how: String, board: String) -> void:
	if not found.has(skill_id) or EVIDENCE.find(how) > EVIDENCE.find(found[skill_id]["as"]):
		found[skill_id] = {"skill": skill_id, "as": how, "board": board}


## Which board of several a subject link speaks of: the sorting one for
## guided work, the last one for an answer that is checked.
func _board_for(steps: Array, how: String) -> String:
	if steps.is_empty():
		return ""
	if how == "guided":
		for step: Dictionary in steps:
			if step.get("primitive", "") in notes_put_backs:
				return str(step["primitive"])
	return str((steps.back() if how == "checked" else steps[0]).get("primitive", ""))


static func stronger(a: String, b: String) -> String:
	return a if EVIDENCE.find(a) >= EVIDENCE.find(b) else b


static func weaker(a: String, b: String) -> String:
	return b if EVIDENCE.find(a) >= EVIDENCE.find(b) else a


## The links of any lesson, by its id.
func links_of(material: String, at_level := "younger", day := 0) -> Array:
	if is_activity(material):
		return touches(material, at_level, day)
	return materials.get(material, {}).get("links", [])


## Everything in the garden that touches a skill, strongest evidence first:
## [{material, as, levels, turns, days}]. `days` lists the only garden days a
## repeated job asks for this skill; it is empty for all other work.
func materials_for(skill_id: String, at_level := "") -> Array:
	return _by_skill.get(skill_id, []).filter(func(r: Dictionary) -> bool: return at_level.is_empty() or at_level in r["levels"])


## The subjects one piece of work touches. By default only what the child
## does counts, not what is only met on the way.
func subjects_of(material: String, at_level := "younger", with_met := false) -> Array[String]:
	var out: Array[String] = []
	for link: Dictionary in links_of(material, at_level):
		var subject: String = skills.get(str(link["skill"]), {}).get("subject", "")
		if (with_met or link["as"] != "met") and subject not in out and not subject.is_empty():
			out.append(subject)
	if _passage_of.has(material) and "scripture" not in out:
		out.append("scripture")
	return out


## The subjects of an activity at any level, in the order they come up.
func all_subjects_of(activity: String) -> Array[String]:
	var out: Array[String] = []
	for level_id in game_levels():
		for subject in subjects_of(activity, level_id):
			if subject not in out:
				out.append(subject)
	return out


## The same on the parents' shelves, where they choose a level for a subject.
func shelves_of(activity: String) -> Array[String]:
	var out: Array[String] = []
	for subject in all_subjects_of(activity):
		var shelf := str(SHELVES.get(subject, subject))
		if shelf not in out:
			out.append(shelf)
	return out


## Activities that bring at least `least` subjects together, widest first.
func joined_work(least := 2, at_level := "younger", with_met := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in Content.activities:
		var found := subjects_of(id, at_level, with_met)
		if found.size() >= least:
			out.append({"material": id, "subjects": found})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["subjects"].size() > b["subjects"].size() if a["subjects"].size() != b["subjects"].size() else a["material"] < b["material"])
	return out


## How much there is to place, choose or answer in an activity. Not a time:
## the garden has never measured how long work takes.
func moves(activity_id: String, at_level := "younger", day := 0) -> int:
	var def := Content.get_activity(activity_id)
	if def == null:
		return 0
	var n := 0
	var earlier := {}
	for step: Dictionary in def.on_day(day).steps_at(at_level):
		var facts := BoardFacts.of(step, earlier)
		earlier[str(step.get("id", ""))] = facts
		n += int(facts.get("moves", 0))
	return n


# --- When and where ----------------------------------------------------------

## Every way to come to a material: [{by, region, prompt, from_day, until_day,
## seasons}]. until_day 0 means it stays. This reads the same plan the world
## does and changes nothing in it.
func openings(material: String) -> Array:
	if _openings.has(material):
		return _openings[material]
	var out := []
	if is_activity(material):
		if _spots.is_empty():
			for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
				_spots.get_or_add(str(spot.get("activity", "")), []).append(spot)
		for spot: Dictionary in _spots.get(material, []):
			var from := int(spot.get("from_day", 1))
			# As in Region._build_job_spots: to the end of that week.
			var until := int(spot.get("until_day", from + 5 - (from - 1) % 7))
			out.append(_opening("spot", str(spot["region"]), str(spot.get("prompt", "")), from, 0 if until > YEAR else until))
		for place: Dictionary in places:
			if place["activity"] == material:
				var o := _opening("place", str(place["region"]), str(place["prompt"]), int(place["from_day"]), 0)
				o["shares_bench"] = place.get("shares_bench", false)
				out.append(o)
		for item: Dictionary in Content.get_world("atrium_shelf").get("items", []):
			if item.get("activity", "") == material:
				out.append(_opening("shelf", "chapel", "Choose a story", 1, 0))
	elif material.begins_with("room.") and materials.has(material):
		out.append(_room_opening(int(material.trim_prefix("room."))))
	elif materials.has(material):
		var region := str(materials[material].get("region", ""))
		var from := maxi(region_opens(region), int(materials[material].get("from_day", 1)))
		out.append(_opening("home life" if materials[material]["kind"] == "offline" else "world", region, label(material), from, 0, materials[material].get("seasons", [])))
	_openings[material] = out
	return out


## A room's own door: in a place, along a road that opens with the places
## beyond it, or one of the rooms where neighbours work. The world's lists are
## only read when someone asks where a room is.
func _room_opening(n: int) -> Dictionary:
	var visits: GDScript = load("res://scripts/world/visits.gd")
	var title := label("room.%d" % n)
	if visits.HOMES.has(n):
		var region := str(visits.HOMES[n][0])
		return _opening("door", region, title, region_opens(region), 0)
	if visits.LANES.has(n):
		var lane: Array = visits.LANES[n]
		var from := 1
		for gate: Array in Roads.GATES:
			if gate[0] == lane[0] and float(gate[1]) <= float(lane[1]):
				var first := YEAR
				for place: String in gate[2]:
					first = mini(first, region_opens(place))
				from = maxi(from, first)
		var out := _opening("road", "", title, from, 0)
		out["place"] = tr(str(lane[3]))
		return out
	var region := str(Rooms.SPECIAL[n - 53])
	return _opening("door", region, title, region_opens(region), 0)


func _opening(by: String, region: String, prompt: String, from: int, until: int, seasons := []) -> Dictionary:
	return {"by": by, "region": region, "place": region_name(region), "prompt": prompt, "from_day": from, "until_day": until,
		"seasons": seasons if not seasons.is_empty() else seasons_between(from, until if until > 0 else maxi(from, YEAR))}


func region_name(region: String) -> String:
	for r: Dictionary in Content.get_world("regions").get("regions", []):
		if r["id"] == region:
			return tr(str(r["name"]))
	return ""


func region_opens(region: String) -> int:
	for r: Dictionary in Content.get_world("regions").get("regions", []):
		if r["id"] == region:
			for condition: Dictionary in r.get("open_when", []):
				if condition.has("day_at_least"):
					return int(condition["day_at_least"])
	return 1


## Seasons touched by a stretch of days, in the order they come.
func seasons_between(from: int, until: int) -> Array[String]:
	var out: Array[String] = []
	for day in range(maxi(from, 1), mini(until, YEAR) + 1):
		var season := str(Content.get_day(day).get("season", "Spring"))
		if season not in out:
			out.append(season)
			if out.size() == 4:
				break
	return out


## The days whose letter makes an activity the day's work.
func guided_days(activity_id: String) -> Array[int]:
	var out: Array[int] = []
	for number: int in Content.days:
		if number > 0 and Content.days[number].get("primary_activity", "") == activity_id:
			out.append(number)
	out.sort()
	return out


# --- Scripture ---------------------------------------------------------------

func passage_of(material: String) -> String:
	return _passage_of.get(material, "")


## "Mark 4:35-41", or with single verses "John 10:3-4, 11, 14".
func cite(passage_id: String) -> String:
	var ref: Dictionary = passages.get(passage_id, {}).get("ref", {})
	if ref.is_empty():
		return ""
	var book := str(scripture_books.get(ref["book"], {}).get("label", ref["book"]))
	var a: Array = ref["from"]
	var b: Array = ref["to"]
	if ref.has("only"):
		var verses := PackedStringArray()
		var only: Array = ref["only"]
		var i := 0
		while i < only.size():
			var last := i
			while last + 1 < only.size() and int(only[last + 1][1]) == int(only[last][1]) + 1:
				last += 1
			verses.append(str(int(only[i][1])) if last == i else "%d-%d" % [only[i][1], only[last][1]])
			i = last + 1
		return "%s %d:%s" % [book, a[0], ", ".join(verses)]
	if int(a[0]) != int(b[0]):
		return "%s %d:%d-%d:%d" % [book, a[0], a[1], b[0], b[1]]
	return "%s %d:%d" % [book, a[0], a[1]] if int(a[1]) == int(b[1]) else "%s %d:%d-%d" % [book, a[0], a[1], b[1]]


## Passages from one book of the Bible, in order; 0 is every chapter.
func passages_in(book: String, chapter := 0) -> Array[String]:
	var out: Array[String] = []
	for id: String in passages:
		var ref: Dictionary = passages[id]["ref"]
		if ref["book"] == book and (chapter == 0 or (chapter >= int(ref["from"][0]) and chapter <= int(ref["to"][0]))):
			out.append(id)
	out.sort_custom(func(x: String, y: String) -> bool: return passages[x]["ref"]["from"] < passages[y]["ref"]["from"])
	return out


## What a lesson is about, in a word: "Bread", "The sea".
func label_of_topic(id: String) -> String:
	return tr(str(topics.get(id, {}).get("label", id)))


func topics_of(material: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in topics:
		if material in topics[id].get("materials", []):
			out.append(id)
	return out


func passages_about(theme: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in passages:
		if theme in passages[id].get("themes", []):
			out.append(id)
	return out


# --- For other pages ---------------------------------------------------------

## The catalog in the shape the Parent Academy asks a registry for: one entry
## for each activity, saying only what the map knows better than the activity
## itself. Skills and what they need are plain words here; "skill_ids" and
## "subject_ids" are for anything that keeps or compares them.
func lessons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in Content.activities:
		var def: ActivityDefinition = Content.activities[id]
		var ids: Array[String] = []
		for level_id in game_levels():
			for link: Dictionary in touches(id, level_id):
				if link["as"] != "met" and link["skill"] not in ids:
					ids.append(link["skill"])
		var needs: Array[String] = []
		for skill_id in ids:
			for first: String in before(skill_id):
				if first not in ids and first not in needs:
					needs.append(first)
		var entry := {"id": id, "skills": ids.map(label), "skill_ids": ids, "needs": needs.map(label), "need_ids": needs, "subject_ids": all_subjects_of(id), "themes": Array(def.formation_themes), "topics": topics_of(id).map(label_of_topic)}
		var passage := passage_of(id)
		if not passage.is_empty():
			entry["passage"] = passage
			entry["reference"] = cite(passage)
		out.append(entry)
	return out
