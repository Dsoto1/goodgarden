extends Node3D
## A single, replaceable tabletop scene. Only a child's own movements during
## free retelling count. Listening, stepping back and packing the box do not.
## ActivityRunner applies the result with the other completed world effects.

const FACT := "chapel.keepsake"

var _pieces: Node3D
var _look: Interactable


static func watch(figures: Dictionary) -> void:
	for piece: DragPiece in figures.values():
		piece.dropped.connect(_moved)
		piece.tapped.connect(_moved)


static func _moved(piece: DragPiece) -> void:
	piece.set_meta(&"retold", true)


static func arranged(figures: Dictionary) -> bool:
	for piece: DragPiece in figures.values():
		if piece.has_meta(&"retold"):
			return true
	return false


## Save the pose before the figures are handed over for packing. Colours,
## shapes and labels always come from the story. No time or gesture history.
static func capture(story: String, figures: Dictionary) -> Dictionary:
	var poses := {}
	for id: String in figures:
		var piece: DragPiece = figures[id]
		var at := piece.center()
		poses[id] = [at.x, at.y, piece.lying]
	return {"story": story, "poses": poses}


static func install(chapel: Node3D, surface: Vector3) -> void:
	var table := new()
	table.name = "StoryTable"
	table.position = surface
	chapel.add_child(table)


func _ready() -> void:
	_look = Interactable.create(self, Vector3.DOWN * 0.23, "Look at my story", _inspect, 0.54, 0.86)
	_look.reach = 1.48
	_look.icon = "book"
	WorldState.fact_changed.connect(_refresh)
	_refresh(FACT, WorldState.get_fact(FACT))


func _inspect() -> void:
	if not _look.enabled or not GameState.is_exploring():
		return
	var world := get_parent().get_parent() as World
	world.player.stop()
	world.player.model.hide()
	Interaction.clear_focus()
	var distance := maxf(1.32, 1.82 / get_viewport().get_visible_rect().size.aspect())
	get_tree().call_group("main", "sit_quietly", to_global(Vector3(0, 0.04, 0.06)),
		distance, 54.0, 0.0, world.player.model.show, to_global(Vector3(0, 0.3, 0.28)))


func _refresh(key: String, saved: Variant) -> void:
	if key != FACT:
		return
	if _pieces:
		_pieces.free()
		_pieces = null
	_look.enabled = false
	if not saved is Dictionary or not saved.get("poses") is Dictionary:
		return
	var story := Content.get_activity(str(saved.get("story", "")))
	if not story or story.surface != "atrium_felt" or story.steps.is_empty():
		return
	# One design unit is one millimetre. The 1000 × 560 board fits on the
	# 1200 × 750 felt, with room for a figure laid down at the very edge.
	var scene := Node3D.new()
	var shade := Style.flat(Color("283e5d"))
	for figure: Dictionary in story.steps[0].get("figures", []):
		var pose: Variant = saved.poses.get(figure.id)
		if not pose is Array or pose.size() != 3 or not pose[2] is bool:
			continue
		if typeof(pose[0]) not in [TYPE_FLOAT, TYPE_INT] or typeof(pose[1]) not in [TYPE_FLOAT, TYPE_INT]:
			continue
		var at := Vector2(pose[0], pose[1])
		if not at.is_finite():
			continue
		at = at.clamp(Vector2.ZERO, ActivityStep.BOARD_SIZE) - ActivityStep.BOARD_SIZE / 2
		var piece := Node3D.new()
		piece.name = figure.id
		scene.add_child(piece)
		_carve(piece, figure)
		if pose[2]:
			# Head to the right, painted face upwards, as on the felt.
			piece.basis = Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, -PI / 2)
		var bounds := piece.transform * Props.bounds(piece)
		piece.position = Vector3(at.x - bounds.get_center().x, -bounds.position.y, at.y - bounds.get_center().z)
		# Small contact shadows ground the toys even on the lowest shadow setting.
		var shadow := MeshKit.cylinder(scene, 1, 1, 1, Vector3(at.x + 3, 1, at.y + 2), "felt_blue", 12)
		shadow.material_override = shade
		shadow.scale = Vector3(bounds.size.x * 0.54, 1, bounds.size.z * 0.56)
	if scene.get_child_count() == 0:
		scene.free()
		return
	# One mesh and material for the entire arrangement, with no per-frame work.
	_hem(scene)
	StaticBatch.bake_accessories(scene)
	scene.name = "WoodenFigures"
	scene.scale = Vector3.ONE * 0.001
	add_child(scene)
	_pieces = scene
	_look.enabled = true


