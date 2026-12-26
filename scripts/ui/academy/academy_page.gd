extends VBoxContainer
## What every page of the Parent Academy is made of: big buttons, cards and
## plain words, all in the look the Parent Garden has now. A new look goes in
## here and in academy_panel.gd; the pages only say what they hold.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Letter := preload("res://scripts/academy/morning_invitation.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

const CARD := Color("fffaf0e6")
const CHOSEN := Color("dff0c8")
const QUIET := Color("6b5847")
const HEAD := Color("7a4a24")
const HOW := {"planned": ["Planned", "calendar"], "suggested": ["Only an idea", "wonder"], "guided": ["With me", "heart"]}

var desk: Control # academy_panel.gd; untyped there would load in a circle
var args := {}
## Shown at the top when the page was opened from another.
var title := ""
var icon := "book"
## Buttons for the foot of the page (see `foot`). With `alone` they are also
## the way back.
var feet: Array[Button] = []
var alone := false
var _dated: Variant

var child: Dictionary:
	get: return desk.child
var plan: Plan:
	get: return desk.plan
var papers: Papers:
	get: return desk.papers


func _init() -> void:
	add_theme_constant_override("separation", 10)


func build() -> void:
	pass


## Called before the page goes away: save what was typed.
func leaving() -> void:
	pass


static func points(size: int) -> int:
	return roundi(size * UiStyle.text_scale())


func words(into: Control, said: String, kind := "") -> Label:
	var l := UiStyle.label(tr(said), kind)
	if kind == "SmallLabel":
		l.add_theme_color_override("font_color", QUIET)
	into.add_child(l)
	return l


## Words somebody in the family wrote: shown as they are, never translated.
func own_words(into: Control, said: String, kind := "") -> Label:
	var l := UiStyle.label(said, kind)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	into.add_child(l)
	return l


func head(into: Control, said: String) -> Label:
	var l := words(into, said)
	l.add_theme_color_override("font_color", HEAD)
	return l


func card(into: Control = self, fill := CARD) -> VBoxContainer:
	var paper := PanelContainer.new()
	var box := UiStyle.card(fill, 14)
	box.set_content_margin_all(14)
	box.shadow_size = 3
	paper.add_theme_stylebox_override("panel", box)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	paper.add_child(col)
	return col


func flow(into: Control = self) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	into.add_child(f)
	return f


func grid(columns: int, into: Control = self) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	into.add_child(g)
	return g


## Columns that turn into fewer when the family reads large letters.
static func columns(normal: int) -> int:
	return maxi(1, normal - 1) if UiStyle.text_scale() > 1.25 else normal


## What a button does waits until the tap is over, because it may well throw
## this page away. What was typed is kept first, so taking the tap back never
## takes the words along.
func _does(b: Button, then: Callable) -> void:
	b.pressed.connect(func() -> void:
		leaving()
		then.call(), CONNECT_DEFERRED)


func tap(into: Control, said: String, kind: String, then: Callable, primary := false) -> Button:
	var b := UiStyle.story_button(tr(said), primary, kind)
	b.add_theme_font_size_override("font_size", points(22))
	_does(b, then)
	into.add_child(b)
	return b


## What the page is for, as a button at its foot. It is always in sight,
## however long the page is.
func foot(said: String, kind: String, then: Callable, name_of: String, primary := true) -> Button:
	var b := UiStyle.story_button(tr(said), primary, kind)
	b.name = name_of
	_does(b, then)
	feet.append(b)
	return b


## One of several choices, or a thing that is on or off.
func chip(into: Control, said: String, on: bool, then: Callable, kind := "") -> Button:
	var b := tap(into, said, kind, then)
	b.toggle_mode = true
	b.button_pressed = on
	var chosen := _chosen()
	b.add_theme_stylebox_override("pressed", chosen)
	b.add_theme_stylebox_override("hover_pressed", chosen)
	return b


static func _chosen() -> StyleBox:
	var box := UiStyle.card(CHOSEN, 14)
	box.border_color = UiStyle.LEAF_DARK
	box.set_border_width_all(4)
	box.set_content_margin_all(10)
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.shadow_size = 0
	return box


