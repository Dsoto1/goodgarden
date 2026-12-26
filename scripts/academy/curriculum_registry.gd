extends RefCounted
## The one door between the Parent Academy and the curriculum.
##
## This is an adapter, not a curriculum. Every lesson is a real activity from
## content/activities. What it teaches comes from the Learning Orchard's map
## (scripts/learning/curriculum.gd), and what the map leaves out is read from
## the activity, the day plan and the job spots. Nothing about a lesson is
## written down here a second time. The map is opened when a parent first looks
## and let go of when the Academy closes.
##
## Another curriculum can be handed over instead: CurriculumRegistry.use(source).
## `source` needs one method, `lessons() -> Array` of dictionaries. Each has an
## "id" (an activity id) and any of the keys in SUPPLIED; what it says replaces
## what was derived here, and what it leaves out stays as derived. A lesson
## whose id is no real activity is refused (see `refused`). The contract is
## written out in docs/design/PARENT_ACADEMY.md.
##
## A lesson, as the rest of the Academy sees it:
##   id, title, about            what a parent reads
##   subjects, strands, skills   ids, ids, plain words
##   areas                       the curriculum's own, finer subjects (ids)
##   needs                       skills that come first (only from a registry)
##   after                       lesson ids whose work this one builds on
##   ages, levels                [5, 9], work levels it suits
##   kinds                       what the hands do ("Counting out")
##   place, place_name           region id and its name
##   minutes                     an estimate, always shown as one
##   seasons, days               when the story brings it; empty = any time
##   together                    true when most younger children want a reader
##   story                       {} or {reference, book, chapter, title}
##   themes                      kindness, patience, …
##   topics                      what it is about: Bread, The sea
##   quiet                       a Bible story or prayer: never practised for skill

const Paths := preload("res://scripts/family_controls/learning_paths.gd")

## Id, name, picture, and one word for a small button.
const SUBJECTS := [
	["math", "Math", "egg", "Math"], ["reading", "Reading and writing", "letters", "Reading"],
	["nature", "Nature and science", "seedling", "Nature"], ["maps", "Maps and places", "map", "Maps"],
	["making", "Home and arts", "bread", "Home"], ["bible", "Bible stories", "bible", "Bible"],
]
## The strands are the interests a parent already knows from Settings
## (learning_paths.gd), gathered into subjects.
const STRANDS := {
	"counting": "math", "measuring": "math", "shapes": "math", "money": "math",
	"reading": "reading", "nature": "nature", "maps": "maps", "making": "making", "stories": "bible",
}
## Where the curriculum's subjects stand on the shelf; the finer ones are a
## filter.
const SHELF := Curriculum.SHELVES
## What each kind of board asks of the hands: words, its strand ("" when that
## depends on what is being sorted) and about how many minutes it takes.
const BOARDS := {
	"space_along_line": ["Spacing with a stick", "measuring", 4],
	"count_into_slots": ["Counting out", "counting", 3],
	"match_to_outline": ["Matching to outlines", "shapes", 3],
	"sequence_cards": ["Putting in order", "", 3],
	"story_figures": ["Telling with figures", "stories", 8],
	"build_word": ["Building words", "reading", 3],
	"label_pictures": ["Labelling pictures", "reading", 3],
	"measure_with_units": ["Measuring", "measuring", 4],
	"pour_to_line": ["Pouring", "measuring", 3],
	"pay_with_coins": ["Paying with coins", "money", 3],
	"look_closely": ["Looking closely", "nature", 3],
	"continue_pattern": ["Patterns", "shapes", 3],
	"fit_shapes": ["Fitting shapes", "shapes", 4],
	"give_change": ["Giving change", "money", 4],
	"fill_order": ["Reading a list", "reading", 3],
	"compose_letter": ["Writing a letter", "reading", 4],
	"follow_directions": ["Following a map", "maps", 4],
	"share_equally": ["Sharing equally", "counting", 3],
	"balance_scale": ["Balancing", "measuring", 4],
	"sort_into_bins": ["Sorting", "", 3],
	"tens_and_ones": ["Bundling tens", "counting", 4],
	"set_clock": ["Telling the time", "measuring", 3],
	"share_loaf": ["Cutting fractions", "counting", 4],
	"plant_rows": ["Planting in rows", "counting", 4],
	"cut_timber": ["Measuring and sawing", "measuring", 5],
	"spend_well": ["Spending wisely", "money", 5],
	"read_and_find": ["Reading to find out", "reading", 5],
}
## The work levels, [id, name]. A registry may name others: they are kept and
## shown by their id.
static var LEVELS: Array = LearningRecord.LEVELS.map(func(l: String) -> Array: return [l, LearningRecord.LEVEL_NAMES[l][0]])
## What a registry may say about a lesson, and the type each answer must have.
const SUPPLIED := {
	"title": TYPE_STRING, "about": TYPE_STRING, "subjects": TYPE_ARRAY, "strands": TYPE_ARRAY,
	"skills": TYPE_ARRAY, "needs": TYPE_ARRAY, "after": TYPE_ARRAY, "ages": TYPE_ARRAY, "levels": TYPE_ARRAY,
	"kinds": TYPE_ARRAY, "minutes": TYPE_INT, "seasons": TYPE_ARRAY, "together": TYPE_BOOL, "themes": TYPE_ARRAY, "topics": TYPE_ARRAY,
}
const MAP := "res://scripts/learning/curriculum.gd"
const JUDGE := "res://scripts/learning/learner.gd"

