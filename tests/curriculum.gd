extends RefCounted
## The learning orchard: the map of skills and lessons, what a garden can
## honestly say about a child, and gathering lessons. Every child here is made
## up. Numbers in the lessons may change, so these checks ask what must stay
## true rather than how many there are.

const Learner := preload("res://scripts/learning/learner.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")
const Checker := preload("res://scripts/learning/checker.gd")
const BoardFacts := preload("res://scripts/learning/board_facts.gd")


static func run(suite: Node) -> void:
	var before := JSON.stringify(SaveService.snapshot())
	suite.check(Curriculum._shared == null or Curriculum._shared.get_ref() == null, "the map isn't read until someone asks")
	var map := Curriculum.open()
	suite.check(Curriculum.open() == map, "everyone shares one map")
	_files(suite, map)
	_mistakes(suite)
	_graph(suite, map)
	_boards(suite, map)
	_openings(suite, map)
	_scripture(suite, map)
	_notes(suite, map)
	_record(suite, map)
	_home(suite, map)
	_conditions(suite)
	_next(suite, map)
	_units(suite, map)
	_for_pages(suite, map)
	suite.eq(JSON.stringify(SaveService.snapshot()), before, "looking at the map changes nothing in the garden")
	var kept: WeakRef = weakref(map)
	map = null
	suite.check(kept.get_ref() == null, "and it is let go when the page closes")


# --- The files ------------------------------------------------------------------

static func _files(suite: Node, map: Curriculum) -> void:
	var checker := Checker.new(map)
	var errors := checker.run()
	for e in errors:
		printerr("  curriculum: ", e)
	suite.eq(errors.size(), 0, "the curriculum files are sound")
	var published: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/curriculum_ids.json"))["ids"]
	suite.eq(checker.lost_ids(published), [], "no published id has been lost")
	suite.check(map.version >= 1, "the catalog has a version")
	# What is only planned must never read as if it were there.
	for id: String in map.skills:
		if map.status(id) == "proposed":
			suite.check(not str(map.skill(id).get("proposed", "")).is_empty() and map.materials_for(id).is_empty() and map.offered_at(id).is_empty(), "%s is marked as only proposed" % id)
	for id: String in Content.activities:
		if Content.activities[id].prayer:
			suite.check(map.game_levels().all(func(l: String) -> bool: return map.touches(id, l).is_empty()), "the prayer %s practises nothing" % id)
	for id: String in map.materials:
		if map.materials[id].get("private", false):
			suite.check(map.links_of(id).is_empty(), "%s stays private" % id)


## The checker must catch what would mislead a parent, and only note what is new.
static func _mistakes(suite: Node) -> void:
	var broken := func(change: Callable) -> PackedStringArray:
		var map := Curriculum.new()
		map._load()
		change.call(map)
		return Checker.new(map).run()
	var says := func(errors: PackedStringArray, words: String) -> bool:
		return Array(errors).any(func(e: String) -> bool: return e.contains(words))
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.skills["math.number.one_by_one"]["after"] = ["math.number.count_out"]), "in a circle"), "a circle of first steps is caught")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.skills["math.number.count_out"]["after"] = ["math.number.nothing"]), "unknown skill"), "a missing first step is caught")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.skills["math.data.tally"].erase("proposed")), "nothing in the garden touches it"), "coverage can't be claimed without work")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.links.append({"skill": "reading.stories.listen", "as": "checked", "activities": ["good_shepherd"]})), "can only be met"), "a Bible story is never an exercise")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.links.append({"skill": "reading.stories.listen", "as": "met", "activities": ["harvest_thanks"]})), "never linked"), "a prayer is never linked")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.passages["creation"]["ref"]["to"] = [70, 1]), "past the end"), "a chapter that isn't there is caught")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.passages["good_shepherd"]["ref"]["from"] = [10, 1]), "good_shepherd"), "a reference must be the one on the page")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.skills["reading.stories.prayer"] = {"id": "reading.stories.prayer", "subject": "reading", "strand": "stories", "label": "Prayer", "can": "Prays.", "level": "younger", "proposed": "-"}), "never a skill"), "prayer can't become a skill")
	suite.check(says.call(broken.call(func(m: Curriculum) -> void: m.retired["math.old.name"] = "math.gone.too"), "retired"), "a retired id must lead somewhere")
	var checker := Checker.new(Curriculum.open())
	checker._no_scores({"skills": [{"id": "x", "score": 3}]}, "test")
	suite.check(checker.errors.size() == 1, "a score is refused")
	# Somebody adds work before the map knows of it: a note, never an error.
	var def := ActivityDefinition.from_dict({"id": "brand_new_work", "title": "New", "location": "village", "steps": [{"id": "a", "primitive": "look_closely", "questions": []}]})
	Content.activities["brand_new_work"] = def
	var map := Curriculum.new()
	map._load()
	var newer := Checker.new(map)
	suite.eq(newer.run().size(), 0, "new work in the garden breaks nothing here")
	suite.check(Array(newer.notes).any(func(n: String) -> bool: return n.contains("brand_new_work")), "it is only noted")
	Content.activities.erase("brand_new_work")


