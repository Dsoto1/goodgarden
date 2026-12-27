extends Control
## The painted front of the Learning Orchard, by Astra: a meadow with three
## trees, the bough of numbers, the book of sharing and the case of keepsakes. Everything else grows in
## the wide orchard behind it, one tap away (orchard_page.gd, which owns the way
## to a lesson and all that is saved). This only shows it.
signal leave
signal practice(activity: String, level: String)
## The wide orchard: at a skill or a subject, or "" for all the trees.
signal wide(at: String)
signal scrapbook
## The child wants this keepsake in their room, or down again.
signal display_keepsake(entry: Dictionary, there: bool)
signal present
## A page stands there with all its buttons.
signal laid

const Orchard := preload("res://scripts/learning/orchard.gd")
const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")
const Book := preload("res://scripts/ui/storybook.gd")
const Art := "res://assets/orchard_painted/"
const SUBJECT := "math" # what the painted bough holds
const PAIR := "five_thousand" # the story in the book of sharing
const AT := [Vector2(132, 486), Vector2(330, 405), Vector2(531, 338), Vector2(733, 276), Vector2(935, 201)]
const INK := Color("462211")
const PINS := 6 # keepsakes on one page of the case

var orchard: Orchard
var screen := "meadow"
var _skills: Array[String]
var _index := 0
var _suggested := 0
var _previous := "meadow"
var _mat: Control
var _desk: Book.Board
var _scheduled := false
var _pair := true
var _paintings := {}
var _chosen := "" # the unit whose keepsake is picked
var _page := 0


func setup(model: Orchard) -> void:
	orchard = model
	_pair = orchard.subject_of(PAIR) == Orchard.SCRIPTURE and Content.get_activity(PAIR) != null
	_skills = orchard.skills(SUBJECT)
	# An illustrated route through real skills. It never changes prerequisites.
	var first := ["math.number.one_by_one", "math.groups.equal_groups", "math.number.count_out", "math.groups.fair_shares", "math.fractions.compare"]
	first.reverse()
	for id: String in first:
		if id in _skills:
			_skills.erase(id)
			_skills.push_front(id)
	_suggest()
	_open("meadow")
	_read_ahead()


## The child's record was read again, or somebody has brought something.
func refresh() -> void:
	_suggest()
	_layout()


func _suggest() -> void:
	var ready := orchard.blossoms(SUBJECT)
	_suggested = maxi(_skills.find(ready[0]), 0) if not ready.is_empty() else 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_desk = Book.Board.new()
	_desk.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_desk)
	resized.connect(_layout)
	_layout()


func _open(to: String) -> void:
	if to == "sharing":
		_previous = screen
	screen = to
	if to == "case":
		var kept := Milestones.kept()
		_chosen = str(kept.back()["ref"]) if not kept.is_empty() else ""
		_page = maxi(kept.size() - 1, 0) / PINS
	_layout()


func back() -> void:
	if screen == "meadow":
		leave.emit()
	else:
		_open(_previous if screen == "sharing" else "meadow")


func _layout() -> void:
	if not _scheduled and orchard and is_inside_tree():
		_scheduled = true
		_build.call_deferred()