## A choice that opens a page of its own: it says what is chosen now, green
## when that is anything.
func picker(into: Control, said: String, on: bool, kind: String, then: Callable, name_of: String) -> Button:
	var b := tap(into, said, kind, then)
	b.name = name_of
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 120
	b.tooltip_text = tr(said)
	if on:
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, _chosen())
	return b


## A whole card to tap: a picture, a title and a line under it. Long titles
## wrap, which a button's own words can't do.
func row(into: Control, name_words: String, under: String, kind: String, then: Callable, fill := CARD, own := false) -> HBoxContainer:
	var paper := PanelContainer.new()
	var box := UiStyle.card(fill, 14)
	box.set_content_margin_all(10)
	box.content_margin_left = 14
	box.shadow_size = 2
	paper.add_theme_stylebox_override("panel", box)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(paper)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.custom_minimum_size.y = 56
	paper.add_child(line)
	var part := HBoxContainer.new()
	part.add_theme_constant_override("separation", 12)
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(part)
	part.add_child(Icon.Glyph.new(kind, 40))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	part.add_child(col)
	if own:
		own_words(col, name_words)
	else:
		words(col, name_words)
	if not under.is_empty():
		words(col, under, "SmallLabel").add_theme_font_size_override("font_size", points(20))
	var b := Button.new()
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.set_meta(&"spoken", tr(name_words))
	b.set_meta(&"row", name_words)
	_does(b, then)
	_cover(b, part)
	return line


## Lays a tap area over a whole row, however tall its words become.
func _cover(b: Button, part: Control) -> void:
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part.add_child(over)
	over.add_child(b)
	var fit := func() -> void:
		if is_instance_valid(b) and b.is_inside_tree():
			b.position = -over.position
			b.size = part.size
	part.sort_children.connect(fit)
	over.resized.connect(fit)


## A line to write in. `then` hears every change, so nothing typed is lost.
func field(into: Control, said: String, value: String, limit: int, then: Callable, hint := "") -> LineEdit:
	if not said.is_empty():
		words(into, said, "SmallLabel")
	var line := LineEdit.new()
	line.text = value
	line.max_length = limit
	line.placeholder_text = tr(hint)
	line.custom_minimum_size.y = 62
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.set_meta(&"spoken", tr(said))
	line.text_changed.connect(then)
	into.add_child(line)
	return line


## Earlier and later, with where one is. Nothing when it all fits.
func pager(into: Control, at: int, pages: int, then: Callable) -> void:
	if pages < 2:
		return
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	into.add_child(line)
	tap(line, "Before", "back", then.bind(at - 1)).disabled = at == 0
	var here := words(line, tr("Page %d of %d") % [at + 1, pages])
	here.autowrap_mode = TextServer.AUTOWRAP_OFF
	here.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tap(line, "More", "next", then.bind(at + 1)).disabled = at >= pages - 1


# --- Lessons and plans ---------------------------------------------------------------

func lesson_icon(lesson: Dictionary) -> String:
	return Registry.subject_icon(lesson.subjects[0]) if not lesson.get("subjects", []).is_empty() else "home"


func lesson_line(lesson: Dictionary) -> String:
	var parts := PackedStringArray([", ".join(lesson.subjects.slice(0, 2).map(Registry.subject_name)), lesson.place_name, tr("about %d min") % lesson.minutes])
	if not lesson.story.is_empty():
		parts[0] = lesson.story.reference
	if lesson.id in papers.favourites:
		parts.append(tr("a favourite"))
	return "  ·  ".join(parts)


func lesson_row(into: Control, lesson: Dictionary) -> HBoxContainer:
	var stands := where_it_stands(lesson.id)
	return row(into, lesson.title, lesson_line(lesson) + ("\n" + stands if not stands.is_empty() else ""), lesson_icon(lesson), func() -> void: desk.go("lesson", {"id": lesson.id}))


## The same with a button that puts it where the parent wants it: on the day or
## into the unit they went looking for, or else in today's plan.
func lesson_to_add(into: Control, lesson: Dictionary, level := "") -> void:
	var line := lesson_row(into, lesson)
	var add := tap(line, desk.wish.get("add", "Add"), "", func() -> void: add_lesson(lesson.id, level))
	add.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add.name = "Add_" + lesson.id
	add.set_meta(&"spoken", tr("Add %s") % lesson.title)
	add.set_meta(&"lesson", lesson.id)


