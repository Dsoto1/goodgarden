extends VBoxContainer
## What every page of the Parent Academy is made of: cards, lists, buttons and
## short plain words. How they look stands in look.gd; the pages only say what
## they hold.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Interests := preload("res://scripts/family_controls/learning_paths.gd")
const Letter := preload("res://scripts/academy/morning_invitation.gd")
const Look := preload("res://scripts/ui/academy/look.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

const Suggestions := preload("res://scripts/academy/level_suggestions.gd")
const Portraits := preload("res://scripts/ui/orchard/orchard_portraits.gd")
const TREES := {"math": "math", "reading": "reading", "nature": "nature", "maps": "geography", "making": "art", "bible": "scripture"}

## How something planned reaches the child: a mere idea, a line in the letter,
## or work to do with a parent.
const HOW := {"suggested": "Optional", "planned": "Assigned", "guided": "Together"}

var desk: Control # academy_panel.gd; untyped there would load in a circle
var args := {}
## Shown at the top when the page was opened from another.
var title := ""
## Buttons beside the title (see `foot`): what the page is for.
var feet: Array[Button] = []
var _dated: Variant

var child: Dictionary:
	get: return desk.child
var plan: Plan:
	get: return desk.plan
var papers: Papers:
	get: return desk.papers


func _init() -> void:
	add_theme_constant_override("separation", 14)


func build() -> void:
	pass


## Called before the page goes away: save what was typed.
func leaving() -> void:
	pass


## The overview and device settings open the same previews. Main owns
## opening a separate sample garden and saving any garden already open.
func _leave_for(where: String) -> void:
	var tree := get_tree()
	desk.close()
	tree.call_group("main", where)


# --- Words, cards and lists --------------------------------------------------------

func words(into: Control, said: String, kind := "") -> Label:
	var l := UiStyle.label(tr(said), kind)
	into.add_child(l)
	return l


func small(into: Control, said: String) -> Label:
	return words(into, said, "SmallLabel")


## Words somebody in the family wrote: shown as they are, never translated.
func own_words(into: Control, said: String, kind := "") -> Label:
	var l := UiStyle.label(said, kind)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	into.add_child(l)
	return l


func card(name_of := "", into: Control = self, fill := Look.PAPER) -> VBoxContainer:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Look.card(fill))
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	paper.add_child(col)
	if not name_of.is_empty():
		words(col, name_of, "PromptLabel")
	return col


## A card whose lines reach from edge to edge.
func list(name_of := "", into: Control = self, under := "") -> VBoxContainer:
	var paper := PanelContainer.new()
	var box := Look.page()
	paper.add_theme_stylebox_override("panel", box)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	paper.add_child(col)
	if not name_of.is_empty():
		var top := _line(col)
		var both := VBoxContainer.new()
		both.add_theme_constant_override("separation", 0)
		both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(both)
		words(both, name_of, "PromptLabel")
		if not under.is_empty():
			small(both, under)
	return col


func _line(into: Control) -> HBoxContainer:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Look.line())
	into.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	line.custom_minimum_size.y = Look.TOUCH - 8
	strip.add_child(line)
	return line


## A few words where a list has nothing to show, or something to add.
func note(into: Control, said: String) -> Label:
	var line := _line(into)
	var l := small(line, said)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## The buttons that belong to a whole list, on its last line.
func ending(into: Control) -> HFlowContainer:
	var line := _line(into)
	var f := flow(line)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


func flow(into: Control = self) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	into.add_child(f)
	return f


func grid(many: int, into: Control = self) -> GridContainer:
	var g := GridContainer.new()
	g.columns = many
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	into.add_child(g)
	return g


## Two columns side by side, or one under the other with large letters.
func halves(left := 1.0, right := 1.0) -> Array[VBoxContainer]:
	var both := BoxContainer.new()
	both.vertical = Look.roomy()
	both.add_theme_constant_override("separation", 14)
	add_child(both)
	var out: Array[VBoxContainer] = []
	for part: float in [left, right]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 14)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = part
		both.add_child(col)
		out.append(col)
	return out


