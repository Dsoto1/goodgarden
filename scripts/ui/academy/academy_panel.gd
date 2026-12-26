extends ModalPanel
## The Parent Academy: lessons, plans, units and records for grown-ups. It
## opens from inside the Parent Garden, so it is already behind the family's
## PIN or gate; it never opens by itself.
##
## One page is built at a time (scripts in this folder, named in PAGES) and
## thrown away when another opens. Nothing runs while a child plays.
##
## A page is a VBoxContainer that extends academy_page.gd. It gets `desk` (this
## panel) and `args`, the choices it was opened with, which are kept so Back
## finds it as it was left. A page that waits behind another one is emptied but
## stays alive, because the question it asked is answered to it.
##
## The foot of the paper stays in sight on every page: what was just done, with
## a way to take it back, then Back and what the page is for.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Practice := preload("res://scripts/academy/practice_session.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

const NAV := [["home", "Overview", "sun"], ["lessons", "Lessons", "book"], ["plan", "Plan", "calendar"], ["units", "Units", "box"], ["records", "Records", "journal"], ["choices", "Choices", "settings"]]
const WIDTH := 922 # as wide as the Parent Garden, inside the painted paper
const VINE := 44

var children: Array[Dictionary] = []
var child: Dictionary
var plan: Plan
var papers: Papers
## The day the planner is looking at.
var day := ""
## What a parent went to the library for: {words, button, then, more, holds}.
## `then` gets the entry. With `more` the library stays open for another, and
## `holds` tells which lessons are there already.
var wish := {}
var page: Control
var _at := {} # {id, args, scroll, page}
var _trail: Array[Dictionary] = []
var _said: Label
var _undo: Button
var _title: Label
var _mark: Icon.Glyph
var _turns := 0


func open_academy(slot := 0) -> void:
	painted_page(WIDTH, "desk")
	content.add_theme_constant_override("separation", 8)
	resized.connect(_fit_paper)
	_fit_paper()
	children = Family.children()
	papers = Papers.open()
	day = Dates.today()
	for one in children:
		if child.is_empty() or one.slot == slot or (slot == 0 and one.open):
			child = one
	if not child.is_empty():
		Family.known(child)
		plan = Plan.open(child.key)
	go("home")


func _fit_paper() -> void:
	content.custom_minimum_size.y = get_viewport_rect().size.y * 0.835 - 24


# --- Turning pages ----------------------------------------------------------------

## A page from the row at the top starts afresh; any other can go back.
func go(id: String, args := {}) -> void:
	_remember()
	if NAV.any(func(n: Array) -> bool: return n[0] == id) and not args.has("deep"):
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


## Forgets a page that no longer has anything to show (a removed item).
func drop_page() -> void:
	back()


func use_child(one: Dictionary) -> void:
	_leave_page()
	child = Family.known(one)
	plan = Plan.open(child.key)
	_learner = null
	_was = {}
	_forget_trail()
	if _at.id != "home" and not NAV.any(func(n: Array) -> bool: return n[0] == _at.id):
		_at = {"id": "home", "args": {}, "scroll": 0}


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
	_button_rows.clear()
	page = load("res://scripts/ui/academy/%s_page.gd" % _at.id).new()
	page.set("desk", self)
	page.set("args", _at.args)
	_top()
	var scroll := preload("res://scripts/ui/page_scroll.gd").new()
	scroll.name = "FitScroll" # the name tells ModalPanel this card scrolls by itself
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	page.call("build")
	if not _trail.is_empty():
		_title.text = tr(str(page.get("title"))) # known once the page is built
		_mark.kind = str(page.get("icon"))
		_mark.queue_redraw()
	_bottom()
	_restore_scroll.call_deferred(scroll, int(_at.scroll))


