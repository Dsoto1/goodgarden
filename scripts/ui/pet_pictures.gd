extends RefCounted
## One book per open pet menu. Only load the sheets a child actually sees,
## keep them across page turns and release them with the menu. The gallery
## needs no 3D world. Only the pet being dressed has a live model.

const COLUMNS := 4
const ROWS := {
	"cat": 0, "bunny": 1, "bird": 2, "lamb": 3,
	"puppy": 4, "piglet": 5, "calf": 6, "foal": 7,
}
const KIT := {"name": 0, "looks": 1, "boots": 2, "guide": 3}

var _sheets := {}


func portrait(kind: String, coat: String) -> AtlasTexture:
	var row: int = ROWS[kind]
	var column := 0
	# The four paintings follow the coat choices in Pets.LOOKS.
	var choices := Pets.choices(kind, "coat")
	for i in choices.size():
		if choices[i][0] == coat:
			column = i
			break
	return _cell("pet_garden" if row < 4 else "pet_farm", column, row % 4, Vector2(4, 4))


func stamp(item: String) -> AtlasTexture:
	var index: int = KIT[item]
	return _cell("pet_kit", index % 2, index / 2, Vector2(2, 2))


## Collars, bows, scarves and guide birds in the order of their choices.
func accessory(kind: String, part: String, value: String) -> AtlasTexture:
	var row := 3 if part == "coat" else int({"bunny": 1, Pets.GUIDE: 2}.get(kind, 0))
	var options := Pets.choices(kind, part)
	for i in options.size():
		if options[i][0] == value:
			return _cell("pet_ribbons", i, row, Vector2(6, 4))
	return null


func _cell(sheet: String, x: int, y: int, divisions: Vector2) -> AtlasTexture:
	if not _sheets.has(sheet):
		_sheets[sheet] = load("res://assets/storybook/%s.webp" % sheet)
	var crop := AtlasTexture.new()
	crop.atlas = _sheets[sheet]
	var tile := crop.atlas.get_size() / divisions
	crop.region = Rect2(Vector2(x, y) * tile, tile).grow(-2.0)
	crop.filter_clip = true
	return crop


## A rounded print with a fine gilt edge. Fill the opening from the centre
## without stretching the animal or sampling the next painting on the sheet.
static func paint(ci: Control, photo: AtlasTexture, r: Rect2) -> void:
	if minf(r.size.x, r.size.y) < 8.0:
		return
	var region := photo.region
	var scale := maxf(r.size.x / region.size.x, r.size.y / region.size.y)
	var frame := PackedVector2Array()
	var uv := PackedVector2Array()
	var radius := minf(12.0, r.size.y * 0.18)
	var atlas_size := photo.atlas.get_size()
	for corner in 4:
		var center := Vector2(r.end.x - radius if corner in [1, 2] else r.position.x + radius, r.end.y - radius if corner > 1 else r.position.y + radius)
		for i in 7:
			var point := center + Vector2.from_angle(PI + PI / 2.0 * (corner + i / 6.0)) * radius
			frame.append(point)
			uv.append((region.get_center() + (point - r.get_center()) / scale) / atlas_size)
	ci.draw_colored_polygon(frame, Color.WHITE, uv, photo.atlas)
	frame.append(frame[0])
	ci.draw_polyline(frame, Color("e6b85e"), 2.0, true)