func _build() -> void:
	_scheduled = false
	if not is_inside_tree() or size.x <= 0 or size.y <= 0:
		return
	var held := get_viewport().gui_get_focus_owner()
	var at := str(held.name) if held and _mat and _mat.is_ancestor_of(held) else ""
	if _mat:
		remove_child(_mat)
		_mat.queue_free()
	_mat = Control.new()
	add_child(_mat)
	var tall := size.y > size.x
	# Only the decorative table underneath may crop. The paintings always fit.
	_desk.texture = Book.art("desk")
	_desk.rotation = PI / 2.0 if tall else 0.0
	_desk.size = Vector2(size.y, size.x) if tall else size
	_desk.position = Vector2(size.x, 0) if tall else Vector2.ZERO
	var frame := Vector2(1280, 1640 if tall else 720)
	var factor := minf(size.x / frame.x, size.y / frame.y)
	_mat.size = frame
	_mat.scale = Vector2.ONE * factor
	_mat.position = (size - frame * factor) * 0.5
	var tex := _painting("branch" if screen == "case" else screen)
	if tall and screen in ["meadow", "branch"]:
		_label(tr("Choose a tree") if screen == "meadow" else tr("Pick a picture"), Rect2(215, 240, 850, 108), 55)
	if tall and screen == "sharing":
		for n in 2:
			var half := AtlasTexture.new()
			half.atlas = tex
			half.region = Rect2(tex.get_width() * n * 0.5, 0, tex.get_width() * 0.5, tex.get_height())
			_picture(half, Rect2(270, 100 + n * 760, 740, 740))
	else:
		_picture(tex, Rect2(0, (frame.y - 720) / 2, 1280, 720))
	if screen == "case":
		_panel(Rect2(Vector2.ZERO, frame), Color("133b36ef"))
	match screen:
		"meadow": _meadow(tall)
		"branch": _branch(tall)
		"sharing": _book(tall)
		"case": _case(tall)
	if not Milestones.waiting().is_empty():
		_button("Present", tr("For you"), Rect2(1045, 10, 217, 83), present.emit, false, "present").set_meta(&"spoken", tr("Somebody has something for you"))
	elif screen == "case":
		_button("Scrapbook", tr("Scrapbook"), Rect2(1045, 10, 217, 83), scrapbook.emit)
	_button("Back", tr("Back") if screen == "meadow" else tr("Numbers") if screen == "sharing" and _previous == "branch" else tr("Orchard"), Rect2(14, 10, 217, 83), back)
	queue_redraw()
	var again := _mat.get_node_or_null(at) as Control if not at.is_empty() else null
	if is_visible_in_tree():
		(again if again else _mat.get_node("Back") as Control).grab_focus()
	laid.emit()


## A painting stays while the orchard is open: coming back to it reads nothing.
func _painting(of: String) -> Texture2D:
	if not _paintings.has(of):
		_paintings[of] = load(Art + of + ".webp")
	return _paintings[of]


## The next pages are read while a child looks at the first.
func _read_ahead() -> void:
	for of: String in ["branch", "sharing"]:
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return
		_painting(of)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("143b37"))


func _picture(texture: Texture2D, box: Rect2) -> void:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(art, box)


func _place(node: Control, rect: Rect2) -> void:
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	_mat.add_child(node)


func _fit_font(words: String, box: Rect2, start: int) -> int:
	var font := UiStyle.font()
	var points := mini(68, roundi(start * UiStyle.text_scale()))
	# Letters grow evenly with their size: one look tells which size fits.
	var room := minf((box.size.x - 52) / maxf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x, 1.0), (box.size.y - 16) / font.get_height(points))
	if room < 1.0:
		points = maxi(18, floori(points * room))
		while points > 18 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 52:
			points -= 1
	return points


func _label(words: String, box: Rect2, points: int, paper := false) -> void:
	if paper:
		var panel := Panel.new()
		panel.add_theme_stylebox_override("panel", get_theme_stylebox("normal", "StoryButton"))
		_place(panel, box)
	var label := Label.new()
	label.text = words
	label.add_theme_color_override("font_color", INK if paper or screen != "case" else Color("fff0c9"))
	label.add_theme_font_size_override("font_size", _fit_font(words, box, points))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(label, box)


func _panel(box: Rect2, color: Color) -> void:
	var panel := ColorRect.new()
	panel.color = color
	_place(panel, box)


func _button(id: String, words: String, box: Rect2, action: Callable, primary := false, icon := "") -> Button:
	var b := UiStyle.story_button(words, primary, icon)
	b.name = id
	b.clip_text = true
	b.custom_minimum_size = Vector2.ZERO
	b.add_theme_font_size_override("font_size", _fit_font(words, box.grow_individual(0, 0, -44 if icon else 0, 0), 33))
	_mat.add_child(b)
	b.size = box.size
	b.position = box.position
	b.pressed.connect(action)
	return b


func _hit(id: String, words: String, box: Rect2, action: Callable) -> Button:
	var b := Button.new()
	b.set_meta(&"spoken", words)
	b.name = id
	b.text = words
	b.flat = true
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 1)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_color_override("font_" + ("" if state == "normal" else state + "_") + "color", Color.TRANSPARENT)
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_mat.add_child(b)
	b.position = box.position
	b.size = box.size
	b.pressed.connect(action)
	return b


func _numbers(resume: bool) -> void:
	_index = _suggested if resume else 0
	_open("branch")


