extends ModalPanel
## The Parent Academy: the one place for grown-ups. What each child has done,
## what is scheduled, the lessons there are, and every setting. It opens
## behind the family's PIN or gate (parent_panel.gd) and never by itself.
##
## The menu at the side stays in sight on every page, so a parent always knows
## where they are and is one tap from anywhere else. A section may have a few
## tabs. A page opened from another (one lesson, one skill) has Back.
##
## One page is built at a time (scripts in this folder, named in SECTIONS) and
## thrown away when another opens. Nothing runs while a child plays.
##
## A page is a VBoxContainer that extends academy_page.gd. It gets `desk` (this
## panel) and `args`, the choices it was opened with, which are kept so Back
## finds it as it was left. A page that waits behind another one is emptied but
## stays alive, because the question it asked is answered to it.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Look := preload("res://scripts/ui/academy/look.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Practice := preload("res://scripts/academy/practice_session.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

## The side menu: a section's first page, its name, its sign and its tabs.
const SECTIONS := [
	["home", "Overview", "grid", []],
	["plan", "Schedule", "calendar", []],
	["lessons", "Lessons", "book", [["lessons", "Library"], ["units", "Units"]]],
	["progress", "Progress", "bars", [["progress", "Summary"], ["curriculum", "Skills"], ["work", "Completed work"], ["records", "Reading and notes"]]],
	["letters", "Family", "people", [["letters", "Letters"], ["family", "Siblings and family tree"]]],
	["choices", "Settings", "sliders", [["choices", "Learning"], ["play", "Play and time"], ["sound", "Sound"], ["device", "This device"], ["about", "About"]]],
]
const SIDE := 224

var children: Array[Dictionary] = []
var child: Dictionary
var plan: Plan
var papers: Papers
## The day the schedule is looking at.
var day := ""
## What a parent went to the library for: {words, button, then, more, holds}.
## `then` gets the entry. With `more` the library stays open for another, and
## `holds` tells which lessons are there already.
var wish := {}
var page: Control
var _at := {} # {id, args, scroll, page}
var _trail: Array[Dictionary] = []
var _side: VBoxContainer
var _said: Label
var _undo: Button
var _title: Label
var _turns := 0


## `first` is the page to begin with.
func open_academy(slot := 0, first := "home", with := {}) -> void:
	open_surface()
	theme = Look.theme()
	Settings.changed.connect(_setting_changed)
	var ground := ColorRect.new()
	ground.color = Look.GROUND
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 0)
	halves.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(halves)
	var bar := Look.Binding.new()
	bar.add_theme_stylebox_override("panel", Look.box(Look.SIDE, Color.TRANSPARENT, 0, 15, 14))
	halves.add_child(bar)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 4)
	bar.add_child(_side)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge: Array in [["left", 28], ["right", 20], ["top", 16], ["bottom", 12]]:
		room.add_theme_constant_override("margin_" + edge[0], edge[1])
	halves.add_child(room)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	room.add_child(content)
	children = Family.children()
	papers = Papers.open()
	day = Dates.today()
	for one in children:
		if child.is_empty() or one.slot == slot or (slot == 0 and one.open):
			child = one
	if not child.is_empty():
		Family.known(child)
		plan = Plan.open(child.key)
	go(first, with)


## Another text size is seen at once.
func _setting_changed(key: String) -> void:
	if key == "text_scale":
		theme = Look.theme()
		redraw.call_deferred()


# --- Turning pages ----------------------------------------------------------------

## The section a page of the menu belongs to, or nothing for any other page.
static func section_of(id: String) -> Array:
	for s: Array in SECTIONS:
		if s[0] == id or s[3].any(func(t: Array) -> bool: return t[0] == id):
			return s
	return []


## A page of the menu starts afresh; any other can go back. Before the first
## garden there is only the overview.
func go(id: String, args := {}) -> void:
	if child.is_empty():
		id = "home"
	_remember()
	if not section_of(id).is_empty() and not args.has("deep"):
		_forget_trail()
		wish = {}
	elif not _at.is_empty():
		_at.page = page
		_trail.append(_at)
	_at = {"id": id, "args": args, "scroll": 0}
	_show()


