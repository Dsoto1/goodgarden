class_name BedtimePanel
extends Control
## Bedtime: the night sky over the valley (a moon and twinkling stars), the
## lullaby, and a short prayer to say together before sleep. The prayer
## gives thanks for a few things from the child's own day: the eggs from
## the hens, the fish in the river, playing with friends. Saying "Amen"
## (or tapping it) ends the day. Nothing is recorded: like quiet time in the
## chapel, it is the child's own. A grown-up can turn it off in the
## grown-ups' panel.

signal finished

## What to give thanks for, by what happened today (first ones first).
const THANKS := [
	["play.hide_seek_day", "hide-and-seek with my friends"],
	["play.skipped_day", "skipping stones with Pip"],
	["fish", "the fish in the river"],
	["gift", "friends to give flowers to"],
	["garden", "the seeds growing in my garden"],
	["home.eggs_day", "the eggs from the hens"],
	["animals.lamb.petted_day", "the soft little lambs"],
	["animals.dog.petted_day", "the little dog"],
	["animals.cat.petted_day", "the purring cat"],
	["home.hens_fed_day", "the hens"],
	["home.table_set_day", "our supper"],
	["home.poured_day", "cool water to drink"],
	["rain", "the rain that waters the garden"],
]

var _card: PanelContainer
var _sky: NightSky


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameState.push_mode(GameState.Mode.REFLECTION)
	_sky = NightSky.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sky)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card = PanelContainer.new()
	var box := UiStyle.card(Color(0.1, 0.12, 0.24, 0.78), 22)
	box.content_margin_left = 34
	box.content_margin_right = 34
	box.content_margin_top = 22
	box.content_margin_bottom = 22
	_card.add_theme_stylebox_override("panel", box)
	# Wider on a wide screen, so the lines wrap less.
	_card.custom_minimum_size.x = clampf(get_viewport_rect().size.x * 0.5, 560.0, 760.0)
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_card.add_child(col)
	var title := UiStyle.label(tr("Bedtime prayer"), "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("ffe7a3"))
	col.add_child(title)
	# The prayer's lines scroll if a short screen (a phone on its side) can't
	# hold them all, so "Amen" always stays in view.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 8)
	scroll.add_child(lines)
	for line in prayer():
		var l := UiStyle.label(line)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Color("f4efe2"))
		lines.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(func() -> void: AudioService.narrate(" ".join(prayer()), true))
	row.add_child(hear)
	var amen := UiStyle.button(tr("Amen"), true, "heart")
	amen.pressed.connect(_amen)
	row.add_child(amen)
	amen.call_deferred("grab_focus")
	_fit_lines.call_deferred(scroll, lines, title, row)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
	AudioService.narrate(" ".join(prayer()))


func _fit_lines(scroll: ScrollContainer, lines: Control, title: Control, row: Control) -> void:
	# Wrapped lines report their real height only once laid out at their width.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.y - 24.0 - 44.0 - 16.0 - title.get_combined_minimum_size().y - row.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = maxf(minf(lines.get_combined_minimum_size().y, room), 80.0)


func _amen() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func() -> void:
		GameState.pop_mode(GameState.Mode.REFLECTION)
		finished.emit()
		queue_free())


## Tonight's prayer, a line at a time.
static func prayer() -> Array[String]:
	var tr_ := func(s: String) -> String: return TranslationServer.translate(s)
	var lines: Array[String] = [tr_.call("Dear God,")]
	if Days.is_sunday():
		lines.append(tr_.call("thank you for this Sunday, a day of rest."))
	else:
		lines.append(tr_.call("thank you for today."))
	var things := thanks_for_today()
	if things.size() == 1:
		lines.append(tr_.call("Thank you for %s.") % things[0])
	elif things.size() > 1:
		# "for" before each one, so a thing with commas in it doesn't run
		# into the next when the prayer is read aloud.
		lines.append(tr_.call("Thank you for %s, and for %s.") % [", for ".join(things.slice(0, things.size() - 1)), things[things.size() - 1]])
	lines.append(tr_.call("Please bless %s and everyone in the valley,") % _someone_to_bless())
	lines.append(tr_.call("and help me to be kind tomorrow."))
	lines.append(tr_.call("Keep us all safe tonight."))
	lines.append(tr_.call("Amen."))
	return lines


