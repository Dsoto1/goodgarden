extends RefCounted
## Painted oak waymarkers. The board turns slightly toward the path, while
## the compass arrow on its face follows the route in the fixed north-up view.
const INKS := {
	"Village": "way_russet", "Home": "way_honey", "Garden": "way_pine",
	"Chapel": "way_plum", "Grove": "way_pine", "Waterfall": "way_blue",
	"The Sea": "way_blue", "The Lake": "way_blue", "The Monastery": "way_plum",
	"The Farm": "way_honey", "Bellhaven": "way_blue", "The Mountains": "way_slate"
}


## Readable signs take their tap areas from the painted boards before batching.
static func make(parent: Node3D, at: Vector3, arms: Array, turn: float, solid := true, faces: Array[AABB] = []) -> Node3D:
	var post := Node3D.new()
	post.name = "Signpost"
	parent.add_child(post)
	post.position = at
	post.rotation.y = turn
	var top := 1.64 + 0.24 * (arms.size() - 1)
	var cap := top + 0.36
	MeshKit.box(post, Vector3(0.17, cap, 0.18), Vector3.UP * cap * 0.5, "wood_dark")
	MeshKit.box(post, Vector3(0.24, 0.09, 0.25), Vector3.UP * cap, "wood_light")
	if not arms.is_empty():
		_finial(post, cap, str(arms[0][0]), str(arms[-1][0]))
	MeshKit.cylinder(post, 0.19, 0.25, 0.27, Vector3.UP * 0.13, "stone_dark", 7)
	MeshKit.box(post, Vector3(0.21, 0.07, 0.21), Vector3.UP * 0.34, "leather")
	for i in arms.size():
		faces.append(_board(post, str(arms[i][0]), float(arms[i][1]), top - 0.52 * i))
	if solid:
		MeshKit.solid(post, Vector3(0.32, cap, 0.32), Vector3.UP * cap * 0.5)
	# A few leaves growing out of the foot stones, varied by site.
	for i in 5:
		var a := at.x + i * 2.4
		var sprig := MeshKit.sphere(post, 0.1, Vector3(cos(a) * 0.25, 0.1, sin(a) * 0.25), "leaf" if i % 2 else "leaf_light", Vector3(0.52, 1.55, 0.56), 5, 3)
		sprig.rotation = Vector3(sin(a), 0, -cos(a)) * 0.82
	return post


## Small carved silhouettes echo the places children are looking for.
static func _finial(post: Node3D, cap: float, first: String, last: String) -> void:
	var peak := Node3D.new()
	post.add_child(peak)
	peak.position.y = cap
	if first == "Bellhaven":
		for i in [-1, 0, 1]:
			var h := 0.33 if i == 0 else 0.2
			MeshKit.cylinder(peak, 0.083, 0.09, h, Vector3(i * 0.15, h * 0.5, 0), "wood_light", 6)
			MeshKit.cone(peak, 0.116, 0.18, Vector3(i * 0.15, h + 0.09, 0), "way_blue", 6)
			MeshKit.box(peak, Vector3(0.034, 0.08, 0.018), Vector3(i * 0.15, h - 0.07, 0.079), "leather")
		MeshKit.sphere(peak, 0.04, Vector3.UP * 0.52, "gold")
	elif last == "Garden" or first == "The Farm":
		MeshKit.cylinder(peak, 0.025, 0.03, 0.32, Vector3.UP * 0.16, "way_pine", 5)
		for i in 8:
			var a := TAU * i / 8
			var petal := MeshKit.sphere(peak, 0.07, Vector3(-sin(a) * 0.137, 0.32 + cos(a) * 0.137, 0), "gold", Vector3(0.85, 1.4, 0.55), 6, 3)
			petal.rotation.z = a
		MeshKit.sphere(peak, 0.103, Vector3(0, 0.32, 0.045), "way_honey", Vector3(1, 1, 0.55))
	elif first in ["Grove", "Waterfall", "The Wilderness", "The Mountains"]:
		for i in 3:
			MeshKit.cone(peak, 0.22 - i * 0.04, 0.29, Vector3.UP * (0.16 + i * 0.13), "way_pine" if i != 1 else "leaf", 7)
	elif first in ["The Monastery", "Village"]:
		MeshKit.box(peak, Vector3(0.32, 0.23, 0.23), Vector3.UP * 0.14, "wood_light")
		MeshKit.roof(peak, 0.47, 0.2, 0.32, Vector3.UP * 0.35, "roof_red")
		MeshKit.box(peak, Vector3(0.105, 0.16, 0.02), Vector3(0, 0.115, 0.12), "leather")
	else:
		MeshKit.cone(peak, 0.21, 0.17, Vector3.UP * 0.13, "roof_slate", 4).rotation.y = PI / 4
		MeshKit.sphere(peak, 0.052, Vector3.UP * 0.22, "gold")


static func _board(post: Node3D, word: String, yaw: float, y: float) -> AABB:
	var label := Label3D.new()
	label.text = TranslationServer.translate(word)
	label.font = UiStyle.font()
	label.font_size = 80
	var measured := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
	label.pixel_size = minf(0.0038, 1.83 / maxf(measured, 1))
	label.modulate = Color("fff3cd")
	label.outline_size = 3
	label.outline_modulate = Color("341f18")
	label.visibility_range_end = 32
	var span := maxf(0.82, measured * label.pixel_size)
	var width := span + 0.79
	var side := -1.0 if sin(yaw) < -0.35 else 1.0
	var board := Node3D.new()
	post.add_child(board)
	board.position = Vector3(-side * 0.12, y, 0.15)
	board.rotation.z = 0.022 * sin(y * 7.0 + post.position.z)
	var ink: String = INKS.get(word, "way_pine")
	# A deep shadow lip, a narrow cut edge and a recessed painted field.
	var plank := Vector3(width, 0.47, 0.13)
	MeshKit.box(board, plank, Vector3.ZERO, "wood_dark")
	MeshKit.box(board, Vector3(width - 0.04, 0.43, 0.026), Vector3(0, 0.004, 0.076), "wood_light")
	MeshKit.box(board, Vector3(width - 0.095, 0.375, 0.018), Vector3(0, 0.004, 0.097), ink)
	board.add_child(label)
	label.position = Vector3(side * 0.16, 0.015, 0.121)
	var arrow := Node3D.new()
	board.add_child(arrow)
	arrow.position = Vector3(-side * (width * 0.5 - 0.26), 0.005, 0.122)
	arrow.rotation.z = yaw - board.rotation.z
	MeshKit.box(arrow, Vector3(0.049, 0.22, 0.017), Vector3.ZERO, "gold")
	for d: float in [-1.0, 1.0]:
		MeshKit.box(arrow, Vector3(0.045, 0.15, 0.02), Vector3(d * 0.045, 0.06, 0.003), "gold").rotation.z = d * 0.76
		MeshKit.sphere(board, 0.023, Vector3(side * (width * 0.5 - 0.113), d * 0.107, 0.111), "gold", Vector3.ONE, 5, 3)
	return board.transform * AABB(-plank * 0.5, plank).expand(arrow.position + Vector3(0, 0, 0.01))