func back() -> void:
	_leave_page()
	if _trail.is_empty():
		return
	_at = _trail.pop_back()
	_show()


## The page again, with what has changed since, at the same height.
func redraw() -> void:
	_remember()
	_show()


## For a page that asks something (which day, which one of these): goes back
## and hands over the answer.
func answer(then: Callable, value: Variant) -> void:
	_leave_page()
	_at = _trail.pop_back()
	var turn := _turns
	then.call(value)
	if turn == _turns:
		_show()


func _forget_trail() -> void:
	for turn in _trail:
		(turn.page as Node).queue_free()
	_trail.clear()


func use_child(one: Dictionary) -> void:
	_leave_page()
	child = Family.known(one)
	plan = Plan.open(child.key)
	_learner = null
	_was = {}


## The same section, for somebody else.
func switch_child(one: Dictionary) -> void:
	var root := _root()
	use_child(one)
	go(root)


func _root() -> String:
	return _trail[0].id if not _trail.is_empty() else str(_at.get("id", "home"))


func _remember() -> void:
	_leave_page()
	var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll and not _at.is_empty():
		_at.scroll = scroll.scroll_vertical


func _leave_page() -> void:
	if is_instance_valid(page) and page.has_method("leaving"):
		page.call("leaving")


func _show() -> void:
	_turns += 1
	if is_instance_valid(page) and _trail.any(func(t: Dictionary) -> bool: return t.page == page):
		page.get_parent().remove_child(page)
		for c in page.get_children():
			c.queue_free()
	if _at.has("page"):
		(_at.page as Node).queue_free() # it is built afresh
		_at.erase("page")
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	page = load("res://scripts/ui/academy/%s_page.gd" % _at.id).new()
	page.set("desk", self)
	page.set("args", _at.args)
	var scroll := preload("res://scripts/ui/page_scroll.gd").new(true)
	scroll.name = "FitScroll" # the name tells ModalPanel this page scrolls by itself
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room := MarginContainer.new() # the bar never lies on a card's edge
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override("margin_right", 12)
	room.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(room)
	room.add_child(page)
	page.call("build")
	_menu()
	_top()
	_bottom()
	_restore_scroll.call_deferred(scroll, int(_at.scroll))


