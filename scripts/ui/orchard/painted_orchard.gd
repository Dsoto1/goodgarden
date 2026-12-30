extends Control
## A picture book of what the child has explored. The cover and each topic
## fit on one screen. There is always a way back without a swipe or pinch.
signal leave
signal practice(activity: String, level: String)
signal scrapbook
signal learned
signal display_keepsake(entry: Dictionary, there: bool)
signal present
signal laid

const Orchard := preload("res://scripts/learning/orchard.gd")
const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")
const Book := preload("res://scripts/ui/storybook.gd")
const Record := preload("res://scripts/ui/orchard/learning_book.gd")
const Tile := preload("res://scripts/ui/orchard/learning_tile.gd")
const Card := preload("res://scripts/ui/orchard/orchard_card.gd")
const Rooms := preload("res://scripts/ui/visit_pages.gd")
const Ink := preload("res://scripts/ui/academy/look.gd")
const SHELVES := {"math": "Numbers", "reading": "Words", "nature": "Nature", "maps": "Places", "making": "Making", "bible": "Bible stories"}
const PINS := 6
const EACH := 6
const INK := Color("462211")

var orchard: Orchard
var record: Record
var screen := "meadow"
var _shelf := "math"
var _group := 0
var _skill := ""
var _leaf := 0
var _games := 0
var _previous := "meadow"
var _mat: Control
var _scheduled := false
var _chosen := ""
var _page := 0
var _focus := ""
var _before := {}


func setup(model: Orchard, at := "") -> void:
	orchard = model
	record = Record.new(model)
	if not at.is_empty():
		_follow(at)
	_layout()


## A keepsake can name a subject, skill, story or lesson. Go to that
## picture without playing it until the child taps.
func _follow(at: String) -> void:
	var id := at
	if not orchard.map.subjects.has(id) and orchard.subject_of(id).is_empty():
		id = orchard.place_of(at)
	var subject := id if orchard.map.subjects.has(id) else orchard.subject_of(id)
	if subject not in Curriculum.SHELVES:
		return
	_shelf = Curriculum.SHELVES[subject]
	screen = "branch"
	if _shelf == "bible":
		var stories := record.stories()
		for i in stories.size():
			if at in [stories[i].activity, stories[i].book]:
				_leaf = i / EACH
				_focus = "Story%d" % (i % EACH)
				break
		return
	var groups := record.groups(_shelf)
	for g in groups.size():
		var k: int = groups[g].skills.find(id)
		if k < 0:
			continue
		_group = g
		_leaf = k / EACH
		_skill = id
		screen = "group"
		_focus = "Skill%d" % (k % EACH)
		var lessons := orchard.lessons(id)
		for i in lessons.size():
			if lessons[i].id == at:
				_games = i / EACH
				_focus = "Lesson%d" % (i % EACH)
				screen = "games"
				break
		return


func refresh(completed := false) -> void:
	if completed and screen == "branch" and _mat and not Settings.get_value("reduced_motion"):
		for item in _mat.get_children():
			var bar := item.get_node_or_null("Progress") as Ink.Bar
			if bar:
				_before[item.name] = Vector2(bar.part, bar.strong)
	_layout()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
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
	match screen:
		"meadow": leave.emit()
		"sharing": _open(_previous)
		"group":
			_focus = "Group%d" % _group
			_leaf = 0
			_open("branch")
		"games":
			_focus = "Skill%d" % (record.groups(_shelf)[_group].skills.find(_skill) % EACH)
			_open("group")
		_:
			_focus = "Keepsakes" if screen == "case" else "Shelf_" + _shelf
			_leaf = 0
			_open("meadow")


func _layout() -> void:
	if not _scheduled and orchard and is_inside_tree():
		_scheduled = true
		_build.call_deferred()


func _build() -> void:
	_scheduled = false
	if not is_inside_tree() or size.x <= 0 or size.y <= 0:
		return
	var held := get_viewport().gui_get_focus_owner()
	if _focus.is_empty() and held and _mat and _mat.is_ancestor_of(held):
		_focus = str(held.name)
	if _mat:
		remove_child(_mat)
		_mat.queue_free()
	_mat = Control.new()
	add_child(_mat)
	var tall := size.y > size.x
	var frame := Vector2(1280, 1640 if tall else 720)
	if screen not in ["sharing", "case"]:
		# Give books the extra height of a tablet. Use fixed proportions
		# only for the two full paintings with controls on the art.
		var width := 960.0 if tall else 1280.0
		frame = Vector2(width, clampf(width * size.y / size.x, 720, 1480 if tall else 1060))
	var factor := minf(size.x / frame.x, size.y / frame.y)
	_mat.size = frame
	_mat.scale = Vector2.ONE * factor
	_mat.position = (size - frame * factor) * .5
	match screen:
		"case":
			_panel(Rect2(Vector2.ZERO, frame), Color("133b36f5"))
			_case(tall)
		"sharing": _sharing(tall)
		"meadow": _cover()
		"branch":
			if _shelf == "bible":
				_stories()
			else:
				_topics()
		"group": _skills()
		"games": _lessons()
	_before.clear()
	_navigation()
	var again := _mat.get_node_or_null(_focus) as Control if not _focus.is_empty() else null
	_focus = ""
	if is_visible_in_tree():
		(again if again else _mat.get_node("Back") as Control).grab_focus()
	laid.emit()


