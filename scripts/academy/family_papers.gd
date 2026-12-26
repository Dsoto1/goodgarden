extends RefCounted
## What the whole family shares: learning units, week templates, favourites
## and the days kept free. A unit is an ordered list of lessons and things of
## the family's own; giving it to a child copies it into that child's plan, so
## changing a unit later never disturbs a week already under way.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Store := preload("res://scripts/academy/academy_store.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Rest := preload("res://scripts/academy/rest_days.gd")

const Lessons := preload("res://scripts/learning/lessons.gd")

const MAX_UNITS := 100
const MAX_LESSONS := 60
const SHELF := 24 # a family's own word for units that belong together
## Lessons on each learning day; "own" leaves them all without a date.
const PACES := {"one": 1, "two": 2, "three": 3, "own": 0}

## An example to copy and change. Every lesson in it is work the game has
## today (tests/parent_academy.gd checks), and "own" things are for the kitchen.
const EXAMPLE := {
	"title": "Bread From Seed to Table",
	"about": "Follow bread from a seed in the ground to a loaf that is shared.",
	"goal": "Bake a loaf at home and share it with someone.",
	"pace": "two",
	"lessons": [
		{"lesson": "share_seeds"},
		{"title": "Look at seeds together", "words": "Let's look at some seeds together. Which one is the smallest?", "materials": "A few kinds of seeds, a plate", "minutes": 15},
		{"lesson": "farm_seed_to_bread"},
		{"lesson": "mustard_seed"},
		{"lesson": "harvest_flour"},
		{"lesson": "mill_flour"},
		{"lesson": "oven_bake"},
		{"title": "Bake bread at home", "words": "Come find me when you're ready. Today we're going to bake bread together in our kitchen!", "materials": "Flour, water, yeast, salt, a bowl", "minutes": 60, "how": "guided"},
		{"lesson": "share_rolls"},
		{"lesson": "five_thousand"},
	],
}

var status := "new"
var units: Array = [] # {id, title, shelf, about, goal, pace, lessons: [item without a day]}
var templates: Array = [] # {id, title, days: [[item without a day], …7]}
var favourites: Array = [] # lesson ids
var rest := Rest.new()
var _next := 1


static func open() -> RefCounted:
	var papers := new()
	var found := Link.family()
	if not found.is_empty():
		papers.status = "newer" if Store.newer(found) else "ok"
	if papers.status == "ok":
		papers._read(found)
	return papers


func save() -> bool:
	if status == "newer":
		return false
	Link.keep_family({
		"format": Store.FORMAT,
		"units": units, "templates": templates, "favourites": favourites, "next": _next,
		"rest": {"learning": rest.learning, "free": rest.free, "first": rest.first},
	})
	return true


func _read(data: Dictionary) -> void:
	_next = Store.number(data.get("next"), 1, 1 << 40, 1)
	favourites = Store.strings(data.get("favourites")).filter(func(id: String) -> bool: return Content.get_activity(id) != null)
	for raw: Dictionary in Store.dictionaries(data.get("units")).slice(0, MAX_UNITS):
		var unit := _unit(raw)
		if not unit.title.is_empty() and not unit.id.is_empty() and find_unit(unit.id).is_empty():
			units.append(unit)
			_next = maxi(_next, unit.id.trim_prefix("u").to_int() + 1)
	for raw: Dictionary in Store.dictionaries(data.get("templates")).slice(0, MAX_UNITS):
		var days: Variant = raw.get("days")
		var title := Store.text(raw.get("title"), Plan.TITLE)
		var id := Store.text(raw.get("id"), 20)
		if days is Array and days.size() == 7 and not title.is_empty() and not id.is_empty():
			templates.append({"id": id, "title": title, "days": days.map(_lessons)})
			_next = maxi(_next, id.trim_prefix("t").to_int() + 1)
	var kept: Variant = data.get("rest")
	if kept is Dictionary:
		if kept.get("learning") is Array:
			rest.learning = range(7).filter(func(d: int) -> bool: return d in kept.learning or float(d) in kept.learning)
		rest.free = Store.strings(kept.get("free"), 2000).filter(Dates.valid)
		rest.first = 6 if Store.number(kept.get("first"), 0, 6, 0) == 6 else 0


static func _unit(raw: Dictionary) -> Dictionary:
	return {
		"id": Store.text(raw.get("id"), 20), "title": Store.text(raw.get("title"), Plan.TITLE), "shelf": Store.text(raw.get("shelf"), SHELF),
		"about": Store.text(raw.get("about"), Plan.NOTE), "goal": Store.text(raw.get("goal"), Plan.WORDS),
		"pace": Store.one_of(raw.get("pace"), PACES.keys()), "lessons": _lessons(raw.get("lessons")),
	}


