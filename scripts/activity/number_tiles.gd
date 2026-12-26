extends RefCounted
## Writing a number: empty places on the paper and a box of number tiles, 0 to
## 9, as many of each as are needed. Shared by the boards where the child
## first does something with their hands and then writes down what came out.
##
## A tap puts a tile in the first empty place; a tap on a tile that is there
## takes it out again. Nothing is judged before every place is filled.

const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const TILE := Vector2(66, 78)
const GAP := 6.0

## Every place is filled. The board says what it thinks of it.
signal written(value: int)

var step: ActivityStep
var places: Array[DropSlot] = []
var tiles: Array[DragPiece] = [] # the ones in the box
var tries := 0
var _box := Rect2()


## `at` is the left edge and the middle of the first place; `digits` how many.
func lay(on: ActivityStep, digits: int, at: Vector2, box: Rect2) -> void:
	var spots: Array[Vector2] = []
	for i in digits:
		spots.append(at + Vector2(i * (TILE.x + GAP), 0))
	lay_at(on, spots, box)


## The left edge and the middle of every place.
func lay_at(on: ActivityStep, spots: Array[Vector2], box: Rect2) -> void:
	step = on
	_box = box
	for i in spots.size():
		var place := DropSlot.create("digit", TILE, {"index": i})
		place.show_outline = false
		place.position = spots[i] - Vector2(0, TILE.y / 2.0)
		step.add_child(place)
		places.append(place)
	for n in 10:
		_add(n)
	step.queue_redraw()


static func width(digits: int) -> float:
	return digits * (TILE.x + GAP) - GAP


func _add(n: int) -> void:
	var tile := DragPiece.create("digit:%d" % n, TILE, {"value": n})
	var row := 5 if _box.size.x < 720.0 else 10 # a narrow box has two rows
	var pitch := minf(86.0, (_box.size.x - 20.0) / row)
	tile.home = _box.get_center() + Vector2((n % row - (row - 1) / 2.0) * pitch, 0.0 if row == 10 else (n / row - 0.5) * (TILE.y + 8.0)) - TILE / 2.0
	tile.position = tile.home
	tile.dropped.connect(_on_dropped)
	tile.tapped.connect(_on_tapped)
	tile.grabbed.connect(_on_grabbed)
	step.add_child(tile)
	tiles.append(tile)


func value() -> int:
	var n := 0
	for place in places:
		if place.contents.is_empty():
			return -1
		n = n * 10 + int(place.contents[0].data.value)
	return n


func _on_tapped(tile: DragPiece) -> void:
	if step.is_done:
		return
	if tile.placed_in is DropSlot:
		_away(tile)
		return
	for place in places:
		if place.contents.is_empty():
			_put(tile, place)
			return


func _on_grabbed(tile: DragPiece) -> void:
	if tile.placed_in is DropSlot:
		(tile.placed_in as DropSlot).take(tile)
		tile.set_meta(&"was_out", true)
	AudioService.narrate(ActivityStep.number_word(int(tile.data.value)))


func _on_dropped(tile: DragPiece) -> void:
	for place in places:
		if place.near(tile.center(), step.snap_tolerance * 0.6):
			for old in place.contents.duplicate():
				_away(old)
			_put(tile, place)
			return
	if tile.has_meta(&"was_out"):
		_away(tile)
	else:
		step.tween_to(tile, tile.home)


func _put(tile: DragPiece, place: DropSlot) -> void:
	if not tile.has_meta(&"was_out"): # another one lies ready in the box
		tiles.erase(tile)
		tile.set_meta(&"was_out", true)
		_add(int(tile.data.value))
	place.put(tile)
	step.tween_to(tile, place.position, 0.15)
	AudioService.play("place")
	if value() >= 0:
		written.emit(value())


func _away(tile: DragPiece) -> void:
	if tile.placed_in is DropSlot:
		(tile.placed_in as DropSlot).take(tile)
	tile.queue_free()


## The number wasn't right yet: the places are empty again.
func wipe() -> void:
	tries += 1
	for place in places:
		for tile in place.contents.duplicate():
			_away(tile)


## It is right: it stays, and the box goes.
func keep() -> void:
	for tile in tiles:
		tile.queue_free()
	tiles.clear()
	for place in places:
		for tile in place.contents:
			tile.draggable = false


func clear() -> void:
	for tile in tiles:
		tile.queue_free()
	tiles.clear()
	for place in places:
		for tile in place.contents:
			tile.queue_free()
		place.queue_free()
	places.clear()


## The box and the empty places, in the board's own _draw.
func draw(on: ActivityStep) -> void:
	if not tiles.is_empty():
		BoardArt.wood_box(on, _box)
	for place in places:
		if place.contents.is_empty():
			LiteracyArt.blank(on, Rect2(place.position + Vector2(2, 2), place.size - Vector2(4, 4)))
