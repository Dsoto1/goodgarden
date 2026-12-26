extends Button
## One place a child can tap in the orchard: a skill on its branch, a story on
## the arbour, a topic on its garland or the book itself. The page finds which
## one a finger meant (orchard_page.gd), so that a swipe can begin anywhere; as
## a button it still takes the keyboard, a gamepad and the reading voice.

const Book := preload("res://scripts/ui/storybook.gd")
const Art := preload("res://scripts/activity/activity_art.gd")
const Paint := preload("res://scripts/activity/story_paint.gd")

## What stands for a skill until it has a painting of its own: a skill's "art"
## in content/curriculum/skills wins over these.
const PICTURES := {
	"math.number.one_by_one": "egg", "math.number.read_numerals": "1 2 3", "math.number.count_out": "handled_basket",
	"math.groups.equal_groups": "bean_pod", "math.groups.skip_count": "2 4 6", "math.groups.times": "sheaf",
	"math.groups.times_facts": "star", "math.groups.fair_shares": "loaf_round", "math.groups.left_over": "pear",
	"math.fractions.parts_of_whole": "pie_slice", "math.measure.pour_to_mark": "water",
	"math.fractions.half_quarter": "honey", "math.fractions.compare": "cake",
}
const SKILL := Vector2(176, 176)
const STORY := Vector2(236, 150)
const TOPIC := Vector2(136, 136)
const LINE := 1.36
const INK := Color("3b2a1e")
const PAPER := Color("fff6df")
const WOOD := Color("7b4e2c")

var kind := "skill" # skill, story, topic, shelf
var id := ""
var title := ""
var under := ""
var look := "" # orchard_branch.gd's words, for a skill
var opened := false # a story's ribbon
var fruit: Array[String] = [] # one picture for each lesson done
var words_shown := true:
	set(value):
		words_shown = value
		queue_redraw()
var held := false:
	set(value):
		held = value
		queue_redraw()
## 0 to 1: the newest fruit as it ripens.
var ripe := 1.0:
	set(value):
		ripe = value
		queue_redraw()
var _points := 25


func setup(what: String, name_of: String, heading: String, at: Vector2, below := "") -> void:
	kind = what
	id = name_of
	title = heading
	under = below
	name = "Spot_" + name_of.replace(".", "_")
	mouse_filter = MOUSE_FILTER_IGNORE # the page takes the finger
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	size = {"skill": SKILL, "story": STORY, "topic": TOPIC, "shelf": Vector2(190, 190)}[what]
	position = at - size / 2.0
	_points = roundi(25 * minf(UiStyle.text_scale(), 1.3))
	set_meta(&"spoken", title if below.is_empty() else "%s. %s" % [title, below])


func middle() -> Vector2:
	return position + size / 2.0


## Where a finger still means this place, its words included.
func reach() -> Rect2:
	var box := Rect2(position, size)
	return box.merge(Rect2(_plate().position + position, _plate().size)) if words_shown else box


static func picture(what: String) -> Texture2D:
	var stamp := Icon.stamp(what)
	return stamp if stamp else Art.picture(what)


func _draw() -> void:
	match kind:
		"skill":
			_skill()
		"story":
			_story()
		"topic":
			_topic()
		"shelf":
			_paint(Icon.stamp("bible"), Rect2(Vector2.ZERO, size).grow(-18))
	if words_shown:
		_words()
	if held or has_focus():
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.set_border_width_all(6)
		box.border_color = Color("ffcc60") if has_focus() else Color("fff3c4")
		box.set_corner_radius_all(int(size.y / 2.0) if kind != "story" else 16)
		draw_style_box(box, Rect2(Vector2.ZERO, size).grow(6))


func _paint(what: Texture2D, box: Rect2, tint := Color.WHITE) -> void:
	if what:
		Art.paint(self, what, box, tint)


