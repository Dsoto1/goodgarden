class_name JournalPanel
extends ModalPanel
## The child's journal: one page per day with the letter received, the work
## done, and any optional real-world invitations. Nothing here is graded.

var _day := 1
var _page: VBoxContainer
var _heading: Label
var _prev: Button
var _next: Button
var _found_button: Button
## True while the journal shows "Things I've Found" instead of a day's page.
var _found := false
## Work stamped since the journal was last opened.
var _fresh: Array[Dictionary] = []

## The places on the "Things I've Found" page, in the order a child meets them.
const FOUND_PLACES := ["garden", "village", "chapel", "farmlands", "wilderness", "lake", "monastery", "coast", "mountains", "city"]
## Animals the child can pet: kind, what to call it, icon.
const FOUND_ANIMALS := [["lamb", "Lamb", "sheep"], ["sheep", "Sheep", "sheep"], ["cat", "Cat", "cat"], ["dog", "Dog", "dog"], ["cow", "Cow", "cow"], ["horse", "Horse", "hill"], ["pig", "Pig", "pig"]]
## What to call each wayside wonder, and its icon.
const FOUND_WONDERS := {"nest": ["Bird's nest", "egg"], "ladybird": ["Ladybird", "bug"], "strawberries": ["Wild strawberries", "flower"], "snail": ["Snail", "bug"], "mushrooms": ["Fairy ring", "seedling"], "butterflies": ["Butterflies", "flower"], "frog": ["Frog", "water"], "feather": ["Feather", "bird"], "robin": ["Robin", "bird"], "acorns": ["Acorns", "acorn"]}


const Story := preload("res://scripts/ui/storybook.gd")
var _illustration: TextureRect
var _scroll: ScrollContainer


func show_journal() -> void:
	open_surface()
	var book := Story.Board.new()
	book.texture = Story.art("book")
	Story.place(self, book, 0, 0, 1, 1)
	_heading = UiStyle.label("", "HeadingLabel")
	_heading.add_theme_font_size_override("font_size", mini(37, roundi(34 * UiStyle.text_scale())))
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_color", Color("134740"))
	Story.place(book, _heading, 0.106, 0.177, 0.36, 0.14)
	_illustration = TextureRect.new()
	_illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Story.place(book, _illustration, 0.098, 0.33, 0.37, 0.505)
	_prev = Story.hit(tr("Earlier"))
	_prev.pressed.connect(_turn.bind(-1))
	Story.place(book, _prev, 0, 0.81, 0.13, 0.18)
	_next = Story.hit(tr("Later"))
	_next.pressed.connect(_turn.bind(1))
	Story.place(book, _next, 0.87, 0.81, 0.13, 0.18)
	var done := Story.hit(tr("Close the journal"))
	done.pressed.connect(close)
	Story.place(book, done, 0.925, 0, 0.075, 0.14)
	_focus_button.call_deferred(done)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	Story.place(book, top, 0.525, 0.16, 0.37, 0.10)
	_found_button = UiStyle.story_button(tr("Things I've Found"), false, "lens")
	_found_button.add_theme_font_size_override("font_size", mini(32, roundi(26 * UiStyle.text_scale())))
	_found_button.pressed.connect(_toggle_found)
	top.add_child(_found_button)
	var hear := UiStyle.read_button("")
	hear.tooltip_text = tr("Hear it")
	hear.focus_mode = Control.FOCUS_NONE
	hear.pressed.connect(func() -> void: AudioService.narrate(_spoken_page(), true))
	top.add_child(hear)
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Story.place(book, _scroll, 0.532, 0.29, 0.367, 0.525)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 14)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_child(_page)
	_scroll.add_child(pad)
	_day = Days.current_day
	# Stamps pressed since the journal was last open stay golden while it is.
	for e: Dictionary in Journal.entries():
		var details: Variant = e.get("details")
		if details is Dictionary and details.get("new", false):
			details.erase("new")
			_fresh.append(e)
	_render()
	AudioService.narrate(_spoken_page())


func _turn(delta: int) -> void:
	var days := Journal.days_with_entries()
	if not days.has(Days.current_day):
		days.append(Days.current_day)
	days.sort()
	var i := clampi(days.find(_day) + delta, 0, days.size() - 1)
	_day = days[i]
	AudioService.play("page")
	_render()
	AudioService.narrate(_spoken_page())


func _toggle_found() -> void:
	_found = not _found
	_found_button.text = tr("Back to my days") if _found else tr("Things I've Found")
	AudioService.play("page")
	_render()
	AudioService.narrate(_spoken_page())


