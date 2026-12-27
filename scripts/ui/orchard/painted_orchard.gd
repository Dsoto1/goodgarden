extends Control
## Four clearings, ten school subjects and the olive tree for Bible stories.
## The page behind the paintings owns the route to a lesson and all that is saved.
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
const Portraits := preload("res://scripts/ui/orchard/orchard_portraits.gd")
const CLEARINGS := ["meadow", "words", "making", "wonders"]
const TREES := [["math", "reading", "scripture"], ["spelling", "writing", "geography"],
	["music", "art", "practical"], ["science", "nature"]]
## Painted in a 1280 x 720 frame. Each tree and the things at its foot
## answer together. The little sign has the same action and its own focus.
const REACH := {
	"math": Rect2(4, 104, 420, 488), "reading": Rect2(426, 103, 430, 325), "scripture": Rect2(858, 104, 418, 488),
	"spelling": Rect2(4, 104, 390, 488), "writing": Rect2(400, 103, 473, 321), "geography": Rect2(880, 104, 396, 488),
	"music": Rect2(4, 104, 397, 488), "art": Rect2(406, 103, 442, 387), "practical": Rect2(854, 104, 422, 488),
	"science": Rect2(4, 104, 525, 490), "nature": Rect2(802, 104, 474, 490),
}
const SIGNS := {
	"math": Rect2(251, 370, 236, 80), "reading": Rect2(633, 254, 215, 80), "scripture": Rect2(886, 308, 300, 80),
	"spelling": Rect2(92, 514, 270, 80), "writing": Rect2(505, 414, 266, 80), "geography": Rect2(865, 517, 364, 80),
	"music": Rect2(75, 522, 268, 80), "art": Rect2(531, 477, 220, 80), "practical": Rect2(856, 522, 368, 80),
	"science": Rect2(444, 184, 364, 82), "nature": Rect2(840, 250, 254, 82),
}
const PAIR := "five_thousand" # the story in the book of sharing
const AT := [Vector2(132, 486), Vector2(330, 405), Vector2(531, 338), Vector2(733, 276), Vector2(935, 201)]
const INK := Color("462211")
const PINS := 6 # keepsakes on one page of the case

var orchard: Orchard
var screen := "meadow"
var _clearing := 0
var _subject := ""
var _skills: Array[String]
var _index := 0
var _suggested := 0
var _previous := "meadow"
var _mat: Control
var _desk: Book.Board
var _scheduled := false
var _pair := true
var _paintings := {}
var _portraits := {}
var _kept_clearing := 0
var _chosen := "" # the unit whose keepsake is picked
var _page := 0


func setup(model: Orchard) -> void:
	orchard = model
	_pair = orchard.subject_of(PAIR) == Orchard.SCRIPTURE and Content.get_activity(PAIR) != null
	_choose_tree(orchard.subject_of(orchard.current()))
	_open("meadow")
	_read_ahead()


func _choose_tree(subject: String) -> void:
	if _subject == subject:
		return
	_subject = subject
	_skills = orchard.skills(subject)
	# Preserve the illustrated route through Numbers, including Sharing.
	if subject == "math":
		for id: String in ["math.fractions.compare", "math.groups.fair_shares", "math.number.count_out", "math.groups.equal_groups", "math.number.one_by_one"]:
			if id in _skills:
				_skills.erase(id)
				_skills.push_front(id)
	elif subject == "art" and "art.design.card" in _skills:
		# Lead with something a child can make here. Choosing colours
		# happens out in the village, at the rose window and the pen signs.
		_skills.erase("art.design.card")
		_skills.push_front("art.design.card")
	_suggest()


## The child's record was read again, or somebody has brought something.
func refresh() -> void:
	_suggest()
	_layout()


func _suggest() -> void:
	var ready := orchard.blossoms(_subject)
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
		if _clearing > 0:
			_turn_page(_clearing - 1)
		else:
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
	var tex := _scene()
	if tall and screen in ["meadow", "branch"]:
		_label(tr("Choose a tree") if screen == "meadow" else tr("Pick a picture"), Rect2(444, 220, 607, 108), 55)
		if screen == "meadow":
			_picture(_portrait("orchard"), Rect2(255, 174, 192, 192))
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
	_button("Back", tr("Back") if screen == "meadow" else _title(_subject) if screen == "sharing" and _previous == "branch" else tr("Orchard"), Rect2(14, 10, 217, 83), back)
	queue_redraw()
	var again := _mat.get_node_or_null(at) as Control if not at.is_empty() else null
	if is_visible_in_tree():
		(again if again else _mat.get_node("Back") as Control).grab_focus()
	laid.emit()


## Keep the way back warm without retaining every large painting. The
## second, third and fourth clearing share one sheet for their boughs.
func _scene() -> Texture2D:
	if _kept_clearing != _clearing:
		for key: String in _paintings.keys():
			if key != "boughs" or _clearing == 0:
				_paintings.erase(key)
		_kept_clearing = _clearing
	if screen == "meadow":
		return _painting(CLEARINGS[_clearing])
	if screen in ["branch", "case"] and _clearing > 0:
		var bough := AtlasTexture.new()
		bough.atlas = _painting("boughs")
		bough.region = Rect2(6, 543 * (_clearing - 1) + 3, 953, 536)
		bough.filter_clip = true
		return bough
	return _painting("branch" if screen == "case" else screen)


