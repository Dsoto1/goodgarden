extends RefCounted

const Pin := preload("res://scripts/parent_pin.gd")
const Backup := preload("res://scripts/garden_backup.gd")


static func run(suite: Node) -> void:
	var code := "fa50a01d0123de45"
	var pin := "013579"
	var lock := Pin.record(pin, code)
	suite.check(not Pin.valid("12345") and not Pin.valid("1234567") and not Pin.valid("+13579"), "PIN requires six decimal digits")
	suite.check(not lock.is_empty() and lock != Pin.record(pin, code), "fresh random salt for each PIN")
	suite.check(Pin.check(lock, pin) and not Pin.check(lock, "13579"), "leading zero preserved")
	suite.check(Pin.check(lock, "FA50-A01D-0123-DE45"), "recovery code works as displayed")
	for i in 5:
		Pin.check(lock, "000000")
	suite.check(not Pin.check(lock, pin), "failed guesses trigger cooldown")
	Pin.wait_until = 0
	suite.check(Pin.check(lock, pin), "access after cooldown")
	var a := SaveService.snapshot()
	a.world["player.name"] = "Fern"
	a.world["family.letters.queue"] = ["Check the peas together"]
	var b := a.duplicate(true)
	b.world["player.name"] = "Robin"
	b.days.current_day = 12
	var text := Backup.pack([a, b])
	var restored := Backup.unpack(text)
	suite.check(restored.size() == 2 and restored[1].days.current_day == 12, "two gardens preserved")
	suite.check(restored[0].world["family.letters.queue"][0] == "Check the peas together", "pending family letter preserved")
	suite.check(Backup.unpack(text.left(-3)).is_empty(), "truncation rejected")
	suite.check(Backup.unpack(text.replace("Fern", "Edit")).is_empty(), "checksum mismatch rejected")
	suite.check(Backup.unpack(JSON.stringify(a)).is_empty(), "unwrapped save rejected")
	b.schema_version = 999
	suite.check(Backup.unpack(Backup.pack([a, b])).is_empty(), "reject entire bundle if newer")
	b.schema_version = SaveService.SCHEMA_VERSION
	b.days.current_day = -1
	suite.check(Backup.unpack(Backup.pack([b])).is_empty(), "invalid day rejected")
	suite.check(not Backup.install(0, a) and not Backup.install(7, a), "invalid destinations rejected")
	var was_active := Settings.garden_active
	Settings.garden_active = true
	suite.check(not Backup.install(1, a), "no restore during play")
	Settings.garden_active = was_active
	_family_in_copies(suite, a)


