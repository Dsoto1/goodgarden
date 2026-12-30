extends RefCounted
## One child's plan and records, on real calendar days.
##
## An item is a lesson from the curriculum or something of the family's own
## ("Come find Mom, we're baking bread"). It stands on a date, or on none: then
## it waits in the open list until somebody wants it. Unfinished work is
## carried on, left open, swapped or skipped, and none of these leaves a mark
## against the child: there is no "late" and no "missed" here.
##
## An item: {id, lesson ("" for an own one), title, words, note, materials,
## minutes, date, order, state, how, together, theme, unit, series, level,
## done_on, by} and, on an own one, the "skills" it was planned for: once a
## parent says it is done, it stands beside what the garden saw.
##
## The plan lives in the child's own garden. The game reads some of its words
## for the morning letter and ticks what a child finishes, so the fields named
## in docs/design/LEARNING_CONTRACT.md must keep their names and meaning.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Store := preload("res://scripts/academy/academy_store.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Rest := preload("res://scripts/academy/rest_days.gd")

const MODES := ["village", "guided", "homeschool"]
## planned: ahead of the child. done: `by` the child in the game, or a parent
## says so. skipped: not this time.
const STATES := ["planned", "done", "skipped"]
## How the child hears of it: a thought, part of the day, or with a grown-up.
const HOW := ["planned", "suggested", "guided"]
const RECORDS := ["reading", "scripture", "offline", "observation", "project"]
const MAX_ITEMS := 1000 # a plan is written with every autosave
const TITLE := 60
const WORDS := 140 # as long as a note in the morning letter (family_letters.gd)
const NOTE := 400

var key := ""
## "ok", "new" or "newer" (from a later version of the game, not to be changed).
var status := "new"
var mode := "village"
var priorities: Array = [] # strands a guided family cares about most
var placement: Dictionary = {} # subject -> work level, where it differs
var reviewed: Dictionary = {} # subject -> last garden day considered by the parent
var items: Dictionary = {} # id -> item
var records: Array = [] # {id, date, kind, title, note}
var _next := 1


static func open(child_key: String) -> RefCounted:
	var plan := new()
	plan.key = child_key
	var found := Link.papers(child_key)
	if not found.is_empty():
		plan.status = "newer" if Store.newer(found) else "ok"
	if plan.status == "ok":
		plan._read(found)
	return plan


## False when the plan could not be kept. One from a newer version stays as it
## is: nothing here may replace it.
func save() -> bool:
	return status != "newer" and Link.keep(key, {
		"format": Store.FORMAT, "mode": mode, "priorities": priorities, "placement": placement, "reviewed": reviewed,
		"items": items.values(), "records": records, "next": _next,
	})


func _read(data: Dictionary) -> void:
	mode = Store.one_of(data.get("mode"), MODES)
	priorities = Store.strings(data.get("priorities")).filter(func(s: String) -> bool: return Registry.STRANDS.has(s))
	var placed: Variant = data.get("placement")
	for subject: Variant in placed if placed is Dictionary else {}:
		if subject is String and placed[subject] is String:
			placement[subject] = placed[subject]
	var days: Variant = data.get("reviewed")
	if days is Dictionary:
		for subject: Array in Registry.SUBJECTS:
			var day := Store.number(days.get(subject[0]), 0, 1 << 30, 0)
			if day > 0:
				reviewed[subject[0]] = day
	_next = Store.number(data.get("next"), 1, 1 << 40, 1)
	for raw: Dictionary in Store.dictionaries(data.get("items")):
		var item := clean(raw)
		item.id = Store.text(raw.get("id"), 20)
		if item.id.is_empty() or items.has(item.id) or items.size() >= MAX_ITEMS or not worth(item):
			continue
		_next = maxi(_next, item.id.trim_prefix("i").to_int() + 1)
		items[item.id] = item
	for raw: Dictionary in Store.dictionaries(data.get("records")):
		if Dates.valid(raw.get("date")) and not Store.text(raw.get("title"), 120).is_empty():
			var id := Store.text(raw.get("id"), 20)
			_next = maxi(_next, id.trim_prefix("r").to_int() + 1)
			records.append({"id": id, "date": raw.date, "kind": Store.one_of(raw.get("kind"), RECORDS), "title": Store.text(raw.title, 120), "note": Store.text(raw.get("note"), NOTE)})