# --- The graph ---------------------------------------------------------------------

static func _graph(suite: Node, map: Curriculum) -> void:
	for id: String in map.skills:
		var path := map.path_to(id)
		var ok := id not in path
		for i in path.size():
			ok = ok and map.before(path[i]).all(func(first: String) -> bool: return path.find(first) >= 0 and path.find(first) < i)
		suite.check(ok, "the way to %s comes in order" % id)
	for first: String in map.before("math.groups.left_over"):
		suite.check("math.groups.left_over" in map.leads_to(first), "the way leads both ways")
	suite.check(map.crossings().size() > 10 and map.crossings("geography").all(func(c: Dictionary) -> bool: return "geography" in [map.skill(c["from"])["subject"], map.skill(c["to"])["subject"]]), "subjects lean on one another")
	var math := map.extent("math")
	suite.check(math["existing"] > 0 and math["proposed"] > 0 and math["existing"] + math["proposed"] == map.skills_in("math").size(), "how far mathematics reaches, and how much of it is there")
	suite.check(map.extent("scripture")["existing"] >= 17 and not map.extent("scripture").has("deepest"), "Scripture is a shelf of stories, not a ladder")
	suite.eq(map.played_level("no_such_level"), "younger", "an unknown level is the easiest")
	suite.check(map.played_level("oldest") in map.game_levels(), "a level the game hasn't got gives the nearest easier one")
	map.retired["math.number.old"] = "math.number.count_out"
	suite.eq(map.skill("math.number.old").get("id", ""), "math.number.count_out", "a retired id still finds its skill")
	map.retired.erase("math.number.old")


static func _boards(suite: Node, map: Curriculum) -> void:
	for id: String in Content.activities:
		for level in map.game_levels():
			for day in map.board_days(id):
				for touch: Dictionary in map.touches(id, level, day):
					if not (map.skills.has(touch["skill"]) and touch["as"] in Curriculum.EVIDENCE):
						suite.check(false, "%s touches %s" % [id, touch])
	# Older work asks for more, and the map sees it without being told.
	var skills := func(id: String, level: String) -> Array:
		return map.touches(id, level).map(func(t: Dictionary) -> String: return t["skill"])
	suite.check("math.groups.left_over" not in skills.call("share_seeds", "younger") and "math.groups.left_over" in skills.call("share_seeds", "older"), "sharing with some left over is found at its own level")
	suite.check("reading.use.picture_list" in skills.call("market_list", "younger") and "reading.use.word_list" in skills.call("market_list", "older"), "and a list without pictures")
	suite.check(map.materials_for("math.groups.fair_shares").all(func(r: Dictionary) -> bool: return map.game_levels().any(func(l: String) -> bool: return map.links_of(r["material"], l, r["days"][0] if not r["days"].is_empty() else 0).any(func(t: Dictionary) -> bool: return t["skill"] == "math.groups.fair_shares"))), "work and skills find each other both ways")
	suite.check(map.joined_work(3).all(func(r: Dictionary) -> bool: return r["subjects"].size() >= 3) and not map.joined_work(3).is_empty(), "work that joins three subjects")
	suite.check(BoardFacts.fits({"a": {"at_least": 3}, "b": true}, {"a": 3, "b": true}) and not BoardFacts.fits({"a": {"at_least": 3}}, {"a": 2}) and not BoardFacts.fits({"c": 1}, {}), "a rule fits only what the board says")