func _navigation() -> void:
	var right := Rect2(_mat.size.x - 248, 12, 228, 81)
	var back_to := tr("Garden") if screen == "meadow" else tr("Back")
	_button("Back", back_to, Rect2(20, 12, 215, 81), back, false, "back")
	var waiting := not Milestones.waiting().is_empty()
	if screen == "meadow":
		_button("Keepsakes", tr("Keepsakes"), right, _open.bind("case"))
		right = Rect2(_mat.size.x - 288, _mat.size.y - 96, 260, 78)
		if not waiting:
			_button("Learned", tr("Scrapbook"), right, learned.emit, false, "journal")
	elif not waiting:
		if screen == "case":
			_button("Scrapbook", tr("Scrapbook"), right, scrapbook.emit)
		elif screen == "branch" and _shelf in ["math", "reading"] and Content.get_activity("five_thousand"):
			_button("Sharing", tr("Bread story"), right, _open.bind("sharing"), false, "book")
		elif screen in ["group", "games"]:
			_button("Home", tr("My book"), right, _home, false, "book")
	if waiting:
		_button("Present", tr("For you"), right, present.emit, true, "present")


func _home() -> void:
	_leaf = 0
	_focus = "Shelf_" + _shelf
	_open("meadow")


func _title(words: String) -> void:
	_label(words, Rect2(250, 10, _mat.size.x - 510, 85), 48, true)


func _grid(index: int, count: int, top: float, bottom: float) -> Rect2:
	var rows := mini(3, ceili(count / 2.0))
	var width := minf(1180, _mat.size.x - 64)
	var height := minf((_mat.size.y - top - bottom + 14) / rows, 392 if _mat.size.y > _mat.size.x else 228)
	var x := (_mat.size.x - width) * .5
	var y := top + (_mat.size.y - top - bottom - height * rows + 14) * .5
	var last := count % 2 == 1 and index == count - 1
	var col := .5 if last else float(index % 2)
	return Rect2(x + col * (width + 20) * .5, y + (index / 2) * height, (width - 20) * .5, height - 14)


func _cover() -> void:
	_title(tr("My learning book"))
	for i in SHELVES.size():
		var shelf: String = SHELVES.keys()[i]
		var tile := Tile.new()
		tile.place(_mat, "Shelf_" + shelf, _grid(i, SHELVES.size(), 119, 120), _visit.bind(shelf))
		var heard := -1
		if shelf == "bible":
			heard = record.stories().filter(func(s: Dictionary) -> bool: return s.heard).size()
		tile.chapter(tr(SHELVES[shelf]), _illustration(shelf), record.progress(record.skills(shelf)), heard)
	var w := minf(_mat.size.x - 332, 860)
	var box := Rect2((_mat.size.x - w - 268) / 2, _mat.size.y - 96, w, 78)
	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel", get_theme_stylebox("normal", "StoryButton"))
	_place(paper, box)
	for i in 2:
		var x := box.position.x + i * w / 2 + 20
		var y := box.position.y
		_picture(Icon.stamp("yes" if i == 0 else "flower"), Rect2(x - 6, y + 15, 46, 46))
		var sample := Ink.Bar.new(1.0, 1.0 - i)
		sample.custom_minimum_size.x = 0
		_place(sample, Rect2(x + 48, y + 28, 48, 22))
		_label(tr("On my own") if i == 0 else tr("Exploring"), Rect2(x + 85, y + 4, w / 2 - 105, 70), 33)


func _illustration(shelf: String) -> Texture2D:
	match shelf:
		"math": return Rooms.painting(10)
		"reading": return Book.art("memory2")
		"nature": return Book.cell("moments", 1, 3, 3)
		"maps": return Book.cell("country_views", 1, 3, 2)
		"making": return Rooms.painting(3)
	return Book.cell("moments", 5, 3, 3)


func _visit(shelf: String) -> void:
	_shelf = shelf
	_leaf = 0
	_group = 0
	_open("branch")


func _topics() -> void:
	_title(tr(SHELVES[_shelf]))
	var groups := record.groups(_shelf)
	var pick := record.suggestion(_shelf)
	var start := 118.0
	if not pick.is_empty():
		var task := Content.get_activity(pick.id)
		var tile := Tile.new()
		var margin := (_mat.size.x - _grid(0, 2, 0, 0).size.x * 2 - 20) / 2
		tile.place(_mat, "Try", Rect2(margin, 108, _mat.size.x - margin * 2, 103), practice.emit.bind(pick.id, pick.level), true)
		tile.invitation(tr(task.title), Card.picture_of(task))
		start = 225
	for i in groups.size():
		var g := groups[i]
		var tile := Tile.new()
		tile.place(_mat, "Group%d" % i, _grid(i, groups.size(), start, 24), _open_group.bind(i))
		tile.chapter(tr(g.title), Spot.picture(g.art), record.progress(g.skills))
		if _before.has(tile.name):
			tile.fill_from(_before[tile.name])