static var _source: Object
static var _held := 0 # by the Academy, and by the page with its button
static var _map: Object # the Orchard's, while somebody holds it
static var _lessons := {} # id -> lesson, made once, the first time a parent looks
## Ids a registry offered that are not activities in this game.
static var refused := PackedStringArray()


static func use(source: Object) -> void:
	_source = source
	forget()


## Whoever shows the catalog holds it, and it goes with the last of them.
static func hold() -> void:
	_held += 1


static func let_go() -> void:
	_held -= 1
	if _held < 1:
		_held = 0
		forget()


## Lets go of the catalog at once, or makes it anew.
static func forget() -> void:
	_map = null
	_lessons = {}
	refused = PackedStringArray()


static func map() -> Object:
	if _map == null and ResourceLoader.exists(MAP):
		_map = load(MAP).open()
	return _map


## The Orchard's judgement of what a garden shows, or null.
static func judge() -> Object:
	return load(JUDGE).new(map()) if map() and ResourceLoader.exists(JUDGE) else null


static func skill_words(ids: Array) -> Array:
	return ids.map(func(id: String) -> String: return str(map().label(id)) if map() else id)


static func area_name(id: String) -> String:
	return str(map().label(id)) if map() else id.capitalize()


## In the order of the story year, then the work that no letter brings.
static func all() -> Dictionary:
	if _lessons.is_empty():
		_read_game()
		_read_source()
		var sorted := _lessons.values().map(func(l: Dictionary) -> Array: return [l.days[0] if not l.days.is_empty() else 999, l.title, l.id, l])
		sorted.sort()
		_lessons = {}
		for one: Array in sorted:
			_lessons[one[2]] = one[3]
	return _lessons


static func lesson(id: String) -> Dictionary:
	return all().get(id, {})


static func subject_name(id: String) -> String:
	for s: Array in SUBJECTS:
		if s[0] == id:
			return s[1]
	return id.capitalize()


static func subject_icon(id: String) -> String:
	for s: Array in SUBJECTS:
		if s[0] == id:
			return s[2]
	return "book"


static func strand_name(id: String) -> String:
	var kind := Paths.kind(id)
	return str(kind[1]) if not kind.is_empty() else ("Bible stories" if id == "stories" else id.capitalize())


static func level_name(id: String) -> String:
	for l: Array in LEVELS:
		if l[0] == id:
			return l[1]
	return id.capitalize()


## "Growing", without the ages beside it.
static func level_short(id: String) -> String:
	return level_name(id).get_slice(" (", 0)


# --- Reading the game -----------------------------------------------------------

