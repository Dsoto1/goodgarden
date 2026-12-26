class_name LearningPlan
extends RefCounted
## The one place for what a grown-up has planned for a child, and the game's
## own part of it (docs/design/LEARNING_CONTRACT.md).
##
## What a plan is made of, and every way to change it, belongs to the Parent
## Academy (scripts/academy/child_plan.gd). Here it is only kept: in the
## child's own garden, so that autosave, backups and separate siblings work as
## for everything else. The game looks at a few words of it when the morning
## letter is opened and when a lesson is finished, and never needs the catalog.
##
## Planned lessons are offers. Nothing here is late, counts missed days or
## holds anything back in the village. Dates are the family's own calendar
## ("2026-12-28"), never game days.

const Family := preload("res://scripts/family.gd")
const FACT := "learning.plan"
## Written by the game only: [game day, item id] of the last letter, and the
## units that are complete, {unit id: date}.
const OFFER := "learning.offer"
const UNITS := "learning.units_done"
## Device settings: plans for gardens that are closed, by child, and what the
## whole family shares (units, kept weeks, favourites, learning days).
const WAITING := "learning_waiting"
const FAMILY := "learning_family"

static var date_override := "" # for the tests
static var _text := ""
static var _read := {} # what _text says


static func today() -> String:
	return date_override if not date_override.is_empty() else Time.get_date_string_from_system()


# --- For the Parent Academy ----------------------------------------------------

## A copy of this child's plan, {} when there is none, without the empty words
## it had, and with its numbers as JSON gives them. `child` is
## Family.identity, so a garden begun anew never shows an old plan.
static func papers(child: String) -> Dictionary:
	if _open(child):
		return _plan().duplicate(true)
	var waiting := _unpack(Settings.device_value(WAITING).get(child))
	return waiting if not waiting.is_empty() else _unpack(_garden(child).get(FACT))


## Keeps a changed plan, at once: a parent closes the tab as soon as the week
## is planned. False when it could not be written. The file of a garden that is
## closed is never touched: the plan waits on this device until it is opened.
static func keep(child: String, plan: Dictionary) -> bool:
	if _open(child):
		WorldState.set_fact(FACT, _pack(plan))
		return SaveService.save_game()
	if _garden(child).is_empty():
		return false
	var all: Dictionary = Settings.device_value(WAITING).duplicate()
	for other: Variant in all.keys(): # an earlier garden in the same place
		if str(other).get_slice("-", 0) == child.get_slice("-", 0):
			all.erase(other)
	all[child] = _pack(plan)
	Settings.set_value(WAITING, all)
	return true


## What all the children share.
static func family() -> Dictionary:
	return Settings.device_value(FAMILY).duplicate(true)


static func keep_family(shared: Dictionary) -> void:
	Settings.set_value(FAMILY, shared.duplicate(true))


## The levels a parent chose for one subject at a time, by their shelf
## (Curriculum.SHELVES): {"math": "older"}. Empty when the garden's one level
## counts for everything. `facts` are those of another garden.
static func placement(facts := {}) -> Dictionary:
	var kept: Variant = (_plan() if facts.is_empty() else _unpack(facts.get(FACT))).get("placement")
	var out := {}
	for shelf: Variant in kept if kept is Dictionary else {}:
		if kept[shelf] in LearningRecord.LEVELS:
			out[shelf] = kept[shelf]
	return out


# --- For the garden ------------------------------------------------------------

## A garden has just been opened: a plan made while it was closed moves in.
## What the child has finished in the meantime stays finished. It leaves the
## device only once the garden itself has been saved with it.
static func settle() -> void:
	var child := Family.me()
	var waiting := _unpack(Settings.device_value(WAITING).get(child))
	if waiting.is_empty():
		return
	WorldState.set_fact(FACT, _pack(_merged(_plan(), waiting)))
	if not SaveService.saved.is_connected(_settled):
		SaveService.saved.connect(_settled)


static func _settled(_path: String) -> void:
	SaveService.saved.disconnect(_settled)
	var all: Dictionary = Settings.device_value(WAITING).duplicate()
	if all.erase(Family.me()):
		Settings.set_value(WAITING, all)


## The same for a backup of a garden that is closed.
static func with_waiting(slot: int, data: Dictionary) -> Dictionary:
	if not data.get("world") is Dictionary:
		return data
	var waiting := _unpack(Settings.device_value(WAITING).get(Family.identity(slot, data.world)))
	if waiting.is_empty():
		return data
	var out := data.duplicate()
	out.world = data.world.merged({FACT: _pack(_merged(_unpack(data.world.get(FACT)), waiting))}, true)
	return out


static func _merged(before: Dictionary, after: Dictionary) -> Dictionary:
	var done := {}
	for one: Dictionary in _items(before):
		if _word(one, "state") == "done":
			done[_word(one, "id")] = one
	var out := after.duplicate(true)
	for one: Dictionary in _items(out):
		var was: Dictionary = done.get(_word(one, "id"), {})
		if _word(one, "state") == "planned" and not was.is_empty() and _word(was, "lesson") == _word(one, "lesson"):
			for key: String in ["state", "by", "done_on"]:
				one[key] = _word(was, key)
	return out


