extends "res://scripts/ui/orchard/orchard_ground.gd"
## The Bible in the orchard: a long arbour, the books in the Bible's order and
## their stories beside them. No fruit, no blossom and no branch: only the
## stories, and a ribbon in the ones that were opened.

const EACH := 330.0
const HIGH := [560.0, 900.0]
const FOOT := 1240.0

var _vine := PackedVector2Array()
var _under := {}


func lay(of: RefCounted, subject: String) -> void:
	super(of, subject)
	id = subject
	backdrop = Paint.Book.art("meadow")
	var x := 260.0
	# The largest words need wider papers.
	var side := 250.0 + 40.0 * clampf((UiStyle.text_scale() - 1.0) / 0.3, 0.0, 1.0)
	for book: String in orchard.books():
		_stand(book, "shelf", Vector2(x, 430), "")
		var told: Array = orchard.stories(book)
		for n in told.size():
			var at := Vector2(x + side + (n / 2) * EACH + (90.0 if n % 2 else 0.0), HIGH[n % 2])
			_stand(told[n]["activity"], "story", at, orchard.map.cite(told[n]["passage"]).get_slice(":", 0))
		x += side + ceili(told.size() / 2.0) * EACH + (90.0 if told.size() > 1 else 0.0) + 40.0
	size = Vector2(x + 40.0, FOOT + 90.0)
	custom_minimum_size = size
	for n in range(0, 61):
		var t := n / 60.0
		_vine.append(Vector2(lerpf(90.0, size.x - 90.0, t), 262.0 + sin(t * size.x / 210.0) * 26.0))
	var spans := ceili(size.x / 620.0)
	for n in spans:
		_piece(_back, Vector2((n + 0.5) * size.x / spans, 700), _frame.bind(n, spans))
	for place: String in places:
		_picture(place, _place.bind(place))


func _stand(place: String, kind: String, at: Vector2, under: String) -> void:
	places[place] = at
	kinds[place] = kind
	_under[place] = under


func words_of(place: String) -> Array:
	return [orchard.book_name(place) if kinds[place] == "shelf" else orchard.map.label(place), _under[place]]


## One stretch of the arbour: a post, its beams and the vine over it.
func _frame(on: Node2D, n: int, spans: int) -> void:
	var left := 60.0 + n * (size.x - 120.0) / spans
	var right := 60.0 + (n + 1) * (size.x - 120.0) / spans
	var rng := Paint.dice(n)
	for x: float in [left, right] if n == spans - 1 else [left]:
		on.draw_rect(Rect2(x - 16, 236, 32, FOOT - 230), Paint.BARK_DARK)
		on.draw_rect(Rect2(x - 13, 239, 26, FOOT - 236), Paint.BARK)
		on.draw_rect(Rect2(x - 9, 239, 6, FOOT - 236), Paint.BARK_LIGHT)
		Paint.grass(on, Vector2(x, FOOT + 6), 70.0, rng, 18)
	on.draw_rect(Rect2(left - 24, 247, right - left + 48, 26), Paint.BARK_DARK)
	on.draw_rect(Rect2(left - 24, 250, right - left + 48, 20), Paint.BARK)
	on.draw_rect(Rect2(left - 24, 253, right - left + 48, 5), Paint.BARK_LIGHT)
	var part := PackedVector2Array()
	for at in _vine:
		if at.x >= left - 40 and at.x <= right + 40:
			part.append(at)
	if part.size() > 1:
		on.draw_polyline(part, Paint.BARK_DARK, 13, true)
		on.draw_polyline(part, Color("6f7f3a"), 8, true)
		for k in part.size():
			for side: float in [-1.0, 1.0]:
				Paint.leaf(on, part[k] + Vector2(rng.randf_range(-26, 26), side * rng.randf_range(12, 38)), rng.randf_range(46, 70), rng)
			if k % 4 == 2:
				Paint.stamp(on, "grapes", part[k] + Vector2(0, 46), 60.0)


func _place(on: Node2D, place: String) -> void:
	if kinds[place] == "shelf":
		Paint.stamp(on, "bible", places[place], 150.0)
	else:
		Spot.paint_story(on, places[place], place, orchard.is_opened(place))
