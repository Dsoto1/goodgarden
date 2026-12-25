extends RefCounted
## Checks the curriculum files. An error is something false or broken in the
## map: a link to work that isn't there, a circle of first steps, a story
## that scores. A note is something the map doesn't know yet: new work, a new
## board, a moved job. Notes never fail a build, so nobody has to touch the
## curriculum before adding to the garden.

const BoardFacts := preload("res://scripts/learning/board_facts.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")
const Rooms := preload("res://scripts/ui/visit_pages.gd")
## The garden never makes a skill of a child's faith, prayer or character.
const NEVER_SKILLS := ["faith", "prayer", "pray", "spiritual", "virtue", "obedien", "honest", "kindness", "forgiv", "gratitude", "worth", "belief", "holiness", "moral"]
const NEVER_KEYS := ["score", "scores", "grade", "stars", "points", "mastery", "percent", "quiz"]

var map: Curriculum
var errors := PackedStringArray()
var notes := PackedStringArray()


func _init(curriculum: Curriculum) -> void:
	map = curriculum


func run() -> PackedStringArray:
	errors = map.load_errors.duplicate()
	notes.clear()
	_check_words()
	_check_skills()
	_check_rules()
	_check_links()
	_check_materials()
	_check_scripture()
	_check_places()
	_check_units()
	return errors


## Ids already published (tools/curriculum_ids.json) that lead nowhere now.
## Plans and other pages may hold them, so they are retired, never dropped.
func lost_ids(published: Array) -> Array:
	return published.filter(func(id: Variant) -> bool: return not id is String or map.skill(id).is_empty() and not map.passages.has(id) and not map.materials.has(id))


func _need(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)


func _check_words() -> void:
	_need(not map.levels.is_empty() and map.levels[0].get("in_game", false), "the first level must be one the game has")
	for how: String in Curriculum.EVIDENCE:
		_need(map.evidence.has(how), "subjects.json doesn't explain evidence '%s'" % how)
	for old: String in map.retired:
		_need(map.skills.has(map.retired[old]) and not map.skills.has(old), "'%s' is retired and must lead to a skill in use" % old)
	for board: String in map.notes_put_backs:
		_need(PrimitiveRegistry.has(board), "notes_put_backs names unknown board '%s'" % board)
	for path in Content.list_json(Curriculum.ROOT) + Content.list_json(Curriculum.ROOT.path_join("skills")):
		_no_scores(JSON.parse_string(FileAccess.get_file_as_string(path)), path.get_file())


func _no_scores(value: Variant, where: String) -> void:
	if value is Dictionary:
		for key: String in value:
			_need(key.to_lower() not in NEVER_KEYS, "%s: '%s' has no place in the curriculum" % [where, key])
			_no_scores(value[key], where)
	elif value is Array:
		for item: Variant in value:
			_no_scores(item, where)


func _check_skills() -> void:
	for id: String in map.skills:
		var sk: Dictionary = map.skills[id]
		var subject := str(sk["subject"])
		var where := "skill '%s'" % id
		_need(map.subjects.has(subject) and not map.subjects.get(subject, {}).get("passages", false), "%s is in unknown subject '%s'" % [where, subject])
		_need(map.subjects.get(subject, {}).get("strands", {}).has(sk.get("strand", "")), "%s is in unknown strand '%s'" % [where, sk.get("strand", "")])
		_need(id == id.to_lower() and id.get_slice_count(".") == 3, "%s should be subject.strand.name in small letters" % where)
		_need(id.begins_with("%s.%s." % [subject, sk.get("strand", "")]), "%s should begin with its subject and strand" % where)
		_need(not str(sk.get("label", "")).is_empty() and not str(sk.get("can", "")).is_empty(), "%s needs a label and what a child can do" % where)
		_need(map.level_order(str(sk.get("level", ""))) >= 0, "%s has unknown level '%s'" % [where, sk.get("level", "")])
		_need(sk.get("kind", "skill") in ["skill", "experience"], "%s has unknown kind" % where)
		var words := (id + " " + str(sk.get("label", ""))).to_lower()
		for never: String in NEVER_SKILLS:
			_need(not words.contains(never), "%s: '%s' is never a skill here" % [where, never])
		for first: String in sk.get("after", []):
			_need(map.skills.has(first), "%s follows unknown skill '%s'" % [where, first])
			if map.skills.has(first):
				_need(map.level_order(str(map.skills[first]["level"])) <= map.level_order(str(sk["level"])), "%s follows '%s', which suits older children" % [where, first])
		_need(not _circles_back(id), "%s follows itself in a circle" % where)
		var claimed := not str(sk.get("proposed", "")).is_empty()
		if map.status(id) == "proposed":
			_need(claimed, "%s: nothing in the garden touches it. Say what is missing in 'proposed', or link the work" % where)
		elif claimed:
			notes.append("%s was proposed and now has work. Its 'proposed' line can go." % where)