static func _read_game() -> void:
	var brought := _days()
	var makers := {} # fact -> the activity that leaves it behind
	for def: ActivityDefinition in Content.activities.values():
		for effect: Dictionary in def.world_effects:
			makers[str(effect.get("fact", ""))] = def.id
	var names := {}
	for r: Dictionary in Content.get_world("regions").get("regions", []):
		names[str(r.id)] = str(r.get("name", r.id))
	for def: ActivityDefinition in Content.activities.values():
		var days: Array = brought.get(def.id, [])
		var seasons := []
		for day: int in days:
			var season := str(Content.get_day(day).get("season", "Spring"))
			if not season in seasons:
				seasons.append(season)
		var after := []
		for need: Dictionary in def.prerequisites:
			var maker := str(makers.get(str(need.get("fact", "")), ""))
			if need.get("exists", false) and not maker.is_empty() and maker != def.id and not maker in after:
				after.append(maker)
		var strands := _strands(def)
		var subjects := []
		for s: String in strands:
			if not STRANDS[s] in subjects:
				subjects.append(STRANDS[s])
		var kinds := []
		var minutes := 1 # the words before and after
		for step: Dictionary in def.steps:
			if not step.has("levels"): # a part that only some do doesn't count for all
				minutes += int(_board(step)[2])
			for laid: Variant in [step, step.get("older"), step.get("oldest")]:
				if laid is Dictionary and laid.has("primitive") and not _board(laid)[0] in kinds:
					kinds.append(_board(laid)[0])
		var reading := str(def.readiness.get("reading", ""))
		_lessons[def.id] = {
			"id": def.id, "title": def.title, "about": _about(def),
			"subjects": subjects, "strands": strands, "skills": Array(Paths.practises(def, "older")) if not def.is_reflection() else [],
			"needs": [], "after": after, "areas": [],
			"ages": def.readiness.get("ages", [5, 10]).map(func(n: Variant) -> int: return int(n)),
			"levels": LEVELS.map(func(l: Array) -> String: return l[0]).filter(func(l: String) -> bool: return Paths.fits_level(def, l)),
			"kinds": kinds, "place": def.location, "place_name": str(names.get(def.location, def.location.capitalize())),
			"minutes": minutes, "seasons": seasons, "days": days,
			"together": not (reading.begins_with("pre-reader") or reading.begins_with("none") or reading.begins_with("narration") or reading.contains("all text can be read aloud") or reading.is_empty()),
			"story": _story(def), "themes": Array(def.formation_themes), "topics": [], "quiet": def.ends_quietly(),
		}


static func _board(step: Dictionary) -> Array:
	var id := str(step.get("primitive", ""))
	return BOARDS.get(id, [id.capitalize(), "", 4])


## The garden days on which a letter asks for each piece of work.
static func _days() -> Dictionary:
	var out := {}
	var numbers := Content.days.keys()
	numbers.sort()
	for day: int in numbers:
		if day < 1:
			continue
		var plan := Content.get_day(day)
		var ids := [str(plan.get("primary_activity", ""))]
		for task: Dictionary in Content.get_invitation(str(plan.get("invitation", ""))).get("tasks", []):
			ids.append(str(task.get("activity", "")))
		for id: String in ids:
			if not id.is_empty() and not day in out.get_or_add(id, []):
				out[id].append(day)
	return out


## The board says most of it. Nature and handwork show in what the work is
## about, and only a board that could be anything is judged by its words.
static func _strands(def: ActivityDefinition) -> Array:
	if def.is_reflection():
		return ["stories"]
	var out := []
	for step: Dictionary in def.steps:
		var strand := str(BOARDS.get(str(step.get("primitive", "")), ["", ""])[1])
		if not strand.is_empty() and not strand in out:
			out.append(strand)
	var asked := PackedStringArray(["nature", "making"])
	if out.is_empty():
		asked = PackedStringArray(Paths.KINDS.map(func(k: Array) -> String: return k[0]))
	for strand in Paths.matches(def, asked, "older"):
		if not strand in out:
			out.append(strand)
	return out if not out.is_empty() else ["making"]


## What the child is asked for, in the neighbour's own opening words.
static func _about(def: ActivityDefinition) -> String:
	var words := PackedStringArray()
	for line: Variant in def.intro:
		if line is Dictionary and words.size() < 2:
			words.append(str(line.get("text", "")))
	return " ".join(words)


static func _story(def: ActivityDefinition) -> Dictionary:
	var reference := str(def.source.get("reference", ""))
	if reference.is_empty():
		return {}
	# "Luke 10:25-37" or "1 John 4:7": the book is all before the last space
	# that comes ahead of a chapter number.
	var at := reference.find(":")
	var gap := reference.rfind(" ", at if at >= 0 else reference.length())
	return {"reference": reference, "book": reference.left(gap), "chapter": reference.substr(gap + 1).get_slice(":", 0).to_int(), "title": def.title}


