extends "res://scripts/ui/academy/academy_page.gd"
## Everything the garden can teach, by subject: what this child has met, what
## could come next and what is still ahead. Bible stories are a shelf to
## choose from, never a ladder, and only that they were heard is told.
## args: shelf; strand and at (for the stories).

const Lessons := preload("res://scripts/learning/lessons.gd")
const EACH := 7

var _map: Curriculum
var _learner: RefCounted


func build() -> void:
	title = "Skills"
	_map = Registry.map() as Curriculum
	_learner = desk.learner()
	var shelf: String = args.get_or_add("shelf", "math")
	var shelves := flow()
	for s: Array in Registry.SUBJECTS:
		chip(shelves, s[3], s[0] == shelf, func() -> void:
			args.merge({"shelf": s[0], "at": 0, "strand": ""}, true)
			desk.redraw()).name = "Subject_" + s[0]
	if shelf == "bible":
		_stories()
	else:
		_shelf(shelf)


func _shelf(shelf: String) -> void:
	skill_key(flow())
	var here := list(Registry.subject_name(shelf))
	level_choice(setting(here, "Level"), shelf)
	var subjects := _map.subjects.keys().filter(func(id: String) -> bool: return Curriculum.SHELVES.get(id) == shelf)
	var next := {} # subject -> what could come next there, the best first
	for id: String in subjects:
		next[id] = Lessons.try_next(_map, _learner, garden(), id, 0)
	for id: String in subjects:
		var reach := _map.extent(id)
		var box := here if subjects.size() == 1 else list(reach.label)
		for strand: Dictionary in reach.strands:
			if not strand.skills.is_empty():
				_strand(box, id, strand)
	var first := []
	for n in 3: # in turn, so that a shelf of three subjects shows all of them
		for id: String in subjects:
			if n < next[id].size() and first.size() < 3:
				first.append(next[id][n])
	if not first.is_empty():
		var steps := list("Suggested next")
		for one: Dictionary in first:
			row(steps, one.label, Lessons.why(_map, one.reason), _open.bind(one.skill))
	tap(flow(), "Lessons not started yet", func() -> void: desk.go("lessons", {"find": {"subject": shelf, "seen": "new"}, "deep": true})).name = "New"


func _strand(into: Control, subject: String, strand: Dictionary) -> void:
	# Use the same denominator as the subject above. Future lessons remain
	# visible on the next page, so parents can still add their own work.
	var all: Array = strand.skills.filter(func(s: Dictionary) -> bool: return s.status == "existing")
	var met := all.filter(func(s: Dictionary) -> bool: return _learner.has(s.id, "encountered") or _learner.worked_on(s.id)).size()
	var alone := all.filter(func(s: Dictionary) -> bool: return _learner.shown_alone(s.id)).size()
	var said := tr("%d of %d skills started") % [met, all.size()] + ("  ·  " + tr("%d done alone") % alone if alone > 0 else "")
	if all.is_empty():
		said = tr("No lessons in the game yet")
	var line := row(into, strand.label, said, func() -> void: desk.go("strand", {"subject": subject, "strand": strand.id}))
	line.set_meta(&"strand", "%s.%s" % [subject, strand.id])
	if all.is_empty():
		return
	var part := line.get_child(0)
	var bar := Look.Bar.new(met / float(all.size()), alone / float(all.size()))
	bar.custom_minimum_size.x = 162
	part.add_child(bar)
	part.move_child(bar, 1)


func _open(skill: String) -> void:
	desk.go("skill", {"skill": skill})


# --- Bible stories ------------------------------------------------------------------------

func _stories() -> void:
	small(self, "In the order of the Bible. Shows what was heard; faith is never measured.")
	var strands: Dictionary = _map.subjects.scripture.strands
	var only: String = args.get("strand", "")
	var pick := flow()
	chip(pick, "All", only.is_empty(), _only.bind(""))
	for id: String in strands:
		chip(pick, _map.tr(str(strands[id])), id == only, _only.bind(id)).name = "Strand_" + id
	var heard := {}
	for one: Dictionary in _learner.scripture():
		heard[one.passage] = one
	var some := _map.passages.keys().filter(func(p: String) -> bool: return only.is_empty() or _map.passages[p].strand == only)
	some.sort_custom(func(a: String, b: String) -> bool:
		var x: Dictionary = _map.passages[a].ref
		var y: Dictionary = _map.passages[b].ref
		return x.from < y.from if x.book == y.book else _map.scripture_books[x.book].order < _map.scripture_books[y.book].order)
	var pages := ceili(some.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	var box := list()
	for id: String in some.slice(at * EACH, (at + 1) * EACH):
		_story(box, id, heard.get(id, {}))
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _story(into: Control, id: String, known: Dictionary) -> void:
	var name_of := _map.tr(str(_map.passages[id].label))
	var reference := _map.cite(id)
	var told: Array = _map.passages[id].get("materials", []).filter(Curriculum.is_activity)
	var said := PackedStringArray([reference])
	if int(known.get("heard", 0)) > 0:
		said.append(tr("Heard %s, last on day %d") % [Family.often(known.heard), known.last_day])
	elif int(known.get("opened", 0)) > 0:
		said.append(tr("Opened, not finished"))
	var noted := plan.records.filter(func(r: Dictionary) -> bool: return r.kind == "scripture" and (r.title.contains(name_of) or r.title.contains(reference)))
	if not noted.is_empty():
		said.append(tr("Your note: %s") % Dates.words(noted.back().date))
	if said.size() == 1:
		said.append(tr("Not heard yet") if not told.is_empty() else tr("Not in the game; read it together"))
	var write := func() -> void: desk.go("note", {"kind": "scripture", "words": "%s (%s)" % [name_of, reference]})
	var stands := where_it_stands(told[0]) if not told.is_empty() and plan.ahead().has(told[0]) else ""
	var line := row(into, name_of, "  ·  ".join(said) + ("\n" + stands if not stands.is_empty() else ""), func() -> void:
		if told.is_empty():
			write.call()
		else:
			desk.go("lesson", {"id": told[0]}))
	var b := tap(line, "Add" if not told.is_empty() else "Add note", func() -> void:
		if told.is_empty():
			write.call()
		else:
			add_lesson(told[0]))
	b.name = "Add_" + (told[0] if not told.is_empty() else id)
	b.set_meta(&"spoken", (tr("Add %s") if not told.is_empty() else tr("Add note: %s")) % name_of)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _only(strand: String) -> void:
	args.strand = strand
	args.at = 0
	desk.redraw()
