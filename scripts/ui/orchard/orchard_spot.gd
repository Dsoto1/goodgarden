extends Button
## One place a child can tap in the orchard: a subject's tree, a skill on its
## branch, a story or a book. It carries the words, the ring round what is
## held and the reading voice; its picture is painted on the ground beneath
## (paint_* below), so that it can be seen from afar without a button. The page
## finds which place a finger meant (orchard_page.gd), so that a swipe can begin
## anywhere; as a button this still takes the keyboard and a gamepad.

const Brush := preload("res://scripts/ui/orchard/orchard_paint.gd")
const Art := preload("res://scripts/activity/activity_art.gd")
const Stories := preload("res://scripts/activity/story_paint.gd")

## What stands for a skill until it has a painting of its own: a skill's "art"
## in content/curriculum/skills wins over these. A strand's picture stands for
## the rest of it.
const PICTURES := {
	"math.number.one_by_one": "egg", "math.number.read_numerals": "1 2 3", "math.number.count_out": "handled_basket", "math.number.count_what_you_see": "hen",
	"math.number.count_out_mixed": "basket", "math.number.count_on": "4 5 6", "math.number.difference": "5 − 3", "math.number.add_within_20": "8 + 6",
	"math.number.subtract_within_20": "12 − 4", "math.number.tens_and_ones": "24", "math.number.read_to_1000": "365", "math.number.add_two_digit": "23 + 14",
	"math.groups.equal_groups": "bean_pod", "math.groups.skip_count": "2 4 6", "math.groups.times": "sheaf",
	"math.groups.times_facts": "3 × 4", "math.groups.fair_shares": "loaf_round", "math.groups.left_over": "pear", "math.groups.divide_link": "12 ÷ 3",
	"math.fractions.parts_of_whole": "pie_slice", "math.fractions.half_quarter": "honey", "math.fractions.compare": "cake", "math.fractions.of_a_set": "plum",
	"math.measure.pour_to_mark": "water", "math.measure.balance": "sack", "math.measure.compare": "sunflower", "math.measure.how_much_taller": "leaf_maple",
	"math.shape.match": "box", "math.shape.symmetry": "butterfly", "math.pattern.repeat": "flag", "math.pattern.size_order": "ruler", "math.pattern.sort_rule": "leaf_oak", "math.time.days_and_weeks": "calendar", "math.time.clock_hours": "3:00",
	"math.time.order_of_day": "sun", "math.money.add_prices": "2 + 3", "math.data.read_chart": "plan",
	# Picture clues stay distinct even when a child cannot read a label yet.
	"reading.sounds.blend": "talk", "reading.sounds.two_letters": "sheep", "reading.words.short": "cat",
	"reading.use.picture_list": "basket", "reading.use.word_list": "journal", "reading.use.directions": "map",
	"reading.use.schedule": "calendar", "reading.stories.listen": "speaker", "reading.stories.order": "book", "reading.stories.details": "lens",
	"spelling.words.short": "hen", "spelling.words.two_letters": "fish", "spelling.words.longer_sounds": "pets",
	"writing.letters.parts": "plan", "writing.records.observe": "lens", "nature.plants.needs": "water",
	"science.living.plant_animal": "seedling", "science.food.changes": "cheese",
	"practical.making.fit": "nail", "practical.planning.spacing": "ruler", "practical.planning.tidy": "box",
	"geography.maps.arrows": "next", "geography.maps.compass": "sun", "geography.places.bible_lands": "bible",
	"geography.people.trade": "coin", "music.singing.carols": "star", "music.playing.copy": "clap", "art.design.card": "letter", "art.design.quilt": "cloth",
	"reading.sounds": "letters", "reading.words": "book", "reading.use": "letter", "reading.stories": "talk", "spelling.sounds": "letters", "spelling.words": "a b c",
	"writing.letters": "letter", "writing.records": "journal", "writing.own": "book", "writing.hand": "a b c",
	"nature.plants": "seedling", "nature.plants.pollination": "bee", "nature.plants.leaves": "leaf_oak", "nature.plants.fruit_veg": "carrot", "nature.animals": "bunny", "nature.animals.sea_life": "crab",
	"nature.animals.farm": "cow", "nature.animals.young": "duckling", "nature.animals.birds": "bird", "nature.animals.winter": "acorn", "nature.seasons": "leaf_maple", "nature.seasons.night_sky": "moon",
	"nature.seasons.weather": "sun", "nature.looking": "lens", "science.living": "worm", "science.food": "bread", "science.food.sources": "grain", "science.forces": "mill", "science.forces.balance": "bridge",
	"science.matter": "lantern", "science.matter.sound": "bells", "science.finding": "ruler", "practical.home": "home", "practical.home.bake": "bread", "practical.home.pour": "water",
	"practical.making": "hammer", "practical.making.sew": "ribbon", "practical.caring": "sheep", "practical.caring.garden": "seedling", "practical.planning": "calendar", "practical.planning.pack": "picnic",
	"geography.maps": "map", "geography.places": "mountain", "geography.people": "village", "music.singing": "music", "music.playing": "piano", "music.listening": "bells",
	"art.colour": "paint", "art.design": "teddy", "art.picture": "wonder", "art.design.border": "flag",
	"math.number": "1 2 3", "math.groups": "bean_pod", "math.fractions": "pie_slice", "math.measure": "ruler", "math.shape": "box", "math.pattern": "flag", "math.money": "coin", "math.time": "sun", "math.data": "plan",
}
const SIZES := {"skill": Vector2(176, 176), "story": Vector2(236, 150), "shelf": Vector2(190, 190), "tree": Vector2(360, 330)}
const LINE := 1.36
const INK := Color("3b2a1e")
const PAPER := Color("fff6df")
const WOOD := Color("7b4e2c")

