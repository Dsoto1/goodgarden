class_name DoneSeal
extends Control
## A warm, clear sign that a piece of work is finished. A small card names
## what the child did ("Your beans are planted!"), shows the stamp the work
## leaves on today's journal page, and says gently what comes next on the
## day's letter. A cheerful little chime and a puff of petals greet it.
##
## It acknowledges the work rather than rewarding it: no stars, no score,
## no praise for the child's cleverness, only the work named. It is only
## shown for practical work, never after a story in the Chapel or a prayer.
##
## It never asks for a press. It fades by itself, sooner after any tap, key
## or button, and steps out of the way of words the child needs (the
## letter's note, a caption, the button to use something). With "Less
## motion" it simply appears and fades: no petals and no bounce.

## How long the card stays when nothing is being read aloud.
const SHOW_SECONDS := 4.6
## Never longer than this, even while a long line is being read.
const MAX_SECONDS := 9.0
const FADE_IN := 0.3
const FADE_OUT := 0.45
const PETALS := [Color("f4a6b8"), Color("fbe3ea"), Color("f6d36b"), Color("bcd9a2"), Color("ffffff")]

var title := ""
## What the child did, in a sentence ("Your beans are planted!").
var achievement := ""
## The next job on today's letter: {"text", "icon", "day_done"?}, or empty.
var next := {}
## The picture on the stamp this work left in the journal.
var stamp := "heart"
var in_journal := true

var _t := 0.0
var _leaving := -1.0
var _calm := false
var _card: PanelContainer
var _sticker: Sticker
## Where the card is settling (it glides there with motion on).
var _want := Vector2.ZERO


## `practised`: the lesson, when nothing in the village was done. The card names
## it and claims no work, no next job and no page in the journal.
static func show_for(parent: Control, work_title: String, practised: ActivityDefinition = null) -> DoneSeal:
	var seal := DoneSeal.new()
	seal.title = work_title
	seal.in_journal = practised == null
	var def := ActivityRunner.last_completed if practised == null else null
	if practised:
		seal.stamp = stamp_icon(practised)
	if def != null and TranslationServer.translate(def.title) == work_title:
		seal.achievement = achievement_for(def)
		seal.stamp = stamp_icon(def)
	if seal.achievement.is_empty():
		seal.achievement = TranslationServer.translate("You finished %s.") % work_title
	if practised == null:
		seal.next = next_job()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(seal)
	return seal


# --- Words -----------------------------------------------------------------

## The sentence that names what the child did. An activity may say it in its
## own "achievement" line; otherwise the first sentence of its journal line
## is told back to the child ("I planted a row of beans" becomes "You
## planted a row of beans!").
static func achievement_for(def: ActivityDefinition) -> String:
	if def == null:
		return ""
	if not def.achievement.is_empty():
		return TranslationServer.translate(def.achievement)
	var first := first_sentence(TranslationServer.translate(def.journal_line))
	if first.is_empty():
		return TranslationServer.translate("You finished %s.") % TranslationServer.translate(def.title)
	if first.ends_with("."):
		first = first.left(-1) + "!"
	return to_you(first)


## Titles before a name end in a full stop that does not end the sentence.
const _TITLES := ["Mr", "Mrs", "Ms", "Dr", "St"]


static func first_sentence(text: String) -> String:
	text = text.strip_edges()
	for i in text.length():
		if text[i] in [".", "!", "?"] and (i == text.length() - 1 or text[i + 1] == " "):
			var words := text.left(i).split(" ")
			if text[i] == "." and words.size() > 0 and words[words.size() - 1] in _TITLES:
				continue
			return text.left(i + 1)
	return text


