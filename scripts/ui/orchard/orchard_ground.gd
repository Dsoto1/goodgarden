extends Control
## A piece of ground in the orchard that a finger can move about on: all the
## subjects' trees (orchard_meadow.gd), one subject's (orchard_grove.gd) or the
## arbour for the Bible (orchard_arbour.gd).
##
## It is painted in small pieces, the nearest first, a few in each frame, and
## a piece out of sight costs nothing to show. Buttons are only there for the
## places in sight (`tend`), however many there are.

const Paint := preload("res://scripts/ui/orchard/orchard_paint.gd")
const Spot := preload("res://scripts/ui/orchard/orchard_spot.gd")

signal chosen(id: String)
signal reached(spot: Spot) # by the keyboard

var id := "" # the subject, or "" for all of them
var places := {} # id -> the middle of its picture
var kinds := {} # id -> skill, story, shelf, tree
var spots := {} # id -> Spot: only those in sight
var orchard: RefCounted
var near := 1.0 # how close it is looked at first
var most := 1.35 # and how close at most
var backdrop: Texture2D
var _left: Array = [] # [where, Callable]: still to be painted
var _back := Node2D.new()
var _wood := Node2D.new()
var _front := Node2D.new()
var _fronts := {} # id -> the item its picture is on


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for layer: Node2D in [_back, _wood, _front]:
		add_child(layer)


## Where everything stands. Nothing is painted yet.
func lay(of: RefCounted, _subject: String) -> void:
	orchard = of


func _piece(layer: Node2D, at: Vector2, painter: Callable) -> void:
	_left.append([at, func() -> Node2D:
		var item := Node2D.new()
		item.draw.connect(painter.bind(item))
		layer.add_child(item)
		return item])


## The picture of a place, which is painted anew when it changes.
func _picture(place: String, painter: Callable) -> void:
	_left.append([places[place], func() -> void:
		var item := Node2D.new()
		item.draw.connect(painter.bind(item))
		_front.add_child(item)
		_fronts[place] = item])


func begin(from: Vector2) -> void:
	_left.sort_custom(func(a: Array, b: Array) -> bool: return from.distance_squared_to(a[0]) > from.distance_squared_to(b[0]))


## Paints the next few pieces. False when everything stands.
func grow(few: int) -> bool:
	for n in mini(few, _left.size()):
		(_left.pop_back()[1] as Callable).call()
	return not _left.is_empty()


func is_grown() -> bool:
	return _left.is_empty()


## What a place shows has changed.
func renew(place: String) -> void:
	if _fronts.has(place):
		_fronts[place].queue_redraw()
	if spots.has(place):
		spots[place].queue_redraw()


func words_of(_place: String) -> Array:
	return ["", ""]


func look_of(_place: String) -> String:
	return ""


func size_of(place: String) -> Vector2:
	return Spot.SIZES[kinds[place]]


## Where a finger still means a place, its words included.
func reach(place: String) -> Rect2:
	var box := Rect2(places[place] - size_of(place) / 2.0, size_of(place))
	var plate := Spot.plate(kinds[place], words_of(place)[0], words_of(place)[1])
	return box.merge(Rect2(plate.position + box.position, plate.size))


## The place nearest to a point, within `far` of its edge.
func nearest(at: Vector2, far := INF) -> String:
	var found := ""
	for place: String in places:
		var box := Rect2(places[place] - size_of(place) / 2.0, size_of(place))
		var away := at.distance_to(at.clamp(box.position, box.end))
		if away < far or (away == far and not found.is_empty() and at.distance_to(places[place]) < at.distance_to(places[found])):
			far = away
			found = place
	return found


## Buttons for the places in `view`, and none for those that left it.
func tend(view: Rect2) -> void:
	for place: String in spots.keys():
		if not view.grow(700.0).has_point(places[place]) and not spots[place].has_focus() and not spots[place].held:
			spots[place].queue_free()
			spots.erase(place)
	for place: String in places:
		if not spots.has(place) and view.grow(180.0).has_point(places[place]):
			_plant(place)


func _plant(place: String) -> void:
	var spot := Spot.new()
	spot.setup(kinds[place], place, words_of(place), places[place], look_of(place))
	spots[place] = spot
	add_child(spot)
	spot.pressed.connect(func() -> void: chosen.emit(place))
	spot.focus_entered.connect(func() -> void:
		spot.queue_redraw()
		if AudioService.navigated_recently():
			reached.emit(spot))
	spot.focus_exited.connect(spot.queue_redraw)


func clear_spots() -> void:
	for place: String in spots.keys():
		spots[place].queue_free()
	spots.clear()