var kind := "skill" # skill, story, shelf, tree
var id := ""
var title := ""
var under := ""
var look := ""
var words_shown := true
var held := false:
	set(value):
		held = value
		queue_redraw()


func setup(what: String, name_of: String, words: Array, at: Vector2, stands := "") -> void:
	kind = what
	id = name_of
	title = words[0]
	under = words[1]
	look = stands
	name = "Spot_" + name_of.replace(".", "_")
	mouse_filter = MOUSE_FILTER_IGNORE # the page takes the finger
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	size = SIZES[what]
	position = at - size / 2.0
	set_meta(&"spoken", title if under.is_empty() else "%s. %s" % [title, under])


func middle() -> Vector2:
	return position + size / 2.0


## What stands for a skill: its own painting, one of its own here, or its strand's.
static func sign_of(skill: String) -> String:
	return str(Curriculum.open().skill(skill).get("art", PICTURES.get(skill, PICTURES.get(skill.get_basename(), "leaf"))))


static func picture(what: String) -> Texture2D:
	return Brush.picture(what) if what.is_valid_identifier() else Brush.picture("letters")


func _draw() -> void:
	if words_shown:
		_words()
	if held or has_focus():
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.set_border_width_all(6)
		box.border_color = Color("ffcc60") if has_focus() else Color("fff3c4")
		box.set_corner_radius_all(int(size.y / 2.0) if kind != "story" else 16)
		draw_style_box(box, Rect2(Vector2.ZERO, size).grow(6))


# --- Pictures on the ground ---------------------------------------------------------------

## A skill on its branch. `fruit` is one picture for each lesson done, a few at
## most, and `ripe` (0 to 1) how far the newest of them has grown.
static func paint_skill(ci: CanvasItem, at: Vector2, skill: String, look_is: String, fruit: Array, ripe := 1.0, crosses := false) -> void:
	var ahead := look_is == "ahead"
	if look_is == "blossom":
		ci.draw_circle(at, 96, Color(1.0, 0.93, 0.62, 0.42), true, -1, true)
	ci.draw_circle(at, 64, Color("fbfdf6") if ahead else PAPER, true, -1, true)
	ci.draw_arc(at, 64, 0, TAU, 48, Color("9dbb7a") if ahead else Color("d6b47a"), 5, true)
	var what := sign_of(skill)
	if what.is_valid_identifier():
		Art.paint(ci, picture(what), Rect2(at - Vector2(42, 42), Vector2(84, 84)), Color(1, 1, 1, 0.8) if ahead else Color.WHITE)
	else:
		# Numbers are their own picture.
		var font := UiStyle.font()
		var points := 38 if what.length() < 6 else 32
		ci.draw_string(font, at + Vector2(-64, font.get_ascent(points) - font.get_height(points) / 2.0), what, HORIZONTAL_ALIGNMENT_CENTER, 128, points, Color("5b7a3c") if ahead else Color("8a4b1f"))
	if ahead:
		# Still in bud: something is coming.
		for n in 9:
			var turn := TAU * n / 9.0 - PI / 2.0
			Brush.bud(ci, at + Vector2.from_angle(turn) * 78.0, turn, 27.0 if n % 2 else 34.0)
	else:
		# A wreath of oak round what bore fruit, one of blossom round what is new.
		Art.paint(ci, Brush.Book.cell("leaves", 0 if look_is == "fruit" else 1, 2, 1), Rect2(at - Vector2(94, 94), Vector2(188, 188)))
	for n in fruit.size():
		var turn := deg_to_rad(200.0 - 44.0 * n)
		Brush.stamp(ci, fruit[n], at + Vector2.from_angle(turn) * 84.0, 50.0 * (ripe if n == fruit.size() - 1 else 1.0))
	if crosses: # it reaches into another subject's trees
		Brush.stamp(ci, "butterfly", at + Vector2(72, -74), 46.0)