## "I", "me" and "my" in the child's journal voice, said back to the child.
static func to_you(text: String) -> String:
	var swap := {
		"I am": "you are", "I was": "you were", "I'm": "you're", "I’m": "you’re",
		"I've": "you've", "I’ve": "you’ve", "I'd": "you'd", "I’d": "you’d",
		"I'll": "you'll", "I’ll": "you’ll", "I": "you", "me": "you", "my": "your",
		"My": "your", "mine": "yours", "myself": "yourself",
	}
	var re := RegEx.create_from_string("(?<![\\w’'])(I am|I was|I[’']m|I[’']ve|I[’']d|I[’']ll|I|me|my|My|mine|myself)(?![\\w’'])")
	var out := ""
	var at := 0
	for m in re.search_all(text):
		out += text.substr(at, m.get_start() - at) + str(swap.get(m.get_string(), m.get_string()))
		at = m.get_end()
	out += text.substr(at)
	return out.left(1).to_upper() + out.substr(1) if not out.is_empty() else out


## What comes next on today's letter, or that the day's work is done.
## Empty on a free day, or before the letter has been read.
static func next_job() -> Dictionary:
	var list := TodaysWork.today()
	if list.is_empty():
		return {}
	var job := TodaysWork.next_in(list)
	if job.is_empty():
		return {"text": TranslationServer.translate("Today's work is done — time to play!"), "icon": "sun", "day_done": true}
	var words := TranslationServer.translate(str(job["text"]))
	if not str(job.get("where", "")).is_empty():
		words += ", " + TranslationServer.translate(str(job["where"]))
	return {"text": TranslationServer.translate("Next: %s") % words, "icon": str(job.get("icon", "seedling"))}


## The picture on the work's journal stamp: the letter's own picture for it
## when it was one of today's jobs, otherwise one chosen from its words.
static func stamp_icon(def: ActivityDefinition) -> String:
	# A job is this work when it names the activity, or waits for a fact
	# the work writes (setting the table writes "home.table_set_day").
	var writes := {}
	for effect: Dictionary in def.world_effects:
		writes[str(effect.get("fact", ""))] = true
	for job: Dictionary in TodaysWork.letter().get("tasks", []):
		var same := str(job.get("activity", "")) == def.id
		for condition: Dictionary in job.get("done_when", []):
			same = same or writes.has(str(condition.get("fact", "")))
		if same and job.has("icon"):
			return str(job["icon"])
	var kind := PromptIcons.for_prompt(def.journal_line if not def.journal_line.is_empty() else def.title)
	return "heart" if kind == "hand" else kind


## Everything the card says, for reading aloud. The day's end is said by
## the HUD a moment later, so it is not read twice.
func spoken() -> String:
	var words := achievement
	if not next.is_empty() and not next.get("day_done", false):
		words += " " + str(next["text"])
	return words


# --- The card ----------------------------------------------------------------

func _ready() -> void:
	add_to_group("celebration")
	_calm = Settings.get_value("reduced_motion")
	_fit_screen()
	_build()
	modulate.a = 0.0
	AudioService.play("celebrate")
	AudioService.narrate(spoken())
	_place.call_deferred(true)
	if not _calm:
		_greet.call_deferred()


func _fit_screen() -> void:
	# The overlay layer it sits in may have no size of its own.
	position = Vector2.ZERO
	size = get_viewport_rect().size


func _build() -> void:
	var s := UiStyle.text_scale()
	var screen := get_viewport_rect().size
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.card(Color("fffaf0"), 18)
	box.border_color = Color("8db66f")
	box.set_border_width_all(3)
	box.shadow_color = Color(0, 0, 0, 0.18)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 4)
	box.set_content_margin_all(14)
	box.content_margin_left = 16
	box.content_margin_right = 22
	_card.add_theme_stylebox_override("panel", box)
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	var edge := clampf(84.0 * s, 84.0, 120.0)
	_sticker = Sticker.new(stamp, edge, true)
	_sticker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_sticker)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var width := clampf(640.0 * minf(s, 1.3), 420.0, screen.x - 32.0)
	var text_width := width - edge - 16 - 38
	var line := UiStyle.label(achievement, "PromptLabel")
	line.add_theme_color_override("font_color", Color("3f5a2c"))
	line.custom_minimum_size.x = text_width
	words.add_child(line)
	if not next.is_empty():
		words.add_child(_small_row(str(next["icon"]), str(next["text"]), Color("5a4636"), text_width, s))
	if in_journal:
		words.add_child(_small_row("book", tr("A new stamp is on today's journal page."), Color("7a6a55"), text_width, s))