func _portrait(subject: String) -> AtlasTexture:
	if not _portraits.has(subject):
		_portraits[subject] = Portraits.tree(subject)
	return _portraits[subject]


func _painting(of: String) -> Texture2D:
	if not _paintings.has(of):
		_paintings[of] = load(Art + of + ".webp")
	return _paintings[of]


## The next pages are read while a child looks at the first.
func _read_ahead() -> void:
	for of: String in ["branch", "sharing"]:
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree() or _clearing != 0:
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


func _key(subject: String) -> String:
	return {"math": "Numbers", "scripture": "Bible"}.get(subject, subject.capitalize())


func _title(subject: String) -> String:
	match subject:
		"math": return tr("Numbers")
		"scripture": return tr("Bible stories")
	return orchard.subject_name(subject)


func _turn_page(index: int) -> void:
	_clearing = index
	AudioService.play("page")
	_layout()


func _visit(subject: String, resume := false) -> void:
	if subject == Orchard.SCRIPTURE:
		wide.emit(subject)
		return
	_choose_tree(subject)
	if _skills.is_empty():
		wide.emit(subject)
		return
	# Keep growing can lead to a tree on another page. Back should
	# always put the child at the foot of the tree they just visited.
	for i in TREES.size():
		if subject in TREES[i]:
			_clearing = i
			break
	_index = _suggested if resume else 0
	_open("branch")


func _meadow(tall: bool) -> void:
	var titles := [tr("My Learning Orchard"), tr("Words and places"), tr("Things we make"), tr("Little wonders")]
	_label(titles[_clearing], Rect2(275, 10, 730, 83), 45, true)
	var offset := 460 if tall else 0
	var here: Array = TREES[_clearing]
	for subject: String in here:
		var hit: Rect2 = REACH[subject]
		hit.position.y += offset
		_hit("Tree" + _key(subject), _title(subject), hit, _visit.bind(subject))
	# All labels must sit above all picture targets, even where a label
	# reaches over the edge of the neighbouring tree.
	for i in here.size():
		var subject: String = here[i]
		var sign: Rect2 = SIGNS[subject]
		if tall:
			var slot := 1260.0 / here.size()
			sign = Rect2(20 + i * slot, 1200, slot - 20, 114)
		_button(_key(subject), _title(subject), sign, _visit.bind(subject))
	if _clearing == 1:
		# Live type on the painted blocks.
		for i in 3:
			var center: Vector2 = [Vector2(250, 359), Vector2(215, 418), Vector2(280, 418)][i]
			_label(["A", "B", "C"][i], Rect2(center + Vector2(-48, offset - 30), Vector2(96, 60)), 34)
	var foot := 1430 if tall else 615
	var next := (_clearing + 1) % CLEARINGS.size()
	_button("Keepsakes", tr("Keepsakes"), Rect2(14, foot, 277, 92), _open.bind("case"))
	_button("Trees", tr("All the trees"), Rect2(304, foot, 300, 92), wide.emit.bind(""))
	_button("Continue", tr("Keep growing"), Rect2(617, foot, 316, 92), _visit.bind(_subject, true), false, "bird").set_meta(&"spoken", tr("Keep growing") + ". " + _title(_subject))
	_button("NextTrees", tr("More trees") if next else tr("First trees"), Rect2(946, foot, 320, 92), _turn_page.bind(next), true, "next")


func _pick(index: int) -> void:
	_index = index
	_layout()
	AudioService.narrate(orchard.name_of(_skills[index]))


func _branch(tall: bool) -> void:
	_label(_title(_subject), Rect2(385, 10, 500, 82), 42, true)
	if tall:
		_picture(_portrait(_subject), Rect2(280, 184, 183, 183))
	else:
		var seal := Control.new()
		_place(seal, Rect2(298, 1, 100, 100))
		seal.draw.connect(func() -> void:
			seal.draw_circle(Vector2(50, 50), 50, Color("984f21"), true, -1, true)
			seal.draw_circle(Vector2(50, 50), 46, Color("fff3ce"), true, -1, true))
		_picture(_portrait(_subject), Rect2(309, 12, 78, 78))
	var first := _index - _index % 5
	var count := mini(5, _skills.size() - first)
	var dy := 460 if tall else 0
	var line := Line2D.new()
	line.default_color = Color("ffcf57")
	line.width = 6
	_mat.add_child(line)
	for i in count:
		var slot := i + (5 - count) / 2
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
			# The last perch sits below the present in the upper corner.
			var offset := Vector2(-141, -radius - 20) if slot == 4 else Vector2(-51, -radius - 73)
			_place(bird, Rect2(c + offset, Vector2(102, 94)))
			if not Settings.get_value("reduced_motion"):
				var perch := bird.position.y
				bird.position.y -= 12 if slot == 4 else 24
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
	else:
		# Some experiences live only in the village or at home. The
		# existing card knows where to find them at the child's level.
		_button("Find", tr("Where is it?"), Rect2(436, foot, 408, 86), wide.emit.bind(id), true, "map")
	if _pair and _subject in ["math", "reading"]:
		_button("Sharing", tr("Sharing"), Rect2(975, 1230 if tall else 503, 282, 78), _open.bind("sharing"), false, "book")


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
