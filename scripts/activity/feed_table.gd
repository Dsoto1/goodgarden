extends Node2D
## Each stall sits behind one drop target. Only that calf moves when fed.
## Keep the work visible and countable until the child chooses Done.

const Paint := preload("res://scripts/activity/activity_art.gd")
const Letter := preload("res://scripts/activity/literacy_art.gd")
const OAK := Color("874021")
const HONEY := Color("eaa053")
const PINE := Color("174942")
const SNOW := Color("fffdf0")
const CALVES := ["calf_honey", "calf_cocoa", "calf_freckles", "calf_honey", "calf_cocoa"]
const TRAY := Rect2(45, 344, 910, 200)

var _barn := false
var _winter := false
var _spare := false
var _style := 0
var _calf: Sprite2D
var _nod: Tween
var _rest := 0.0


static func trough(ci: CanvasItem, c: Vector2, size: Vector2, winter := false) -> void:
	var r := Rect2(c - size * .5, size)
	Letter.panel(ci, Rect2(r.position + Vector2(0, 5), r.size), 15, Color("66351f77"), Color.TRANSPARENT)
	Letter.panel(ci, r, 15, HONEY, OAK, 3)
	Letter.panel(ci, r.grow(-8), 10, PINE, Color("5e2c16"), 2)
	ci.draw_line(r.position + Vector2(15, 4), r.position + Vector2(size.x - 15, 4), SNOW if winter else Color("ffdc89"), 5 if winter else 2)
	for x in [r.position.x + 6, r.end.x - 6]:
		for y in [r.position.y + 10, r.end.y - 10]:
			ci.draw_circle(Vector2(x, y), 3, OAK, true, -1, true)


## A still winter sky behind the work. The bench stays warm and clear.
static func frost(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, 1000, 282), Color("aaccefcb"))
	for i in 46:
		var at := Vector2(8 + (i * 153) % 983, 7 + (i * 123) % 218)
		ci.draw_circle(at, 2 + i % 4, Color("ffffff9e"), true, -1, true)
	for i in 6:
		var at := Vector2(90 + i * 164, 260 + 6 * (i % 2))
		ci.draw_colored_polygon(BoardArt._ellipse(at, Vector2(90, 25)), Color("ebf8ff"))


static func tray(ci: CanvasItem) -> void:
	Letter.panel(ci, TRAY, 22, HONEY, OAK, 3)
	Letter.panel(ci, TRAY.grow(-6), 17, Color("27625e"), Color("f5bf5f"), 3)


## In particular, the 33 bundles on the winter board need a third row.
static func supply_size(total: int) -> Vector2:
	return Vector2.ONE * (54 if total > 22 else 72 if total > 14 else 82)


static func supply(i: int, total: int) -> Vector2:
	var rows := 3 if total > 22 else 2
	var columns := ceili(float(total) / rows)
	var across := mini(columns, total - (i / columns) * columns)
	var pitch := minf(118, (TRAY.size.x - 36) / columns)
	return TRAY.get_center() + Vector2((i % columns - (across - 1) * .5) * pitch, (i / columns - (rows - 1) * .5) * (58 if rows == 3 else 88))


func mount(slot: DropSlot, id: String, index: int, spare: bool, gap: float, paper: bool) -> void:
	_barn = id == "winter_flock"
	_winter = id != "farm_feed"
	_spare = spare
	_style = index
	var x := slot.center().x
	slot.size = Vector2(minf(gap - 15, 224), 104 if paper else 116)
	slot.set_center(Vector2(x, 159 if paper else 204))
	# The muzzle, the nameplate and the roof are just as good as the middle.
	var top := 12.0 if not spare or _barn else slot.position.y - 8
	slot.label_area = Rect2(slot.position.x, top, slot.size.x, slot.position.y + slot.size.y + 48 - top)
	name = "Stall"
	show_behind_parent = true
	slot.add_child(self)
	position = slot.size * .5
	if not _barn and not spare:
		_calf = Sprite2D.new()
		_calf.texture = Paint.picture(CALVES[index])
		_calf.show_behind_parent = true
		_calf.flip_h = index >= 3
		var area := Vector2(slot.size.x + 10, slot.position.y)
		var frame := Paint.fit(_calf.texture.get_size(), Rect2(Vector2.ZERO, area))
		_calf.scale = frame.size / _calf.texture.get_size()
		_rest = -position.y + 6 - frame.size.y * .5
		_calf.position.y = _rest
		add_child(_calf)
		# Buttercup and Pepper wear a blossom tucked behind the ear.
		if index >= 3:
			var petal := Sprite2D.new()
			petal.texture = Paint.picture("flower_yellow" if index == 3 else "flower_red")
			petal.position = _calf.texture.get_size() * Vector2(-.35, -.27)
			petal.scale = Vector2.ONE * 31 / _calf.scale.x / petal.texture.get_width()
			_calf.add_child(petal)


