extends RefCounted
## One extra garden for a grown-up to look at any day of the year, with no
## intro to play through again. It has a place of its own beside the six
## family gardens, so nobody's garden is ever moved, and every new try takes
## the place of the last one.
##
## The days before are played through on paper: each letter read and each job
## done, with the same facts and journal lines the real work leaves behind.
## So the beans are up, the fence is mended and the roads that ought to be
## open are open.

const DayLight := preload("res://scripts/world/day_light.gd")
const Guidance := preload("res://scripts/ui/gesture_guide.gd")
## What a try takes along from the garden it was opened from: how the child
## looks, the family's own choices, and the gestures already learned.
const KEPT := ["player.", "family.settings.", "pets.guide.", Guidance.KEY]
## Neighbours beyond the village, met once their place has opened.
const FAR_FRIENDS := {"hannah": "farmlands", "finn": "lake", "greta": "city", "elias": "monastery", "mara": "coast", "silas": "mountains"}


static func path() -> String:
	return SaveService.garden_path(SaveService.TRIAL)


static func is_open() -> bool:
	return SaveService.active_slot() == SaveService.TRIAL


## The year's chapters, each {"season", "name", "from", "to"}.
static func chapters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for day in range(1, last_day() + 1):
		var def := Content.get_day(day)
		var name := str(def.get("arc", ""))
		if out.is_empty() or out.back().name != name:
			out.append({"season": str(def.get("season", "Spring")), "name": name, "from": day, "to": day})
		out.back().to = day
	return out


static func last_day() -> int:
	return int(Content.days.keys().max())


## From the garden that is open or, on the title page, the last one played.
static func kept_facts() -> Dictionary:
	var out := {}
	var facts: Dictionary = WorldState.to_save() if Settings.garden_active else SaveService.garden_data(maxi(1, SaveService.active_slot())).get("world", {})
	for key: String in facts:
		if KEPT.any(func(start: String) -> bool: return key.begins_with(start)):
			out[key] = facts[key]
	return out


## Fills the (new, empty) services with a garden on the morning of `day`, its
## letter waiting. With `after_work` the letter is read and its jobs are done
## as well: the evening, when the child is free.
static func grow(day: int, after_work: bool, kept := {}) -> void:
	for key: String in kept:
		WorldState.set_fact(key, kept[key])
	for past in range(1, day):
		_live_through(past)
	Days.current_day = day
	if after_work:
		_live_through(day)
		DayLight.keep(day, DayLight.golden_from(str(Days.definition().get("invitation", "")).is_empty()))
	else:
		Invitations.deliver(str(Days.definition().get("invitation", "")))
	# Whole pages of finds were earned on those days too, without a fanfare now.
	for section: Array in JournalPanel.found_sections():
		if (section[1] as Array).all(func(item: Array) -> bool: return item[2]):
			WorldState.set_fact("stars." + str(section[2]), day)


## For a look at the Learning Orchard and its keepsakes (orchard_gate.gd): a day
## when "Bread to Share" is the work, with units a grown-up might have planned.
## Four were finished on the days before, of lessons this garden has done. Two
## have one lesson left, and the book of sharing in the orchard leads to both. No
## plan or unit of the family is used, and nothing is given that wasn't finished.
const ORCHARD_DAY := 45
const ORCHARD_UNITS := {
	"In the Workshop": ["workshop_birdhouse", "workshop_window", "workshop_order"],
	"Small Things Outdoors": ["grove_leaves", "pond_creatures", "garden_look_closely"],
	"Words All Around": ["home_animal_signs", "village_pantry", "market_labels"],
	"For the Birds": ["grove_bird_feeders", "workshop_birdhouse"],
	"Counting and Sharing": ["garden_measure", "grove_stone_path", "share_rolls"],
	"A Story to Share": ["five_thousand"],
}