## The Parent Academy's units stand beside the gardens in a copy, and the
## plan of a garden that is brought in finds them again.
static func _family_in_copies(suite: Node, garden: Dictionary) -> void:
	const Papers := preload("res://scripts/academy/family_papers.gd")
	var shared: Dictionary = LearningPlan.family()
	LearningPlan.keep_family({})
	var home: Papers = Papers.open()
	var bread: String = home.add_unit(Papers.EXAMPLE)
	var sea: String = home.add_unit({"title": "The sea", "shelf": "Summer", "lessons": [{"lesson": "home_eggs"}]})
	home.templates.append({"id": "t9", "title": "A quiet week", "days": range(7).map(func(n: int) -> Array: return home.units[1].lessons if n == 0 else [])})
	home.set_favourite("home_eggs", true)
	home.rest.set_weekday(5, true)
	home.save()
	var fern := garden.duplicate(true)
	var item := func(id: String, unit: String, theme: String) -> Dictionary: return {"id": id, "lesson": "home_eggs", "state": "planned", "date": "2026-12-28", "unit": unit, "theme": theme}
	fern.world[LearningPlan.FACT] = JSON.stringify({"format": 1, "mode": "homeschool", "items": [item.call("i1", bread, "Bread From Seed to Table"), item.call("i2", sea, "The sea"), item.call("i3", "u77", "Long gone"), item.call("i4", "", "")]})
	fern.world[LearningPlan.UNITS] = {sea: "2026-12-20", "u77": "2026-12-01"}
	var text := Backup.pack([fern], LearningPlan.family())
	suite.check(Backup.unpack(text).size() == 1 and Backup.family_of(text).units.size() == 2, "a copy has the family's units beside the gardens")
	suite.check(Backup.pack([fern]) == Backup.pack([fern], {}) and Backup.family_of(Backup.pack([fern])).is_empty(), "a family without any makes the copy it always made")
	suite.check(Backup.unpack(text.replace("The sea", "The Sea")).is_empty() or Backup.family_of(text.replace("The sea", "The Sea")).is_empty(), "units that were tampered with aren't taken")
	var torn := JSON.parse_string(text) as Dictionary
	torn.family = str(torn.family).left(-4)
	suite.check(Backup.unpack(JSON.stringify(torn)).size() == 1 and Backup.family_of(JSON.stringify(torn)).is_empty(), "damaged units don't keep a garden from coming home")
	var bring := func(papers: Papers) -> Array:
		var names := papers.bring(Backup.family_of(text))
		papers.save()
		var plan: Dictionary = JSON.parse_string(LearningPlan.with_units(Backup.unpack(text)[0], papers.known_as.bind(names)).world[LearningPlan.FACT])
		return plan.items.map(func(i: Dictionary) -> String: return papers.find_unit(i.get("unit", "")).get("title", "-"))
	# A new tablet.
	LearningPlan.keep_family({})
	suite.eq(bring.call(Papers.open()), ["Bread From Seed to Table", "The sea", "-", "-"], "on a new device each planned thing finds its unit")
	var there: Papers = Papers.open()
	suite.check(there.units.size() == 2 and there.templates.size() == 1 and there.favourites == ["home_eggs"] and 5 in there.rest.learning, "with the kept week, the favourites and the learning days")
	suite.eq(bring.call(Papers.open()), ["Bread From Seed to Table", "The sea", "-", "-"], "bringing in another garden of the same copy")
	suite.check(Papers.open().units.size() == 2 and Papers.open().templates.size() == 1, "doesn't double anything")
	# A tablet with units of its own, under the same numbers.
	LearningPlan.keep_family({})
	var own: Papers = Papers.open()
	own.add_unit({"title": "Our own first unit", "lessons": [{"title": "Paint"}]})
	own.rest.set_weekday(4, false)
	own.save()
	suite.eq(bring.call(Papers.open()), ["Bread From Seed to Table", "The sea", "-", "-"], "beside units with the same numbers, each still finds its own")
	there = Papers.open()
	suite.check(there.units.size() == 3 and there.units[0].title == "Our own first unit" and there.units[0].id == "u1" and not 4 in there.rest.learning, "and what was here stays as it was, the learning days too")
	var names_of: Dictionary = there.bring(Backup.family_of(text))
	var world: Dictionary = LearningPlan.with_units(fern, there.known_as.bind(names_of)).world
	suite.eq(world[LearningPlan.UNITS], {names_of[sea]: "2026-12-20"}, "a finished unit stays finished under its new number")
	suite.check(fern.world[LearningPlan.UNITS].has("u77") and JSON.parse_string(fern.world[LearningPlan.FACT]).items[2].unit == "u77", "the copy itself isn't changed")
	# A copy from before: no units in it, only the numbers and the themes.
	var old: Dictionary = JSON.parse_string(LearningPlan.with_units(fern, there.known_as.bind(there.bring({}))).world[LearningPlan.FACT])
	suite.eq(old.items.map(func(i: Dictionary) -> String: return i.get("unit", "")), ["", "", "", ""], "an older copy's numbers never point at another unit")
	suite.eq(old.items[1].theme, "The sea", "the theme still says what it belonged to")
	suite.check(LearningPlan.with_units(garden, there.known_as.bind({})) == garden, "a garden without a plan comes as it is")
	# Newer papers than this game knows are left alone.
	LearningPlan.keep_family({"format": 99, "units": [{"id": "u1", "title": "From later"}]})
	var newer: Papers = Papers.open()
	suite.check(newer.bring(Backup.family_of(text)).is_empty() and not newer.save() and LearningPlan.family().units[0].title == "From later", "papers from a newer game aren't touched")
	LearningPlan.keep_family(shared)