func _meadow(tall: bool) -> void:
	_label(tr("My Learning Orchard"), Rect2(275, 10, 730, 83), 45, true)
	var offset := 460 if tall else 0
	var reading := _open.bind("sharing") if _pair else wide.emit.bind("reading")
	var items := [
		["Numbers", tr("Numbers"), _numbers.bind(false), Rect2(4, 111, 420, 440), Rect2(251, 370, 236, 77)],
		["Reading", tr("Reading"), reading, Rect2(431, 103, 430, 275), Rect2(633, 254, 215, 78)],
		["Bible", tr("Bible stories"), wide.emit.bind(Orchard.SCRIPTURE), Rect2(875, 147, 400, 420), Rect2(886, 308, 300, 76)]]
	for i in items.size():
		var item: Array = items[i]
		var hit: Rect2 = item[3]
		hit.position.y += offset
		_hit("Tree" + item[0], item[1], hit, item[2])
		var sign: Rect2 = item[4]
		if tall:
			sign = Rect2(20 + i * 420, 1200, 400, 114)
		_button(item[0], item[1], sign, item[2])
	var foot := 1430 if tall else 615
	_button("Keepsakes", tr("Keepsakes"), Rect2(20, foot, 352, 92), _open.bind("case"))
	_button("Trees", tr("All the trees"), Rect2(464, foot, 352, 92), wide.emit.bind(""))
	_button("Continue", tr("Keep growing"), Rect2(842, foot, 416, 92), _numbers.bind(true), true)


func _pick(index: int) -> void:
	_index = index
	_layout()
	AudioService.narrate(orchard.name_of(_skills[index]))


func _branch(tall: bool) -> void:
	_label(tr("Numbers"), Rect2(424, 10, 400, 80), 42, true)
	var first := _index - _index % 5
	var count := mini(5, _skills.size() - first)
	var dy := 460 if tall else 0
	var line := Line2D.new()
	line.default_color = Color("ffcf57")
	line.width = 6
	_mat.add_child(line)
	for i in count:
		var slot := i + floori((5 - count) * 0.5) if count < 5 else i
		var c: Vector2 = AT[slot] + Vector2(30 * slot, dy)
		line.add_point(c)
		var k := i + first
		var skill := _skills[k]
		var chosen := k == _index
		var radius := 105 if chosen else 86
		var box := Rect2(c - Vector2.ONE * radius, Vector2.ONE * radius * 2)
		var token := _hit("Skill" + str(i), orchard.name_of(skill), box, _pick.bind(k))
		var state := orchard.look(skill)
		var art := Spot.sign_of(skill)
		var picture := Spot.picture(art) if art.is_valid_identifier() else null
		token.draw.connect(_draw_token.bind(token, picture, art, state, chosen))
		if chosen:
			var bird := TextureRect.new()
			bird.texture = Icon.stamp("bird")
			bird.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bird.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_place(bird, Rect2(c.x - 51, c.y - radius - 73, 102, 94))
			if not Settings.get_value("reduced_motion"):
				var perch := bird.position.y
				bird.position.y -= 24
				bird.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(bird, "position:y", perch, 0.24)
	var foot := 1460 if tall else 615
	if first > 0:
		_button("Earlier", tr("Earlier"), Rect2(15, foot, 220, 84), _pick.bind(first - 5))
	if first + count < _skills.size():
		_button("More", tr("More"), Rect2(1045, foot, 214, 84), _pick.bind(first + 5))
	if count == 0:
		return
	var id := _skills[_index]
	var label := orchard.name_of(id)
	_button("About", label, Rect2(335, 1220 if tall else 494, 609, 90), wide.emit.bind(id), false, "tree")
	var choices := orchard.lessons(id)
	if not choices.is_empty():
		var lesson: Dictionary = choices[0]
		_button("Try", tr("Try it"), Rect2(490, foot, 300, 86), practice.emit.bind(lesson["id"], lesson["level"]), true)
	if _pair:
		_button("Sharing", tr("Sharing"), Rect2(975, 1230 if tall else 503, 282, 78), _open.bind("sharing"))