## Everything on the page, in order, for reading aloud.
func _spoken_page() -> String:
	if _found:
		var said: Array[String] = [tr("Things I've Found.")]
		for section: Array in found_sections(true):
			var names: Array[String] = []
			var wait: Array[String] = []
			for item: Array in section[1]:
				if item[2]:
					names.append(str(item[0]))
				elif item.size() > 3:
					wait.append(str(item[3]))
			said.append(str(section[0]) + ": " + (", ".join(names) if not names.is_empty() else tr("nothing yet")) + ".")
			if not wait.is_empty():
				said.append(tr("Still to mend: %s.") % ", ".join(wait))
		return " ".join(said)
	var parts: Array[String] = [_date() + "."]
	var entries := Journal.entries_for_day(_day)
	var stamps := entries.filter(func(e: Dictionary) -> bool: return e.get("kind") == "work" and e.get("details") is Dictionary and e["details"].has("stamp")).size()
	if stamps > 0:
		parts.append(tr("A stamp for the work I finished.") if stamps == 1 else tr("Stamps for the work I finished."))
	if entries.is_empty():
		parts.append(tr("This page is waiting for today's work."))
	for e in entries:
		match e["kind"]:
			"invitation":
				parts.append(_letter_heading(e) + " " + str(e["text"]))
			"work", "found":
				parts.append(str(e["text"]))
				var clue := _story_clue(e)
				if not clue.is_empty():
					parts.append(clue)
			"family":
				parts.append(tr("A little note from home.") + " " + str(e.text))
			"real_world":
				parts.append(tr("For home, with a grown-up:") + " " + str(e["text"]))
	return " ".join(parts)


## "A letter from Miss Miriam:", naming whoever wrote it.
func _letter_heading(e: Dictionary) -> String:
	var sender := str(Content.get_invitation(str(e.get("ref", ""))).get("from", "miriam"))
	return tr("A letter from %s:") % Dialogue.character_name(sender)


func _date() -> String:
	return tr("%s, week %d") % [Days.weekday_name(_day), (_day - 1) / 7 + 1]


func _picture() -> int:
	if _found:
		return 1
	var picture := 2
	for entry in Journal.entries_for_day(_day):
		if entry.kind == "family":
			picture = 2
		elif entry.kind in ["work", "found"]:
			var words := str(entry.text).to_lower()
			if "lamb" in words or "sheep" in words:
				return 1
			if "chapel" in words or "prayer" in words:
				return 3
			picture = 0
	return picture


func _render() -> void:
	_scroll.scroll_vertical = 0
	_illustration.texture = Story.art("memory%d" % _picture())
	for c in _page.get_children():
		c.queue_free()
	if _found:
		_render_found()
		return
	var child := preload("res://scripts/child_profile.gd").nickname()
	_heading.text = _date() if child.is_empty() else tr("%s’s journal\n%s") % [child, _date()]
	var days := Journal.days_with_entries()
	_prev.disabled = days.is_empty() or days[0] >= _day
	_next.disabled = _day >= Days.current_day
	var entries := Journal.entries_for_day(_day)
	if entries.is_empty():
		_page.add_child(UiStyle.label(tr("This page is waiting for today's work.")))
	_add_stamps(entries)
	var cards: GridContainer = null
	for e in entries:
		match e["kind"]:
			"invitation":
				_page.add_child(UiStyle.label(_letter_heading(e), "SmallLabel"))
				var l := UiStyle.label(preload("res://scripts/ui/greeting_words.gd").opening(e["text"]))
				l.add_theme_color_override("font_color", Color("5a4636"))
				_page.add_child(l)
			"work", "found":
				# The day's work and finds, each a postcard with a picture.
				if cards == null:
					cards = GridContainer.new()
					cards.columns = 1
					cards.add_theme_constant_override("h_separation", 18)
					cards.add_theme_constant_override("v_separation", 16)
					_page.add_child(cards)
				cards.add_child(postcard(e, true))
			"family":
				_page.add_child(preload("res://scripts/family_letters.gd").keepsake(e))
			"real_world":
				_add_real_world(e)


## The picture on a journal postcard, chosen from its words.
static func postcard_icon(e: Dictionary) -> String:
	var kind := PromptIcons.for_prompt(str(e.get("text", "")))
	if kind == "hand":
		return "wonder" if e.get("kind") == "found" else "heart"
	return kind