static func _lessons(raw: Variant) -> Array:
	var out := []
	for entry: Dictionary in Store.dictionaries(raw).slice(0, MAX_LESSONS):
		var item := Plan.clean(entry)
		if Plan.worth(item):
			for field: String in ["date", "order", "state", "done_on", "by", "series", "unit", "theme"]:
				item.erase(field)
			out.append(item)
	return out


# --- Favourites ----------------------------------------------------------------------

func set_favourite(lesson: String, on: bool) -> void:
	favourites.erase(lesson)
	if on and Content.get_activity(lesson):
		favourites.append(lesson)


# --- Units -----------------------------------------------------------------------------

func find_unit(id: String) -> Dictionary:
	for unit: Dictionary in units:
		if unit.id == id:
			return unit
	return {}


## Returns the new unit's id, or "" without a title.
func add_unit(raw: Dictionary) -> String:
	var unit := _unit(raw)
	if unit.title.is_empty() or units.size() >= MAX_UNITS:
		return ""
	unit.id = "u%d" % _next
	_next += 1
	units.append(unit)
	return unit.id


## Title, shelf, about, goal and pace. An empty title keeps the old one.
func edit_unit(id: String, changes: Dictionary) -> void:
	var unit := find_unit(id)
	if unit.is_empty():
		return
	var wish := _unit(unit.merged(changes, true))
	for field: String in ["title", "shelf", "about", "goal", "pace"]:
		if field != "title" or not wish.title.is_empty():
			unit[field] = wish[field]


func remove_unit(id: String) -> void:
	units = units.filter(func(u: Dictionary) -> bool: return u.id != id)


func add_to_unit(id: String, entry: Dictionary) -> bool:
	var unit := find_unit(id)
	var made := _lessons([entry])
	if unit.is_empty() or made.is_empty() or unit.lessons.size() >= MAX_LESSONS:
		return false
	unit.lessons.append(made[0])
	return true


## Other words, minutes or another level for one thing in a unit.
func change_in_unit(id: String, at: int, entry: Dictionary) -> bool:
	var lessons: Array = find_unit(id).get("lessons", [])
	var made := _lessons([entry])
	if made.is_empty() or at < 0 or at >= lessons.size():
		return false
	lessons[at] = made[0]
	return true


## The words the family sorts its units by.
func shelves() -> Array[String]:
	var out: Array[String] = []
	for unit: Dictionary in units:
		if not unit.shelf.is_empty() and not unit.shelf in out:
			out.append(unit.shelf)
	out.sort()
	return out


## Units to begin from, for a parent to change: [{title, about, of, icon}],
## and the unit itself with begin(). The ones with a teaching order come
## first, then what the valley has about bread, bees, the sea.
static func ideas() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"title": EXAMPLE.title, "about": EXAMPLE.about, "of": "example"}]
	var map := Registry.map() as Curriculum
	if map:
		for id: String in map.units:
			out.append({"title": map.tr(str(map.units[id].get("name", ""))), "about": map.tr(str(map.units[id].get("about", ""))), "of": "unit", "id": id})
		for id: String in map.topics:
			out.append({"title": map.label_of_topic(id), "about": "", "of": "topic", "id": id})
	return out


## The unit behind an idea. A topic is gathered for one child: what can be
## begun in their garden now comes first.
static func begin(idea: Dictionary, garden := {}, placement := {}) -> Dictionary:
	var map := Registry.map() as Curriculum
	match idea.of:
		"unit":
			var unit: Dictionary = map.units[idea.id]
			var made := Lessons.for_papers(map, unit)
			made.about = idea.about
			return made
		"topic":
			return Lessons.for_papers(map, Lessons.gather(map, {"topic": idea.id, "limit": 8}, Lessons.garden(garden, placement)))
	return EXAMPLE


func shift_in_unit(id: String, at: int, by: int) -> bool:
	var lessons: Array = find_unit(id).get("lessons", [])
	if at < 0 or at >= lessons.size() or at + by < 0 or at + by >= lessons.size():
		return false
	lessons.insert(at + by, lessons.pop_at(at))
	return true


func take_from_unit(id: String, at: int) -> void:
	var lessons: Array = find_unit(id).get("lessons", [])
	if at >= 0 and at < lessons.size():
		lessons.remove_at(at)