# --- A supplied registry ----------------------------------------------------------

static func _read_source() -> void:
	var source: Object = _source if is_instance_valid(_source) else map()
	if source == null or not source.has_method("lessons"):
		return
	var offered: Variant = source.call("lessons")
	if not offered is Array:
		return
	for entry: Variant in offered:
		if not entry is Dictionary:
			continue
		var id := str(entry.get("id", ""))
		if not _lessons.has(id):
			refused.append(id)
			continue
		var mine: Dictionary = _lessons[id]
		var areas: Variant = entry.get("subject_ids")
		if areas is Array and not areas.is_empty():
			mine.areas = areas.map(func(a: Variant) -> String: return str(a))
			mine.subjects = []
			for a: String in mine.areas:
				if not SHELF.get(a, a) in mine.subjects:
					mine.subjects.append(SHELF.get(a, a))
		for key: String in SUPPLIED:
			var value: Variant = entry.get(key)
			if SUPPLIED[key] == TYPE_INT and value is float:
				value = int(value) # JSON has no whole numbers
			if typeof(value) != SUPPLIED[key]:
				continue
			if value is Array and key != "ages":
				value = value.map(func(v: Variant) -> String: return str(v))
			elif key == "ages":
				if value.size() < 2:
					continue
				value = value.map(func(v: Variant) -> int: return int(v))
			mine[key] = value


# --- Looking for lessons ------------------------------------------------------------