func _skill() -> void:
	var c := size / 2.0
	var ahead := look == "ahead"
	if look == "blossom":
		draw_circle(c, 96, Color(1.0, 0.93, 0.62, 0.42), true, -1, true)
	draw_circle(c, 64, Color("f7fbff") if ahead else PAPER, true, -1, true)
	draw_arc(c, 64, 0, TAU, 48, Color("a9c4d3") if ahead else Color("d6b47a"), 5, true)
	var what := str(Curriculum.open().skill(id).get("art", PICTURES.get(id, "leaf")))
	if what.is_valid_identifier():
		_paint(picture(what), Rect2(c - Vector2(42, 42), Vector2(84, 84)), Color(1, 1, 1, 0.72) if ahead else Color.WHITE)
	else:
		# Numbers are their own picture.
		var font := UiStyle.font()
		draw_string(font, Vector2(0, c.y + font.get_ascent(38) - font.get_height(38) / 2.0), what, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Color("54708a") if ahead else Color("8a4b1f"))
	if ahead:
		return
	# A wreath of oak round what bore fruit, one of blossom round what is new.
	_paint(Book.cell("leaves", 0 if look == "fruit" else 1, 2, 1), Rect2(Vector2(-6, -6), size + Vector2(12, 12)))
	for n in fruit.size():
		var turn := deg_to_rad(200.0 - 44.0 * n)
		var wide := 50.0 * (ripe if n == fruit.size() - 1 else 1.0)
		_paint(picture(fruit[n]), Rect2(c + Vector2(cos(turn), sin(turn)) * 84.0 - Vector2.ONE * wide / 2.0, Vector2.ONE * wide))


func _story() -> void:
	var frame := Rect2(Vector2.ZERO, size)
	draw_line(Vector2(34, 6), Vector2(size.x / 2.0, -40), Color("6b4a2e"), 4, true)
	draw_line(Vector2(size.x - 34, 6), Vector2(size.x / 2.0, -40), Color("6b4a2e"), 4, true)
	draw_rect(frame.grow(4), Color("4a2f1b"))
	draw_rect(frame, WOOD)
	draw_rect(frame.grow(-4), Color("a87443"))
	var inside := frame.grow(-11)
	var painting := Paint.illustration(id)
	if painting:
		# As much of the painting as the frame can show, from its middle.
		var source := painting.region
		var tall := source.size.x * inside.size.y / inside.size.x
		source.position.y += (source.size.y - tall) * 0.4
		source.size.y = tall
		draw_texture_rect_region(painting.atlas, inside, source)
	if opened:
		var x := size.x - 46.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, -4), Vector2(x + 24, -4), Vector2(x + 24, 58), Vector2(x + 12, 46), Vector2(x, 58)]), Color("a8322d"))
		draw_polyline(PackedVector2Array([Vector2(x + 3, -4), Vector2(x + 3, 50)]), Color("e0756b"), 2, true)


func _topic() -> void:
	var c := size / 2.0
	draw_circle(c, 62, WOOD, true, -1, true)
	draw_circle(c, 55, Color("f3dfae"), true, -1, true)
	_paint(picture({"seeds": "card_sprout", "sea": "boat"}.get(id, "leaf")), Rect2(c - Vector2(40, 40), Vector2(80, 80)))


# --- Words ----------------------------------------------------------------------------

## The paper its name is on, under the picture.
func _plate() -> Rect2:
	var font := UiStyle.font()
	var wide: float = {"story": size.x + 24.0 + (_points - 25) * 6.0, "shelf": 300.0}.get(kind, 230.0)
	var words := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, wide - 24, _points, -1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY)
	# Counted in lines: a run without a screen measures them taller.
	var tall := roundf(words.y / font.get_height(_points)) * _points * LINE + 10.0
	if not under.is_empty():
		tall += (_points - 4) * LINE
	var full := minf(maxf(words.x, font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, _points - 4).x) + 30.0, wide)
	return Rect2((size.x - full) / 2.0, size.y + (2.0 if kind != "skill" else -4.0), full, tall)


func _words() -> void:
	var plate := _plate()
	var font := UiStyle.font()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(PAPER, 0.94) if look != "ahead" else Color("f4f9fc", 0.86)
	box.set_corner_radius_all(12)
	box.shadow_color = Color(0.2, 0.12, 0.05, 0.22)
	box.shadow_size = 3
	draw_style_box(box, plate)
	var ink := INK if look != "ahead" else Color("40566a")
	draw_multiline_string(font, plate.position + Vector2(0, 5 + font.get_ascent(_points)), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, _points, -1, ink, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY)
	if not under.is_empty():
		draw_string(font, Vector2(plate.position.x, plate.end.y - 7 - font.get_descent(_points - 4)), under, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, _points - 4, Color(ink, 0.82))