func _circles_back(start: String) -> bool:
	var seen := {}
	var ahead: Array = map.before(start).duplicate()
	while not ahead.is_empty():
		var id := str(ahead.pop_back())
		if id == start:
			return true
		if not seen.has(id):
			seen[id] = true
			ahead.append_array(map.before(id))
	return false


func _check_link(skill: String, how: String, where: String) -> void:
	_need(map.skills.has(skill), "%s: unknown skill '%s'" % [where, skill])
	_need(how in Curriculum.EVIDENCE, "%s: unknown evidence '%s'" % [where, how])
	if map.skills.get(skill, {}).get("kind", "") == "experience":
		_need(how == "met", "%s: '%s' is an experience, so it can only be met" % [where, skill])


func _check_rules() -> void:
	for board: String in map.boards:
		_need(PrimitiveRegistry.has(board), "boards.json has rules for unknown board '%s'" % board)
		for rule: Dictionary in map.boards[board]:
			for key: String in rule.get("when", {}):
				_need(key in BoardFacts.KNOWN.get(board, []), "boards.json, %s: '%s' isn't something this board can tell" % [board, key])
			for skill: String in rule.get("skills", {}):
				_check_link(skill, str(rule["skills"][skill]), "boards.json, %s" % board)
	_need(map.boards.get("story_figures", []).is_empty(), "boards.json: a Bible story has no rules")
	for board: String in PrimitiveRegistry.PRIMITIVES:
		if not map.boards.has(board):
			notes.append("board '%s' is new. The map has no rules for it yet." % board)


func _check_links() -> void:
	var used := {}
	for row: Dictionary in map.links:
		var skill := str(row.get("skill", ""))
		_check_link(skill, str(row.get("as", "")), "links.json")
		for level: String in row.get("levels", []):
			_need(map.level_order(level) >= 0, "links.json: unknown level '%s'" % level)
		for id: String in row.get("activities", []):
			var def := Content.get_activity(id)
			_need(def != null, "links.json: '%s' links unknown activity '%s'" % [skill, id])
			if def and def.is_reflection():
				_need(row.get("as", "") == "met", "links.json: the story '%s' can only be met" % id)
			if def and def.prayer:
				errors.append("links.json: '%s' is a prayer and is never linked" % id)
			var key := "%s %s" % [skill, id]
			_need(not used.has(key), "links.json: '%s' is linked to '%s' twice" % [id, skill])
			used[key] = true
	for id: String in Content.activities:
		if not Content.activities[id].ends_quietly() and map.touches(id).is_empty():
			notes.append("activity '%s' touches no skill yet." % id)


func _check_materials() -> void:
	for id: String in map.materials:
		var m: Dictionary = map.materials[id]
		_need(not str(m.get("label", "")).is_empty(), "material '%s' needs a label" % id)
		_need(m["kind"] in ["room", "book", "find", "offline"], "material '%s' is of an unknown kind" % id)
		if m.get("private", false):
			_need(m.get("links", []).is_empty(), "material '%s' is private and must have no links" % id)
		for link: Dictionary in m.get("links", []):
			_check_link(str(link.get("skill", "")), str(link.get("as", "")), "material '%s'" % id)
			_need(link.get("as", "") in ["met", "practised"], "material '%s' keeps no record of an answer, so it can only be met or practised" % id)
		if m["kind"] == "offline":
			_need(not Content.get_real_world(id.trim_prefix("offline.")).is_empty(), "material '%s' has no invitation in content/real_world" % id)
		if m["kind"] == "book":
			_need(_library().has(id.trim_prefix("book.")), "material '%s' has no book in library.json" % id)
		if m["kind"] == "room" and m["mode"] == "quiet":
			_need(m["private"], "room '%s' is for prayer and must be private" % id)
	for id: String in Content.real_world:
		if not map.materials.has("offline." + id):
			notes.append("home invitation '%s' isn't on the map yet." % id)
	for id: String in _library():
		if not map.materials.has("book." + id):
			notes.append("book '%s' isn't on the map yet." % id)


