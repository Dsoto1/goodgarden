extends Node3D
## A cloth laid over a market stall for the night. It takes the shape of
## what lies on the counter, so in the evening one can still guess what is
## under it. Sewn once from the goods of the stall, one mesh.

const COUNTER := 0.803 # its top
const HEM := 0.735 # just above the little name cards
const HALF := Vector2(0.985, 0.42)
const COLS := 28
const ROWS := 14
const FALL := 0.13 # how far the cloth slopes away from a thing beneath it

## [area on the counter (x, z), top] of every thing it has to lie over
var _things: Array = []
var _colour := "cloth_red"


## Take the measure of the goods before the village is put together.
static func measure(goods: Node3D, onto: Node3D) -> Array:
	var found := []
	for each: MeshInstance3D in goods.find_children("*", "MeshInstance3D", true, false):
		if each.mesh == null:
			continue
		var place := each.transform
		var above := each.get_parent()
		while above != onto and above is Node3D:
			place = (above as Node3D).transform * place
			above = above.get_parent()
		var box := place * each.mesh.get_aabb()
		found.append([Rect2(box.position.x, box.position.z, box.size.x, box.size.z), box.end.y])
	return found


func sew(things: Array, colour: String) -> void:
	_things = things
	_colour = colour
	var high := PackedFloat32Array()
	high.resize((COLS + 1) * (ROWS + 1))
	for j in ROWS + 1:
		for i in COLS + 1:
			high[j * (COLS + 1) + i] = _over(_at(i, j))
	high = _soften(high)
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_smooth_group(0)
	var cream := Palette.color("cloth_cream")
	var dye := Palette.color(_colour)
	for j in ROWS + 1:
		for i in COLS + 1:
			var at := _at(i, j)
			var rim: bool = i == 0 or j == 0 or i == COLS or j == ROWS
			var band: bool = mini(mini(i, COLS - i), mini(j, ROWS - j)) in [2, 3]
			brush.set_color(dye if rim else (cream.lerp(dye, 0.62) if band else cream))
			var y := HEM + 0.012 * sin((i + j) * 1.7) if rim else high[j * (COLS + 1) + i]
			brush.add_vertex(Vector3(at.x, y, at.y))
	for j in ROWS:
		for i in COLS:
			var a := j * (COLS + 1) + i
			for corner: int in [a, a + 1, a + COLS + 1, a + 1, a + COLS + 2, a + COLS + 1]:
				brush.add_index(corner)
	brush.generate_normals()
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = brush.commit()
	cloth.material_override = Style.material("solid", {"use_vertex_color": true, "wrap": 0.5})
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.position.z = HALF.y
	position.z = -HALF.y # it unfolds from the far side
	add_child(cloth)


func lay(at_once := false) -> void:
	show()
	if at_once or Settings.get_value("reduced_motion") or not is_visible_in_tree():
		scale = Vector3.ONE
		return
	scale = Vector3(1.0, 1.35, 0.06)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale:z", 1.0, 0.8)
	tw.tween_property(self, "scale:y", 1.0, 1.1)


func fold(at_once := false) -> void:
	if at_once or not visible or Settings.get_value("reduced_motion") or not is_visible_in_tree():
		hide()
		return
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale:z", 0.06, 0.5)
	tw.tween_callback(hide)


func _at(i: int, j: int) -> Vector2:
	return Vector2(lerpf(-HALF.x, HALF.x, float(i) / COLS), lerpf(-HALF.y, HALF.y, float(j) / ROWS))


func _over(at: Vector2) -> float:
	var top := COUNTER + 0.012
	for thing: Array in _things:
		var area: Rect2 = thing[0]
		var out := Vector2(maxf(maxf(area.position.x - at.x, at.x - area.end.x), 0.0), maxf(maxf(area.position.y - at.y, at.y - area.end.y), 0.0)).length()
		if out < FALL:
			top = maxf(top, lerpf(COUNTER, thing[1] + 0.028, 1.0 - smoothstep(0.035, FALL, out)))
	return top


## The valleys fill up a little, but the cloth never sinks into the goods.
func _soften(high: PackedFloat32Array) -> PackedFloat32Array:
	var out := high.duplicate()
	for j in range(1, ROWS):
		for i in range(1, COLS):
			var a := j * (COLS + 1) + i
			var around := (high[a - 1] + high[a + 1] + high[a - COLS - 1] + high[a + COLS + 1]) / 4.0
			out[a] = maxf(high[a], around)
	return out