func add_lesson(id: String, level := "") -> void:
	var wish: Dictionary = desk.wish
	if wish.is_empty():
		plan.add({"lesson": id, "level": level}, Dates.today())
		desk.keep(plan, tr("“%s” is planned for today.") % Registry.lesson(id).title)
	else:
		if not wish.get("more", false):
			desk.wish = {}
		wish.then.call({"lesson": id, "level": level})
	if wish.is_empty() or wish.get("more", false):
		desk.redraw()


## The plan is looked through once for a page, which is made anew when the plan
## changes.
func _still_ahead() -> Dictionary:
	if _dated == null:
		_dated = plan.ahead()
	return _dated


## "In the plan for Tuesday", "Finished twice", both, or nothing.
func where_it_stands(id: String) -> String:
	var parts := PackedStringArray()
	if desk.wish.has("holds"):
		if desk.wish.holds.call(id):
			parts.append(tr("chosen"))
	elif _still_ahead().has(id):
		var date: String = _still_ahead()[id]
		parts.append(tr("in the plan for %s") % day_words(date) if not date.is_empty() else tr("on the open list"))
	var times := int(child.progress.get(id, {}).get("times", 0))
	if times > 0:
		parts.append(tr("chosen %s") % Family.often(times) if Registry.lesson(id).quiet else tr("finished %s") % Family.often(times))
	return "✓ " + ", ".join(parts) if not parts.is_empty() else ""


## A planned thing with its place in the day and its tick. Tapping the words
## opens everything else that can be done with it.
func item_row(into: Control, item: Dictionary, movable := true) -> HBoxContainer:
	var lesson := Registry.lesson(item.lesson)
	var parts := PackedStringArray([tr("about %d min") % item.minutes])
	if item.state == "done":
		parts = [tr("done")]
	elif item.state == "skipped":
		parts = [tr("not this time")]
	elif item.how != "planned":
		parts.insert(0, tr(HOW[item.how][0]))
	if not item.theme.is_empty():
		parts.append(item.theme)
	var line := row(into, item.title, "  ·  ".join(parts), lesson_icon(lesson) if not lesson.is_empty() else "home", func() -> void: desk.go("item", {"id": item.id}), CHOSEN if item.state == "done" else CARD, item.lesson.is_empty())
	line.set_meta(&"item", item.id)
	if movable:
		var day := plan.on(item.date)
		var at := day.find(item)
		for by: int in [-1, 1]:
			var b := tap(line, "", "", _shift.bind(item.id, by))
			b.add_child(Arrow.new(by > 0))
			b.name = "Up" if by < 0 else "Down"
			b.set_meta(&"spoken", tr("Earlier") if by < 0 else tr("Later"))
			b.custom_minimum_size = Vector2(62, 60)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.disabled = at + by < 0 or at + by >= day.size()
			b.modulate.a = 0.0 if b.disabled else 1.0 # it keeps its place
	if item.state == "planned" or item.state == "done":
		var tick := tap(line, "Done" if item.state == "planned" else "Undo", "yes" if item.state == "planned" else "restart", _tick.bind(item.id))
		tick.name = "Tick"
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return line


func _shift(id: String, by: int) -> void:
	if plan.shift(id, by):
		desk.keep()
	desk.redraw()


func _tick(id: String) -> void:
	plan.set_state(id, "planned" if plan.items[id].state == "done" else "done")
	desk.keep()
	desk.redraw()


