extends RefCounted
## What a child may see of the Learning Orchard: a stand of trees for each
## subject, and an arbour for the Bible. In preview: only the trial garden
## opens it (orchard_gate.gd, docs/design/ORCHARD_PROTOTYPE.md).
##
## It keeps nothing. Every answer is worked out from the curriculum map, the
## judgement (learner.gd) and the suggestions (lessons.gd), each time the page
## opens or a lesson was finished. A subject is only looked into when its trees
## are looked at. A child is told in three ways how a skill stands, and none of
## them is a mark:
##   FRUIT   something here was finished. Each lesson done is one fruit
##   BLOSSOM new, and a good time to begin
##   AHEAD   in bud, further along. It can be looked at, and tried, any time
## A story is never told in any of them. It is on its shelf, and has a ribbon
## when the child has opened it.

const Learner := preload("res://scripts/learning/learner.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")

const FRUIT := "fruit"
const BLOSSOM := "blossom"
const AHEAD := "ahead"
const SCRIPTURE := "scripture"
## With fewer lessons than this at a child's own level, the next levels' follow.
const ENOUGH := 3

var map: Curriculum
var learner: RefCounted
var where := {}
var _record := {}
var _looks := {} # skill -> FRUIT, BLOSSOM or AHEAD
var _done := {} # skill -> lessons
var _next := {} # subject -> what could be tried next, worked out when first asked for
var _opened := {} # passages the child has opened


func _init() -> void:
	map = Curriculum.open()
	learner = Learner.new(map)


## The open garden, or one in the shape of a save. `levels` by subject; the
## garden's own level is used for the rest.
func read(data := {}, levels := {}) -> void:
	if data.is_empty():
		data = SaveService.snapshot()
	where = Lessons.garden(data, levels)
	_record = LearningRecord.read(where["facts"])
	learner.read(data, _record)
	_looks.clear()
	_done.clear()
	_next.clear()
	_opened.clear()


# --- Subjects -------------------------------------------------------------------------

## Every subject with something in the garden, in the order they are planted.
func subjects() -> Array[String]:
	var out: Array[String] = []
	for id: String in map.subjects:
		if id == SCRIPTURE or map.skills_in(id).any(func(s: String) -> bool: return map.status(s) == "existing"):
			out.append(id)
	return out


func subject_of(id: String) -> String:
	if map.skills.has(id):
		return map.skill(id)["subject"]
	return SCRIPTURE if map.scripture_books.has(id) or not map.passage_of(id).is_empty() else ""


## A subject's name for a child.
func subject_name(id: String) -> String:
	var own := str(map.subjects.get(id, {}).get("child_name", ""))
	return map.tr(own) if not own.is_empty() else map.label(id)