static func _openings(suite: Node, map: Curriculum) -> void:
	for id: String in Content.activities:
		for o: Dictionary in map.openings(id):
			if o["from_day"] < 1 or o["place"].is_empty() or o["seasons"].is_empty():
				suite.check(false, "%s has a place, a day and a season: %s" % [id, o])
	# The map must agree with the garden's own rule for when a spot closes.
	var agree := true
	for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
		var from := int(spot["from_day"])
		var until := int(spot.get("until_day", from + 5 - (from - 1) % 7))
		agree = agree and map.openings(str(spot["activity"])).any(func(o: Dictionary) -> bool: return o["from_day"] == from and o["until_day"] in [0, until])
	suite.check(agree, "every job spot is on the map with its own days")
	# Each start that no job spot gives is still written where the file says.
	for place: Dictionary in map.places:
		var id := str(place["activity"])
		var text := FileAccess.get_file_as_string("res://" + str(place["script"]))
		suite.check(text.contains(id) or (id.begins_with("pen_sign_") and text.contains("pen_sign_")), "%s still begins in %s" % [id, place["script"]])
	for n in [1, 40, 53]:
		var at: Array = map.openings("room.%d" % n)
		suite.check(at.size() == 1 and not at[0]["place"].is_empty(), "room %d has a door" % n)


static func _scripture(suite: Node, map: Curriculum) -> void:
	suite.eq(map.passages_in("mark", 4).map(func(p: String) -> String: return map.cite(p).get_slice(" ", 0)), map.passages_in("mark", 4).map(func(_p: String) -> String: return "Mark"), "stories are found by book and chapter")
	suite.check("calming_storm" in map.passages_in("mark", 4) and map.passages_in("mark", 99).is_empty(), "only the ones in that chapter")
	for id: String in Content.activities:
		if Content.activities[id].is_reflection():
			suite.eq(map.cite(map.passage_of(id)), str(Content.activities[id].source.get("reference", "")), "%s is where its page says" % id)


# --- One child -----------------------------------------------------------------------

## A made-up garden: each visit is [day, lesson, what happened in between...].
static func _garden(visits: Array, facts := {}, journal := []) -> Dictionary:
	var notes := []
	for v: Array in visits:
		notes.append({"day": v[0], "kind": "activity_started", "activity": v[1], "data": {}})
		var end := "activity_completed"
		for what: String in v.slice(2):
			if what == "left":
				end = "activity_set_aside"
			elif what == "retold":
				notes.append({"day": v[0], "kind": "retold", "activity": v[1], "data": {"seconds": 70}})
			else:
				notes.append({"day": v[0], "kind": what, "activity": v[1], "data": {}})
		notes.append({"day": v[0], "kind": end, "activity": v[1], "data": {}})
	return {"days": {"current_day": 60}, "observations": notes, "journal": journal, "world": facts}


static func _reading(map: Curriculum, garden: Dictionary, record := {}) -> Learner:
	var learner := Learner.new(map)
	learner.read(garden, record)
	return learner