## One journal line as a postcard: a picture on the left, the words, and a
## little stamp. Finds are green-edged.
static func postcard(e: Dictionary, with_clue := false) -> Control:
	var found: bool = e.get("kind") == "found"
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 300 * minf(UiStyle.text_scale(), 1.25)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiStyle.card(Color("fffdf6"), 10)
	box.border_color = Color("9fbf86") if found else Color("dcc9a2")
	box.set_border_width_all(3)
	box.shadow_color = Color(0, 0, 0, 0.12)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	box.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.card(Color("e7f0dc") if found else Color("f5e8cc"), 8))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	frame.add_child(Icon.Glyph.new(postcard_icon(e), 56))
	var words := UiStyle.label(str(e["text"]), "SmallLabel")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = 150
	var clue := _story_clue(e) if with_clue else ""
	if clue.is_empty():
		row.add_child(words)
	else:
		var note := VBoxContainer.new()
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.add_child(words)
		var hint := UiStyle.label(clue, "SmallLabel")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", Color("356652"))
		note.add_child(hint)
		row.add_child(note)
	var stamp := Stamp.new(Color("6f9a52") if found else Color("c8643c"))
	stamp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(stamp)
	return card


## The stamps the day's finished work pressed onto the page, one for each
## piece, in the order it was done. One that is new since the journal was
## last opened is golden and settles in with a little press.
func _add_stamps(entries: Array[Dictionary]) -> void:
	var stamped := entries.filter(func(e: Dictionary) -> bool: return e.get("kind") == "work" and e.get("details") is Dictionary and e["details"].has("stamp"))
	if stamped.is_empty():
		return
	_page.add_child(UiStyle.label(tr("My stamps"), "SmallLabel"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	_page.add_child(flow)
	var edge := 60.0 * minf(UiStyle.text_scale(), 1.4)
	for e: Dictionary in stamped:
		var sticker := DoneSeal.Sticker.new(str(e["details"]["stamp"]), edge)
		sticker.fresh = _fresh.any(func(f: Dictionary) -> bool: return is_same(f, e))
		flow.add_child(sticker)
		if sticker.fresh:
			if not Settings.get_value("reduced_motion"):
				_press_in.call_deferred(sticker)


static func _press_in(sticker: Control) -> void:
	if not is_instance_valid(sticker) or not sticker.is_inside_tree():
		return
	sticker.pivot_offset = sticker.size / 2.0
	sticker.scale = Vector2.ONE * 1.5
	sticker.modulate.a = 0.0
	var tw := sticker.create_tween().set_parallel()
	tw.tween_property(sticker, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.25)
	tw.tween_property(sticker, "modulate:a", 1.0, 0.2).set_delay(0.25)


static func _story_clue(e: Dictionary) -> String:
	if e.get("kind") != "work":
		return ""
	return preload("res://scripts/world/story_discoveries.gd").hint(str(e.get("ref", "")))


## A small postage stamp with a scalloped edge and a heart.
class Stamp:
	extends Control
	var ink: Color

	func _init(colour: Color) -> void:
		ink = colour
		custom_minimum_size = Vector2(30, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("fffaf0"))
		for k in 6:
			var y := 3.0 + k * (size.y - 6.0) / 5.0
			draw_circle(Vector2(0, y), 2.0, Color("fffdf6"))
			draw_circle(Vector2(size.x, y), 2.0, Color("fffdf6"))
		draw_rect(r.grow(-4), ink, false, 2.0)
		Icon.draw(self, "heart", r.grow(-8))


func _add_real_world(e: Dictionary) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.card(Color("eef3e2"), 12))
	_page.add_child(box)
	var col := VBoxContainer.new()
	box.add_child(col)
	col.add_child(UiStyle.label(tr("For home, with a grown-up:"), "SmallLabel"))
	col.add_child(UiStyle.label(e["text"]))
	if Content.get_real_world(e["ref"]).get("checkable", true):
		var tried := CheckButton.new()
		tried.text = tr("We tried it")
		tried.button_pressed = e.get("tried", false)
		tried.toggled.connect(func(on: bool) -> void: Journal.mark_tried(e, on))
		col.add_child(tried)


## Each section of "Things I've Found": [title, [[name, icon, found], ...], key].
## `on_page` leaves out the places whose road hasn't opened, so the page never
## hints at somewhere the child can't go yet (the star still waits for all).
## A sign still to mend says where it stands: [..., found, where].
static func found_sections(on_page := false) -> Array:
	var places := []
	var regions := {}
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		regions[str(entry["id"])] = TranslationServer.translate(str(entry["name"]))
	for id: String in FOUND_PLACES:
		if on_page and id in Roads.PLACES and not Roads.place_open(id):
			continue
		places.append([regions.get(id, id), MapPanel.PLACE_ICONS.get(id, "road"), Discovery.is_discovered(id)])
	var animals := []
	for a: Array in FOUND_ANIMALS:
		animals.append([TranslationServer.translate(a[1]), a[2], WorldState.has_fact("animals.%s.petted_day" % a[0])])
	var wonders := []
	for w: Array in Roadside.WONDERS:
		var id := str(w[0])
		var shown: Array = FOUND_WONDERS.get(id, [id, "lens"])
		wonders.append([TranslationServer.translate(shown[0]), shown[1], WorldState.has_fact("roads.found." + id)])
	var seeds := []
	for kind: String in SeedGarden.KINDS:
		var name := TranslationServer.translate(str(SeedGarden.KINDS[kind][0])).capitalize()
		if Journal.has_entry("found", "grew_" + kind):
			name = TranslationServer.translate("%s (I grew them!)") % name
		seeds.append([name, "seedling", SeedGarden.found(kind)])
	var eggs := []
	for kind: String in HomeSurprises.EGGS:
		var egg: Array = HomeSurprises.EGGS[kind]
		eggs.append([TranslationServer.translate(str(egg[0])).capitalize(), "egg", HomeSurprises.egg_found(kind)])
	var fish := []
	for kind: String in Fishing.FISH:
		fish.append([TranslationServer.translate(str(Fishing.NAMES[kind])), "fish", Fishing.caught(kind)])
	# The farm's two signs count once its road is open.
	var signs := []
	for pen: String in PenSign.PENS:
		var about: Dictionary = PenSign.PENS[pen]
		if not about.get("farm", false) or Roads.place_open("farmlands"):
			signs.append([TranslationServer.translate(str(about["word"])).capitalize(), "sign_" + str(about["shape"]), PenSign.mended(pen), TranslationServer.translate(str(about["where"]))])
	return [
		[TranslationServer.translate("Places I've been"), places, "places"],
		[TranslationServer.translate("Animals I've petted"), animals, "animals"],
		[TranslationServer.translate("Wonders along the roads"), wonders, "wonders"],
		[TranslationServer.translate("Seeds I've found"), seeds, "seeds"],
		[TranslationServer.translate("Eggs the hens hid"), eggs, "eggs"],
		[TranslationServer.translate("Fish I've caught (and let go)"), fish, "fish"],
		[TranslationServer.translate("Signs I've mended"), signs, "signs"],
	]


## A page of everything found so far, with a "?" for what is still out there.
func _render_found() -> void:
	_heading.text = tr("Things I've Found")
	_prev.disabled = true
	_next.disabled = true
	var complete := {}
	for section: Array in found_sections():
		complete[section[2]] = (section[1] as Array).all(func(i: Array) -> bool: return i[2])
	for section: Array in found_sections(true):
		var items: Array = section[1]
		var got := items.filter(func(i: Array) -> bool: return i[2]).size()
		var title := "%s  (%d of %d)" % [section[0], got, items.size()]
		if complete[section[2]]:
			title += "  ★ " + tr("All found!")
		_page.add_child(UiStyle.label(title, "SmallLabel"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		_page.add_child(flow)
		for item: Array in items:
			flow.add_child(_found_chip(item))


func _found_chip(item: Array) -> Control:
	var have: bool = item[2]
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiStyle.card(Color("eef3e2") if have else Color("e6dfcf"), 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	if have:
		row.add_child(Icon.Glyph.new(str(item[1]), 26))
		var l := UiStyle.label(str(item[0]), "SmallLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_color_override("font_color", Color("4f6b3a"))
		row.add_child(l)
	else:
		if item.size() > 3: # no secret: this is where it waits
			var pale := Icon.Glyph.new(str(item[1]), 26)
			pale.modulate = Color(1, 1, 1, 0.4)
			row.add_child(pale)
		# Still out there: a "?" keeps the secret.
		var q := UiStyle.label("  ?  " if item.size() < 4 else str(item[3]), "SmallLabel")
		q.autowrap_mode = TextServer.AUTOWRAP_OFF
		q.add_theme_color_override("font_color", Color("a39478") if item.size() < 4 else Color("7a6848"))
		row.add_child(q)
	return chip