## An item with every field in place, whatever came in. A lesson this game
## doesn't have keeps its title and its id: another version may know it.
static func clean(raw: Dictionary) -> Dictionary:
	var lesson := Store.text(raw.get("lesson"), 80)
	var known := Registry.lesson(lesson)
	var title := Store.text(raw.get("title"), TITLE)
	var skills := Store.strings(raw.get("skills"), 8) if lesson.is_empty() else []
	var out := {
		"lesson": lesson if not (known.is_empty() and title.is_empty()) else "",
		"title": known.title if not known.is_empty() else title,
		"words": Store.text(raw.get("words"), WORDS), "note": Store.text(raw.get("note"), NOTE), "materials": Store.text(raw.get("materials"), NOTE),
		"minutes": Store.number(raw.get("minutes"), 0, 600, known.get("minutes", 15)),
		"date": raw.date if Dates.valid(raw.get("date")) else "",
		"order": Store.number(raw.get("order"), 0, 1 << 30, 0),
		"state": Store.one_of(raw.get("state"), STATES), "how": Store.one_of(raw.get("how"), HOW),
		"together": raw.together if raw.get("together") is bool else known.get("together", true),
		"theme": Store.text(raw.get("theme"), TITLE), "unit": Store.text(raw.get("unit"), 20), "series": Store.text(raw.get("series"), 20),
		"level": Store.text(raw.get("level"), 20), "done_on": raw.done_on if Dates.valid(raw.get("done_on")) else "",
		"by": raw.by if raw.get("by") in ["child", "parent"] else "",
	}
	if not skills.is_empty(): # few things have any, and a plan is saved often
		out["skills"] = skills
	return out


static func worth(item: Dictionary) -> bool:
	return not item.lesson.is_empty() or not item.title.is_empty()


# --- Reading the plan --------------------------------------------------------------

func on(date: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in items.values():
		if item.date == date and (not date.is_empty() or item.state == "planned"):
			out.append(item)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	return out


## Work without a date, in the parent's own order.
func waiting() -> Array[Dictionary]:
	return on("")


## Planned work from before `today`. The parent decides what becomes of it.
func left_over(today: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in items.values():
		if item.state == "planned" and not item.date.is_empty() and item.date < today:
			out.append(item)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date < b.date if a.date != b.date else a.order < b.order)
	return out


func minutes_on(date: String) -> int:
	return on(date).reduce(func(sum: int, i: Dictionary) -> int: return sum + (i.minutes if i.state != "skipped" else 0), 0)


## Every lesson that is still ahead, with its first day ("" on the open list).
func ahead() -> Dictionary:
	var out := {}
	for item: Dictionary in items.values():
		if item.state == "planned" and not item.lesson.is_empty():
			var known: String = out.get(item.lesson, "")
			if known.is_empty() or (not item.date.is_empty() and item.date < known):
				out[item.lesson] = item.date
	return out


## The level a parent chose for a subject this lesson belongs to, or "".
func placed(lesson: Dictionary) -> String:
	for subject: String in lesson.get("subjects", []):
		if placement.has(subject) and not lesson.get("quiet", false):
			return placement[subject]
	return ""


func level_for(lesson: Dictionary, child_level: String) -> String:
	var own := placed(lesson)
	return own if not own.is_empty() else child_level


## Another level for a subject ("" for the garden's own). What is planned and
## still followed the old choice follows the new one.
func place(subject: String, level: String) -> void:
	var follow: Array = items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned" and i.level == placed(Registry.lesson(i.lesson)))
	if level.is_empty():
		placement.erase(subject)
	else:
		placement[subject] = level
	for item: Dictionary in follow:
		item.level = placed(Registry.lesson(item.lesson))


# --- Changing it --------------------------------------------------------------------

## Puts a new item at the end of a day ("" for the open list). Returns its id,
## or "" when there is nothing to put there. The letter doesn't know levels for
## subjects, so a lesson takes its own along; "" is the garden's level.
func add(entry: Dictionary, date := "") -> String:
	var item := clean(entry)
	if items.size() >= MAX_ITEMS or not worth(item):
		return ""
	item.merge({"id": "i%d" % _next, "date": date if Dates.valid(date) else "", "state": "planned", "done_on": "", "by": "", "level": item.level if not item.level.is_empty() else placed(Registry.lesson(item.lesson))}, true)
	_next += 1
	item.order = _end(item.date)
	items[item.id] = item
	return item.id


func _end(date: String) -> int:
	return on(date).reduce(func(top: int, i: Dictionary) -> int: return maxi(top, i.order + 1), 0)


## Changes the words, notes and choices of an item. Its place, its state and
## its number have functions of their own.
func edit(id: String, changes: Dictionary) -> void:
	if not items.has(id):
		return
	var item: Dictionary = items[id]
	var wish := item.duplicate()
	for field: String in ["title", "words", "note", "materials", "minutes", "how", "together", "theme", "level"]:
		if changes.has(field):
			wish[field] = changes[field]
	wish = clean(wish)
	if worth(wish):
		item.merge(wish, true)


## To another day, or to the open list with "".
func move(id: String, date: String) -> void:
	if items.has(id) and items[id].date != date and (date.is_empty() or Dates.valid(date)):
		items[id].order = _end(date)
		items[id].date = date


## One place up (-1) or down (1) within its day.
func shift(id: String, by: int) -> bool:
	if not items.has(id):
		return false
	var day := on(items[id].date)
	var at := day.find(items[id])
	var to := at + by
	if at < 0 or to < 0 or to >= day.size():
		return false
	day.insert(to, day.pop_at(at))
	for n in day.size():
		day[n].order = n
	return true


func set_state(id: String, state: String) -> void:
	if items.has(id) and state in STATES:
		items[id].state = state
		items[id].done_on = Dates.today() if state == "done" else ""
		items[id].by = "parent" if state == "done" else ""


## Another lesson in the same place, for this child only. What the parent
## wrote belonged to the old one.
func replace(id: String, entry: Dictionary) -> void:
	var fresh := clean(entry)
	if items.has(id) and worth(fresh):
		var item: Dictionary = items[id]
		item.erase("skills")
		for field: String in ["lesson", "title", "words", "note", "materials", "minutes", "together", "level", "skills"]:
			if fresh.has(field):
				item[field] = fresh[field]
		item.merge({"state": "planned", "done_on": "", "by": ""}, true)
		if item.level.is_empty():
			item.level = placed(Registry.lesson(item.lesson))


## With `later_too`, also the repeats that come after it and are still ahead.
func remove(id: String, later_too := false) -> void:
	if not items.has(id):
		return
	var one: Dictionary = items[id]
	if later_too and not one.series.is_empty():
		for other: Dictionary in items.values():
			if other.series == one.series and other.state == "planned" and other.date > one.date:
				items.erase(other.id)
	items.erase(id)


## The same item on chosen weekdays for some weeks, each one free to be moved
## or changed by itself. Days kept free are passed over. Returns how many.
func repeat(id: String, weekdays: Array, weeks: int, rest: Rest) -> int:
	if not items.has(id) or items[id].date.is_empty():
		return 0
	var one: Dictionary = items[id]
	if one.series.is_empty():
		one.series = "s%d" % _next
		_next += 1
	var made := 0
	for n in range(1, clampi(weeks, 1, 52) * 7 + 1):
		var date := Dates.add(one.date, n)
		if Dates.weekday(date) in weekdays and not date in rest.free:
			made += 1 if not add(one, date).is_empty() else 0
	return made


## Adds a copy of everything on one day to another. Returns how many. `whose`
## is the plan of a brother or sister, who gets it at a level of their own.
func copy_day(from: String, to: String, whose: RefCounted = null) -> int:
	var made := 0
	for item in on(from):
		var copy := item.duplicate()
		copy.series = ""
		if whose:
			copy.level = ""
		made += 1 if not (whose if whose else self).add(copy, to).is_empty() else 0
	return made


## What is still ahead on one day, to another, in the same order.
func move_day(from: String, to: String) -> int:
	var still := on(from).filter(func(i: Dictionary) -> bool: return i.state == "planned")
	for item in still:
		move(item.id, to)
	return still.size() if from != to else 0


## A sick day, a surprise visit: everything still ahead from `from` on moves to
## the next learning day, one after the other. What repeats on weekdays (a
## piano lesson, library day) stays on its own. Returns how many moved.
func push_back(from: String, rest: Rest) -> int:
	var later := items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned" and not i.date.is_empty() and i.date >= from and i.series.is_empty())
	later.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date < b.date if a.date != b.date else a.order < b.order)
	var to := later.map(func(i: Dictionary) -> String: return rest.next(Dates.add(i.date, 1)))
	for item: Dictionary in later:
		item.date = "" # every day makes room before anything new arrives
	for n in later.size():
		move(later[n].id, to[n])
	return later.size()