static func _notes(suite: Node, map: Curriculum) -> void:
	const SHARE := "math.groups.fair_shares"
	suite.check(_reading(map, {}).skills_with().is_empty(), "a new garden says nothing")
	suite.eq(_reading(map, {}).words(SHARE), "Not met yet.", "and is told so plainly")
	var once := _reading(map, _garden([[10, "share_rolls"]]))
	suite.eq(once.about(SHARE)["states"], ["encountered", "attempted", "independent"], "a share worked out alone")
	suite.check(once.words(SHARE).contains("one day"), "one good day is only one day")
	suite.eq(_reading(map, _garden([[10, "share_rolls"], [10, "share_rolls"]])).about(SHARE)["states"], ["encountered", "attempted", "independent"], "twice on one day isn't coming back to it")
	suite.check("reviewed" in _reading(map, _garden([[10, "share_rolls"], [12, "share_rolls"]])).about(SHARE)["states"], "a later day is")
	suite.check("applied" in _reading(map, _garden([[10, "share_rolls"], [51, "share_seeds"]])).about(SHARE)["states"], "sharing in another place is using it again")
	var helped := _reading(map, _garden([[10, "share_rolls", "help_requested"]]))
	suite.eq(helped.about(SHARE)["states"], ["encountered", "attempted", "assisted"], "asked to be shown")
	suite.eq(_reading(map, _garden([[10, "share_rolls", "left"]])).about(SHARE)["states"], ["encountered"], "opened and left is only met")
	suite.eq(_reading(map, _garden([[10, "share_rolls", "help_requested", "left"]])).about(SHARE)["states"], ["encountered", "attempted"], "worked at and left is tried")
	# A board that hands wrong pieces back can always be finished.
	const SORT := "math.pattern.sort_rule"
	suite.check(_reading(map, _garden([[16, "garden_weed"]])).has(SORT, "independent"), "sorted without a piece coming back")
	var sorted := _reading(map, _garden([[16, "garden_weed", "self_correction"]]))
	suite.check(not sorted.has(SORT, "independent") and sorted.has(SORT, "attempted"), "trying until it fits shows only that they tried")
	suite.check(_reading(map, _garden([[18, "garden_flower_border"]])).has("math.pattern.repeat", "independent"), "a pattern laid without a piece coming back")
	var quiet := Curriculum.new() # its own copy: open() hands everybody the same one
	quiet._load()
	quiet.notes_put_backs.erase("continue_pattern")
	suite.check(not _reading(quiet, _garden([[18, "garden_flower_border"]])).has("math.pattern.repeat", "independent"), "a board that keeps no note of it can't show it")
	# The level isn't in the notes, so what only one level asks for is unsure.
	var unsure := _reading(map, _garden([[51, "share_seeds"]])).about("math.groups.left_over")
	suite.check(unsure["states"].is_empty() and unsure["unsure"] == ["share_seeds"], "what only older work asks for isn't guessed")
	# Reading counts only when the note says that the voice stayed quiet.
	for reads: Array in [["reading.use.directions", "cart_route"], ["reading.use.word_list", "market_list"]]:
		for heard: Variant in [true, false, null]:
			var walk := _garden([[10, reads[1]]])
			walk["observations"].back()["data"] = {"level": "older", "heard": heard} if heard != null else {"level": "older"}
			var read := _reading(map, walk)
			suite.check(read.has(reads[0], "attempted") and read.has(reads[0], "independent") == (heard == false), "%s with heard %s" % [reads[0], heard])
		var asked := _garden([[10, reads[1], "help_requested"]])
		asked["observations"].back()["data"] = {"level": "older", "heard": false}
		suite.check(not _reading(map, asked).has(reads[0], "independent"), "shown how is not alone")
	suite.check(not _reading(map, _garden([[10, "cart_route"], [12, "cart_route"]])).has("reading.use.directions", "independent"), "an older note doesn't say, so reading alone isn't claimed")
	# Old notes are trimmed from the front, so a visit may lack its start.
	var trimmed := _garden([[10, "share_rolls"]])
	trimmed["observations"].pop_front()
	suite.check(_reading(map, trimmed).has(SHARE, "independent"), "a visit without its start still counts")
	# Stories and prayers.
	var story := _reading(map, _garden([[7, "good_shepherd", "retold"], [9, "good_shepherd", "left"], [84, "harvest_thanks"]]))
	suite.eq(story.lesson("good_shepherd")["states"], ["encountered"], "a story stops at met")
	suite.check(story.lesson("harvest_thanks")["states"].is_empty() and "harvest_thanks" not in story.lessons_met(), "a prayer isn't read at all")
	var told: Array = story.scripture()
	suite.check(told.size() == 1 and told[0]["opened"] == 2 and told[0]["heard"] == 1 and told[0]["retold_minutes"] == 2 and told[0]["understood"] == "not known", "opened, heard and retold, and nothing about understanding")
	suite.check(story.skills_with("attempted").is_empty(), "and no skill comes of it")
	# Keeping up with an open garden.
	var live := _reading(map, {})
	var heard := []
	live.changed.connect(func(ids: Array) -> void: heard.append_array(ids))
	for note: Dictionary in _garden([[10, "share_rolls"]])["observations"]:
		live.feed(note)
	suite.check(SHARE in heard and live.has(SHARE, "independent"), "new notes arrive one by one")
	# Things found on the way.
	var found := _reading(map, _garden([], {"music.songs.0": 3}, [{"day": 5, "kind": "found", "ref": "room_picture_1"}, {"day": 6, "kind": "real_world", "ref": "rw_shape_hunt", "tried": true}, {"day": 7, "kind": "real_world", "ref": "rw_pour_home", "tried": false}]))
	suite.check("room.1" in found.lessons_met() and "find.song_book" in found.lessons_met() and "offline.rw_shape_hunt" in found.lessons_met() and "offline.rw_pour_home" not in found.lessons_met(), "rooms, songs and things tried at home are met")
	suite.check(found.skills_with("attempted").is_empty(), "and only met")
	# No sentence a parent reads may rank or grade the child.
	for learner: Learner in [once, helped, sorted, story, found]:
		for skill: String in map.skills:
			var said: String = learner.words(skill).to_lower()
			for never in ["%", "master", "fail", "score", "behind", "wrong"]:
				if said.contains(never):
					suite.check(false, "%s is told without '%s'" % [skill, never])


