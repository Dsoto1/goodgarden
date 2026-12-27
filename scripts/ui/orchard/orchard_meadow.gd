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
const Portraits := preload("res://scripts/ui/orchard/orchard_portraits.gd")

var _trees := {} # keep the sheet alive while the map is open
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
		_trees[each] = Portraits.tree(each)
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
	on.draw_texture_rect(_trees[subject], Rect2(at - Vector2(160, 173), Vector2(320, 320)), false)
	# Progress hangs on the edge of the crown. Keep the clue at the trunk visible.
	if subject != "scripture":
		if known["fruit"] > 0 or known["blossom"]:
			var tag := at + Vector2(-136, -52)
			on.draw_circle(tag, 52, Color("955720"), true, -1, true)
			on.draw_circle(tag, 46, Spot.PAPER, true, -1, true)
			Paint.stamp(on, "apple" if known["fruit"] > 0 else "flower", tag, 74.0)
		if ribbons.has(subject):
			Paint.bow(on, at + Vector2(-127, 63), 98.0, ribbons[subject])
	if subject == now:
		Paint.stamp(on, "bird", at + Vector2(145, -112), 121.0)
