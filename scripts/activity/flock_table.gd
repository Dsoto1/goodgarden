extends RefCounted
## A home for each little group. Slot, illustration and touch coordinates
## come from the same layout, including the two rows of nests.

const Garden := preload("res://scripts/activity/garden_table.gd")
const Feed := preload("res://scripts/activity/feed_table.gd")
const LESSONS := ["lake_swallows", "sheepfold_hay", "mountain_lambs", "mtn_flock_down", "road_drovers", "farm_egg_boxes", "coast_nets"]
const PAINTINGS := {"egg": "speckled_egg", "sheep": "pen_lamb", "swallow": "swallow_friend", "hay": "hay_bale", "minnow": "minnow_friend"}

var kind: String
var width: float
var loose: Vector2
var placed: Vector2
var _columns: int
var _supply_cols: int
var _spacing: float
var _rows: int


func _init(piece: String, places: int, each: int, total: int) -> void:
	kind = piece
	_columns = places / 2 if places == 8 else places
	width = minf(236, 920. / _columns - 16)
	if kind == "swallow":
		width = 162.
	_rows = 3 if total > 24 else 2
	_supply_cols = ceili(float(total) / _rows)
	_spacing = minf(96, 884. / _supply_cols)
	loose = Vector2(_spacing - 9, 54 if _rows == 3 else 72)
	var w := _gap(each) - 4.
	placed = Vector2(w, 48 if _split(each) else 76)
	if kind == "swallow":
		placed = Vector2(71, 69)


func prepare(h: DropSlot, index: int) -> void:
	var x := 500. + (index % _columns - (_columns - 1) * .5) * (920. / _columns)
	var y := 207. if kind in ["hay", "egg"] else 183.
	if kind == "swallow" and _columns == 4:
		y = 91. + (index / _columns) * 149.
	h.size = Vector2(width, 138.)
	h.set_center(Vector2(x, y))
	if kind in ["hay", "egg"]:
		# A child may aim straight for a face above the trough or box.
		h.label_area = Rect2(x - width * .5, y - 173, width, 173)
		var animal := Friend.new()
		animal.picture = "lamb_friend" if kind == "hay" else "happy_hen"
		animal.position = Vector2(width * .5, -38)
		h.data["friend"] = animal
		h.add_child(animal)


func supply(p: DragPiece, i: int, total: int) -> void:
	p.data["plain"] = true
	unplace(p)
	var row := i / _supply_cols
	var n := mini(total - row * _supply_cols, _supply_cols)
	var x := 500. + (i % _supply_cols - (n - 1) * .5) * _spacing
	p.home = Vector2(x, 392 + row * 59 if _rows == 3 else 404 + row * 85) - loose * .5


func unplace(p: DragPiece) -> void:
	p.data["painting"] = PAINTINGS[kind]
	p.data["flip"] = false
	p.reshape(loose)


func settle(p: DragPiece, i: int, n: int, at: Vector2) -> void:
	var bounds := placed
	if kind == "swallow":
		p.data["painting"] = "swallow_perch"
	if kind in ["swallow", "sheep"]:
		p.data["flip"] = at.x > 0
		if kind == "sheep" and n <= 3:
			var side := minf(94, width * .44) * (1.0 if i == 0 else .73)
			if n == 3 and i > 0:
				side = minf(side, 49.)
			bounds = Vector2.ONE * side
		p.queue_redraw()
	p.reshape(bounds)


func put(h: DropSlot, quiet: bool) -> void:
	# A finished family stays together, even if a finger brushes a sheep.
	if h.is_full():
		for child in h.contents:
			child.draggable = false
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not quiet and h.data.has("friend"):
		h.data.friend.nod()


func _split(n: int) -> bool:
	return n > 2 and not (n == 3 and kind == "hay")


func _gap(n: int) -> float:
	var columns := ceili(n * .5) if _split(n) else n
	return minf((width - 24) / columns, 84.)


func dimple(i: int, n: int) -> Vector2:
	if kind == "swallow":
		return Vector2(-36 if i == 0 else 36, -26)
	if kind == "sheep" and n <= 3:
		# The ewe stands beside one lamb or the two little twins.
		var side := width * .236
		if i == 0:
			return Vector2(-side, 0)
		return Vector2(side, 12 if n == 2 else (26 if i == 1 else -26))
	var split := _split(n)
	var first := ceili(n * .5) if split else n
	var cols := first if i < first else n - first
	return Vector2((i % first - (cols - 1) * .5) * _gap(n), (-26 if i < first else 26) if split else 0)


func tray(ci: CanvasItem, caption: String) -> void:
	var w := _supply_cols * _spacing + 24
	var r := Rect2(500 - w * .5, 336, w, 215)
	Garden._plaque(ci, r, Garden.TEAL)
	BoardArt._fill(ci, BoardArt._round_rect(r.grow(-11), 10), Color("29645e") if kind in ["sheep", "hay", "egg"] else Color("fff3d8"))
	Garden._label(ci, caption, Vector2(500, 336), 209)


