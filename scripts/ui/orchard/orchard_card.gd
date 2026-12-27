extends PanelContainer
## What a tap in the orchard opens: a sheet of paper beside the tree, in few
## and plain words, with the work itself one tap away. It says what a thing
## is, what grew there and what it leads to, and never how well anybody did.

const PageScroll := preload("res://scripts/ui/page_scroll.gd")
const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")
const Peek := preload("res://scripts/ui/orchard/board_peek.gd")
const Paint := preload("res://scripts/activity/story_paint.gd")
const Storybook := preload("res://scripts/ui/storybook.gd")

const WIDE := 560.0
## Lessons on the card at once.
const EACH := 3
const GREEN := Color("134e46")

var page: Control # orchard_page.gd
var body: VBoxContainer
var _scroll: ScrollContainer
var _foot: HBoxContainer
var _trail: Array[Callable] = [] # the cards under this one
var _now := Callable()
var _keep := false # going back, or drawing the same card again
var _back: Button


func open_beside(desk: Control) -> void:
	page = desk
	name = "Card"
	var box := UiStyle.card(UiStyle.PAPER, 22)
	box.set_content_margin_all(18)
	add_theme_stylebox_override("panel", box)
	mouse_filter = MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	_scroll = PageScroll.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 8)
	_scroll.add_child(pad)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.add_child(body)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 12)
	col.add_child(_foot)
	page.resized.connect(_fit)
	_fit()


func _fit() -> void:
	var wide := minf(WIDE * lerpf(1.0, 1.25, clampf((UiStyle.text_scale() - 1.0) / 0.6, 0.0, 1.0)), page.size.x - 32)
	size = Vector2(wide, page.size.y - 24)
	position = Vector2(page.size.x - wide - 12, 12)


## Back to the card before this one, or to the tree.
func back() -> void:
	if _trail.is_empty():
		put_away()
		return
	var before: Callable = _trail.pop_back()
	_now = Callable()
	_keep = true
	before.call()


func put_away() -> void:
	AudioService.stop_narration()
	hide()
	queue_free()
	page.card_closed()


# --- Building -----------------------------------------------------------------------

## A new card. `again` rebuilds it when the child comes back to it.
func _begin(again: Callable, deeper := false) -> void:
	if deeper and _now.is_valid():
		_trail.append(_now)
	elif not deeper and not _keep:
		_trail.clear()
	_keep = false
	_now = again
	for old in body.get_children() + _foot.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	_back = UiStyle.story_button(tr("Back") if not _trail.is_empty() else tr("Close"), false, "back")
	_back.name = "Back"
	_back.pressed.connect(back)
	_foot.add_child(_back)


## Another page of the same card.
func _turn(to: Callable) -> void:
	_keep = true
	to.call()


func _head(words: String, picture: Texture2D, under := "") -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	body.add_child(line)
	if picture:
		line.add_child(_image(picture, 84))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_vertical = SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 0)
	line.add_child(col)
	var title := UiStyle.label(words, "HeadingLabel")
	title.add_theme_color_override("font_color", GREEN)
	col.add_child(title)
	if not under.is_empty():
		col.add_child(UiStyle.label(under, "SmallLabel"))


static func _image(what: Texture2D, edge: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = what
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(edge, edge)
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.size_flags_vertical = SIZE_SHRINK_CENTER
	return image


func _say(words: String, small := false) -> Label:
	var label := UiStyle.label(words, "SmallLabel" if small else "")
	body.add_child(label)
	return label


func _tap(words: String, icon: String, then: Callable, first := false, into: Control = _foot) -> Button:
	var b := UiStyle.story_button(words, first, icon)
	b.pressed.connect(then, CONNECT_DEFERRED)
	into.add_child(b)
	return b


func _flow() -> HFlowContainer:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 10)
	line.add_theme_constant_override("v_separation", 8)
	body.add_child(line)
	return line