## Copies a unit into a child's plan from `start` on, at the unit's pace, on
## the days the family learns. The unit's title becomes the shared theme. With
## `only_new`, what this child already has from it is left out, so a unit that
## has grown can be given again. Returns how many things were planned.
func give_unit(id: String, plan: Plan, start: String, only_new := false) -> int:
	var unit := find_unit(id)
	if unit.is_empty() or not Dates.valid(start):
		return 0
	var each: int = PACES[unit.pace]
	var date := rest.next(start) if each > 0 else ""
	var today := 0
	var made := 0
	var there := plan.items.values().filter(func(i: Dictionary) -> bool: return only_new and i.unit == id).map(func(i: Dictionary) -> String: return i.lesson + "|" + i.title)
	for lesson: Dictionary in unit.lessons:
		if lesson.lesson + "|" + lesson.title in there:
			continue
		if each > 0 and today == each:
			date = rest.next(Dates.add(date, 1))
			today = 0
		today += 1
		made += 1 if not plan.add(lesson.merged({"unit": id, "theme": unit.title}), date).is_empty() else 0
	return made


## How far a child is with a unit: {total, done, over}. `over` is true once
## nothing is left ahead, skipped things included: skipping is allowed.
static func unit_so_far(id: String, plan: Plan) -> Dictionary:
	var mine := plan.items.values().filter(func(i: Dictionary) -> bool: return i.unit == id)
	var done := mine.filter(func(i: Dictionary) -> bool: return i.state == "done").size()
	var ahead := mine.filter(func(i: Dictionary) -> bool: return i.state == "planned").size()
	return {"total": mine.size(), "done": done, "over": done > 0 and ahead == 0}


# --- Week templates ------------------------------------------------------------------------

## Keeps the shape of a child's week, by weekday. Returns its id, or "" when
## the week is empty.
func keep_week(title: String, plan: Plan, start: String) -> String:
	title = Store.text(title, Plan.TITLE)
	var days := []
	for n in 7:
		days.append([])
	for n in 7:
		var date := Dates.add(start, n)
		days[Dates.weekday(date)] = _lessons(plan.on(date))
	if title.is_empty() or templates.size() >= MAX_UNITS or days.all(func(d: Array) -> bool: return d.is_empty()):
		return ""
	var id := "t%d" % _next
	_next += 1
	templates.append({"id": id, "title": title, "days": days})
	return id


func remove_template(id: String) -> void:
	templates = templates.filter(func(t: Dictionary) -> bool: return t.id != id)


## Adds a kept week to the week that begins on `start`. A day the family keeps
## free is passed over. Returns how many things were planned.
func use_week(id: String, plan: Plan, start: String) -> int:
	var made := 0
	for template: Dictionary in templates:
		if template.id != id:
			continue
		for n in 7:
			var date := Dates.add(start, n)
			if date in rest.free:
				continue
			for lesson: Dictionary in template.days[Dates.weekday(date)]:
				made += 1 if not plan.add(lesson, date).is_empty() else 0
	return made


# --- From a copy of the family's gardens --------------------------------------------------

## Takes over the units, kept weeks and favourites of a copy. What is here
## stays as it is, and what is here already, word for word, doesn't come twice.
## A device where nothing was planned yet takes the learning days too. Returns
## what each of the copy's units is called here.
func bring(copy: Dictionary) -> Dictionary:
	var names := {}
	if status == "newer" or copy.is_empty() or Store.newer(copy):
		return names
	var other: RefCounted = get_script().new()
	other._read(copy)
	if status == "new":
		rest = other.rest
	for unit: Dictionary in other.units:
		names[unit.id] = _take(units, unit, "u")
	for week: Dictionary in other.templates:
		_take(templates, week, "t")
	for lesson: String in other.favourites:
		set_favourite(lesson, true)
	return names


## A new number for whatever comes: an old one may still stand in a plan here.
func _take(mine: Array, one: Dictionary, letter: String) -> String:
	for here: Dictionary in mine:
		if here.merged({"id": ""}, true) == one.merged({"id": ""}, true):
			return here.id
	if mine.size() >= MAX_UNITS:
		return ""
	var came: Dictionary = one.duplicate(true)
	came.id = letter + str(_next)
	_next += 1
	mine.append(came)
	return came.id


## A unit in the plan of a garden from a copy: what it is called here, or ""
## when it isn't here. A copy without the family's units names only the theme.
func known_as(unit: String, theme: String, names: Dictionary) -> String:
	if names.has(unit):
		return names[unit]
	return unit if not theme.is_empty() and find_unit(unit).get("title") == theme else ""