## "Subject   Math": a name and what belongs to it.
func fact(into: Control, name_of: String, value: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	into.add_child(line)
	var l := small(line, name_of)
	l.custom_minimum_size.x = Look.points(130)
	var v := words(line, value)
	v.add_theme_font_size_override("font_size", Look.points(18))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# --- Things to tap ------------------------------------------------------------------

## What a button does waits until the tap is over, because it may well throw
## this page away. What was typed is kept first, so taking the tap back never
## takes the words along.
func _does(b: Button, then: Callable) -> void:
	b.pressed.connect(func() -> void:
		leaving()
		then.call(), CONNECT_DEFERRED)


func _button(said: String, kind := "") -> Button:
	var b := Button.new()
	b.text = tr(said)
	b.theme_type_variation = kind
	b.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	return b


## `kind`: "PrimaryButton" for the one thing a page is for, "QuietButton" for
## a way to somewhere else, or nothing.
func tap(into: Control, said: String, then: Callable, kind := "") -> Button:
	var b := _button(said, kind)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_does(b, then)
	into.add_child(b)
	return b


## What the page is for, as a button beside its title. It is always in sight,
## however long the page is.
func foot(said: String, then: Callable, name_of: String, primary := true) -> Button:
	var b := _button(said, "PrimaryButton" if primary else "")
	b.name = name_of
	_does(b, then)
	feet.append(b)
	return b


## One of several choices, or a thing that is on or off.
func chip(into: Control, said: String, on: bool, then: Callable) -> Button:
	var b := tap(into, said, then, "ChipButton")
	b.toggle_mode = true
	b.button_pressed = on
	return b


## A name on the left and what is chosen on the right, in a list.
func setting(into: Control, name_of: String, under := "") -> HBoxContainer:
	var line := _line(into)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(col)
	words(col, name_of)
	if not under.is_empty():
		small(col, under)
	return line


func choice(into: Control, options: Array, current: Variant, then: Callable) -> OptionButton:
	var b := OptionButton.new()
	b.custom_minimum_size = Vector2(Look.points(190), Look.TOUCH)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for o: Array in options:
		b.add_item(tr(o[1]))
		if o[0] == current:
			b.select(b.item_count - 1)
	b.item_selected.connect(func(i: int) -> void:
		leaving()
		then.call(options[i][0]), CONNECT_DEFERRED)
	into.add_child(b)
	return b


func toggle(into: Control, said: String, on: bool, then: Callable, under := "") -> CheckButton:
	var line := setting(into, said, under)
	var c := CheckButton.new()
	c.custom_minimum_size = Vector2(80, Look.TOUCH)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.button_pressed = on
	c.set_meta(&"spoken", tr(said))
	c.toggled.connect(then, CONNECT_DEFERRED)
	line.add_child(c)
	return c


## A line of a list to tap: a title and a line under it. Long titles wrap.
## What comes back takes more buttons at its end.
func row(into: Control, name_words: String, under: String, then: Callable, own := false) -> HBoxContainer:
	var line := _line(into)
	line.custom_minimum_size.y = Look.TOUCH
	var part := HBoxContainer.new()
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(part)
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
		small(col, under)
	var more := small(part, "›")
	more.autowrap_mode = TextServer.AUTOWRAP_OFF
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.add_theme_font_size_override("font_size", Look.points(24))
	line.child_entered_tree.connect(func(_b: Node) -> void: more.visible = more.visible and (not _b is Button or _b is Look.Tick)) # another button says enough
	var b := Button.new()
	b.theme_type_variation = "RowButton"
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
			b.position = Vector2(-10, 0) - over.position
			b.size = part.size + Vector2(20, 0)
	part.sort_children.connect(fit)
	over.resized.connect(fit)


## A line to write in. `then` hears every change, so nothing typed is lost.
func field(into: Control, said: String, value: String, limit: int, then: Callable, hint := "") -> LineEdit:
	var both := into
	if not said.is_empty():
		both = VBoxContainer.new()
		both.add_theme_constant_override("separation", 4)
		into.add_child(both)
		small(both, said)
	var line := LineEdit.new()
	line.text = value
	line.max_length = limit
	line.placeholder_text = tr(hint)
	line.custom_minimum_size.y = Look.TOUCH
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.set_meta(&"spoken", tr(said))
	line.text_changed.connect(then)
	both.add_child(line)
	return line


## Earlier and later, with where one is. Nothing when it all fits.
func pager(into: Control, at: int, pages: int, then: Callable) -> void:
	if pages < 2:
		return
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	into.add_child(line)
	tap(line, "Previous", then.bind(at - 1)).disabled = at == 0
	var here := small(line, tr("Page %d of %d") % [at + 1, pages])
	here.autowrap_mode = TextServer.AUTOWRAP_OFF
	here.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tap(line, "Next", then.bind(at + 1)).disabled = at >= pages - 1


## For pages about the running game: only the child whose garden is open can
## be changed there. Says so, and is true, for anybody else.
func elsewhere() -> bool:
	if child.open:
		return false
	small(card(), tr("These belong to %s’s garden, which isn’t open now. Open it from the main menu to see and change them.") % child.name).name = "Elsewhere"
	return true


# --- Lessons and plans ---------------------------------------------------------------

func lesson_line(lesson: Dictionary) -> String:
	var parts := PackedStringArray([", ".join(lesson.subjects.slice(0, 2).map(Registry.subject_name)), lesson.place_name, tr("%d min") % lesson.minutes])
	if not lesson.story.is_empty():
		parts[0] = lesson.story.reference
	if lesson.id in papers.favourites:
		parts.append(tr("Favorite"))
	return "  ·  ".join(parts)


func lesson_row(into: Control, lesson: Dictionary) -> HBoxContainer:
	var stands := where_it_stands(lesson.id)
	return row(into, lesson.title, lesson_line(lesson) + ("\n" + stands if not stands.is_empty() else ""), func() -> void: desk.go("lesson", {"id": lesson.id}))


## The same with a button that puts it where the parent wants it: on the day or
## into the unit they went looking for, or else in today's plan.
func lesson_to_add(into: Control, lesson: Dictionary, level := "") -> void:
	var line := lesson_row(into, lesson)
	var add := tap(line, desk.wish.get("add", "Add"), func() -> void: add_lesson(lesson.id, level))
	add.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add.name = "Add_" + lesson.id
	add.set_meta(&"spoken", tr("Add %s") % lesson.title)
	add.set_meta(&"lesson", lesson.id)


func add_lesson(id: String, level := "") -> void:
	var wish: Dictionary = desk.wish
	if wish.is_empty():
		plan.add({"lesson": id, "level": level}, Dates.today())
		desk.keep(plan, tr("“%s” added to today.") % Registry.lesson(id).title)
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


## "Scheduled for Tuesday", "Completed twice", both, or nothing.
func where_it_stands(id: String) -> String:
	var parts := PackedStringArray()
	if desk.wish.has("holds"):
		if desk.wish.holds.call(id):
			parts.append(tr("Added"))
	elif _still_ahead().has(id):
		var date: String = _still_ahead()[id]
		parts.append(tr("Scheduled for %s") % day_words(date) if not date.is_empty() else tr("Unscheduled"))
	var times := int(child.progress.get(id, {}).get("times", 0))
	if times > 0:
		parts.append(tr("Heard %s") % Family.often(times) if Registry.lesson(id).quiet else tr("Completed %s") % Family.often(times))
	return "✓ " + "  ·  ".join(parts) if not parts.is_empty() else ""


## A planned thing with its tick. Tapping the words opens everything else that
## can be done with it.
func item_row(into: Control, item: Dictionary) -> HBoxContainer:
	var lesson := Registry.lesson(item.lesson)
	var parts := PackedStringArray([", ".join(lesson.subjects.slice(0, 1).map(Registry.subject_name)) if not lesson.is_empty() else tr("Custom activity"), tr("%d min") % item.minutes])
	if item.state == "skipped":
		parts.append(tr("Skipped"))
	elif item.state == "planned" and item.how != "planned":
		parts.append(tr(HOW[item.how]))
	if not item.theme.is_empty():
		parts.append(item.theme)
	var line := row(into, item.title, "  ·  ".join(parts), func() -> void: desk.go("item", {"id": item.id}), item.lesson.is_empty())
	line.set_meta(&"item", item.id)
	if item.state == "skipped":
		line.modulate.a = 0.6
	else:
		var tick := Look.Tick.new(item.state == "done")
		tick.name = "Tick"
		tick.set_meta(&"spoken", tr("%s: done") % item.title)
		_does(tick, _tick.bind(item.id))
		line.add_child(tick)
		line.move_child(tick, 0)
	return line


func _tick(id: String) -> void:
	plan.set_state(id, "planned" if plan.items[id].state == "done" else "done")
	desk.keep()
	desk.redraw()


## The subjects a parent wants more of. Before anything is chosen here, what
## they once chose under their child's interests counts.
func focus() -> Array:
	if plan.priorities.is_empty() and child.open:
		return Array(Interests.chosen())
	return plan.priorities


## Work the family might like next: what the story brings soon and what is
## still new, from the strands they chose, at this child's levels.
func ideas(limit := 3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wanted := focus()
	var ahead := plan.items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned").map(func(i: Dictionary) -> String: return i.lesson)
	for seen: String in ["soon", "new"]:
		for lesson in Registry.find({"seen": seen}, child.progress, child.day):
			if out.size() == limit:
				return out
			if lesson in out or lesson.id in ahead or not plan.level_for(lesson, child.level) in lesson.levels:
				continue
			if wanted.is_empty() or lesson.strands.any(func(s: String) -> bool: return s in wanted):
				out.append(lesson)
	return out


## The child's garden, as scripts/learning/lessons.gd asks for it.
func garden() -> Dictionary:
	return {"day": child.day, "facts": child.facts, "placement": {"": child.level}.merged(plan.placement, true)}


## A garden day from where this child is: "Garden day 22, in 2 days".
func in_days(on: int) -> String:
	var ahead: int = on - child.day
	if ahead <= 0:
		return tr("Garden day %d, today") % on if ahead == 0 else tr("Garden day %d") % on
	return tr("Garden day %d, tomorrow") % on if ahead == 1 else tr("Garden day %d, in %d days") % [on, ahead]


## How far a skill has grown, in a word or two. Never "mastered".
static func skill_words(learner: RefCounted, skill: String) -> String:
	if learner.shown_alone(skill):
		return "On their own"
	return "Practicing" if learner.worked_on(skill) else "Introduced" if learner.has(skill, "encountered") else "Not started"


func subject_tree(line: Control, shelf: String, size: int) -> void:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	icon.texture = Portraits.tree(TREES[shelf])
	line.add_child(icon)
	line.move_child(icon, 0)


## One invitation, however many subjects. No interruption or child-facing badge.
func level_invitation() -> void:
	var offers := Suggestions.review(child, plan)
	if offers.is_empty():
		return
	var shelf: String = offers.keys()[0]
	var headline := tr("Learning ideas for %d subjects") % offers.size()
	if offers.size() == 1:
		if offers[shelf].has("practice"):
			headline = tr("Practice together · %s") % Registry.map().label(offers[shelf].skill)
		else:
			headline = tr("Try %s for %s?") % [tr(Registry.level_short(offers[shelf].next)), tr(Registry.subject_name(shelf))]
	var line := setting(list(), headline)
	subject_tree(line, shelf, 64)
	tap(line, "Review", func() -> void: desk.go("level_review"), "PrimaryButton").name = "ReviewLevels"


## A level of its own for one subject, or the child's overall one.
func level_choice(into: Control, subject: String) -> OptionButton:
	var follow := ["", tr("Overall · %s") % tr(Registry.level_name(child.level))]
	var key: String = child.key
	var b := choice(into, [follow] + Registry.LEVELS, plan.placement.get(subject, ""), func(level: String) -> void:
		if not is_inside_tree() or desk.page != self or child.key != key or plan.status == "newer":
			return
		plan.reviewed[subject] = child.day
		plan.place(subject, level)
		desk.keep(plan, tr("%s level changed.") % Registry.subject_name(subject))
		desk.redraw())
	b.disabled = plan.status == "newer"
	b.name = "Level_" + subject
	return b


# --- Days -------------------------------------------------------------------------------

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
func confirm(question: String, yes: String, no: String, then: Callable) -> void:
	var sure := ConfirmCard.new()
	desk.add_child(sure)
	sure.ask(tr(question), tr(yes), tr(no), then)
	sure.content.get_parent().add_theme_stylebox_override("panel", Look.box(Look.PAPER, Look.LINE, 12, 28, 24))


func ask_day(question: String, then: Callable, from := "") -> void:
	desk.go("day", {"title": question, "then": then, "month": Dates.month_start(from if not from.is_empty() else Dates.today())})


## "‹  14 – 20 Sep  ›", with a way back to today.
func turner(into: Control, said: String, before: Callable, after: Callable, today := Callable()) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	into.add_child(line)
	if today.is_valid():
		tap(line, "Today", today, "QuietButton").name = "ToToday"
	var back := tap(line, "‹", before)
	back.name = "Before"
	back.set_meta(&"spoken", tr("Earlier"))
	var middle := words(line, said, "PromptLabel")
	middle.autowrap_mode = TextServer.AUTOWRAP_OFF
	middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.custom_minimum_size.x = Look.points(190)
	var on := tap(line, "›", after)
	on.name = "After"
	on.set_meta(&"spoken", tr("Later"))


## A month, six rows at most. `marks` gives the words under a day's number.
func month(first: String, marks: Callable, then: Callable, chosen := "") -> void:
	var g := grid(7, card())
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var start := Dates.week_start(first, papers.rest.first)
	for n in 7:
		var l := small(g, Dates.WEEKDAYS[Dates.weekday(Dates.add(start, n))].left(3))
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


## Under a day: how much there is, and how much of it is done.
func so_many(done: int, all: int) -> String:
	if Look.roomy():
		return "%d/%d" % [done, all] if done > 0 else str(all)
	return tr("%d of %d done") % [done, all] if done > 0 else tr("%d planned") % all


func turn_month(by: int) -> void:
	args.month = Dates.add_months(args.month, by)
	desk.redraw()


func day_tile(into: Control, date: String, top: String, under: String, on: bool, then: Callable) -> Button:
	var b := chip(into, top + ("\n" + under if not under.is_empty() else ""), on, then)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true # seven days are equally wide
	b.set_meta(&"date", date)
	b.set_meta(&"spoken", "%s. %s" % [Dates.words(date), under.replace("\n", " ")])
	b.add_theme_font_size_override("font_size", Look.points(17))
	for state: String in ["normal", "hover"]:
		var box := Look.box(Look.PAPER if papers.rest.is_learning(date) else Look.GROUND, Look.GREEN if date == Dates.today() else Look.LINE, 8, 6, 6)
		if date == Dates.today():
			box.set_border_width_all(2)
		b.add_theme_stylebox_override(state, box)
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, Look.box(Look.TINT, Look.GREEN, 8, 6, 6))
	return b


## Repeat play and lessons shared between subjects count once. Bible stories
## and prayer have their own place and never contribute to this progress bar.
static func journey(progress: Dictionary, discovered: Dictionary) -> Dictionary:
	var out := {"finished": 0, "activities": 0, "visited": 0, "regions": 0}
	for lesson: Dictionary in Registry.all().values():
		if lesson.quiet:
			continue
		out.activities += 1
		out.finished += int(progress.get(lesson.id, {}).get("times", 0) > 0)
	for place in _regions():
		out.regions += 1
		out.visited += int(discovered.has(place.id))
	return out


## The same story day and completion counts on Overview and Progress.
## Stay on the page to see a chapter or the list of places in this garden.
func journey_meters() -> void:
	var stats := journey(child.progress, child.garden.get("discovery", {}))
	var total := int(Content.days.keys().max())
	var panel := PanelContainer.new()
	panel.name = "Journey"
	panel.add_theme_stylebox_override("panel", Look.page(Look.PAPER, 17, 12))
	add_child(panel)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 20)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.add_child(line)
	var info := VBoxContainer.new()
	info.name = "Details"
	info.hide()
	stack.add_child(info)
	_meter(line, info, "sun", "Garden day", child.day, total, Color("d58a22"))
	_meter(line, info, "seedling", "Activities finished", stats.finished, stats.activities, Look.ACTIVE)
	_meter(line, info, "map", "Regions visited", stats.visited, stats.regions, Look.BLUE)