## A whole row to tap: a picture, a name, a few words and what grew from it.
func _row(words: String, under: String, picture: Texture2D, then: Callable, fruit := "") -> Button:
	var paper := PanelContainer.new()
	var box := UiStyle.card(Color("fffaf0"), 14)
	box.set_content_margin_all(8)
	box.content_margin_left = 12
	box.shadow_size = 2
	paper.add_theme_stylebox_override("panel", box)
	paper.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(paper)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.custom_minimum_size.y = 66
	line.mouse_filter = MOUSE_FILTER_IGNORE
	paper.add_child(line)
	if picture:
		var image := _image(picture, 62)
		if picture.get_width() > picture.get_height() * 1.3: # a painting fills its place
			image.custom_minimum_size.x = 92
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			image.clip_contents = true
		line.add_child(image)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.size_flags_vertical = SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(col)
	col.add_child(UiStyle.label(words))
	if not under.is_empty():
		col.add_child(UiStyle.label(under, "SmallLabel"))
	if not fruit.is_empty():
		line.add_child(_image(Spot.picture(fruit), 44))
	var b := Button.new()
	b.flat = true
	b.mouse_filter = MOUSE_FILTER_PASS
	b.set_meta(&"spoken", "%s. %s" % [words, under])
	b.pressed.connect(then, CONNECT_DEFERRED)
	paper.add_child(b)
	return b


func _read(words: String) -> void:
	AudioService.narrate(words)


# --- A skill ----------------------------------------------------------------------------

func show_skill(id: String, at := 0, deeper := false) -> void:
	_begin(show_skill.bind(id, at), deeper)
	var orchard: RefCounted = page.orchard
	var map: Curriculum = orchard.map
	var skill := map.skill(id)
	var look: String = orchard.look(id)
	var says := tr(str(skill.get("child", "")))
	_head(page.orchard.name_of(id), Spot.picture(Spot.sign_of(id)), orchard.subject_name(orchard.subject_of(id)))
	if not says.is_empty():
		_say(says)
	var work: Array = orchard.lessons(id)
	var line := ""
	match look:
		"fruit":
			line = tr("This is growing well. You can come back whenever you like.")
		"blossom":
			line = tr("This is in blossom: something new to try!")
		_:
			line = tr("This is still in bud. It will open when you come this way.")
	_say(line, true)
	if look == "ahead":
		var way: String = orchard.way_to(id)
		if not way.is_empty():
			_say(tr("It grows from here:"), true)
			_tap(orchard.name_of(way), "seedling", func() -> void: page.visit(way), true, _flow()).name = "Way"
		if not work.is_empty():
			_say(tr("Or have a look now, if you like:"), true)
	if work.is_empty():
		_met_places(id)
	for lesson: Dictionary in work.slice(at, at + EACH):
		_lesson_row(lesson, id)
	if work.size() > EACH:
		var turn := _flow()
		if at > 0:
			_tap(tr("Before"), "back", func() -> void: _turn(show_skill.bind(id, maxi(at - EACH, 0))), false, turn).name = "Before"
		if at + EACH < work.size():
			_tap(tr("More to do"), "next", func() -> void: _turn(show_skill.bind(id, at + EACH)), false, turn).name = "More"
	if at == 0:
		var home: String = orchard.at_home(id)
		if not home.is_empty():
			_say(tr("At home:") + " " + tr(home), true)
		_joined(id)
	_read(" ".join([page.orchard.name_of(id) + ".", says, line]))


## Some things are met on the way: a song, the sea, the night sky.
func _met_places(id: String) -> void:
	var places: Array = page.orchard.met_at(id)
	if places.is_empty():
		_say(tr("You will meet this along the way."), true)
		return
	_say(tr("You can find this in the garden:"), true)
	for one: Dictionary in places.slice(0, EACH):
		_say("%s  ·  %s" % [one["label"], one["place"]] if not one["place"].is_empty() else one["label"])