func _restore_scroll(scroll: ScrollContainer, to: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = to


## A long name in large print gets letters just small enough to stand there
## whole. The list it opens is as wide as it needs to be and keeps its size.
func _fit(who: OptionButton, said: String) -> void:
	var font := who.get_theme_font("font")
	var points := who.get_theme_font_size("font_size")
	var room := _side.custom_minimum_size.x - who.get_theme_stylebox("normal").get_minimum_size().x \
		- who.get_theme_icon("arrow").get_width() - who.get_theme_constant("h_separation") - 2
	while points > 14 and font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	who.add_theme_font_size_override("font_size", points)


## The side: whose pages these are, the six sections, and the way out.
func _menu() -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	_side.custom_minimum_size.x = SIDE + 90 * (Look.scale() - 1.0)
	var name_of := UiStyle.label(tr("Parent Academy"), "SmallLabel")
	name_of.add_theme_color_override("font_color", Look.GOLD)
	name_of.add_theme_font_override("font", UiStyle.font())
	name_of.add_theme_font_size_override("font_size", mini(34, Look.points(29)))
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_of.custom_minimum_size.y = 30
	_side.add_child(name_of)
	if not child.is_empty():
		var who := OptionButton.new()
		who.name = "Child"
		who.theme_type_variation = "SideButton"
		who.custom_minimum_size.y = Look.TOUCH
		who.clip_text = true
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		for one in children:
			who.add_item(one.name)
			if one.key == child.key:
				who.select(who.item_count - 1)
		who.set_meta(&"spoken", tr("Child: %s") % child.name)
		who.item_selected.connect(func(i: int) -> void: switch_child(children[i]), CONNECT_DEFERRED)
		_side.add_child(who)
		_fit(who, child.name)
		var about := UiStyle.label("%s  ·  %s" % [tr("Day %d") % child.day, Registry.level_short(child.level)], "SmallLabel")
		about.add_theme_color_override("font_color", Color("e7e9cd"))
		about.custom_minimum_size.y = 38
		_side.add_child(about)
	var here := section_of(_root())
	for s: Array in SECTIONS:
		var b := Button.new()
		b.name = "Nav_" + s[0]
		b.text = tr(s[1])
		b.theme_type_variation = "NavButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = s == here
		b.custom_minimum_size.y = Look.TOUCH
		b.disabled = child.is_empty() and s[0] != "home"
		b.pressed.connect(go.bind(s[0]), CONNECT_DEFERRED)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var wide := theme.get_stylebox(state, "NavButton").duplicate() as StyleBox
			wide.content_margin_left = 61
			b.add_theme_stylebox_override(state, wide)
		var mark := Look.Sign.new(s[2])
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		mark.offset_left = 10
		mark.offset_right = 50
		mark.offset_top = -20
		mark.offset_bottom = 20
		b.add_child(mark)
		_side.add_child(b)
	var gap := TextureRect.new()
	gap.texture = preload("res://scripts/ui/orchard/orchard_portraits.gd").tree("orchard")
	gap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(gap)
	var out := Button.new()
	out.name = "Close"
	out.text = tr("Exit")
	out.theme_type_variation = "SideButton"
	out.custom_minimum_size.y = Look.TOUCH
	out.pressed.connect(close)
	_side.add_child(out)


## Back, the page's name and what the page is for; under it the section's tabs.
func _top() -> void:
	var deep := not _trail.is_empty()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.custom_minimum_size.y = Look.TOUCH
	content.add_child(line)
	content.move_child(line, 0)
	if deep:
		var b := Button.new()
		b.name = "Back"
		b.text = tr("‹ Back")
		b.custom_minimum_size.y = Look.TOUCH
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(back, CONNECT_DEFERRED)
		line.add_child(b)
	_title = UiStyle.label(tr(str(page.get("title"))) if deep else tr(section_of(_at.id)[1]), "HeadingLabel")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_title)
	var feet: Array = page.get("feet")
	var beside: Container = line
	if Look.roomy() and feet.size() > 1: # under the name, where there is room
		beside = HFlowContainer.new()
		content.add_child(beside)
		content.move_child(beside, 1)
	for b: Button in feet:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		beside.add_child(b)
	var tabs: Array = [] if deep else section_of(_at.id)[3]
	if tabs.is_empty():
		return
	var row := HFlowContainer.new()
	row.name = "Tabs"
	row.add_theme_constant_override("h_separation", 6)
	content.add_child(row)
	content.move_child(row, 1)
	for t: Array in tabs:
		var b := Button.new()
		b.name = "Tab_" + t[0]
		b.text = tr(t[1])
		b.theme_type_variation = "TabButton"
		b.toggle_mode = true
		b.button_pressed = t[0] == _at.id
		b.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
		b.pressed.connect(go.bind(t[0]), CONNECT_DEFERRED)
		row.add_child(b)


## What was just done, with a way to take it back. Only there when there is
## something to say.
func _bottom() -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Look.box(Look.INK, Color.TRANSPARENT, 8, 18, 4))
	content.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.custom_minimum_size.y = Look.TOUCH
	strip.add_child(line)
	_said = UiStyle.label("")
	_said.add_theme_color_override("font_color", Look.PAPER)
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_said)
	_undo = Button.new()
	_undo.name = "TakeBack"
	_undo.text = tr("Undo")
	_undo.theme_type_variation = "SideButton"
	_undo.custom_minimum_size = Vector2(96, Look.TOUCH)
	_undo.pressed.connect(take_back, CONNECT_DEFERRED)
	line.add_child(_undo)
	if _message.is_empty():
		_was = {}
	_tell(_message)
	_message = ""


func _tell(said: String) -> void:
	_said.text = said
	_undo.visible = not _was.is_empty() and not said.is_empty()
	(_said.get_parent().get_parent() as Control).visible = not said.is_empty()


## The child's own pages (a lesson, the letter) keep their storybook look.
static func storybook(piece: Control) -> Control:
	piece.theme = UiStyle.build_theme(UiStyle.text_scale())
	return piece


# --- Keeping --------------------------------------------------------------------------