static func _record(suite: Node, map: Curriculum) -> void:
	const SHARE := "math.groups.fair_shares"
	var row := func(times: int, alone: int, level: String, days: int, known := true) -> Dictionary:
		return {"times": times, "alone": alone, "level": level, "first": 10, "last": 40, "days": days, "known": known}
	var alone := _reading(map, {}, {"share_seeds": row.call(3, 3, "older", 3)})
	suite.check(alone.has(SHARE, "reviewed") and alone.has("math.groups.left_over", "independent"), "the record knows the level, so older work counts as such")
	suite.eq(alone.lesson("share_seeds")["states"], ["encountered", "attempted", "independent", "reviewed"], "the contract's words for one lesson")
	var mixed := _reading(map, {}, {"share_seeds": row.call(2, 1, "younger", 2)})
	suite.check(mixed.has(SHARE, "assisted") and mixed.has(SHARE, "independent") and not mixed.has(SHARE, "reviewed"), "two days, one of them with help, isn't twice alone")
	suite.check(mixed.about(SHARE)["occasions"].back()["why"].contains("or before"), "and the record can't say which day it was")
	suite.check(not mixed.has("math.groups.left_over", "independent"), "alone at First steps says nothing of what only older work asks")
	var shown := _reading(map, {}, {"share_seeds": row.call(2, 0, "", 2)})
	suite.check(shown.has(SHARE, "assisted") and not shown.has(SHARE, "independent"), "always shown")
	var old := _reading(map, {}, {"share_seeds": row.call(4, 0, "", 0, false)})
	suite.check(not old.lesson("share_seeds")["known"] and old.lesson("share_seeds")["states"] == ["encountered", "attempted"] and old.about(SHARE)["unknown"] == ["share_seeds"], "an older garden: finished, and how isn't known")
	# Finished three times before the record began, and once alone since.
	var since: Dictionary = row.call(4, 1, "younger", 2)
	since["first"] = 0
	var later := _reading(map, {}, {"share_seeds": since})
	suite.check(later.has(SHARE, "independent") and not later.has(SHARE, "assisted") and "assisted" not in later.lesson("share_seeds")["states"] and later.lesson("share_seeds")["first"] == 0 and later.about(SHARE)["unknown"] == ["share_seeds"], "finishes from before the record aren't taken for help")
	suite.check(old.words(SHARE).contains("isn't known"), "and it is said")
	var facts := _reading(map, _garden([], {"activity.share_seeds.completed": 2, "activity.share_seeds.last_day": 52}))
	suite.check(not facts.lesson("share_seeds")["known"] and facts.lesson("share_seeds")["times"] == 2 and not facts.has(SHARE, "assisted"), "the same without any record")
	suite.check(not _reading(map, {}, {"garden_weed": row.call(2, 2, "younger", 2)}).has("math.pattern.sort_rule", "independent"), "a total can't say whether pieces came back")
	var story := _reading(map, {}, {"good_shepherd": row.call(5, 5, "older", 5), "harvest_thanks": row.call(1, 1, "", 1), "no_such_work": row.call(1, 1, "", 1)})
	suite.check(story.lesson("good_shepherd")["states"] == ["encountered"] and story.lessons_met() == ["good_shepherd"], "stories stop at met, and prayers and lost lessons are passed over")
	# The same visit in the notes and the record counts once.
	var both := _reading(map, _garden([[10, "share_rolls"]], {"activity.share_rolls.completed": 1}), {"share_rolls": {"times": 1, "alone": 1, "level": "younger", "first": 10, "last": 10, "days": 1, "known": true}})
	suite.check(both.lesson("share_rolls")["times"] == 1 and both.lesson("share_rolls")["known"] and not both.has(SHARE, "reviewed"), "one visit is one visit")
	var so_far: Dictionary = both.so_far(SHARE, "younger")
	suite.check(so_far["finished"] == ["share_rolls"] and so_far["all"].size() > 5 and "share_rolls" in so_far["all"], "so many of a list that can be opened")
	var table := _reading(map, _garden([[4, "home_set_table"]]))
	suite.check("home_set_table" not in table.so_far(SHARE)["all"], "setting the table on an ordinary morning is no sharing lesson")
	# On a special morning practice still opens the usual board.
	for row_on: Dictionary in map.materials_for(SHARE):
		if row_on["days"].is_empty():
			continue
		var visit := _garden([[row_on["days"][0], row_on["material"]]])
		suite.check(not _reading(map, visit).has(SHARE, "attempted") and row_on["material"] in _reading(map, visit).about(SHARE)["unsure"], "%s: which board it was isn't guessed" % row_on["material"])
		visit["observations"].back()["data"] = {"level": row_on["levels"][0]}
		suite.check(_reading(map, visit).has(SHARE, "attempted"), "%s: unless the note says so" % row_on["material"])
	suite.check(both.so_far("math.groups")["all"].size() >= so_far["all"].size(), "or of a whole branch")