## A line of running stitch, fastened at each corner with a little star.
static func _hem(scene: Node3D) -> void:
	for side: int in [-1, 1]:
		for i in range(-15, 16):
			MeshKit.box(scene, Vector3(19, 3, 4), Vector3(i * 34, 1, side * 345), "cloth_tan")
		for i in range(-9, 10):
			MeshKit.box(scene, Vector3(4, 3, 19), Vector3(side * 570, 1, i * 33), "cloth_tan")
		for corner: int in [-1, 1]:
			var at := Vector3(side * 563, 2, corner * 338)
			for i in 4:
				MeshKit.box(scene, Vector3(42, 3, 6), at, "gold", false, i * PI / 4)
			MeshKit.box(scene, Vector3(14, 4, 14), at + Vector3.UP * 2, "cloth_cream", false, PI / 4)


## Small turned figures and painted cutouts. Model dimensions in millimetres.
static func _carve(r: Node3D, f: Dictionary) -> void:
	var paint := str(f.get("color", "cloth_cream"))
	var shape := str(f.get("shape", ""))
	match shape:
		"", "short", "child", "angel":
			_person(r, paint, str(f.get("accent", "cloth_red" if f.id == "jesus" else "cloth_cream")), shape, f.id)
		"sheep", "flock", "animals", "pairs", "pigs", "donkey":
			_animal(r, shape)
		"boat", "ark":
			MeshKit.cylinder(r, 54, 40, 24, Vector3(0, 12, 0), "wood").scale.z = 0.45
			MeshKit.cylinder(r, 56, 55, 6, Vector3(0, 23, 0), "wood_dark").scale.z = 0.45
			if shape == "ark":
				_house(r, 25, "wood_light")
			else:
				MeshKit.cylinder(r, 3, 3, 61, Vector3(0, 55, 0), "wood_dark")
				MeshKit.roof(r, 48, 48, 6, Vector3(-5, 57, 0), "cloth_cream")
		"building":
			_house(r, 0, paint)
		"sprout", "tree", "bush", "wheat":
			_plant(r, shape)
		"bird", "dove", "fish", "fishes":
			MeshKit.sphere(r, 22, Vector3(0, 23, 0), paint, Vector3(1.35, 0.86, 0.7))
			MeshKit.roof(r, 35, 21, 10, Vector3(29, 27, 0), paint).rotation.z = PI / 2
			if shape in ["bird", "dove"]:
				MeshKit.sphere(r, 15, Vector3(-19, 38, 0), paint)
				MeshKit.cone(r, 7, 15, Vector3(-39, 35, 0), "gold").rotation.z = PI / 2
			MeshKit.sphere(r, 3, Vector3(-20, 36 if shape in ["bird", "dove"] else 26, 13), "dark")
		"rainbow":
			for i in 7:
				var angle := i * PI / 6
				MeshKit.box(r, Vector3(26, 16, 15), Vector3(42 * cos(angle), 10 + 42 * sin(angle), 0),
					["cloth_red", "bread", "gold", "leaf", "enamel", "cloth_blue", "cloth_purple"][i]).rotation.z = angle
		"net":
			for i in range(-2, 3):
				MeshKit.box(r, Vector3(72, 5, 5), Vector3(0, 0, i * 14), "wood_light")
				MeshKit.box(r, Vector3(5, 5, 72), Vector3(i * 14, 1, 0), "wood_light")
		"sky", "waves":
			for i in 3:
				MeshKit.sphere(r, 27, Vector3(i * 28 - 28, 20, 0), paint, Vector3(1, 0.74, 0.6))
				MeshKit.sphere(r, 15, Vector3(i * 28 - 24, 32, 0), "cloth_cream", Vector3(1, 0.6, 0.65))
		"manger", "loaves", "baskets", "feast", "dough", "flour", "leaven", "coins":
			MeshKit.cylinder(r, 35, 25, 28, Vector3(0, 14, 0), "wood")
			MeshKit.cylinder(r, 36, 36, 5, Vector3(0, 27, 0), "wood_light")
			for i in 3:
				var color := "gold" if shape == "coins" else ("bread" if shape in ["loaves", "feast", "baskets"] else "dough")
				MeshKit.sphere(r, 13, Vector3(15 * cos(i * TAU / 3), 35, 15 * sin(i * TAU / 3)), color)
			if shape == "manger":
				MeshKit.sphere(r, 14, Vector3(-18, 43, 0), "skin_2")
		"crowd":
			for i in 3:
				var small := Node3D.new()
				small.position = Vector3(i * 31 - 31, 0, 18 if i == 1 else 0)
				r.add_child(small)
				_person(small, ["cloth_red", paint, "leaf"][i], "gold", "")
				small.scale = Vector3.ONE * 0.6
		"seed":
			MeshKit.sphere(r, 19, Vector3.ZERO, "bread", Vector3(0.8, 1, 0.75))
		_:
			# Round pieces include the light, sun, moon and tomb stone.
			MeshKit.cylinder(r, 36, 36, 16, Vector3(0, 35, 0), paint, 16).rotation.x = PI / 2
			if shape in ["light", "sun"]:
				for i in 8:
					var angle := i * TAU / 8
					MeshKit.box(r, Vector3(20, 8, 12), Vector3(39 * cos(angle), 35 + 39 * sin(angle), 0), "gold").rotation.z = angle