## The trees of a subject, one for each strand that has something in it:
## [{id, label, skills, buds}]. `buds` is how many twigs reach on from it: work
## nobody has built yet. A child sees them in bud and is told nothing of them.
func trees(subject: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var strands: Dictionary = map.subjects[subject]["strands"]
	for strand: String in strands:
		var all := map.skills_in(subject, strand)
		var here: Array = all.filter(func(id: String) -> bool: return map.status(id) == "existing")
		if not here.is_empty():
			here.sort_custom(_lower)
			out.append({"id": strand, "label": map.tr(str(strands[strand])), "skills": here, "buds": all.size() - here.size()})
	return out


func _lower(a: String, b: String) -> bool:
	return map.depth(a) < map.depth(b) if map.depth(a) != map.depth(b) else a < b


## Pairs of subjects that really lean on one another: [[from, to]], each once.
func paths() -> Array:
	var out := []
	var had := {}
	for row in map.crossings():
		if map.status(row["from"]) != "existing" or map.status(row["to"]) != "existing":
			continue
		var pair := [subject_of(row["from"]), subject_of(row["to"])]
		pair.sort()
		if not had.has(pair):
			had[pair] = true
			out.append(pair)
	return out


## How a whole subject stands, for the far view: {fruit, blossom}. `fruit` is
## a few at most, so that it shows and never counts.
func seen_from_afar(subject: String) -> Dictionary:
	if subject == SCRIPTURE:
		return {"fruit": 0, "blossom": false}
	var ripe := {}
	for id in skills(subject):
		for lesson in done(id):
			ripe[lesson] = true
	return {"fruit": mini(ripe.size(), 5), "blossom": not blossoms(subject).is_empty()}


## Where the child is now: the place of what they did last, or the first one
## in blossom.
func current() -> String:
	var last := -1
	var found := ""
	for id: String in _record:
		if Curriculum.is_activity(id) and int(_record[id].get("last", 0)) > last:
			var at := place_of(id)
			if not at.is_empty():
				last = int(_record[id]["last"])
				found = at
	if not found.is_empty():
		return found
	for subject in subjects():
		if subject != SCRIPTURE and not blossoms(subject).is_empty():
			return blossoms(subject)[0]
	return skills("math")[0]


## The place a lesson grew at. The furthest one names it: sharing bread is more
## than counting it. "" for a story or a prayer.
func place_of(lesson: String) -> String:
	var found := ""
	for touch: Dictionary in map.links_of(lesson, _level_done(lesson)):
		var id: String = touch["skill"]
		if touch["as"] != "met" and map.status(id) == "existing" and (found.is_empty() or map.depth(id) > map.depth(found)):
			found = id
	return found


func _level_done(lesson: String) -> String:
	var kept := str(_record.get(lesson, {}).get("level", ""))
	return kept if map.level_order(kept) >= 0 else level_of(lesson)


# --- The tree -------------------------------------------------------------------------

## A subject's skills, lowest first. Work that the garden doesn't have yet is
## for the grown-ups' page, not for a child.
func skills(subject: String) -> Array[String]:
	var out: Array[String] = []
	for id in map.skills_in(subject):
		if map.status(id) == "existing":
			out.append(id)
	out.sort_custom(_lower)
	return out


## [[from, to]]: what grows from what inside a subject.
func boughs(subject: String) -> Array:
	var here := skills(subject)
	var out := []
	for id in here:
		for first: String in map.before(id):
			if first in here:
				out.append([first, id])
	return out


## A skill's name for a child, where the grown-ups' one is no word for them.
func name_of(skill: String) -> String:
	var own := str(map.skill(skill).get("child_name", ""))
	return map.tr(own) if not own.is_empty() else map.label(skill)


## Skills of other subjects it leans on or that lean on it.
func crosses(skill: String) -> Array[String]:
	var mine := subject_of(skill)
	var out: Array[String] = []
	for id: String in map.before(skill) + map.leads_to(skill):
		if subject_of(id) != mine and map.status(id) == "existing" and id not in out:
			out.append(id)
	return out


## What it opens the way to: its own subject first.
func leads_to(skill: String) -> Array[String]:
	var mine := subject_of(skill)
	var out: Array[String] = map.leads_to(skill).filter(func(id: String) -> bool: return map.status(id) == "existing")
	out.sort_custom(func(a: String, b: String) -> bool:
		var x := subject_of(a) == mine
		return x if x != (subject_of(b) == mine) else _lower(a, b))
	return out


func look(skill: String) -> String:
	if not _looks.has(skill):
		var found := AHEAD
		if not done(skill).is_empty() or (_only_met(skill) and learner.has(skill, "encountered")):
			found = FRUIT
		elif _only_met(skill) or _tries(subject_of(skill)).any(func(row: Dictionary) -> bool: return row["skill"] == skill and row["ready"]):
			found = BLOSSOM
		_looks[skill] = found
	return _looks[skill]


## Some things are only ever met: a song, the night sky. Meeting them is all
## there is to it, any day.
func _only_met(skill: String) -> bool:
	return map.skill(skill).get("kind", "") == "experience"


func _tries(subject: String) -> Array:
	if not _next.has(subject):
		_next[subject] = Lessons.try_next(map, learner, where, subject, 0)
	return _next[subject]


## What is in blossom in a subject, first the one that the most grows from.
func blossoms(subject: String) -> Array[String]:
	var out: Array[String] = []
	if subject == SCRIPTURE:
		return out
	var here := skills(subject)
	var grows := {}
	for id in here:
		if look(id) == BLOSSOM:
			out.append(id)
			grows[id] = (0 if _only_met(id) else 100) + here.filter(func(other: String) -> bool: return id in map.path_to(other)).size()
	out.sort_custom(func(a: String, b: String) -> bool: return grows[a] > grows[b] if grows[a] != grows[b] else _lower(a, b))
	return out


## The nearest place on the way to a skill where something is in blossom or
## fruit: where a child could begin.
func way_to(skill: String) -> String:
	var way := map.path_to(skill)
	way.reverse()
	for id: String in way:
		if look(id) != AHEAD:
			return id
	return ""


# --- Lessons ----------------------------------------------------------------------------

## Lessons finished that have a skill in them, the newest first. Meeting it is
## enough: how well it is known is for the grown-ups' pages. One that was laid out
## at a higher level has the easier work in it too, so no fruit ever goes when a
## child moves on.
func done(skill: String) -> Array[String]:
	if _done.has(skill):
		return _done[skill]
	var seen := {}
	var about: Dictionary = learner.about(skill)
	for one: Dictionary in about["occasions"]:
		seen[one["lesson"]] = true
	var out: Array[String] = []
	for row: Dictionary in map.materials_for(skill):
		var id := str(row["material"])
		var known: Dictionary = learner.lesson(id)
		if int(known["times"]) == 0 or not Curriculum.is_activity(id):
			continue
		var level := map.level_order(str(_record.get(id, {}).get("level", "")))
		if level < 0:
			level = map.level_order(Lessons.level_in(map, map.skill(skill)["subject"], where)["played"])
		var had: bool = row["days"].is_empty() and row["levels"].any(func(l: String) -> bool: return map.level_order(l) <= level)
		if had or seen.has(id):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var x: int = learner.lesson(a)["last"]
		var y: int = learner.lesson(b)["last"]
		return x > y if x != y else a < b)
	_done[skill] = out
	return out