func _small_row(icon: String, text: String, colour: Color, width: float, s: float) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Icon.Glyph.new(icon, 28.0 * s)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(pic)
	var l := UiStyle.label(text, "SmallLabel")
	l.add_theme_color_override("font_color", colour)
	l.custom_minimum_size.x = width - 28.0 * s - 8
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(l)
	return r


## Centred low on the screen, above the corner buttons, and lifted clear of
## anything with words the HUD is showing.
func _place(snap := false) -> void:
	if not is_instance_valid(_card):
		return
	_fit_screen()
	_card.reset_size()
	var screen := size
	var want := Vector2((screen.x - _card.size.x) / 2.0, screen.y - 118.0 - _card.size.y)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("text_rects"):
		for r: Rect2 in hud.text_rects():
			var mine := Rect2(want, _card.size)
			if mine.intersects(r) and r.position.y > screen.y * 0.4:
				want.y = r.position.y - 12.0 - _card.size.y
	want.y = maxf(16.0, want.y)
	_want = want
	if snap or _calm:
		_card.position = want
	else:
		_card.position = _card.position.lerp(want, 0.2)


## The motion version: the card rises a little as it appears, the stamp
## presses on, and petals puff out around it.
func _greet() -> void:
	if not is_instance_valid(_card):
		return
	var rest := _card.position
	_card.position = rest + Vector2(0, 18)
	_sticker.pivot_offset = _sticker.size / 2.0
	_sticker.scale = Vector2.ONE * 0.55
	var tw := create_tween().set_parallel()
	tw.tween_property(_sticker, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1)
	var centre := _sticker.get_global_rect().get_center() - global_position + Vector2(0, -18)
	_petals(centre)


func _petals(at: Vector2) -> void:
	for k in PETALS.size():
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.85
		p.amount = 7
		p.lifetime = 1.7
		p.position = at
		p.direction = Vector2(0, -1)
		p.spread = 180.0
		p.initial_velocity_min = 70.0
		p.initial_velocity_max = 170.0
		p.gravity = Vector2(0, 120)
		p.damping_min = 20.0
		p.damping_max = 50.0
		p.angular_velocity_min = -220.0
		p.angular_velocity_max = 220.0
		p.scale_amount_min = 1.1
		p.scale_amount_max = 1.9
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.7, Color(1, 1, 1, 0.9))
		p.color_ramp = fade
		p.color = PETALS[k]
		p.texture = _petal(k == PETALS.size() - 1)
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


static var _petal_cache := {}