static func paint_story(ci: CanvasItem, at: Vector2, story: String, opened: bool) -> void:
	var size_is: Vector2 = SIZES["story"]
	var frame := Rect2(at - size_is / 2.0, size_is)
	for side: float in [-1.0, 1.0]:
		ci.draw_line(at + Vector2(side * 84, -69), at + Vector2(0, -115), Color("6b4a2e"), 4, true)
	ci.draw_rect(frame.grow(4), Color("4a2f1b"))
	ci.draw_rect(frame, WOOD)
	ci.draw_rect(frame.grow(-4), Color("a87443"))
	var inside := frame.grow(-11)
	var painting := Stories.illustration(story)
	if painting:
		# As much of the painting as the frame can show, from its middle.
		var source := painting.region
		var tall := source.size.x * inside.size.y / inside.size.x
		source.position.y += (source.size.y - tall) * 0.4
		source.size.y = tall
		ci.draw_texture_rect_region(painting.atlas, inside, source)
	if opened:
		var top := frame.position + Vector2(size_is.x - 46.0, 0)
		ci.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -4), top + Vector2(24, -4), top + Vector2(24, 58), top + Vector2(12, 46), top + Vector2(0, 58)]), Color("a8322d"))
		ci.draw_polyline(PackedVector2Array([top + Vector2(3, -4), top + Vector2(3, 50)]), Color("e0756b"), 2, true)


# --- Words ----------------------------------------------------------------------------

static func points_of(what: String) -> int:
	return roundi((50 if what == "tree" else 25) * minf(UiStyle.text_scale(), 1.3 if what != "tree" else 1.15))


## The paper its name is on, under the picture.
static func plate(what: String, words: String, below := "") -> Rect2:
	var font := UiStyle.font()
	var points := points_of(what)
	var box: Vector2 = SIZES[what]
	var wide: float = {"story": box.x + 24.0 + (points - 25) * 6.0, "shelf": 300.0, "tree": 560.0}.get(what, 230.0)
	var needs := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide - 24, points, -1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY)
	# Counted in lines: a run without a screen measures them taller.
	var tall := roundf(needs.y / font.get_height(points)) * points * LINE + 10.0
	if not below.is_empty():
		tall += (points - 4) * LINE
	var full := minf(maxf(needs.x, font.get_string_size(below, HORIZONTAL_ALIGNMENT_LEFT, -1, points - 4).x) + 30.0, wide)
	return Rect2((box.x - full) / 2.0, box.y + float({"skill": -4.0, "tree": -14.0}.get(what, 2.0)), full, tall)


func _words() -> void:
	var on := plate(kind, title, under)
	var points := points_of(kind)
	var font := UiStyle.font()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(PAPER, 0.94) if look != "ahead" else Color("fbfdf6", 0.9)
	box.set_corner_radius_all(12 if kind != "tree" else 22)
	box.shadow_color = Color(0.2, 0.12, 0.05, 0.22)
	box.shadow_size = 3
	draw_style_box(box, on)
	var ink := INK if look != "ahead" else Color("41552f")
	draw_multiline_string(font, on.position + Vector2(0, 5 + font.get_ascent(points)), title, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, points, -1, ink, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY)
	if not under.is_empty():
		draw_string(font, Vector2(on.position.x, on.end.y - 7 - font.get_descent(points - 4)), under, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, points - 4, Color(ink, 0.82))