## Work the family might like next: what the story brings soon and what is
## still new, from the strands they chose, at this child's levels.
func ideas(limit := 3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ahead := plan.items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned").map(func(i: Dictionary) -> String: return i.lesson)
	for seen: String in ["soon", "new"]:
		for lesson in Registry.find({"seen": seen}, child.progress, child.day):
			if out.size() == limit:
				return out
			if lesson in out or lesson.id in ahead or not plan.level_for(lesson, child.level) in lesson.levels:
				continue
			if plan.priorities.is_empty() or lesson.strands.any(func(s: String) -> bool: return s in plan.priorities):
				out.append(lesson)
	return out


## The child's garden, as scripts/learning/lessons.gd asks for it.
func garden() -> Dictionary:
	return {"day": child.day, "facts": child.facts, "placement": {"": child.level}.merged(plan.placement, true)}


## A picture for how far a skill has grown. The words beside it say the same.
static func skill_icon(learner: RefCounted, skill: String) -> String:
	if learner.shown_alone(skill):
		return "flower"
	return "seedling" if learner.worked_on(skill) else "leaf" if learner.has(skill, "encountered") else "acorn"


## A level of its own for one subject, or the garden's.
func ask_level(subject: String) -> void:
	ask(tr("%s: which level?") % Registry.subject_name(subject), [["", tr("Like the garden: %s") % Registry.level_short(child.level)]] + Registry.LEVELS, plan.placement.get(subject, ""), func(level: String) -> void:
		plan.place(subject, level)
		desk.keep(plan, "It counts from now on, here and in the village."), "Only this subject changes. The next work begins at the new level; nothing already done is lost.")


## "today", "tomorrow" or the day's own name.
func day_words(date: String) -> String:
	match Dates.between(Dates.today(), date):
		0:
			return tr("today")
		1:
			return tr("tomorrow")
	return Dates.words(date)


## The same, to begin a line or a button with.
func day_name(date: String) -> String:
	var said := day_words(date)
	return said.left(1).to_upper() + said.substr(1)


## Asks for one of many things on a page of its own.
func ask(question: String, options: Array, current: Variant, then: Callable, about := "") -> void:
	desk.go("ask", {"title": question, "options": options, "current": current, "then": then, "about": about})


## A question before something is thrown away.
func _confirm(question: String, then: Callable, no := "No, keep it") -> void:
	var sure := ConfirmCard.new()
	desk.add_child(sure)
	sure.ask(question, tr("Yes"), tr(no), then)


func ask_day(question: String, then: Callable, from := "") -> void:
	desk.go("day", {"title": question, "then": then, "month": Dates.month_start(from if not from.is_empty() else Dates.today())})


## A month, six rows at most. `marks` gives the words under a day's number.
func month(first: String, marks: Callable, then: Callable, chosen := "") -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	add_child(line)
	tap(line, "Before", "back", func() -> void: _turn_month(Dates.add_months(first, -1)))
	var name_of := words(line, Dates.month_words(first))
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tap(line, "After", "next", func() -> void: _turn_month(Dates.add_months(first, 1)))
	var g := grid(7)
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	var start := Dates.week_start(first, papers.rest.first)
	for n in 7:
		var l := words(g, Dates.WEEKDAYS[Dates.weekday(Dates.add(start, n))].left(3), "SmallLabel")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in 42:
		var date := Dates.add(start, n)
		if n % 7 == 0 and n > 0 and date.left(7) > first.left(7):
			break
		if date.left(7) != first.left(7):
			g.add_child(Control.new())
			continue
		day_tile(g, date, str(int(date.right(2))), str(marks.call(date)), date == chosen, then.bind(date))


func _turn_month(to: String) -> void:
	args.month = to
	desk.redraw()


func day_tile(into: Control, date: String, top: String, under: String, on: bool, then: Callable) -> Button:
	var b := chip(into, top + ("\n" + under if not under.is_empty() else ""), on, then)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta(&"date", date)
	b.set_meta(&"spoken", "%s. %s" % [Dates.words(date), under.replace("\n", " ")])
	b.add_theme_font_size_override("font_size", points(20))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := UiStyle.card(CHOSEN if on else CARD if papers.rest.is_learning(date) else Color("e9dcc2"), 12)
		box.set_content_margin_all(6)
		box.shadow_size = 0
		if on or date == Dates.today():
			box.set_border_width_all(4)
			box.border_color = UiStyle.LEAF_DARK if on else Color("c98a2b")
		b.add_theme_stylebox_override(state, box)
	return b


class Arrow:
	extends Control
	var _down: bool

	func _init(down: bool) -> void:
		_down = down
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if _down:
			draw_set_transform(size, PI)
		Icon.draw(self, "up", Rect2(Vector2.ZERO, size).grow(-12))