## A soft petal (or, for the white ones, a little four-point sparkle).
static func _petal(sparkle: bool) -> Texture2D:
	if _petal_cache.has(sparkle):
		return _petal_cache[sparkle]
	var n := 14
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n - 1, n - 1) / 2.0
	for y in n:
		for x in n:
			var d := Vector2(x, y) - c
			var a := 0.0
			if sparkle:
				a = clampf(1.0 - (absf(d.x) * absf(d.y)) / 3.0 - d.length() / 7.5, 0.0, 1.0)
			else:
				# An oval leaning a little, brighter in the middle.
				var q := d.rotated(0.6)
				a = clampf(1.4 - Vector2(q.x / 6.5, q.y / 3.6).length(), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_petal_cache[sparkle] = tex
	return tex


func _process(delta: float) -> void:
	_t += delta
	if _leaving < 0.0:
		modulate.a = minf(1.0, _t / FADE_IN)
		var hold := _t < SHOW_SECONDS or (AudioService.is_speaking() and _t < MAX_SECONDS)
		_place()
		if not hold or _crowded():
			leave()
	else:
		_leaving += delta
		modulate.a = minf(modulate.a, 1.0 - _leaving / FADE_OUT)
		if _leaving >= FADE_OUT:
			queue_free()


## Something else now needs the screen: a conversation, a new piece of
## work, a menu or a caption at the same height.
func _crowded() -> bool:
	if _t > 0.5 and GameState.mode() in [GameState.Mode.DIALOGUE, GameState.Mode.ACTIVITY, GameState.Mode.REFLECTION, GameState.Mode.MENU]:
		return true
	var hud := get_tree().get_first_node_in_group("hud")
	if is_instance_valid(_card) and hud and hud.has_method("text_rects"):
		var mine := Rect2(global_position + _want, _card.size)
		for r: Rect2 in hud.text_rects():
			if mine.intersects(r):
				return true
	return false


## Starts the fade. Any tap, key or button does this, and the press still
## goes on to do whatever it does in the world: the card never costs a click.
func leave() -> void:
	if _leaving < 0.0:
		_leaving = 0.0


func is_leaving() -> bool:
	return _leaving >= 0.0


func _input(event: InputEvent) -> void:
	if _t < 0.4 or event.is_echo():
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		leave()


## A round stamp with a scalloped edge and the work's picture, as it is
## pressed onto the journal page. `tick` adds a small green tick.
class Sticker:
	extends Control
	var kind: String
	var tick: bool
	var fresh := false

	func _init(icon_kind: String, edge := 64.0, with_tick := false) -> void:
		kind = icon_kind
		tick = with_tick
		custom_minimum_size = Vector2(edge, edge)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := minf(size.x, size.y) / 2.0
		var c := size / 2.0
		if tick or fresh:
			# A pair of folded grosgrain tails, sewn into the stamp.
			for side: float in [-1., 1.]:
				draw_set_transform(c, -side * .48, Vector2.ONE * r)
				draw_colored_polygon(PackedVector2Array([Vector2(-.24,.33), Vector2(.24,.33),
					Vector2(.24,1.03), Vector2(0,.9), Vector2(-.24,1.03)]), Color("af4232") if fresh else Color("226055"))
				draw_line(Vector2(.17,.5), Vector2(.17,.93), Color("ffdc86"), .045)
				draw_line(Vector2(-.17,.5), Vector2(-.17,.93), Color("ffdc86"), .045)
			draw_set_transform(Vector2.ZERO)
			r *= .85
			c.y -= r * .145
		var bumps := 18
		var edge := PackedVector2Array()
		for i in bumps * 6:
			var a := TAU * i / (bumps * 6.0)
			var wave := 0.5 + 0.5 * cos(a * bumps)
			edge.append(c + Vector2.from_angle(a) * r * (0.9 + 0.1 * wave))
		draw_colored_polygon(edge, Color("fffdf6"))
		draw_polyline(edge + PackedVector2Array([edge[0]]), Color("d9c8a4"), 1.5, true)
		draw_circle(c, r * 0.8, Color("e9f2dd") if not fresh else Color("fdf0c8"))
		draw_arc(c, r * 0.8, 0, TAU, 48, Color("d29b2c") if fresh else Color("6f9a52"), maxf(2.0, r * (0.09 if fresh else 0.06)), true)
		draw_arc(c, r * 0.68, 0, TAU, 48, Color("6f9a5266"), 1.5, true)
		var pic := r * 0.92
		Icon.draw(self, kind, Rect2(c - Vector2(pic, pic) / 2.0, Vector2(pic, pic)))
		if tick:
			var t := c + Vector2(r * 0.62, r * 0.62)
			var tr_ := r * 0.3
			draw_circle(t, tr_ + 2.0, Color.WHITE)
			draw_circle(t, tr_, Color("5b8f45"))
			var mark := PackedVector2Array([t + Vector2(-0.45, 0.02) * tr_, t + Vector2(-0.12, 0.36) * tr_, t + Vector2(0.48, -0.32) * tr_])
			draw_polyline(mark, Color.WHITE, maxf(2.0, tr_ * 0.24), true)