## The work behind a skill that can be opened from here:
## [{id, level, done}]. What was done comes first on a branch with fruit, and
## what is new on every other. `level` is "" for the child's own; when that has
## little, the work of the next levels follows with its level named.
func lessons(skill: String) -> Array[Dictionary]:
	var old: Array[Dictionary] = []
	var listed := {}
	for id in done(skill):
		old.append({"id": id, "level": "", "done": true})
		listed[id] = true
	var new: Array[Dictionary] = []
	var own: String = Lessons.level_in(map, map.skill(skill)["subject"], where)["played"]
	for level: String in _levels_from(own):
		if level != own and new.size() >= ENOUGH:
			break
		for row in _boards(skill, level if level != own else ""):
			if not listed.has(row["material"]):
				listed[row["material"]] = true
				new.append({"id": row["material"], "level": level if level != level_of(row["material"]) else "", "done": false})
	return old + new if look(skill) == FRUIT else new + old


## The child's own level, then the bigger ones, and the smaller ones last.
func _levels_from(own: String) -> Array:
	var at := map.level_order(own)
	var out := [own] + LearningRecord.LEVELS.slice(at + 1)
	for n in range(at - 1, -1, -1):
		out.append(LearningRecord.LEVELS[n])
	return out


## Boards for a skill, the ones that ask for it before the ones that only meet it.
func _boards(skill: String, level := "") -> Array[Dictionary]:
	var there := where
	if not level.is_empty():
		there = where.duplicate()
		there["placement"] = where["placement"].merged({map.skill(skill)["subject"]: level}, true)
	var open := Lessons.practice(map, skill, there).filter(func(row: Dictionary) -> bool: return row["practise"] and Curriculum.is_activity(row["material"]))
	var asks: Array[Dictionary] = []
	var meets: Array[Dictionary] = []
	for row: Dictionary in open:
		(meets if row["as"] == "met" else asks).append(row)
	return asks + meets


## Something to do away from the garden for a skill, in the invitation's own
## words, or "".
func at_home(skill: String) -> String:
	for row in Lessons.practice(map, skill, where):
		if row["is"] == "home":
			return str(Content.get_real_world(row["material"].trim_prefix("offline.")).get("text", ""))
	return ""


## Places in the garden where a skill is met, for one that has no board to open
## from here: [{label, place}].
func met_at(skill: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in Lessons.practice(map, skill, where):
		if not row["practise"] and row["is"] != "home" and row["now"]:
			out.append({"label": row["label"], "place": str(row["at"].get("place", ""))})
	return out


# --- The Bible ----------------------------------------------------------------------------

## The books that have a story in the chapel, in the Bible's order.
func books() -> Array[String]:
	var out: Array[String] = []
	for book: String in map.scripture_books:
		if not stories(book).is_empty():
			out.append(book)
	return out


## A book's stories that are in the chapel, in the book's order:
## [{passage, activity, opened}].
func stories(book: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for passage in map.passages_in(book):
		for material: String in map.passages[passage].get("materials", []):
			if Curriculum.is_activity(material):
				out.append({"passage": passage, "activity": material, "opened": is_opened(material)})
				break
	return out


func is_opened(story: String) -> bool:
	if _opened.is_empty():
		_opened[""] = true
		for met: Dictionary in learner.scripture():
			if met["opened"] > 0:
				_opened[met["passage"]] = true
	return _opened.has(map.passage_of(story))


## The book's name and a sentence about it, for a child.
func book_name(book: String) -> String:
	var about: Dictionary = map.scripture_books.get(book, {})
	return map.tr(str(about.get("child_name", about.get("label", book))))


func book_says(book: String) -> String:
	return map.tr(str(map.scripture_books.get(book, {}).get("child", "")))


# --- What joins them ------------------------------------------------------------------------

## A topic such as bread, seen from every side: {id, label, stories, lessons}.
func topic(id: String) -> Dictionary:
	var out := {"id": id, "label": map.label_of_topic(id), "stories": [], "lessons": []}
	for material: String in map.topics.get(id, {}).get("materials", []):
		if Curriculum.is_activity(material):
			out["lessons" if map.passage_of(material).is_empty() else "stories"].append(material)
	return out


## The topics that a skill's own work belongs to and that reach another subject.
func topics_with(skill: String) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in map.materials_for(skill):
		if row["as"] == "met" or not Curriculum.is_activity(row["material"]):
			continue
		for id in map.topics_of(row["material"]):
			if id not in out:
				out.append(id)
	return out


## The topics a story belongs to.
func topics_of(activity: String) -> Array[String]:
	return map.topics_of(activity)


## The level a lesson would be laid out at for this child.
func level_of(material: String) -> String:
	return str(Lessons.level_of(map, material, where)["played"])