static func _home(suite: Node, map: Curriculum) -> void:
	const SKILL := "practical.home.pour"
	var learner := _reading(map, {})
	learner.add_home([
		{"lesson": "offline.rw_pour_home", "by": "parent", "state": "done", "done_on": "2026-12-20", "note": "Poured for everyone"},
		{"lesson": "home_set_table", "by": "child", "state": "done", "done_on": "2026-12-20"},
		{"lesson": "mill_flour", "by": "parent", "state": "planned"},
		{"lesson": "offline.grandmas_bread", "by": "parent", "state": "done", "done_on": "2026-12-21", "skills": ["science.food.bread", "no.such.skill"]},
		{"lesson": "", "title": "A walk", "by": "parent", "state": "done"}, "nonsense"])
	var a := learner.about(SKILL)
	suite.check(a["states"].is_empty() and a["home"].size() == 1 and a["home"][0]["date"] == "2026-12-20" and a["home"][0]["by"] == "parent", "a parent's words are kept, on their real date, and are no evidence")
	suite.check(learner.worked_on(SKILL) and not learner.shown_alone(SKILL), "they only help to order suggestions")
	suite.check(learner.about("science.food.bread")["home"].size() == 1, "a family's own lesson can name its skills")
	suite.check(learner.lessons_met().is_empty(), "and the garden's own list stays the garden's")
	suite.eq(learner.words(SKILL), "You noted this at home.", "told as the parent's")


# --- What next ---------------------------------------------------------------------------

## The reading of conditions for a garden that isn't open must agree with the
## world's own.
static func _conditions(suite: Node) -> void:
	var day := Days.current_day
	Days.current_day = 12
	WorldState.set_fact("test.day", 12)
	WorldState.set_fact("test.word", "red")
	WorldState.set_fact("test.old", 4)
	WorldState.set_fact("activity.thank_you_card.completed", 1)
	var conditions: Array = [{"day": 12}, {"day": 3}, {"day_at_least": 12}, {"day_at_least": 13}, {"weekday": Days.weekday(12)}, {"weekday": "nonsense"},
		{"fact": "test.word"}, {"fact": "test.none"}, {"fact": "test.word", "exists": true}, {"fact": "test.none", "exists": false}, {"fact": "test.word", "equals": "red"}, {"fact": "test.word", "equals": "blue"}, {"fact": "test.none", "equals": "red"},
		{"fact": "test.old", "at_least": 4}, {"fact": "test.none", "at_least": 1}, {"fact": "test.day", "is_today": true}, {"fact": "test.old", "is_today": true}, {"fact": "test.old", "is_today": false}, {"fact": "test.none", "is_today": false},
		{"fact": "test.old", "days_since": 8}, {"fact": "test.old", "days_since": 9}, {"fact": "test.none", "days_since": 0},
		{"not": {"day": 12}}, {"any": [{"day": 1}, {"fact": "test.word"}]}, {"any": []}, {"can_start": "thank_you_card"}, {"can_start": "garden_bean_row"}, {"can_start": "no_such_work"}]
	for id: String in Content.activities:
		for c: Dictionary in Content.activities[id].prerequisites:
			if c not in conditions:
				conditions.append(c)
	var where := Lessons.garden()
	for c: Dictionary in conditions:
		if Lessons.matches([c], where) != WorldState.matches([c]):
			suite.check(false, "both read %s alike" % [c])
	suite.check(conditions.size() > 28, "every condition in the garden's work was compared")
	Days.current_day = day
	for key in ["test.day", "test.word", "test.old", "activity.thank_you_card.completed"]:
		WorldState.clear_fact(key)


