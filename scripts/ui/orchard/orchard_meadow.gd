extends "res://scripts/ui/orchard/orchard_ground.gd"
## The whole orchard at once: a tree for each subject on one hillside, and
## paths through the grass between the ones that lean on each other. It can all
## be seen on one screen, and a tap on a tree goes in among its branches.

const LAND := Vector2(2560, 1330)
const AT := {
	"spelling": Vector2(330, 262), "reading": Vector2(930, 230), "geography": Vector2(1560, 232), "scripture": Vector2(2190, 262),
	"writing": Vector2(400, 660), "math": Vector2(1230, 640), "science": Vector2(2080, 660),
	"music": Vector2(330, 1080), "practical": Vector2(960, 1070), "art": Vector2(1610, 1070), "nature": Vector2(2220, 1080),
}
## What each subject is known by, on the tag that hangs from its tree.
const SIGNS := {"math": "1 2 3", "reading": "book", "spelling": "letters", "writing": "letter", "nature": "butterfly", "science": "mill",
	"practical": "hammer", "geography": "map", "music": "music", "art": "paint"}
const Clues := preload("res://scripts/activity/literacy_art.gd")

var now := "" # the subject the child was last in: the bluebird sits there
var ribbons := {} # subject -> colour
var _known := {} # subject -> what is seen of it from afar


func lay(of: RefCounted, subject: String) -> void:
	super(of, subject)
	size = LAND
	custom_minimum_size = LAND
	most = 1.15
	backdrop = Paint.Art.picture("meadow")
	var spare := 0
	for each: String in orchard.subjects():
		if AT.has(each):
			places[each] = AT[each]
		else: # a subject added later stands along the edge
			places[each] = Vector2(640.0 + spare * 620.0, 860.0)
			spare += 1
		kinds[each] = "tree"
	_piece(_back, LAND / 2.0, _paths)
	for each: String in places:
		_picture(each, _tree.bind(each))


func words_of(place: String) -> Array:
	return [orchard.subject_name(place), ""]


## One subject at a time: looking into one takes a moment.
func learn(subject: String) -> void:
	_known[subject] = orchard.seen_from_afar(subject)
	renew(subject)


## Trodden paths, drawn as stones in the grass.
func _paths(on: Node2D) -> void:
	for pair: Array in orchard.paths():
		if not places.has(pair[0]) or not places.has(pair[1]):
			continue
		var a: Vector2 = places[pair[0]] + Vector2(0, 150)
		var b: Vector2 = places[pair[1]] + Vector2(0, 150)
		var rng := Paint.dice(str(pair))
		var aside := (b - a).normalized().orthogonal() * (40.0 if pair[0] < "n" else -40.0)
		var steps := int(a.distance_to(b) / 44.0)
		for n in range(2, steps - 1):
			var t := n / float(steps)
			var at := a.lerp(b, t) + aside * sin(t * PI) + Vector2(rng.randf_range(-6, 6), rng.randf_range(-5, 5))
			on.draw_set_transform(at, rng.randf_range(-0.2, 0.2), Vector2(rng.randf_range(0.9, 1.2), 0.52))
			on.draw_circle(Vector2(0, 7), 17, Color(0.24, 0.36, 0.12, 0.35), true, -1, true)
			on.draw_circle(Vector2.ZERO, 16, Color("e9dcb8") if n % 3 else Color("dccba0"), true, -1, true)
		on.draw_set_transform(Vector2.ZERO)
	var rng := Paint.dice("daisies")
	for n in 46:
		Paint.stamp(on, ["pressed_daisy", "flower_yellow", "pressed_daisy", "flower_red"][n % 4], Vector2(rng.randf_range(40, LAND.x - 40), rng.randf_range(330, LAND.y - 10)), rng.randf_range(20, 34))


func _tree(on: Node2D, subject: String) -> void:
	var at: Vector2 = places[subject]
	var known: Dictionary = _known.get(subject, {"fruit": 0, "blossom": false})
	Paint.soft(on, at + Vector2(0, 142), Vector2(330, 84), Color(0.16, 0.28, 0.08, 0.5))
	if subject == "scripture":
		_bower(on, at)
	else:
		# In fruit, in blossom or in leaf, as its branches are.
		var kind := "card_apples" if known["fruit"] > 0 else ("card_blossom" if known["blossom"] else "")
		var box := Rect2(at - Vector2(172, 190), Vector2(344, 344))
		Paint.Art.paint(on, Paint.Art.picture(kind) if not kind.is_empty() else Clues.illustration("tree"), box)
		_tag(on, at + Vector2(0, 52), subject)
	if ribbons.has(subject):
		Paint.bow(on, at + Vector2(-92, 44), 92.0, ribbons[subject])
	if subject == now:
		Paint.stamp(on, "bird", at + Vector2(118, -118), 104.0)
	Paint.grass(on, at + Vector2(0, 152), 96.0, Paint.dice(subject), 14)


func _tag(on: Node2D, at: Vector2, subject: String) -> void:
	on.draw_circle(at, 62, Color("7b4e2c"), true, -1, true)
	on.draw_circle(at, 55, Spot.PAPER, true, -1, true)
	var what: String = SIGNS.get(subject, "leaf")
	if what.is_valid_identifier():
		Paint.stamp(on, what, at, 84.0)
	else:
		var font := UiStyle.font()
		on.draw_string(font, at + Vector2(-55, font.get_ascent(42) - font.get_height(42) / 2.0), what, HORIZONTAL_ALIGNMENT_CENTER, 110, 42, Color("8a4b1f"))


func _bower(on: Node2D, at: Vector2) -> void:
	for x: float in [-130.0, 130.0]:
		on.draw_rect(Rect2(at.x + x - 14, at.y - 110, 28, 262), Paint.BARK_DARK)
		on.draw_rect(Rect2(at.x + x - 11, at.y - 110, 22, 262), Paint.BARK)
		on.draw_rect(Rect2(at.x + x - 8, at.y - 110, 5, 262), Paint.BARK_LIGHT)
	var arch := PackedVector2Array()
	for n in 21:
		arch.append(at + Vector2(0, -92) + Vector2(cos(PI + PI * n / 20.0) * 138.0, sin(PI + PI * n / 20.0) * 74.0))
	on.draw_polyline(arch, Paint.BARK_DARK, 28, true)
	on.draw_polyline(arch, Paint.BARK, 21, true)
	var rng := Paint.dice("bower")
	for n in arch.size():
		for side: float in [-1.0, 0.0, 1.0]:
			Paint.leaf(on, arch[n] + Vector2(rng.randf_range(-16, 16), side * 22.0), rng.randf_range(50, 74), rng)
		if n % 5 == 2:
			Paint.stamp(on, "grapes", arch[n] + Vector2(0, 40), 54.0)
	Paint.stamp(on, "bible", at + Vector2(0, 34), 176.0)
