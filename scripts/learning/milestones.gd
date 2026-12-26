class_name Milestones
extends RefCounted
## What becomes of a whole piece of learning once it is finished: one memory in
## the child's scrapbook, with a ribbon and a keepsake that may stand in the
## room. A milestone is a unit a grown-up planned and the child finished
## (ActivityRunner.unit_finished), never one skill, a number of tries or a day.
##
## There is no second record. LearningPlan.units_done says which units are
## finished. The memory is an ordinary journal entry of the kind "milestone",
## saved, backed up and kept apart for each child like every other one. It
## holds its own title and lessons, so it stays whole when a plan or a unit is
## changed or removed later. The room, the orchard and the scrapbook only look
## at these entries.
##
##   none twice    one entry for each unit, whatever is done again
##   none lost     written with the save that ends the unit. `settle` adds what
##                 is missing whenever a garden opens
##   none pressed  the celebration waits until the child opens it, and nothing
##                 changes if they never do
##
## Who brings it, the words, the ribbon and the keepsake come from
## content/curriculum/milestones.json. In preview: orchard_gate.gd.

const Gate := preload("res://scripts/learning/orchard_gate.gd")
const Profile := preload("res://scripts/child_profile.gd")
const KIND := "milestone"
const REF := "unit:"
const FILE := "res://content/curriculum/milestones.json"

static var _designs: Array = []


static func designs() -> Array:
	if _designs.is_empty():
		_designs = JSON.parse_string(FileAccess.get_file_as_string(FILE))["designs"]
	return _designs


## How a unit is celebrated: by what its lessons are mostly about. The last
## design in the file is for everything else.
static func design_for(lessons: Array) -> Dictionary:
	var map := Curriculum.open()
	var best: Dictionary = designs().back()
	var most := 0
	for one: Dictionary in designs():
		var about: Array = map.topics.get(one.get("topic", ""), {}).get("materials", [])
		var shared := lessons.filter(func(id: String) -> bool: return id in about).size()
		if shared > most and shared * 2 >= lessons.size():
			most = shared
			best = one
	if most > 0:
		return best
	var subjects := {}
	for id: String in lessons:
		for subject in map.subjects_of(id, "older"):
			subjects[subject] = subjects.get(subject, 0) + 1
	for one: Dictionary in designs():
		var here: int = subjects.get(one.get("subject", ""), 0)
		if here > most:
			most = here
			best = one
	return best


static func design(id: String) -> Dictionary:
	for one: Dictionary in designs():
		if one["id"] == id:
			return one
	return designs().back()


# --- Keeping --------------------------------------------------------------------------

## The memory of a unit that has just been finished. {} when it is there
## already, or when children don't meet milestones yet.
static func remember(unit: String) -> Dictionary:
	if unit.is_empty() or not Gate.open() or Journal.has_entry(KIND, REF + unit):
		return {}
	var about := LearningPlan.unit(unit)
	var lessons: Array = about["lessons"]
	if not lessons.is_empty() and lessons.all(_is_quiet):
		return {}
	var title := str(about["title"])
	var details := {"title": title, "award": str(design_for(lessons)["id"]), "lessons": lessons}
	var words := _tr("I finished “%s”.") % title if not title.is_empty() else _tr("I finished a whole piece of learning.")
	Journal.add(KIND, words, REF + unit, details)
	return Journal.find_entry(KIND, REF + unit)


## Bible stories and prayers. They are never rewarded: a unit of nothing else
## ends without a ribbon, and in a mixed one it is the other work that has it.
static func _is_quiet(lesson: String) -> bool:
	var def := Content.get_activity(lesson)
	return def != null and (def.ends_quietly() or not Curriculum.open().passage_of(lesson).is_empty())


## What is finished and has no memory yet: a garden closed at the wrong
## moment, one that comes from a copy, or one from before there were any.
static func settle() -> void:
	if not Gate.open():
		return
	LearningPlan.complete_units()
	for unit: Variant in LearningPlan.units_done():
		if unit is String:
			remember(unit)


## Every milestone of the open garden, the oldest first.
static func all() -> Array[Dictionary]:
	return Journal.entries().filter(func(e: Dictionary) -> bool: return e["kind"] == KIND and e.get("details") is Dictionary)