## Up to three things from today to give thanks for (the sunshine or my
## home on a quiet day).
static func thanks_for_today() -> Array[String]:
	var today := Days.current_day
	var out: Array[String] = []
	for t: Array in THANKS:
		var key := str(t[0])
		var happened := false
		match key:
			"fish":
				for kind: String in Fishing.FISH:
					if int(WorldState.get_fact("fish." + kind, -1)) == today and kind != "boot":
						happened = true
			"gift":
				for e: Dictionary in Journal.entries_for_day(today):
					if str(e.get("ref", "")).begins_with("gift_"):
						happened = true
			"garden":
				for k in SeedGarden.PLOTS.size():
					if int(WorldState.get_fact("garden.plot%d.watered_day" % k, -1)) == today:
						happened = true
			"rain":
				happened = Days.raining()
			_:
				happened = int(WorldState.get_fact(key, -1)) == today
		if happened:
			out.append(TranslationServer.translate(str(t[1])))
		if out.size() == 3:
			break
	if out.is_empty():
		out.append(TranslationServer.translate("Christmas" if Christmas.on() else "my home" if Days.raining() else "the sunshine"))
	return out


## Whoever wrote today's letter, or Miss Miriam.
static func _someone_to_bless() -> String:
	var letter := str(Days.definition().get("invitation", ""))
	var from := "miriam"
	if not letter.is_empty():
		from = str(Content.get_invitation(letter).get("from", "miriam"))
	return Dialogue.character_name(from)


## A deep blue sky with a crescent moon, twinkling stars and the dark line
## of the hills.
class NightSky:
	extends Control
	var _stars: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		for i in 90:
			_stars.append([Vector2(rng.randf(), rng.randf() * 0.75), rng.randf_range(1.0, 2.6), rng.randf() * TAU])

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var top := Color("0d1433")
		var bottom := Color("2b3566")
		var steps := 24
		for i in steps:
			var f := float(i) / steps
			draw_rect(Rect2(0, size.y * f, size.x, size.y / steps + 1.0), top.lerp(bottom, f))
		var t := Time.get_ticks_msec() * 0.001
		var reduced: bool = Settings.get_value("reduced_motion")
		for s: Array in _stars:
			var twinkle := 1.0 if reduced else 0.6 + 0.4 * sin(t * 1.7 + float(s[2]))
			draw_circle(Vector2(s[0].x * size.x, s[0].y * size.y), float(s[1]), Color(1.0, 0.97, 0.85, twinkle))
		var moon := Vector2(size.x * 0.82, size.y * 0.18)
		var r := minf(size.x, size.y) * 0.07
		draw_circle(moon, r * 1.6, Color(1.0, 0.95, 0.7, 0.08))
		draw_circle(moon, r, Color("fff1b8"))
		draw_circle(moon + Vector2(r * 0.42, -r * 0.18), r * 0.86, top.lerp(bottom, moon.y / size.y))
		# The hills, and the cottage with a lit window.
		var hills := PackedVector2Array([Vector2(0, size.y)])
		for i in 13:
			var x := size.x * i / 12.0
			hills.append(Vector2(x, size.y * (0.86 - 0.05 * sin(i * 1.3) - 0.03 * cos(i * 2.1))))
		hills.append(Vector2(size.x, size.y))
		draw_colored_polygon(hills, Color("141a30"))
		var house := Vector2(size.x * 0.16, size.y * 0.84)
		var w := size.x * 0.06
		draw_rect(Rect2(house - Vector2(w / 2.0, w * 0.6), Vector2(w, w * 0.6)), Color("0b0f20"))
		draw_colored_polygon(PackedVector2Array([house - Vector2(w * 0.62, w * 0.6), house + Vector2(0, -w * 1.05), house + Vector2(w * 0.62, -w * 0.6)]), Color("0b0f20"))
		draw_rect(Rect2(house + Vector2(-w * 0.12, -w * 0.42), Vector2(w * 0.22, w * 0.2)), Color("ffd477"))