func refresh(received: bool, reduced: bool) -> void:
	queue_redraw()
	if _calf == null:
		return
	if _nod:
		_nod.kill()
	_calf.position.y = _rest
	if received and not reduced:
		_nod = create_tween().set_trans(Tween.TRANS_SINE)
		_nod.tween_property(_calf, "position:y", _rest + 13, .16)
		_nod.tween_property(_calf, "position:y", _rest, .22)


func _draw() -> void:
	var slot := get_parent() as DropSlot
	var fed := not slot.contents.is_empty()
	if _barn:
		_shelter(slot.size, fed)
	if _spare and not _barn:
		var r := Rect2(-position, slot.size)
		Letter.panel(self, r, 49, Color("f9eac5"), Color("84451e"), 3)
		Letter.panel(self, r.grow(-9), 43, Color("275071"), Color("9b6432"), 3)
	else:
		trough(self, Vector2.ZERO, slot.size, _winter)
		if _calf and fed:
			var at := Vector2(position.x - 16, -position.y - 18)
			Paint.paint(self, Paint.picture("daisies"), Rect2(at - Vector2.ONE * 23, Vector2.ONE * 46))
	var label := str(slot.data.label)
	var ink := Color("79341c") if _spare else Color("205b50")
	var r := Rect2(-position.x, position.y + 6, slot.size.x, 39)
	Letter.panel(self, r, 13, ink, Color("ebb353"), 3)
	var font := UiStyle.font()
	var px := 27
	while px > 16 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > slot.size.x - 12:
		px -= 1
	draw_string(font, Vector2(-position.x, r.get_center().y + px * .315), label, HORIZONTAL_ALIGNMENT_CENTER, slot.size.x, px, SNOW)


## Snow on the eaves. A lamp glows over the pen when a sheep comes home.
func _shelter(size: Vector2, occupied: bool) -> void:
	var top := -size.y * .5
	var half := size.x * .43
	var base := top - 73
	var ridge := Vector2(0, base - 44)
	var walls := Rect2(-half, base, half * 2, 86)
	if _spare:
		var chimney := Rect2(half - 34, base - 42, 22, 38)
		Letter.panel(self, chimney, 3, Color("b04f29"), OAK, 3)
		draw_line(chimney.position - Vector2(3, 0), chimney.position + Vector2(25, 0), SNOW, 9, true)
	var timber := Color("913d20") if _spare else Color("ac4228") if _style % 2 == 0 else Color("27635f")
	Letter.panel(self, walls, 7, timber, OAK, 3)
	for i in range(1, 6):
		var pos := walls.position + Vector2(i * walls.size.x / 6, 0)
		draw_line(pos, pos + Vector2(0, 86), timber.darkened(.35), 3)
	var eaves := PackedVector2Array([Vector2(-half - 9, base + 3), ridge, Vector2(half + 9, base + 3)])
	BoardArt._fill(self, eaves, timber.lightened(.1), 4.)
	draw_polyline(eaves, OAK, 19, true)
	draw_polyline(eaves, SNOW, 11, true)
	var lamp := Rect2(-30, top - 77, 60, 60)
	Letter.panel(self, lamp.grow(5), 13, HONEY, OAK, 3)
	Letter.panel(self, lamp, 10, Color("feba43") if occupied or _spare else Color("34556b"), OAK)
	if _spare:
		draw_rect(lamp.grow(-1), Color("863e23"))
		draw_circle(lamp.get_center(), 35, Color("fea72666"))
		for x in [-10, 0, 10]:
			var c := Vector2(x, top - 31)
			var tip := Vector2(6, -40 if x == 0 else -20)
			draw_colored_polygon(PackedVector2Array([c - Vector2(10, 6), c + tip, c + Vector2(10, -6), c]), Color("ffe680") if x == 0 else Color("f47921"))
		draw_line(Vector2(-19, top - 30), Vector2(17, top - 25), OAK, 6, true)
	else:
		if occupied:
			draw_circle(lamp.get_center(), 44, Color("ffe78642"), true, -1, true)
		draw_line(Vector2(0, lamp.position.y), Vector2(0, lamp.end.y), OAK, 5)
		draw_line(Vector2(-30, lamp.get_center().y), Vector2(30, lamp.get_center().y), OAK, 5)


## A child may empty the entire tray into one trough, then redistribute.
## Keep even that experiment inside the rim and leave every item movable.
static func lay(board: ActivityStep, slot: DropSlot) -> void:
	var n := slot.contents.size()
	if not n:
		return
	var cols := 2 if n == 4 else mini(n, maxi(3, ceili(sqrt(n * slot.size.x / slot.size.y))))
	var rows := ceili(float(n) / cols)
	var pitch := Vector2(minf(66, (slot.size.x - 17) / cols), minf(64, (slot.size.y - 14) / rows))
	for i in n:
		var piece := slot.contents[i]
		var across := mini(cols, n - i / cols * cols)
		var cell := Vector2(i % cols - (across - 1) * .5, i / cols - (rows - 1) * .5)
		piece.reshape(pitch * .95)
		board.tween_to(piece, slot.center() + cell * pitch - piece.size * .5, .12)