func _open_group(index: int) -> void:
	_group = index
	_leaf = 0
	_open("group")


func _skills() -> void:
	var group := record.groups(_shelf)[_group]
	_title(tr(group.title))
	var ids: Array = group.skills
	var many := mini(EACH, ids.size() - _leaf * EACH)
	for i in many:
		var id: String = ids[_leaf * EACH + i]
		var tile := Tile.new()
		tile.place(_mat, "Skill%d" % i, _grid(i, many, 118, 111), _choose_skill.bind(id))
		var art := Spot.sign_of(id)
		var text := art if not art.is_valid_identifier() else ""
		var state := record.status(id)
		var note := tr("On my own") if state == "alone" else tr("Exploring") if state == "met" else tr("New")
		var mark := "yes" if state == "alone" else "flower" if state == "met" else ""
		tile.choice(orchard.name_of(id), Spot.picture(art), note, mark, text)
	_pages(_leaf, ids.size())


func _choose_skill(id: String) -> void:
	var options := orchard.lessons(id)
	if options.size() == 1:
		practice.emit(options[0].id, options[0].level)
		return
	_skill = id
	_games = 0
	_open("games")


func _lessons() -> void:
	_title(orchard.name_of(_skill))
	var options := orchard.lessons(_skill)
	if options.is_empty():
		_hint()
		return
	var many := mini(EACH, options.size() - _games * EACH)
	for i in many:
		var lesson := options[_games * EACH + i]
		var task := Content.get_activity(lesson.id)
		var tile := Tile.new()
		tile.place(_mat, "Lesson%d" % i, _grid(i, many, 118, 111), practice.emit.bind(lesson.id, lesson.level))
		tile.choice(tr(task.title), Card.picture_of(task), tr("Play again") if lesson.done else tr("Play"), "yes" if lesson.done else "")
	_pages(_games, options.size())


func _hint() -> void:
	var directions := orchard.at_home(_skill)
	var places := orchard.met_at(_skill)
	if not places.is_empty():
		var first := places[0]
		directions = tr(first.label)
		if not str(first.place).is_empty():
			directions += "  ·  " + tr(first.place)
	if directions.is_empty():
		directions = tr("Look for this while you play in the village.")
	var w := _mat.size.x - 132
	var y := _mat.size.y / 2 - 180
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", get_theme_stylebox("normal", "StoryButton"))
	_place(box, Rect2(66, y, w, 360))
	_picture(Spot.picture(Spot.sign_of(_skill)), Rect2(_mat.size.x / 2 - 78, y + 24, 156, 156))
	var hint := Label.new()
	hint.text = directions
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 33)
	hint.add_theme_color_override("font_color", INK)
	_place(hint, Rect2(104, y + 177, w - 76, 154))
	_button("Garden", tr("Garden"), Rect2(_mat.size.x / 2 - 160, y + 392, 320, 87), leave.emit, true, "walk")


func _stories() -> void:
	_title(tr("Bible stories"))
	var rows := record.stories()
	var many := mini(EACH, rows.size() - _leaf * EACH)
	for i in many:
		var row := rows[_leaf * EACH + i]
		var story := Content.get_activity(row.activity)
		var tile := Tile.new()
		tile.place(_mat, "Story%d" % i, _grid(i, many, 118, 111), practice.emit.bind(story.id, ""))
		var under := orchard.map.cite(orchard.map.passage_of(story.id))
		tile.choice(tr(story.title), Card.picture_of(story), under, "heart" if row.heard else "")
		if row.heard:
			tile.set_meta(&"spoken", str(tile.get_meta(&"spoken")) + ". " + tr("I heard this story"))
	_pages(_leaf, rows.size())


func _pages(current: int, count: int) -> void:
	var y := _mat.size.y - 94
	var width := _mat.size.x
	var pages := ceili(count / float(EACH))
	if pages == 1:
		return
	if current > 0:
		_button("Earlier", tr("Earlier"), Rect2(36, y, 253, 80), _turn_leaf.bind(-1), false, "back")
	_label(tr("%d of %d") % [current + 1, pages], Rect2(width * .5 - 124, y, 248, 80), 34, true)
	if current + 1 < pages:
		_button("More", tr("More"), Rect2(width - 289, y, 253, 80), _turn_leaf.bind(1), true, "next")


func _turn_leaf(step: int) -> void:
	if screen == "games":
		_games += step
	else:
		_leaf += step
	AudioService.play("page")
	_layout()


func _sharing(tall: bool) -> void:
	var art := load("res://assets/orchard_painted/sharing.webp") as Texture2D
	if tall:
		for n in 2:
			var half := AtlasTexture.new()
			half.atlas = art
			half.region = Rect2(art.get_width() * n * .5, 0, art.get_width() * .5, art.get_height())
			_picture(half, Rect2(270, 100 + n * 760, 740, 740))
	else:
		_picture(art, Rect2(0, 0, 1280, 720))
	_book(tall)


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
