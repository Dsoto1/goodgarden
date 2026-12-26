extends RefCounted
## What a child may see of the Learning Orchard: one branch of a subject and
## one book of the chapel. A prototype. Nothing in the game opens it yet
## (docs/design/ORCHARD_PROTOTYPE.md).
##
## It keeps nothing. Every answer is worked out from the curriculum map, the
## judgement (learner.gd) and the suggestions (lessons.gd), each time the page
## opens or a lesson was finished. A child is told in three ways how a skill
## stands, and none of them is a mark:
##   FRUIT   something here was finished. Each lesson done is one fruit
##   BLOSSOM new, and a good time to begin
##   AHEAD   further along the branch. It can be looked at, and tried, any time
## A story is never told in any of them. It is on its shelf, and has a ribbon
## when the child has opened it.

const Learner := preload("res://scripts/learning/learner.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")
const Artwork := preload("res://scripts/ui/storybook.gd")

const FRUIT := "fruit"
const BLOSSOM := "blossom"
const AHEAD := "ahead"
## The branch and the book the prototype begins with.
const STRANDS := ["math.groups", "math.fractions"]
const BOOK := "mark"
## With fewer lessons than this at a child's own level, the next levels' follow.
const ENOUGH := 3

var map: Curriculum
var learner: RefCounted
var strands: Array
var book: String
var where := {}
var _record := {}
var _looks := {} # skill -> FRUIT, BLOSSOM or AHEAD
var _done := {} # skill -> lessons
var _next: Array[Dictionary] = []: # worked out when first asked for
	get:
		if not _asked:
			_asked = true
			_find_next()
		return _next
var _asked := false


func _init(branch := STRANDS, shelf := BOOK) -> void:
	map = Curriculum.open()
	learner = Learner.new(map)
	strands = branch
	book = shelf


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
	_asked = false


func _find_next() -> void:
	_next.clear()
	var subjects := {}
	for strand: String in strands:
		subjects[strand.get_slice(".", 0)] = true
	for subject: String in subjects:
		_next.append_array(Lessons.try_next(map, learner, where, subject, 0))


# --- The tree -------------------------------------------------------------------------

## The branch's skills and everything they grow from, lowest first. Work that
## the garden doesn't have yet is for the grown-ups' page, not for a child.
func skills() -> Array[String]:
	var out: Array[String] = []
	for strand: String in strands:
		for id in map.skills_in(strand.get_slice(".", 0), strand.get_slice(".", 1)):
			if map.status(id) != "existing":
				continue
			for one: String in map.path_to(id) + [id]:
				if one not in out:
					out.append(one)
	out.sort_custom(func(a: String, b: String) -> bool: return map.depth(a) < map.depth(b) if map.depth(a) != map.depth(b) else a < b)
	return out


## [[from, to]]: the boughs between them.
func boughs() -> Array:
	var here := skills()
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


## Skills elsewhere that lean on this one, in this subject or another.
func leans(skill: String) -> Array[String]:
	var here := skills()
	return map.leads_to(skill).filter(func(id: String) -> bool: return id not in here and map.status(id) == "existing")


func look(skill: String) -> String:
	if not _looks.has(skill):
		var found := AHEAD
		if not done(skill).is_empty():
			found = FRUIT
		elif _ready(skill):
			found = BLOSSOM
		_looks[skill] = found
	return _looks[skill]


func _ready(skill: String) -> bool:
	var subject := str(map.skill(skill).get("subject", ""))
	var asked: Array = _next if strands.any(func(s: String) -> bool: return s.begins_with(subject + ".")) else Lessons.try_next(map, learner, where, subject, 0)
	return asked.any(func(row: Dictionary) -> bool: return row["skill"] == skill and row["ready"])


## What is in blossom, first the one that the most grows from.
func blossoms() -> Array[String]:
	var here := skills()
	var out: Array[String] = []
	var grows := {}
	for row in _next:
		var id: String = row["skill"]
		if id in here and look(id) == BLOSSOM:
			out.append(id)
			grows[id] = here.filter(func(other: String) -> bool: return id in map.path_to(other)).size() * 100 - out.size()
	out.sort_custom(func(a: String, b: String) -> bool: return grows[a] > grows[b])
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


## Everything finished on the branch, the newest first, each once, with the
## place it grew at: [{id, skill}].
func basket() -> Array[Dictionary]:
	var from := {}
	# The furthest place names it: sharing bread is more than counting it.
	for skill in skills():
		for id in done(skill):
			from[id] = skill
	var out: Array[Dictionary] = []
	for id: String in from:
		out.append({"id": id, "skill": from[id]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: int = learner.lesson(a["id"])["last"]
		var y: int = learner.lesson(b["id"])["last"]
		return x > y if x != y else a["id"] < b["id"])
	return out


# --- The book -----------------------------------------------------------------------------

## The book's stories that are in the chapel, in the book's order:
## [{passage, activity, opened}].
func stories() -> Array[Dictionary]:
	var opened := {}
	for met: Dictionary in learner.scripture():
		opened[met["passage"]] = met["opened"] > 0
	var out: Array[Dictionary] = []
	for passage in map.passages_in(book):
		for material: String in map.passages[passage].get("materials", []):
			if Curriculum.is_activity(material):
				out.append({"passage": passage, "activity": material, "opened": opened.get(passage, false)})
				break
	return out


## The book's name and a sentence about it, for a child.
func book_name() -> String:
	var about: Dictionary = map.scripture_books.get(book, {})
	return map.tr(str(about.get("child_name", about.get("label", book))))


func book_says() -> String:
	return map.tr(str(map.scripture_books.get(book, {}).get("child", "")))


# --- What joins them ------------------------------------------------------------------------

## Topics that have both work on the branch and a story of the book, such as
## seeds: [{id, label, skills, stories, lessons}].
func joins() -> Array[Dictionary]:
	var here := skills()
	var told := stories()
	var out: Array[Dictionary] = []
	for topic: String in map.topics:
		var materials: Array = map.topics[topic]["materials"]
		var mine := told.filter(func(s: Dictionary) -> bool: return s["activity"] in materials)
		if mine.is_empty():
			continue
		var touched: Array[String] = []
		var work: Array[String] = []
		for material: String in materials:
			if not Curriculum.is_activity(material) or mine.any(func(s: Dictionary) -> bool: return s["activity"] == material):
				continue
			work.append(material)
			for link: Dictionary in map.links_of(material, level_of(material)):
				if link["as"] != "met" and link["skill"] in here and link["skill"] not in touched:
					touched.append(link["skill"])
		if not touched.is_empty():
			out.append({"id": topic, "label": map.tr(str(map.topics[topic]["label"])), "skills": touched, "stories": mine, "lessons": work})
	return out


## The level a lesson would be laid out at for this child.
func level_of(material: String) -> String:
	return str(Lessons.level_of(map, material, where)["played"])