static func _person(r: Node3D, paint: String, trim: String, shape: String, role := "") -> void:
	MeshKit.cylinder(r, 25, 27, 9, Vector3(0, 4.5, 0), "wood", 12)
	MeshKit.cylinder(r, 15, 25, 48, Vector3(0, 33, 0), paint, 12)
	if role in ["jesus", "traveler", "samaritan", "sower", "younger", "john", "simon"]:
		MeshKit.box(r, Vector3(11, 42, 5), Vector3(0, 37, 20), trim).rotation.z = 0.63
	else:
		MeshKit.cylinder(r, 20, 23, 8, Vector3(0, 39, 0), trim, 12)
	MeshKit.sphere(r, 21, Vector3(0, 73, 0), "wood_light", Vector3.ONE, 12, 7)
	var hair := "hair_grey" if role in ["noah", "father", "priest"] else "hair_brown"
	if role in ["mary", "mary_m", "mary_o", "mother", "wife", "woman", "jesus"]:
		var veil := hair if role == "jesus" else paint
		MeshKit.cylinder(r, 21, 26, 34, Vector3(0, 67, -7), veil, 10)
		MeshKit.sphere(r, 23, Vector3(0, 84, -4), veil, Vector3(1, 0.7, 1), 12)
	else:
		MeshKit.sphere(r, 22, Vector3(0, 82, -3), hair, Vector3(1, 0.65, 1), 12)
	if role == "shepherd":
		MeshKit.cylinder(r, 3, 3, 92, Vector3(28, 46, 10), "wood_dark")
		MeshKit.sphere(r, 6, Vector3(28, 92, 10), "gold")
	for side: int in [-1, 1]:
		MeshKit.sphere(r, 2.4, Vector3(side * 7, 76, 19), "dark")
		MeshKit.sphere(r, 6, Vector3(side * 17, 39, 12), "wood_light")
		if shape == "angel":
			MeshKit.sphere(r, 13, Vector3(side * 25, 55, -6), "white", Vector3(1, 2, 0.65)).rotation.z = -side * 0.48
	if shape in ["child", "short"]:
		r.scale = Vector3.ONE * 0.76


static func _animal(r: Node3D, shape: String) -> void:
	var donkey := shape == "donkey"
	var body := "stone" if donkey else ("cheek" if shape == "pigs" else "white")
	var face := "dark" if body == "white" else body
	MeshKit.sphere(r, 24, Vector3(6, 32, 0), body, Vector3(1.32, 1, 0.91))
	MeshKit.sphere(r, 16, Vector3(-21, 45, 11), face)
	for side: int in [-1, 1]:
		MeshKit.sphere(r, 6, Vector3(-21 + side * 14, 54, 11), face, Vector3(1, 2.7 if donkey else 0.82, 1))
		MeshKit.sphere(r, 2, Vector3(-21 + side * 6, 48, 26), "white" if body == "white" else "dark")
		for depth: int in [-1, 1]:
			MeshKit.cylinder(r, 5, 5, 20, Vector3(5 + 16 * side, 10, depth * 10), "wood_dark")


static func _house(r: Node3D, y: float, paint: String) -> void:
	MeshKit.box(r, Vector3(56, 34, 39), Vector3(0, y + 17, 0), paint)
	MeshKit.roof(r, 68, 26, 48, Vector3(0, y + 47, 0), "roof_red")
	MeshKit.box(r, Vector3(14, 25, 3), Vector3(0, y + 12, 20), "wood_dark")


static func _plant(r: Node3D, shape: String) -> void:
	var grow := shape in ["tree", "bush"]
	MeshKit.cylinder(r, 6, 10, 70, Vector3(0, 35, 0), "wood" if grow else "leaf")
	for i in 3:
		var pos := Vector3(21 * (i - 1), 58 + 16 * (i % 2), 0)
		if grow:
			MeshKit.sphere(r, 26, pos, "leaf_light" if i == 1 else "leaf")
		else:
			var leaf := MeshKit.sphere(r, 10, pos, "gold" if shape == "wheat" else "leaf_light", Vector3(1.0, 2.3, 0.8))
			leaf.rotation.z = (i - 1) * -0.85
	if shape == "sprout":
		r.scale = Vector3.ONE * 0.65