func _restore_scroll(scroll: ScrollContainer, to: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = to


## Title and child, then the six pages. A page opened from another one shows
## its own name instead of the six, which leaves more room for it.
func _top() -> void:
	var deep := not _trail.is_empty()
	# Large letters on a low screen: the title gives its line to the page.
	var low := not deep and UiStyle.text_scale() > 1.15 and get_viewport_rect().size.y < 800
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	_between_vines(line)
	line.get_parent().visible = not low
	_mark = Icon.Glyph.new("bouquet", 44)
	line.add_child(_mark)
	_title = UiStyle.label(tr("Parent Academy"), "HeadingLabel")
	_title.add_theme_color_override("font_color", Color("134e46"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_title)
	var bar := GridContainer.new()
	bar.columns = 4 if low else 3 if UiStyle.text_scale() > 1.15 else 6
	if not child.is_empty():
		var who := _button(child.name, child.icon)
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.name = "Child"
		who.set_meta(&"spoken", tr("Planning for %s") % child.name)
		who.disabled = children.size() < 2 or deep
		who.pressed.connect(go.bind("children"), CONNECT_DEFERRED)
		who.size_flags_horizontal = Control.SIZE_FILL
		(bar if low else line).add_child(who)
	if deep:
		bar.free()
		return
	bar.add_theme_constant_override("h_separation", 5)
	bar.add_theme_constant_override("v_separation", 5)
	content.add_child(bar)
	for n: Array in NAV:
		var b := _button(tr(n[1]), n[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "PrimaryButton" if n[0] == _at.id else "StoryButton"
		b.disabled = child.is_empty() and n[0] != "home"
		b.pressed.connect(go.bind(n[0]), CONNECT_DEFERRED)
		bar.add_child(b)
		b.add_theme_constant_override("h_separation", 6)
		# Six beside each other need narrower seams than one big button.
		for state in ["normal", "hover", "pressed"]:
			var seam := b.get_theme_stylebox(state).duplicate() as StyleBox
			seam.content_margin_left = 15
			seam.content_margin_right = 17
			b.add_theme_stylebox_override(state, seam)
	if low and bar.has_node("Child"):
		bar.move_child(bar.get_node("Child"), -1)


func _bottom() -> void:
	var deep := not _trail.is_empty()
	var own: Array = page.get("feet")
	var buttons := []
	if deep and not page.get("alone"):
		var b := UiStyle.story_button(tr("Back"), false, "back")
		b.pressed.connect(back, CONNECT_DEFERRED)
		buttons.append(b)
	# On a page that sets something up, a green Done would seem to keep it.
	if not deep or own.is_empty():
		var done := UiStyle.story_button(tr("Close") if deep else tr("Done"), own.is_empty() and not deep, "door" if deep else "yes")
		done.name = "Close"
		done.pressed.connect(close)
		buttons.append(done)
	buttons.append_array(own)
	_said = UiStyle.label("", "SmallLabel")
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_undo = UiStyle.story_button(tr("Undo"), false, "restart")
	_undo.name = "TakeBack"
	_undo.pressed.connect(take_back, CONNECT_DEFERRED)
	var words := HBoxContainer.new()
	words.add_theme_constant_override("separation", 12)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_said)
	words.add_child(_undo)
	var apart := UiStyle.text_scale() > 1.15 or own.size() > 1 # they need a line of their own
	if apart:
		_between_vines(words)
	var row := add_buttons(buttons, 0)
	content.remove_child(row)
	_between_vines(row)
	if not apart:
		row.add_child(words)
		row.move_child(words, 0)
	_button_rows = [row.get_parent()]
	if _message.is_empty():
		_was = {}
	_tell(_message)
	_message = ""


func _tell(said: String) -> void:
	_said.text = said
	_undo.visible = not _was.is_empty() and not said.is_empty()
	var line := _said.get_parent().get_parent() as Control
	if line is MarginContainer:
		line.visible = not said.is_empty()


## The paper has a painted vine in each corner; the lines beside them keep clear.
func _between_vines(line: Control) -> void:
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", VINE)
	room.add_theme_constant_override("margin_right", VINE)
	content.add_child(room)
	room.add_child(line)


func _button(text: String, icon_kind: String) -> Button:
	var b := UiStyle.story_button(text, false, icon_kind)
	b.add_theme_font_size_override("font_size", roundi(22 * UiStyle.text_scale()))
	return b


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
		_say(tr(words) if ok else tr("This couldn’t be saved on this device."))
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
	say(tr("It is as it was before."))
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
	var session := Practice.new()
	var def := Practice.lesson(id, level)
	session.left.connect(func(seen: Dictionary) -> void:
		if with_child:
			if seen.finished:
				_remember_lesson(id, seen.help > 0, level)
			var card := preload("res://scripts/ui/academy/hand_back.gd").new()
			add_child(card)
			card.show_card(def, seen.finished)
			card.play.connect(go_and_play)
		redraw())
	session.begin(self, def, with_child)
	return session


## Straight back to the garden, through the Parent Garden this was opened in.
func go_and_play() -> void:
	var around := get_parent() as ParentPanel
	close()
	if around:
		around.close()


func _remember_lesson(id: String, helped: bool, level: String) -> void:
	if not Link.practised(id, helped, level):
		say(tr("This couldn’t be saved on this device."))
		return
	say(tr("Remembered for %s.") % child.name)
	_was = {}
	# The garden may have ticked it in the plan, and knows more about the child.
	plan = Plan.open(child.key)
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