static func plan_units() -> void:
	var items := []
	for title: String in ORCHARD_UNITS:
		for lesson: String in ORCHARD_UNITS[title]:
			var done := WorldState.has_fact(ActivityRunner.completion_fact(lesson))
			items.append({"id": "i%d" % (items.size() + 1), "lesson": lesson, "date": LearningPlan.today(), "order": items.size(), "state": "done" if done else "planned", "unit": "preview_" + title.to_lower().replace(" ", "_"), "theme": TranslationServer.translate(title)})
	WorldState.set_fact(LearningPlan.FACT, JSON.stringify({"items": items}))
	# The garden opens only after this. Until then nothing is kept in it.
	var was: bool = Settings.garden_active
	Settings.garden_active = true
	Milestones.settle()
	for past in Milestones.all():
		Milestones.open(past) # the child has had these presents
	Settings.garden_active = was


static func _live_through(day: int) -> void:
	Days.current_day = day
	for place: Dictionary in Content.get_world("regions").get("regions", []):
		if World.is_open(place) or (place.get("reachable", true) and not place.has("open_when")):
			Discovery.discover(str(place.id))
	for who: String in Days.definition().get("npcs", {}):
		WorldState.set_fact("npc.%s.met" % who, true)
	for who: String in FAR_FRIENDS:
		if Discovery.is_discovered(FAR_FRIENDS[who]):
			WorldState.set_fact("npc.%s.met" % who, true)
	var letter := str(Days.definition().get("invitation", ""))
	if letter.is_empty():
		return
	Invitations.deliver(letter)
	var data := Invitations.open(letter)
	for i in TodaysWork.jobs(data).size():
		# A job that needs another first says so: do that one, then look again.
		for turn in 4:
			var job := TodaysWork.jobs(data)[i]
			if job.done:
				break
			var def := Content.get_activity(str(job.activity))
			if def:
				finish(def)
			else:
				_satisfy(data.get("tasks", [data])[i].done_when)


## The facts some conditions ask for, on this day.
static func _satisfy(conditions: Array) -> void:
	for wish: Dictionary in conditions:
		if wish.has("any"):
			_satisfy([wish.any[0]])
		elif wish.has("fact"):
			WorldState.set_fact(wish.fact, wish.get("equals", wish.get("at_least", Days.current_day)))


## The marks a finished piece of work leaves (see ActivityRunner._commit).
static func finish(def: ActivityDefinition) -> void:
	def = def.on_day(Days.current_day).at_level(str(WorldState.get_fact("family.settings.work_level", "younger")))
	var tokens := {"day": Days.current_day, "activity": def.id}
	for step: Dictionary in def.steps:
		var made := _result(step)
		for key: String in made:
			tokens["%s.%s" % [step.id, key]] = made[key]
	WorldState.apply_effects(def.world_effects, tokens)
	WorldState.increment(ActivityRunner.completion_fact(def.id))
	WorldState.set_fact("activity.%s.last_day" % def.id, Days.current_day)
	if not def.journal_line.is_empty():
		Journal.add("work", TranslationServer.translate(def.journal_line), def.id, {} if def.ends_quietly() else {"stamp": DoneSeal.stamp_icon(def)})


## What a careful child would have made with this step, where the world shows
## it afterwards.
static func _result(step: Dictionary) -> Dictionary:
	match str(step.get("primitive", "")):
		"space_along_line":
			var count := int(step.get("markers", 4))
			var spots := []
			for i in count:
				spots.append(snappedf(.08 + .84 * i / maxi(1, count - 1), .001))
			return {"count": count, "positions": spots}
		"count_into_slots":
			return {"per_slot": int(step.get("per_slot", 3))}
		"continue_pattern":
			var unit: Array = step.get("unit", [])
			var row := []
			for i in (int(step.get("length", 10)) if not unit.is_empty() else 0):
				row.append(str(unit[i % unit.size()]))
			return {"unit": unit, "row": row}
		"build_word":
			return {"words": (step.get("words", []) as Array).map(func(w: Variant) -> String: return str(w).to_lower().replace("-", ""))}
		"label_pictures":
			return {"labels": step.get("items", [])}
		"measure_with_units":
			return {"heights": (step.get("heights", []) as Array).map(func(h: Variant) -> int: return int(h))}
		"compose_letter":
			var text := "\n".join(PackedStringArray(step.get("lines", [])))
			var choices: Dictionary = step.get("choices", {})
			for key: String in choices:
				var first: Variant = choices[key][0]
				text = text.replace("{%s}" % key, str(first.word if first is Dictionary else first))
			return {"text": text}
	return {}