## What grows from it, here or on another subject's trees, and what it is
## part of.
func _joined(id: String) -> void:
	var orchard: RefCounted = page.orchard
	var mine: String = orchard.subject_of(id)
	var next: Array = orchard.leads_to(id)
	if not next.is_empty():
		_say(tr("What grows from here:"), true)
		var line := _flow()
		for other: String in next.slice(0, 4):
			_tap(orchard.name_of(other), "leaf" if orchard.subject_of(other) == mine else "butterfly", func() -> void: page.visit(other), false, line).name = "Next_" + other.replace(".", "_")
	var topics: Array = orchard.topics_with(id)
	if not topics.is_empty():
		_say(tr("It is part of:"), true)
		var line := _flow()
		for topic: String in topics.slice(0, 2):
			_tap(orchard.map.label_of_topic(topic), "butterfly", func() -> void: show_topic(topic, true), false, line).name = "Topic_" + topic


func fruit_of(skill: String) -> String:
	return page.Grove.fruit_of(page.orchard.subject_of(skill))


func _lesson_row(lesson: Dictionary, from: String) -> void:
	var def := Content.get_activity(lesson["id"])
	_row(tr(def.title), place_of(def), picture_of(def), func() -> void: show_lesson(lesson["id"], lesson["level"], from), fruit_of(from) if lesson["done"] else "").name = "Lesson_" + str(lesson["id"])


static func who(def: ActivityDefinition) -> String:
	for line: Variant in def.intro:
		if line is Dictionary and not str(line.get("speaker", "")).is_empty():
			return str(line["speaker"])
	return ""


## The neighbour whose work it is, or what the work is known by.
static func picture_of(def: ActivityDefinition) -> Texture2D:
	var painted := Paint.illustration(def.id)
	if painted:
		return painted
	var face := Storybook.portrait(who(def))
	if face:
		return face
	var stamp := Spot.picture(DoneSeal.stamp_icon(def))
	return stamp if stamp else Spot.picture("home" if def.location == "home" else "leaf")


static func place_of(def: ActivityDefinition) -> String:
	for region: Dictionary in Content.get_world("regions").get("regions", []):
		if region["id"] == def.location:
			return TranslationServer.translate(str(region["name"]))
	return ""


static func where_and_who(def: ActivityDefinition) -> String:
	var place := place_of(def)
	var person := str(TranslationServer.translate(Dialogue.character_name(who(def)))) if not who(def).is_empty() else ""
	# "Miss Miriam's Garden" has said it already.
	return place if person.is_empty() or place.begins_with(person) else "%s  ·  %s" % [place, person]


# --- One lesson ---------------------------------------------------------------------------

func show_lesson(id: String, level: String, from: String) -> void:
	_begin(show_lesson.bind(id, level, from), true)
	var def := Content.get_activity(id)
	var own: String = page.orchard.level_of(id)
	var plays := level if not level.is_empty() else own
	var done: bool = page.orchard.learner.lesson(id)["times"] > 0
	_head(tr(def.title), picture_of(def), where_and_who(def))
	var peek := Peek.of(id, plays, minf(400.0, size.x - 130.0))
	if peek:
		body.add_child(peek)
	var words := ""
	for line: Variant in def.intro:
		if line is Dictionary and line.has("text"):
			words = tr(str(line["text"]))
			break
	if not words.is_empty():
		_say("“%s”" % words)
	if done:
		_say(tr("You have done this before. It is fun to do again."), true)
	elif LearningRecord.LEVELS.find(plays) > LearningRecord.LEVELS.find(own):
		_say(tr("This one is a bit bigger. Ask somebody to do it with you."), true)
	_tap(tr("Do it again") if done else tr("Let’s do it"), "yes", func() -> void: page.play(id, level, from), true).name = "Play"
	_read("%s. %s" % [tr(def.title), words])


## Back from the work: the same card, with whatever grew. Somebody may have
## something for the child as well, to open now or another time.
func after_work(id: String, grown: String) -> void:
	_show_grown(id, grown)
	var waiting := Milestones.waiting()
	if waiting.is_empty():
		return
	var paper := _row(tr("Somebody has something for you"), Milestones.title_of(waiting), Spot.picture("present"), func() -> void: page.celebrate(waiting))
	paper.name = "Present"
	body.move_child(paper.get_parent(), 1)


