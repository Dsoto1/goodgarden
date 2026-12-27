extends "res://scripts/ui/orchard/orchard_ground.gd"
## One subject of the orchard: a tree for each strand of it, side by side. A
## place stands above everything it grows from, and boughs and garlands show
## what leads to what. Where things stand is worked out from the curriculum map,
## so a skill that is added to it finds its own place.

const TRUNK := 300.0 # from the grass to the first place
const TOP := 250.0
const GRASS := 110.0
const APART := 256.0 # between the two sides of a tree
const ROOM := 540.0 # for each tree
## Fruit for each subject.
const FRUITS := {"math": "apple", "reading": "pear", "spelling": "plum", "writing": "grapes", "nature": "strawberry", "science": "apple",
	"practical": "pear", "geography": "plum", "music": "grapes", "art": "strawberry"}
const RIBBON := Color("c8452f")

var trees: Array[Dictionary] = [] # as orchard.trees(), with "foot"
var ripe := {} # skill -> 0 to 1, while its newest fruit grows
var ribbons := {} # skill -> colour: a whole unit was finished here
var _signs: Array[Node2D] = []
var _sign_points := 30


func lay(of: RefCounted, subject: String) -> void:
	super(of, subject)
	id = subject
	backdrop = Paint.Book.art("meadow")
	var step := 172.0 * lerpf(1.0, 1.16, clampf((UiStyle.text_scale() - 1.0) / 0.3, 0.0, 1.0))
	# The tallest stands in the middle, and the rest on either side of it.
	var by_size: Array = orchard.trees(subject)
	by_size.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["skills"].size() > b["skills"].size() if a["skills"].size() != b["skills"].size() else a["id"] < b["id"])
	for n in by_size.size():
		if n % 2:
			trees.push_front(by_size[n])
		else:
			trees.append(by_size[n])
	var tallest: int = by_size[0]["skills"].size()
	size = Vector2(trees.size() * ROOM + 200.0, TOP + maxi(tallest - 1, 2) * step + TRUNK + GRASS)
	custom_minimum_size = size
	for n in trees.size():
		var tree := trees[n]
		var foot := Vector2(100.0 + (n + 0.5) * ROOM, size.y - GRASS - (18.0 if n % 2 else 0.0))
		tree["foot"] = foot
		var alone: bool = tree["skills"].size() == 1
		for k: int in tree["skills"].size():
			var skill: String = tree["skills"][k]
			var side := 0.0 if alone else (APART / 2.0 if (k + n) % 2 else -APART / 2.0)
			places[skill] = foot + Vector2(side, -TRUNK - k * step)
			kinds[skill] = "skill"
	_paint_all()


func _paint_all() -> void:
	for tree in trees:
		var foot: Vector2 = tree["foot"]
		for skill: String in tree["skills"]:
			_piece(_back, places[skill], func(on: Node2D) -> void: Paint.crown(on, places[skill], _far(skill), Paint.dice(skill)))
			var before: Array = orchard.map.before(skill).filter(func(first: String) -> bool: return first in tree["skills"])
			if before.is_empty():
				var main: bool = skill == tree["skills"][0]
				_piece(_wood, places[skill], func(on: Node2D) -> void:
					Paint.bough(on, foot, places[skill], 96.0 if main else 56.0, 52.0 if main else 26.0, 0.0, true, Paint.dice(skill)))
			for first: String in before:
				_piece(_wood, places[skill], func(on: Node2D) -> void:
					Paint.bough(on, places[first], places[skill], 46.0, 28.0, _far(skill), false, Paint.dice(first + skill)))
			_picture(skill, _place.bind(skill))
		if tree["buds"] > 0:
			_piece(_wood, places[tree["skills"].back()], _twigs.bind(tree))
		_left.append([foot, func() -> void:
			var item := Node2D.new()
			item.draw.connect(func() -> void:
				Paint.grass(item, foot, 170.0, Paint.dice(tree["id"]))
				Paint.name_board(item, foot + Vector2(0, -34), tree["label"], _sign_points, ROOM - 30.0))
			_front.add_child(item)
			_signs.append(item)])
	# From one tree to another: a thin garland, where one really helps the other.
	for pair: Array in orchard.boughs(id):
		if pair[0].get_basename() != pair[1].get_basename():
			_piece(_wood, places[pair[1]], func(on: Node2D) -> void:
				Paint.garland(on, Paint.swag(places[pair[0]], places[pair[1]]), Color("7c9a3f"), "flower_yellow", 88.0, 4.0))


func _far(skill: String) -> float:
	return Paint.FAR if orchard.look(skill) == "ahead" else 0.0


## Work nobody has built yet is only a few twigs in bud at the very top.
func _twigs(on: Node2D, tree: Dictionary) -> void:
	var from: Vector2 = places[tree["skills"].back()]
	var rng := Paint.dice(tree["id"] + "buds")
	for n: int in mini(tree["buds"], 3):
		var way := -PI / 2.0 + (n - (mini(tree["buds"], 3) - 1) / 2.0) * 0.7 + rng.randf_range(-0.1, 0.1)
		var tip := from + Vector2.from_angle(way) * rng.randf_range(185, 215)
		var line := Paint.curve(from, tip)
		on.draw_polyline(line, Paint.BARK_DARK, 13.0, true)
		on.draw_polyline(line, Paint.BARK, 8.0, true)
		for k in range(8, 16, 2):
			Paint.leaf(on, line[k] + Vector2(rng.randf_range(-14, 14), rng.randf_range(-10, 10)), rng.randf_range(34, 46), rng)
		Paint.bud(on, tip, way, 46.0)
		Paint.bud(on, line[11], way + 0.8, 32.0)


func _place(on: Node2D, skill: String) -> void:
	var at: Vector2 = places[skill]
	var rng := Paint.dice(skill + "sprig")
	for n in 10:
		var turn := TAU * n / 10.0 + rng.randf_range(-0.2, 0.2)
		Paint.leaf(on, at + Vector2.from_angle(turn) * rng.randf_range(80, 98), rng.randf_range(48, 62), rng, _far(skill), turn)
	Spot.paint_skill(on, at, skill, look_of(skill), fruit_on(skill), ripe.get(skill, 1.0), not orchard.crosses(skill).is_empty())
	if ribbons.has(skill):
		Paint.bow(on, at + Vector2(-70, -66), 64.0, ribbons[skill])


func words_of(place: String) -> Array:
	return [orchard.name_of(place), ""]


func look_of(place: String) -> String:
	return orchard.look(place)


## One picture for each lesson done, five at the most: enough to see that it
## bears fruit, too few to count against anyone.
func fruit_on(skill: String) -> Array:
	var out := []
	for lesson in orchard.done(skill).slice(0, 5):
		out.append(fruit_of(id))
	return out


static func fruit_of(subject: String) -> String:
	return FRUITS.get(subject, "apple")


func ripen(skill: String, how_far: float) -> void:
	ripe[skill] = how_far
	renew(skill)


## Signs keep their size on the screen when the whole ground is looked at.
func seen_at(zoom: float) -> void:
	var points := clampi(roundi(24.0 / zoom), 30, 80)
	if absi(points - _sign_points) > 3 or (points == 30 and _sign_points != 30):
		_sign_points = points
		for item in _signs:
			item.queue_redraw()