var _message := ""
## What the last tap changed, as it was before: child -> their papers, and
## "" -> the family's. Everything kept in one tap is taken back together.
var _was := {}
var _tapped := -1


## A line at the foot of the page. It stays through the next page turn.
func say(words: String) -> void:
	_was = {}
	_say(words)


func _say(words: String) -> void:
	_message = words
	if is_instance_valid(_said):
		_tell(words)


## Saves a child's plan (this one's, unless another is given). With words, the
## change can be undone until something else is done.
func keep(which: Plan = plan, words := "") -> bool:
	_hold(which.key, Link.papers.bind(which.key), words)
	return _kept(which.save(), words)


func keep_papers(words := "") -> bool:
	_hold("", Link.family, words)
	return _kept(papers.save(), words)


func _kept(ok: bool, words: String) -> bool:
	_learner = null
	if not ok:
		_was = {}
	if not ok or not words.is_empty():
		_say(tr(words) if ok else tr("Couldn’t save on this device."))
	return ok


func _hold(key: String, before: Callable, words: String) -> void:
	if _tapped != Engine.get_process_frames() or words.is_empty():
		_was = {}
	_tapped = Engine.get_process_frames()
	if not words.is_empty() and not _was.has(key):
		_was[key] = before.call()


## Something was typed since: the last change can no longer be taken back
## without losing it.
func typed() -> void:
	if not _was.is_empty():
		_was = {}
		_tell(_said.text)


func take_back() -> void:
	var was := _was
	_was = {}
	for key: String in was:
		if key.is_empty():
			Link.keep_family(was[key])
			papers = Papers.open()
		else:
			Link.keep(key, was[key])
	plan = Plan.open(child.key)
	_learner = null
	say(tr("Undone."))
	redraw()


var _learner: RefCounted


## What this child's garden and the parent's own ticks can say about each
## skill (scripts/learning/learner.gd), or null. It is worked out when a page
## first asks, and again once anything has changed.
func learner() -> RefCounted:
	if _learner == null and not child.is_empty():
		_learner = Registry.judge()
		if _learner:
			_learner.read(child.garden, Link.record(child.facts))
			_learner.add_home(plan.items.values())
	return _learner


func plan_of(one: Dictionary) -> Plan:
	return plan if one.key == child.key else Plan.open(one.key)


## Opens a lesson over the Academy. While it is open no garden is touched.
## `together`: with the child whose garden is open. Finishing it is remembered
## as learning (ActivityRunner.practised) and nothing else, and because the
## tablet is in the child's hands then, a page of their own stands in front of
## the Academy afterwards.
func practise(id: String, level: String, together: bool) -> Practice:
	_leave_page()
	var with_child: bool = together and child.open
	var session: Practice = storybook(Practice.new())
	var def := Practice.lesson(id, level)
	session.left.connect(func(seen: Dictionary) -> void:
		if with_child:
			if seen.finished:
				_remember_lesson(id, seen.help > 0, level)
			var card: ModalPanel = storybook(preload("res://scripts/ui/academy/hand_back.gd").new())
			add_child(card)
			card.call("show_card", def, seen.finished)
			card.connect("play", close)
		redraw())
	session.begin(self, def, with_child)
	return session


func _remember_lesson(id: String, helped: bool, level: String) -> void:
	if not Link.practised(id, helped, level):
		say(tr("Couldn’t save on this device."))
		return
	say(tr("Recorded for %s.") % child.name)
	_was = {}
	# The garden may have ticked it in the plan, and knows more about the child.
	plan = Plan.open(child.key)
	look_again()


## The children anew, after something in a garden has changed.
func look_again() -> void:
	_learner = null
	children = Family.children()
	for one in children:
		if one.key == child.key:
			child = Family.known(one)


## Escape turns one page back, like the button.
func _unhandled_input(event: InputEvent) -> void:
	if not _trail.is_empty() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		back()
		get_viewport().set_input_as_handled()
	else:
		super(event)


func close() -> void:
	_leave_page()
	super()


func _enter_tree() -> void:
	Registry.hold()


func _exit_tree() -> void:
	_forget_trail()
	Registry.let_go()