func _meter(line: HBoxContainer, info: VBoxContainer, picture: String, title_text: String, have: int, total: int, colour: Color) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	line.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(top)
	var stamp := Icon.Glyph.new(picture, 48)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(stamp)
	var pair := VBoxContainer.new()
	pair.add_theme_constant_override("separation", 0)
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pair)
	var label := small(pair, title_text)
	label.add_theme_font_override("font", Look.font(true))
	var count := words(pair, tr("%d of %d") % [have, total] if have <= total else str(have), "PromptLabel")
	count.name = "Count_" + picture
	count.add_theme_font_size_override("font_size", Look.points(30))
	count.add_theme_color_override("font_color", Color("935307") if picture == "sun" else Look.GREEN if picture == "seedling" else Color("255780"))
	var arrow := words(top, "›", "PromptLabel")
	arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var track := Look.Bar.new(float(have) / maxi(total, 1), 1.0, colour)
	track.name = "Meter_" + picture
	box.add_child(track)
	var hit := _button("", "RowButton")
	hit.name = "Details_" + picture
	hit.set_meta(&"spoken", tr(title_text) + ". " + count.text)
	_does(hit, _detail.bind(picture, info))
	panel.add_child(hit)


func _detail(picture: String, info: VBoxContainer) -> void:
	if picture == "seedling":
		desk.go("work", {"deep": true})
		return
	for item in info.get_children():
		info.remove_child(item)
		item.queue_free()
	info.visible = not (info.visible and info.get_meta(&"showing", "") == picture)
	info.set_meta(&"showing", picture)
	if not info.visible:
		return
	if picture == "map":
		var visited := PackedStringArray()
		var later := PackedStringArray()
		var known: Dictionary = child.garden.get("discovery", {})
		for place in _regions():
			if known.has(place.id):
				visited.append(tr(place.name))
			else:
				later.append(tr(place.name))
		if not visited.is_empty():
			words(info, tr("Visited") + "  ·  " + ", ".join(visited))
		if not later.is_empty():
			small(info, tr("Still to visit") + "  ·  " + ", ".join(later))
		return
	var chapters := preload("res://scripts/trial_garden.gd").chapters()
	for i in chapters.size():
		if chapters[i].to < child.day:
			continue
		words(info, tr("Now") + "  ·  " + _chapter(chapters[i]))
		if i + 1 < chapters.size():
			small(info, tr("Next") + "  ·  " + _chapter(chapters[i + 1]))
		return
	words(info, "The last chapter is finished. The garden stays open.")


static func _regions() -> Array:
	var regions: Array = Content.get_world("regions").get("regions", [])
	return regions.filter(func(place: Dictionary) -> bool: return place.get("world_map", false) and place.get("reachable", true))


func _chapter(c: Dictionary) -> String:
	return tr(c.name) + "  ·  " + tr("Days %d to %d") % [c.from, c.to]


## The key follows the same two fills down into each strand.
func skill_key(into: Control) -> void:
	for entry: Array in [[1.0, "On their own"], [0.0, "Introduced or practicing"]]:
		var key := HBoxContainer.new()
		key.add_theme_constant_override("separation", 8)
		into.add_child(key)
		var sample := Look.Bar.new(1, entry[0])
		sample.custom_minimum_size.x = 34
		key.add_child(sample)
		var label := small(key, entry[1])
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