func _show_grown(id: String, grown: String) -> void:
	if not grown.is_empty():
		_trail.clear()
		_now = Callable()
		show_skill(grown)
		var line := _say(tr("Look, a new one! It grew from “%s”.") % tr(Content.get_activity(id).title))
		body.move_child(line, 1)
		_read(line.text)
	elif _now.is_valid():
		var again := _now
		_now = Callable()
		_keep = true
		again.call()


# --- The book ---------------------------------------------------------------------------------

func show_story(activity: String) -> void:
	_begin(show_story.bind(activity))
	var map: Curriculum = page.orchard.map
	var def := Content.get_activity(activity)
	var passage := map.passage_of(activity)
	_head(tr(def.title), null, map.cite(passage))
	var painting := Paint.illustration(activity)
	if painting:
		var image := _image(painting, 260)
		image.size_flags_horizontal = SIZE_SHRINK_CENTER
		image.custom_minimum_size.x = minf(440.0, size.x - 130.0)
		body.add_child(image)
	var words := ""
	for line: Variant in def.intro:
		if line is Dictionary and line.has("text"):
			words = tr(str(line["text"]))
			break
	if not words.is_empty():
		_say("“%s”" % words)
	var near: Array[String] = []
	for theme: String in map.passages[passage].get("themes", []):
		for other in map.passages_about(theme):
			var told: Array = map.passages[other].get("materials", []).filter(Curriculum.is_activity)
			if other != passage and not told.is_empty() and told[0] not in near:
				near.append(told[0])
	if not near.is_empty():
		_say(tr("Stories that go well with it:"), true)
		var line := _flow()
		for other in near.slice(0, 3):
			_tap(map.label(other), "bible", func() -> void:
				page.visit(other), false, line)
	var topics: Array = page.orchard.topics_of(activity)
	if not topics.is_empty():
		_say(tr("In the garden:"), true)
		var line := _flow()
		for topic: String in topics.slice(0, 2):
			_tap(map.label_of_topic(topic), "butterfly", func() -> void: show_topic(topic, true), false, line).name = "Topic_" + topic
	_tap(tr("Open the story"), "bible", func() -> void: page.play(activity, "", activity), true).name = "Play"
	_read("%s. %s" % [tr(def.title), words])


func show_shelf(book: String) -> void:
	_begin(show_shelf.bind(book))
	var orchard: RefCounted = page.orchard
	_head(orchard.book_name(book), Spot.picture("bible"), orchard.book_says(book))
	_say(tr("These stories from it are in the chapel. Open any of them, in any order, as often as you like."))
	for story: Dictionary in orchard.stories(book):
		var def := Content.get_activity(story["activity"])
		_row(tr(def.title), orchard.map.cite(story["passage"]), Paint.illustration(def.id), func() -> void: page.visit(def.id)).name = "Story_" + def.id
	_read(orchard.book_name(book))


# --- What joins things --------------------------------------------------------------------------

## One thing such as bread, in stories and in every kind of work.
func show_topic(id: String, deeper := false) -> void:
	_begin(show_topic.bind(id), deeper)
	var orchard: RefCounted = page.orchard
	var topic: Dictionary = orchard.topic(id)
	_head(topic["label"], Spot.picture("butterfly"), tr("One thing, seen in many ways"))
	for story: String in topic["stories"].slice(0, 2):
		_row(tr(Content.get_activity(story).title), tr("A story from the Bible"), Paint.illustration(story), func() -> void: page.visit(story))
	# One lesson for each kind of learning, so that the joining shows.
	var shown := {}
	for lesson: String in topic["lessons"]:
		for subject: String in orchard.map.subjects_of(lesson, orchard.level_of(lesson)):
			if shown.has(subject) or shown.size() >= 4:
				continue
			shown[subject] = true
			var def := Content.get_activity(lesson)
			_row(tr(def.title), orchard.subject_name(subject), picture_of(def), func() -> void: show_lesson(lesson, "", ""), page.Grove.fruit_of(subject) if orchard.learner.lesson(lesson)["times"] > 0 else "")
			break
	_read(topic["label"])
