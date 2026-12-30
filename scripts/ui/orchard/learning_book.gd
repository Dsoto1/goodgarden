extends RefCounted
## A child's view of the same six subjects as the parent journal. These
## pages group the curriculum's strands. The garden still owns the record.

const Orchard := preload("res://scripts/learning/orchard.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")

## Title, picture, then the strands that belong together. Empty strands
## disappear until there is something a child can do in them.
const TOPICS := {
	"math": [
		["Counting", "egg", "math.number"],
		["Sharing", "loaf_round", "math.groups", "math.fractions"],
		["Shapes & patterns", "butterfly", "math.shape", "math.pattern"],
		["Measuring", "sunflower", "math.measure", "math.data"],
		["Money", "coin", "math.money"],
		["Time", "calendar", "math.time"],
	],
	"reading": [
		["Sounds & letters", "letters", "reading.sounds"],
		["Reading words", "letter", "reading.words", "reading.use"],
		["Stories", "book", "reading.stories"],
		["Spelling", "cat", "spelling.sounds", "spelling.words"],
		["Writing", "journal", "writing.letters", "writing.records", "writing.own", "writing.hand"],
	],
	"nature": [
		["Plants", "seedling", "nature.plants"],
		["Animals", "bunny", "nature.animals"],
		["Seasons & sky", "sun", "nature.seasons"],
		["Look closer", "lens", "nature.looking", "science.living", "science.finding"],
		["Our food", "apple", "science.food"],
		["How things work", "mill", "science.forces", "science.matter"],
	],
	"maps": [
		["Finding my way", "map", "geography.maps"],
		["Places", "boat", "geography.places"],
		["People", "village", "geography.people"],
	],
	"making": [
		["At home", "home", "practical.home", "practical.planning"],
		["Making things", "hammer", "practical.making"],
		["Taking care", "sheep", "practical.caring"],
		["Music", "piano", "music.singing", "music.playing", "music.listening"],
		["Art", "paint", "art.colour", "art.design", "art.picture"],
	],
}

var orchard: Orchard
var _groups := {}
var _picks := {}
var _where := {}


func _init(model: Orchard) -> void:
	orchard = model


func groups(shelf: String) -> Array[Dictionary]:
	if _groups.has(shelf):
		return _groups[shelf]
	var strands := {}
	for subject: String in Curriculum.SHELVES:
		if subject != Orchard.SCRIPTURE and Curriculum.SHELVES[subject] == shelf:
			for tree in orchard.trees(subject):
				strands[subject + "." + tree.id] = tree.skills
	var out: Array[Dictionary] = []
	for topic: Array in TOPICS.get(shelf, []):
		var ids: Array[String] = []
		for key: String in topic.slice(2):
			ids.append_array(strands.get(key, []))
		if not ids.is_empty():
			out.append({"title": topic[0], "art": topic[1], "skills": ids})
	_groups[shelf] = out
	return out


func skills(shelf: String) -> Array[String]:
	var ids: Array[String] = []
	for group in groups(shelf):
		ids.append_array(group.skills)
	return ids


func status(skill: String) -> String:
	if orchard.learner.shown_alone(skill):
		return "alone"
	if orchard.learner.has(skill, "encountered") or orchard.learner.worked_on(skill):
		return "met"
	return "new"


func progress(ids: Array) -> Dictionary:
	var out := {"all": 0, "met": 0, "alone": 0}
	for id: String in ids:
		if orchard.map.status(id) != "existing":
			continue
		var state := status(id)
		out.all += 1
		out.met += int(state != "new")
		out.alone += int(state == "alone")
	return out


## Count a story once, when heard. Opening a book is a different event.
func stories() -> Array[Dictionary]:
	var heard := {}
	for entry: Dictionary in orchard.learner.scripture():
		if entry.heard > 0:
			heard[entry.passage] = true
	var out: Array[Dictionary] = []
	for book in orchard.books():
		for story in orchard.stories(book):
			out.append({"book": book, "activity": story.activity, "heard": heard.has(story.passage)})
	return out


## Choose only when a subject opens. Orchard.read replaces where even
## when the child returns to the same garden day after a lesson.
func suggestion(shelf: String) -> Dictionary:
	if not TOPICS.has(shelf):
		return {}
	if not is_same(_where, orchard.where):
		_where = orchard.where
		_picks.clear()
	if not _picks.has(shelf):
		_picks[shelf] = _pick(shelf)
	return _picks[shelf]


func _pick(shelf: String) -> Dictionary:
	var repeat := {}
	for subject: String in Curriculum.SHELVES:
		if Curriculum.SHELVES[subject] != shelf:
			continue
		var level: String = Lessons.level_in(orchard.map, subject, orchard.where).played
		for step in Lessons.try_next(orchard.map, orchard.learner, orchard.where, subject, 0):
			if not step.ready:
				continue
			for work: Dictionary in step.work:
				if not work.practise or work["as"] == "met":
					continue
				var pick := {"id": work.material, "level": level, "skill": step.skill}
				if orchard.learner.lesson(work.material).times == 0:
					return pick
				if repeat.is_empty():
					repeat = pick
	if not repeat.is_empty():
		return repeat
	# A finished page can still be played. Include subjects with very
	# little at the chosen level, in the orchard's usual order.
	for skill in skills(shelf):
		for lesson in orchard.lessons(skill):
			if not Lessons.now(orchard.map, lesson.id, orchard.where).practise:
				continue
			var level: String = lesson.level if not lesson.level.is_empty() else orchard.level_of(lesson.id)
			if orchard.map.links_of(lesson.id, level).any(func(t: Dictionary) -> bool: return t.skill == skill):
				return {"id": lesson.id, "level": level, "skill": skill}
	return {}