func _draw_token(b: Button, picture: Texture2D, art: String, state: String, chosen: bool) -> void:
	var c := b.size * 0.5
	var r := c.x - 3.0
	for layer in [[0, "733b17"], [3, "f4c474"], [7, "bb742a"], [10, "fff3d8"]]:
		b.draw_circle(c, r - layer[0], Color(layer[1]), true, -1, true)
	if chosen:
		b.draw_arc(c, r - 1, 0, TAU, 80, Color("ffdc60"), 6, true)
	if picture:
		var span := Vector2(picture.get_size())
		var fit := span * (r * 1.47 / maxf(span.x, span.y))
		b.draw_texture_rect(picture, Rect2(c - fit / 2, fit), false)
	else:
		b.draw_string(UiStyle.font(), Vector2(0, c.y + 13), art, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 36, INK)
	if state != Orchard.AHEAD:
		var stamp := Icon.stamp("apple" if state == Orchard.FRUIT else "flower")
		if stamp:
			b.draw_texture_rect(stamp, Rect2(c + Vector2(r * 0.28, r * 0.42), Vector2(53, 53)), false)


func _book(tall: bool) -> void:
	var left := Rect2(202, 100, 366, 76) if not tall else Rect2(414, 171, 456, 87)
	var right := Rect2(672, 100, 481, 76) if not tall else Rect2(314, 932, 626, 87)
	_label(tr("Sharing"), left, 45)
	_label(tr("John 6:1–14"), right, 42)
	_button("Rolls", tr("Share bread"), Rect2(251, 566, 320, 84) if not tall else Rect2(448, 680, 409, 83), practice.emit.bind("share_rolls", ""), true)
	_button("Read", tr("Read together"), Rect2(687, 566, 366, 84) if not tall else Rect2(349, 1442, 431, 83), practice.emit.bind("five_thousand", ""), true)


## What the child has earned and opened, six on a page.
func _case(tall: bool) -> void:
	_label(tr("My keepsakes"), Rect2(299, 10, 682, 82), 43, true)
	var kept := Milestones.kept()
	if kept.is_empty():
		_label(tr("Your first keepsake will go here."), Rect2(60, 330, 1160, 104), 43)
		return
	_page = clampi(_page, 0, (kept.size() - 1) / PINS)
	var here := kept.slice(_page * PINS, (_page + 1) * PINS)
	for i in here.size():
		var e: Dictionary = here[i]
		var col := i % (2 if tall else 3)
		var row := floori(i / (2.0 if tall else 3.0))
		var c := Vector2(386 + 500 * col, 315 + row * 387) if tall else Vector2(314 + 326 * col, 211 + row * 235)
		var edge := 327 if tall else 203
		var box := Rect2(c - Vector2.ONE * edge / 2, Vector2.ONE * edge)
		var words := tr(Milestones.keepsake(e)["name"])
		if e["ref"] == _chosen:
			var there := Milestones.on_shelf(e)
			_label(words, Rect2(84, 1390 if tall else 602, 580, 93), 36)
			_highlight(c, edge * 0.55)
			_button("Display", tr("Take it down") if there else tr("Display at home"), Rect2(703, 1390 if tall else 602, 508, 93), display_keepsake.emit.bind(e, not there), true)
		_picture(Milestones.picture_of(e), box)
		_hit("Pin%d" % i, "%s. %s" % [words, Milestones.title_of(e)], box, _choose.bind(str(e["ref"]), words, Milestones.title_of(e)))
	if _page > 0:
		_button("Earlier", tr("Earlier"), Rect2(14, 1284, 220, 84) if tall else Rect2(6, 286, 186, 84), _turn.bind(-1))
	if (_page + 1) * PINS < kept.size():
		_button("More", tr("More"), Rect2(1045, 1284, 220, 84) if tall else Rect2(1088, 286, 186, 84), _turn.bind(1))


func _choose(ref: String, words: String, title: String) -> void:
	_chosen = ref
	_layout()
	AudioService.narrate("%s. %s" % [words, title])


func _turn(by: int) -> void:
	_page += by
	_chosen = str(Milestones.kept()[_page * PINS]["ref"])
	_layout()


func _highlight(center: Vector2, radius: float) -> void:
	var halo := Control.new()
	_place(halo, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2))
	halo.draw.connect(func() -> void:
		halo.draw_circle(Vector2.ONE * radius, radius, Color("ffe8a32b"), true, -1, true)
		halo.draw_arc(Vector2.ONE * radius, radius, 0, TAU, 80, Color("f8c16c"), 3, true))