## Lessons that fit every filter given, in the order of the story year. With
## `text`, those that fit the words most closely come first.
## Filters: text, subject, area, strand, skill, level, age, kind, place, minutes (at
## most), season, together (bool), book, chapter, theme, topic, favourites (ids),
## seen ("new", "explored", "again", "soon"). `progress` (see
## academy_family.gd) and `day`, the child's garden day, are for "seen".
static func find(f: Dictionary, progress := {}, day := 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var asked := _asked(str(f.get("text", "")))
	var near := {} # how closely the typed words fit -> lessons
	for lesson: Dictionary in all().values():
		if not _fits(lesson, f) or not _seen(lesson, str(f.get("seen", "")), progress, day):
			continue
		if asked.is_empty():
			out.append(lesson)
			continue
		var fit := _nearness(_search(lesson), asked)
		if fit > 0:
			near.get_or_add(fit, []).append(lesson)
	var fits := near.keys()
	fits.sort()
	fits.reverse()
	for fit: int in fits:
		out.append_array(near[fit])
	return out


## What a word is found in, the closest first. Put together when somebody types.
static func _search(lesson: Dictionary) -> Array:
	if not lesson.has("search"):
		var about: String = lesson.title + " " + lesson.story.get("reference", "")
		var teaches := " ".join(lesson.skills + lesson.topics + lesson.themes + lesson.kinds + lesson.areas.map(area_name) + lesson.subjects.map(subject_name))
		lesson["search"] = [_plain(about), _plain(teaches), _plain(lesson.place_name + " " + lesson.about)]
	return lesson.search


## Words a school uses for what the lessons call something else.
const ALSO := {
	"addition": "add", "subtraction": "subtract", "subtract": "take away", "division": "share", "divide": "share", "multiplication": "groups of",
	"clock": "time", "clocks": "time", "phonics": "sounds", "alphabet": "letters", "abc": "letters", "vocabulary": "words",
	"grammar": "words", "comprehension": "read", "geometry": "shape", "biology": "living", "weather": "seasons", "color": "colour", "colors": "colour",
	"cooking": "bake", "sharing": "generosity", "insects": "bee", "bugs": "bee", "history": "people", "graphs": "tally", "chart": "tally",
}


static func _plain(words: String) -> String:
	for sign: String in ["“", "”", "(", ")", ",", ".", ":", ";", "?", "!", "-", "’s", "\n"]:
		words = words.replace(sign, " ")
	return " " + words.to_lower() + " "


## The typed words, each as the beginnings that count as the same: "sharing"
## also finds "share" and "shares", but not "sharp".
static func _asked(text: String) -> Array:
	var out := []
	for word in _plain(text).split(" ", false):
		var forms := [" " + word]
		var stem := word
		for end: String in ["ing", "ies", "ed", "es", "s", "e", "y"]:
			if word.ends_with(end) and word.length() - end.length() >= 3:
				stem = word.trim_suffix(end)
				break
		for end: String in ["e", "ing", "y ", "ies", "es ", "ed ", " ", "s "]:
			forms.append(" " + stem + end)
		if ALSO.has(word):
			forms.append(" " + ALSO[word])
		out.append(forms)
	return out


## 0 when a word is missing altogether.
static func _nearness(search: Array, asked: Array) -> int:
	var sum := 0
	for forms: Array in asked:
		var best := 0
		for n in search.size():
			if forms.any(func(form: String) -> bool: return search[n].contains(form)):
				best = [9, 4, 1][n]
				break
		if best == 0:
			return 0
		sum += best
	return sum


## Whether some words answer to what was typed (for a long list of choices).
static func hears(words: String, text: String) -> bool:
	return _nearness([_plain(words)], _asked(text)) > 0


## Filters that look for one word in one of a lesson's lists.
const LISTS := {"subject": "subjects", "area": "areas", "strand": "strands", "skill": "skills", "level": "levels", "kind": "kinds", "theme": "themes", "topic": "topics"}


static func _fits(lesson: Dictionary, f: Dictionary) -> bool:
	for key: Variant in f:
		if LISTS.has(key) and not f[key] in lesson[LISTS[key]]:
			return false
	if f.has("place") and lesson.place != f.place:
		return false
	if f.has("age") and (int(f.age) < lesson.ages[0] or int(f.age) > lesson.ages[1]):
		return false
	if f.has("minutes") and lesson.minutes > int(f.minutes):
		return false
	# Work that no letter brings can be done in any season.
	if f.has("season") and not lesson.seasons.is_empty() and not f.season in lesson.seasons:
		return false
	if f.has("together") and lesson.together != f.together:
		return false
	if f.has("book") and lesson.story.get("book") != f.book:
		return false
	if f.has("chapter") and lesson.story.get("chapter") != int(f.chapter):
		return false
	return not f.has("favourites") or lesson.id in f.favourites


static func _seen(lesson: Dictionary, wish: String, progress: Dictionary, day: int) -> bool:
	var known: Dictionary = progress.get(lesson.id, {})
	match wish:
		"new":
			return int(known.get("times", 0)) == 0
		"explored":
			return int(known.get("times", 0)) > 0
		"again":
			return bool(known.get("again", false))
		"soon":
			return lesson.days.any(func(d: int) -> bool: return d > day and d <= day + 14)
	return true


## Every value a filter can take, with how many lessons have it, most first:
## [[value, words, count]]. `within` narrows it (the skills of one subject).
static func values_of(filter: String, within := {}) -> Array:
	var field: String = {"skill": "skills", "area": "areas", "kind": "kinds", "theme": "themes", "topic": "topics", "strand": "strands", "season": "seasons"}.get(filter, "")
	var counts := {}
	for lesson in find(within):
		var held: Array = []
		match filter:
			"place":
				held = [lesson.place]
			"book":
				held = [lesson.story.book] if not lesson.story.is_empty() else []
			_:
				held = lesson[field]
		for value: Variant in held:
			counts[value] = int(counts.get(value, 0)) + 1
	var out := []
	for value: Variant in counts:
		var words := str(value)
		if filter == "place":
			words = all().values().filter(func(l: Dictionary) -> bool: return l.place == value)[0].place_name
		elif filter == "area":
			words = area_name(value)
		elif filter == "strand":
			words = strand_name(value)
		out.append([value, words.left(1).to_upper() + words.substr(1), counts[value]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2] if a[2] != b[2] else a[1] < b[1])
	return out


## Lessons that practise the same things, the closest first.
static func related(id: String, limit := 4) -> Array[Dictionary]:
	var one := lesson(id)
	var scored := []
	for other: Dictionary in all().values():
		if one.is_empty() or other.id == id or other.quiet != one.quiet:
			continue
		var score := 0
		for skill: String in one.skills:
			score += 3 if skill in other.skills else 0
		for kind: String in one.kinds:
			score += 1 if kind in other.kinds else 0
		for theme: String in one.themes:
			score += 1 if one.quiet and theme in other.themes else 0
		if score > 0:
			scored.append([score, other])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1].title < b[1].title)
	var out: Array[Dictionary] = []
	for pair: Array in scored.slice(0, limit):
		out.append(pair[1])
	return out