static func _next(suite: Node, map: Curriculum) -> void:
	var young := {"day": 10, "facts": {}, "placement": {"": "younger"}}
	var learner := _reading(map, _garden([[9, "share_rolls", "help_requested"]]))
	var next := Lessons.try_next(map, learner, young, "math", 0)
	suite.check(not next.is_empty() and next.all(func(n: Dictionary) -> bool: return not n["work"].is_empty() and map.status(n["skill"]) == "existing" and not Lessons.why(map, n["reason"]).is_empty()), "every suggestion has a reason and real work")
	var share: Array = next.filter(func(n: Dictionary) -> bool: return n["skill"] == "math.groups.fair_shares")
	suite.check(share.size() == 1 and share[0]["reason"] == "again_without_help", "what needed help comes round again")
	suite.check(next.all(func(n: Dictionary) -> bool: return not n.has("worth")), "suggestions carry no mark")
	suite.check(next.any(func(n: Dictionary) -> bool: return not n["ready"] and not n["still_new"].is_empty()), "what usually comes later is shown too, never hidden")
	var done := _reading(map, _garden([[9, "share_rolls"]]))
	suite.check(Lessons.try_next(map, done, young, "math", 0).all(func(n: Dictionary) -> bool: return n["skill"] != "math.groups.fair_shares"), "what was shown isn't asked again at once")
	suite.check(Lessons.try_next(map, learner, young).size() <= 6, "a short list unless more is wanted")
	# Each subject has its own level.
	var split := {"day": 60, "facts": {}, "placement": {"math": "older", "": "younger"}}
	suite.check(Lessons.level_in(map, "math", split)["played"] == "older" and Lessons.level_in(map, "reading", split)["played"] == "younger", "mathematics and reading may differ")
	var far := Lessons.level_in(map, "math", {"placement": {"math": "oldest"}})
	suite.check(far["wanted"] == "oldest" and far["played"] in map.game_levels(), "a level still to come plays the nearest one")
	# When and where.
	suite.eq(Lessons.now(map, "share_seeds", {"day": 40, "facts": {}})["is"], "later", "its day hasn't come")
	suite.eq(Lessons.now(map, "share_seeds", {"day": 52, "facts": {}})["is"], "now", "it is there")
	var over := Lessons.now(map, "share_seeds", {"day": 90, "facts": {}})
	suite.check(over["is"] == "passed" and over["practise"] and not over["now"], "its week is over, and a page could still open the board")
	suite.eq(Lessons.now(map, "thank_you_card", {"day": 20, "facts": {"activity.thank_you_card.completed": 1}})["is"], "done", "done, and offered once")
	suite.check(not Lessons.now(map, "good_shepherd", {"day": 20, "facts": {}})["practise"], "a story is never practice")
	suite.check(Lessons.now(map, "offline.rw_pour_home", young)["now"], "home is always there")
	var work := Lessons.practice(map, "math.groups.fair_shares", {"day": 52, "facts": {}, "placement": {"": "older"}})
	for row: Dictionary in map.materials_for("math.groups.fair_shares"):
		if not row["days"].is_empty():
			# A repeated job that only shares on some mornings.
			var on := func(day: int) -> Dictionary:
				return Lessons.practice(map, "math.groups.fair_shares", {"day": day, "facts": {}, "placement": {"": row["levels"][0]}}).filter(func(w: Dictionary) -> bool: return w["material"] == row["material"])[0]
			var first: int = row["days"][0]
			suite.check(on.call(first)["now"] and on.call(first - 1)["is"] == "later" and on.call(first - 1)["at"]["from_day"] == first, "%s is offered for sharing only on the mornings it asks for it" % row["material"])
	suite.check(work.size() > 5 and work[0]["now"] and not work[0]["at"].is_empty(), "work for one skill, what is there now first")