## What the letter of this game day offers, or {}. It is chosen when the letter
## is first opened, so reading it again never brings another.
static func offer(day: int) -> Dictionary:
	if not WorldState.has_fact(FACT):
		return {}
	var last: Variant = WorldState.get_fact(OFFER)
	if last is Array and last.size() == 2 and (last[0] is int or last[0] is float) and int(last[0]) == day:
		for one: Dictionary in _items(_plan()):
			if _word(one, "id") == str(last[1]) and _word(one, "state") == "planned":
				return one.duplicate()
		return {}
	var next := next_for_letter(today())
	WorldState.note_fact(OFFER, [day, _word(next, "id")])
	return next


## The first thing planned for that date. Without one, what still stands on an
## earlier date, the oldest first: the child isn't told that it does. The open
## list (no date) waits until the parent takes something from it, and an idea
## ("suggested") is only offered to a family that asked for ideas.
static func next_for_letter(date: String) -> Dictionary:
	var plan := _plan()
	var ideas := _word(plan, "mode") in ["guided", "homeschool"]
	var best := {}
	var rank := []
	for one: Dictionary in _items(plan):
		var on := _word(one, "date")
		if _word(one, "state") != "planned" or on.is_empty() or on > date or (_word(one, "how") == "suggested" and not ideas):
			continue
		var lesson := _word(one, "lesson")
		if Content.get_activity(lesson) == null if not lesson.is_empty() else (_word(one, "words") + _word(one, "title")).is_empty():
			continue
		var order: Variant = one.get("order", 0)
		var place := ["" if on == date else on, order if order is int or order is float else 0]
		if best.is_empty() or place[0] < rank[0] or (place[0] == rank[0] and place[1] < rank[1]):
			best = one
			rank = place
	return best.duplicate()


## The child finished this lesson, in the village or as practice: what stands
## on today or an earlier date for it, or on the open list, is done. Something
## planned for another day stays. Returns the id of a unit that is complete now
## for the first time, or "". Only ActivityRunner calls this.
static func finished(lesson: String) -> String:
	if not WorldState.has_fact(FACT):
		return ""
	var plan := _plan().duplicate(true)
	var date := today()
	var best := {}
	for one: Dictionary in _items(plan):
		var on := _word(one, "date")
		if _word(one, "lesson") != lesson or _word(one, "state") != "planned" or on > date:
			continue
		# Today's before an older one, and the open list last.
		if best.is_empty() or on > _word(best, "date"):
			best = one
	if best.is_empty():
		return ""
	best.merge({"state": "done", "by": "child", "done_on": date}, true)
	WorldState.set_fact(FACT, _pack(plan))
	return _complete(plan, _word(best, "unit"))


## Nothing of it left ahead: once for each unit.
static func _complete(plan: Dictionary, unit: String) -> String:
	var known: Variant = WorldState.get_fact(UNITS)
	var done: Dictionary = known.duplicate() if known is Dictionary else {}
	if unit.is_empty() or done.has(unit):
		return ""
	if _items(plan).any(func(one: Dictionary) -> bool: return _word(one, "unit") == unit and _word(one, "state") == "planned"):
		return ""
	done[unit] = today()
	WorldState.set_fact(UNITS, done)
	return unit


# --- Reading what may be damaged ------------------------------------------------

static func _open(child: String) -> bool:
	return Settings.garden_active and child == Family.me()


static func _garden(child: String) -> Dictionary:
	var slot := child.get_slice("-", 0).to_int()
	if slot < 1 or slot > SaveService.GARDENS:
		return {}
	var world: Variant = SaveService.garden_data(slot).get("world")
	return world if world is Dictionary and Family.identity(slot, world) == child else {}


## The open garden's plan. Not a copy.
static func _plan() -> Dictionary:
	var kept: Variant = WorldState.get_fact(FACT)
	if not kept is String:
		return {}
	if kept != _text:
		_text = kept
		_read = _unpack(kept)
	return _read


## In the garden a plan is one piece of text. A year of lessons at home is
## some hundred kilobytes that hardly ever change, and written out value by
## value they would cost every autosave several frames.
static func _pack(plan: Dictionary) -> String:
	var out := plan.duplicate()
	out["items"] = _items(plan).map(func(one: Dictionary) -> Dictionary:
		var short := {}
		for key: Variant in one:
			if not (one[key] is String and one[key].is_empty()):
				short[key] = one[key]
		return short)
	return JSON.stringify(out)


static func _unpack(kept: Variant) -> Dictionary:
	var json := JSON.new()
	return json.data if kept is String and json.parse(kept) == OK and json.data is Dictionary else {}


static func _items(plan: Dictionary) -> Array:
	var all: Variant = plan.get("items")
	return all.filter(func(one: Variant) -> bool: return one is Dictionary) if all is Array else []


static func _word(one: Dictionary, key: String) -> String:
	var value: Variant = one.get(key)
	return value if value is String else ""