## The oldest one the child hasn't opened yet, or {}.
static func waiting() -> Dictionary:
	if Gate.open():
		for e in all():
			if not e["details"].get("opened", false):
				return e
	return {}


static func open(entry: Dictionary) -> void:
	_change(entry, "opened", true)


static func on_shelf(entry: Dictionary) -> bool:
	return entry["details"].get("shelf", false)


## Only the child puts a keepsake in the room, and can take it down again.
static func put_on_shelf(entry: Dictionary, there: bool) -> void:
	_change(entry, "shelf", there)


## What stands on the shelf in the room: the newest `most`, oldest first.
static func on_display(most: int) -> Array[Dictionary]:
	if not Gate.open():
		return []
	return all().filter(on_shelf).slice(-most)


static func _change(entry: Dictionary, what: String, to: bool) -> void:
	if entry["details"].get(what, false) != to:
		entry["details"][what] = to
		Journal.changed.emit()


# --- A garden from a copy --------------------------------------------------------------

## The memories of a garden from a copy, with each unit called what it is
## called on this device. One that isn't here gets a name nothing else can
## have, so that a unit made here later never seems to be finished already.
static func with_units(data: Dictionary, name_of: Callable) -> Dictionary:
	var journal: Variant = data.get("journal")
	if not journal is Array or not journal.any(func(e: Variant) -> bool: return e is Dictionary and e.get("kind") == KIND):
		return data
	var out := data.duplicate()
	out["journal"] = journal.map(func(e: Variant) -> Variant:
		if not e is Dictionary or e.get("kind") != KIND or str(e.get("ref", "")).begins_with(REF + "kept."):
			return e
		var title := str(e["details"].get("title", "")) if e.get("details") is Dictionary else ""
		var here := str(name_of.call(str(e.get("ref", "")).trim_prefix(REF), title))
		return e.merged({"ref": REF + (here if not here.is_empty() else "kept." + (title + str(e.get("day"))).md5_text().left(12))}, true))
	return out


# --- What shows them -------------------------------------------------------------------

static func title_of(entry: Dictionary) -> String:
	var title := str(entry["details"].get("title", ""))
	return title if not title.is_empty() else _tr("A whole piece of learning")


## "Fern, you know the whole way of bread now!"
static func greeting(entry: Dictionary) -> String:
	var name := Profile.nickname()
	return _tr("You did it!") if name.is_empty() else _tr("You did it, %s!") % name


static func ribbon(entry: Dictionary) -> Color:
	return Color(str(design(str(entry["details"].get("award", "")))["ribbon"]))


static func keepsake(entry: Dictionary) -> Dictionary:
	return design(str(entry["details"].get("award", "")))["keepsake"]


## Its painting: Astra's own ("art", one of the six pins or a path under
## assets/), or one of the game's.
static func picture_of(entry: Dictionary) -> Texture2D:
	var what := keepsake(entry)
	if what.has("art"):
		var pin := preload("res://scripts/ui/orchard/painted_keepsakes.gd").picture(str(what["art"]))
		return pin if pin else load("res://assets/" + str(what["art"]))
	return preload("res://scripts/ui/orchard/orchard_paint.gd").picture(str(what["picture"]))


## Subjects whose trees wear a ribbon: {subject: colour}.
static func on_subjects(map: Curriculum) -> Dictionary:
	var out := {}
	if Gate.open():
		for e in all():
			for lesson: Variant in e["details"].get("lessons", []):
				if lesson is String and Curriculum.is_activity(lesson) and not _is_quiet(lesson):
					for subject in map.subjects_of(lesson, "older"):
						out[subject] = ribbon(e)
	return out


## Places in the orchard where a finished unit's work grew: {skill: colour}.
static func on_skills(orchard: RefCounted) -> Dictionary:
	var out := {}
	if Gate.open():
		for e in all():
			for lesson: Variant in e["details"].get("lessons", []):
				if lesson is String and Curriculum.is_activity(lesson):
					var at: String = orchard.place_of(lesson)
					if not at.is_empty():
						out[at] = ribbon(e)
	return out


static func _tr(words: String) -> String:
	return TranslationServer.translate(words)