func copy_week(from: String, to: String, whose: RefCounted = null) -> int:
	var made := 0
	for n in 7:
		made += copy_day(Dates.add(from, n), Dates.add(to, n), whose)
	return made


## Carries unfinished work from before `today` to the next learning day.
func carry_on(today: String, rest: Rest) -> int:
	var old := left_over(today)
	for item in old:
		move(item.id, rest.next(today))
	return old.size()


## Takes the dates off unfinished work, so it waits without a day.
func leave_open(today: String) -> int:
	var old := left_over(today)
	for item in old:
		move(item.id, "")
	return old.size()


# --- Records ------------------------------------------------------------------------

func note_down(kind: String, title: String, note := "", date := "") -> bool:
	title = Store.text(title, 120)
	if title.is_empty() or not kind in RECORDS:
		return false
	records.append({"id": "r%d" % _next, "date": date if Dates.valid(date) else Dates.today(), "kind": kind, "title": title, "note": Store.text(note, NOTE)})
	_next += 1
	return true


func record_of(id: String) -> Dictionary:
	for r: Dictionary in records:
		if r.id == id:
			return r
	return {}


## Other words for something written down. Without a title it stays as it was.
func change_record(id: String, kind: String, title: String, note: String, date: String) -> bool:
	var one := record_of(id)
	title = Store.text(title, 120)
	if one.is_empty() or title.is_empty() or not kind in RECORDS:
		return false
	one.merge({"kind": kind, "title": title, "note": Store.text(note, NOTE), "date": date if Dates.valid(date) else one.date}, true)
	return true


func forget_record(id: String) -> void:
	records = records.filter(func(r: Dictionary) -> bool: return r.id != id)