func _library() -> Dictionary:
	var out := {}
	for book: Dictionary in Content.get_world("library").get("books", []):
		out[str(book["id"])] = str(book.get("source", ""))
	return out


func _check_scripture() -> void:
	var books := _library()
	for id: String in map.passages:
		var p: Dictionary = map.passages[id]
		var where := "passage '%s'" % id
		var ref: Dictionary = p.get("ref", {})
		_need(map.scripture_books.has(ref.get("book", "")), "%s is in unknown book '%s'" % [where, ref.get("book", "")])
		var from: Array = ref.get("from", [0, 0])
		var to: Array = ref.get("to", [0, 0])
		_need(from.size() == 2 and to.size() == 2 and from <= to and int(from[0]) >= 1, "%s runs backwards" % where)
		var only: Array = ref.get("only", [])
		_need(only.is_empty() or (only.front() == from and only.back() == to), "%s has single verses that don't match where it begins and ends" % where)
		_need(int(to[0]) <= int(map.scripture_books.get(ref.get("book", ""), {}).get("chapters", 0)), "%s goes past the end of its book" % where)
		_need(map.subjects["scripture"]["strands"].has(p.get("strand", "")), "%s is in unknown strand" % where)
		_need(p.get("form", "") in ["event", "parable", "psalm"], "%s has unknown form" % where)
		for other: String in p.get("after", []) + p.get("with", []):
			_need(map.passages.has(other), "%s names unknown passage '%s'" % [where, other])
		var claimed := not str(p.get("proposed", "")).is_empty()
		_need(claimed == p.get("materials", []).is_empty(), "%s must have either materials or a 'proposed' line" % where)
		for material: String in p.get("materials", []):
			var source := ""
			if Curriculum.is_activity(material):
				var def := Content.get_activity(material)
				_need(def != null and def.is_reflection(), "%s: '%s' is not a story" % [where, material])
				source = str(def.source.get("reference", "")) if def else ""
			else:
				source = str(books.get(material.trim_prefix("book."), ""))
			# The reference on the page is the one the reviewer reads.
			_need(source == map.cite(id) or (p["form"] == "psalm" and map.cite(id).begins_with(source + ":")), "%s is %s here and '%s' in %s" % [where, map.cite(id), source, material])
	for id: String in Content.activities:
		if Content.activities[id].is_reflection() and map.passage_of(id).is_empty():
			notes.append("story '%s' has no passage on the map yet." % id)


func _check_places() -> void:
	var regions: Array = Content.get_world("regions").get("regions", []).map(func(r: Dictionary) -> String: return r["id"])
	for place: Dictionary in map.places:
		var id := str(place.get("activity", ""))
		_need(Content.activities.has(id), "places.json names unknown activity '%s'" % id)
		_need(place.get("region", "") in regions, "places.json: '%s' is in unknown region" % id)
	for id: String in Content.activities:
		if map.openings(id).is_empty():
			notes.append("no way to '%s' is known. Add a job spot, or a line in places.json." % id)


func _check_units() -> void:
	for id: String in map.topics:
		for material: String in map.topics[id].get("materials", []):
			_need(Lessons.exists(map, material), "topic '%s' names unknown material '%s'" % [id, material])
	for id: String in map.units:
		errors.append_array(Lessons.check_unit(map, map.units[id]))
		_need(map.topics.has(map.units[id].get("topic", "")), "unit '%s' has an unknown topic" % id)