func homes(ci: CanvasItem, holes: Array[DropSlot], dots: bool, hint: DropSlot) -> void:
	if kind == "swallow":
		for i in range(0, holes.size(), _columns):
			_bough(ci, holes[i].center().y + 50)
	for h in holes:
		var c := h.center()
		match kind:
			"swallow":
				Garden._prop(ci, "woven_nest", c + Vector2(0, 15), width, 99)
			"sheep":
				_pen(ci, c)
			"hay":
				Feed.trough(ci, c, Vector2(width, 128))
			"egg":
				_box(ci, c)
			"minnow":
				_net(ci, c)
		if h.is_full():
			# Even with motion off a finished home receives a flower.
			if kind == "egg":
				Garden._prop(ci, "chick_friend", c + Vector2(76, -96), 66, 72)
			elif kind == "sheep":
				Garden._prop(ci, "daisies", c + Vector2(width * .45, 59), 53, 55)
			else:
				Garden._prop(ci, "flower_yellow", c + Vector2(width * .42, 53), 37, 37)
		elif dots:
			for i in range(h.contents.size(), h.capacity):
				var dip := c + dimple(i, h.capacity)
				ci.draw_circle(dip, 14, Color("603925"), true, -1., true)
				ci.draw_circle(dip, 11, Color("fff7dd"), true, -1., true)
		if h == hint:
			ci.draw_polyline(BoardArt._round_rect(Rect2(h.position, h.size).grow(3), 23), Color("ffdd52"), 6, true)


static func _bough(ci: CanvasItem, y: float) -> void:
	var branch := PackedVector2Array([Vector2(11,y+10), Vector2(200,y), Vector2(545,y+4), Vector2(776,y), Vector2(937,y+6)])
	ci.draw_polyline(branch, Color("623b2b"), 18, true)
	ci.draw_polyline(branch, Color("b7713f"), 11, true)
	for x in [50, 945]:
		var at := Vector2(x, y + 6)
		Garden._leaf(ci, at, 1 if x > 500 else -1, 57)
		Garden._leaf(ci, at - Vector2(0, 3), -0.3, 44)


func _pen(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - Vector2(width * .5, 68), Vector2(width, 136))
	Garden._shadow(ci, c + Vector2(0, 73), width * .5)
	BoardArt._fill(ci, BoardArt._round_rect(r, 12), Color("397359"))
	ci.draw_colored_polygon(BoardArt._round_rect(r.grow(-8), 8), Color("51864d"))
	for side in [-1, 1]:
		var x: float = side * (width * .5 - 16)
		ci.draw_set_transform(c + Vector2(x, 42), side * .04)
		Garden._prop(ci, "cornflowers", Vector2(side * 11, 0), 42, 65)
		ci.draw_set_transform(Vector2.ZERO)
		var rail := Rect2(c + Vector2(-width * .5, side * 65 - 7), Vector2(width, 14))
		BoardArt._fill(ci, BoardArt._round_rect(rail, 3), Color("b36d34"))
		ci.draw_line(rail.position + Vector2(4, 3), rail.position + Vector2(width - 4, 3), Color("ffcf7b"), 3)
		for end in [-1, 1]:
			var post := c + Vector2(end * (width * .5 - 7), side * 64)
			BoardArt._fill(ci, BoardArt._round_rect(Rect2(post - Vector2(8, 15), Vector2(16, 30)), 5), Color("e8aa60"))
			ci.draw_circle(post, 2.5, Color("683c30"))


func _box(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - Vector2(width * .5, 66), Vector2(width, 132))
	Garden._shadow(ci, c + Vector2(0, 74), width * .5)
	Garden._plaque(ci, r, Color("994631"))
	BoardArt._fill(ci, BoardArt._round_rect(r.grow(-11), 8), Color("276565"))
	ci.draw_line(c - Vector2(width * .5 - 12, 0), c + Vector2(width * .5 - 12, 0), Color("459689"), 3)


func _net(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - Vector2(width * .5, 65), Vector2(width, 130))
	var rim := BoardArt._round_rect(r, 27)
	Garden._shadow(ci, c + Vector2(0, 72), width * .5)
	BoardArt._fill(ci, rim, Color("175970"), 12)
	ci.draw_polyline(rim, Color("f5c471"), 7, true)
	for i in range(-4, 5):
		var x := i * 18
		for side in [-1, 1]:
			ci.draw_line(c + Vector2(x - side * 23, -60), c + Vector2(x + side * 23, 60), Color("46849b"), 2)
	for side in [-1, 1]:
		for i in 3:
			var point := c + Vector2((i - 1) * 63, side * 65)
			ci.draw_circle(point, 10., Color("8d4028"))
			ci.draw_circle(point, 8., Color("ff9e5f"))
			ci.draw_circle(point - Vector2(2, 3), 3., Color("ffeec2"))


## Only the little face moves. No scene timers or per-frame board redraw.
class Friend:
	extends Node2D

	var picture: String
	var _nod: Tween

	func nod() -> void:
		if _nod and _nod.is_valid():
			_nod.kill()
		_nod = create_tween()
		_nod.tween_property(self, "rotation", .14, .13)
		_nod.tween_property(self, "rotation", 0., .24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		Garden._prop(self, picture, Vector2.ZERO, 146, 124)