static func _units(suite: Node, map: Curriculum) -> void:
	for id: String in map.units:
		var seen := Lessons.look_at_unit(map, map.units[id], {"day": 30, "facts": {}, "placement": {"": "younger"}})
		suite.check(seen["lessons"].size() == map.units[id]["lessons"].size() and seen["subjects"].size() >= 3 and seen["moves"] > 0, "%s joins several subjects" % id)
		for row: Dictionary in seen["lessons"]:
			suite.check(row["instead"].all(func(other: String) -> bool: return other not in map.units[id]["lessons"] and Lessons.now(map, other, {"day": 30, "facts": {}})["now"]), "%s: what is offered instead of %s is there" % [id, row["lesson"]])
	# As a grown-up would: gather, change, keep.
	var where := {"day": 30, "facts": {}, "placement": {"": "younger"}}
	var bread := Lessons.gather(map, {"topic": "bread", "name": "Bread week"}, where)
	suite.check(bread["name"] == "Bread week" and bread["lessons"].size() > 5 and Lessons.check_unit(map, bread).is_empty(), "a unit gathered from a topic")
	var papers := Lessons.for_papers(map, map.units["seed_to_bread"])
	suite.check(papers["title"] == map.units["seed_to_bread"]["name"] and papers["lessons"].size() == map.units["seed_to_bread"]["lessons"].size() and papers["lessons"].all(func(l: Dictionary) -> bool: return Curriculum.is_activity(l.get("lesson", "")) or not l.get("title", "").is_empty()), "a sample in the shape the family's papers keep")
	papers["lessons"].append({"title": "Bake at home"})
	suite.check(Lessons.check_unit(map, papers).is_empty() and Lessons.look_at_unit(map, papers, where)["lessons"].size() == Lessons.lesson_ids(papers).size(), "and read back from it, the family's own things aside")
	for wish: Dictionary in [{"theme": "generosity"}, {"book": "luke"}, {"passage": "calming_storm"}, {"skills": ["math.groups.fair_shares", "reading.use.picture_list"]}, {"topic": "bread", "subjects": ["scripture"]}]:
		var unit := Lessons.gather(map, wish, where)
		suite.check(not unit["lessons"].is_empty() and Lessons.check_unit(map, unit).is_empty(), "gathered from %s" % [wish])
	suite.check(Lessons.gather(map, {"topic": "bread", "now": true, "limit": 3}, where)["lessons"].size() <= 3, "or just a few for today")
	var bad := Lessons.check_unit(map, {"name": "", "lessons": ["harvest_thanks", "room.20", "no_such_work", "share_rolls", "share_rolls"]})
	suite.eq(bad.size(), 5, "no name, a prayer, a private room, a lost lesson and a double are all caught")


static func _for_pages(suite: Node, map: Curriculum) -> void:
	var all := map.lessons()
	suite.eq(all.size(), Content.activities.size(), "one entry for each activity")
	suite.check(all.all(func(l: Dictionary) -> bool: return Curriculum.is_activity(l["id"]) and l["skills"].size() == l["skill_ids"].size() and l["skill_ids"].all(func(s: String) -> bool: return map.skills.has(s))), "every lesson is real work with real skills")
	suite.check(all.any(func(l: Dictionary) -> bool: return l.get("reference", "").begins_with("Mark 4")), "stories carry their reference")
	var said: Dictionary = Learner.new(map).for_child({"activity.mill_flour.completed": 1, "activity.mill_flour.last_day": 9}, _garden([[10, "share_rolls"]])["observations"])
	suite.check(not said["mill_flour"]["known"] and "math.groups.fair_shares" in said["share_rolls"]["shows"], "what a garden shows, lesson by lesson")
