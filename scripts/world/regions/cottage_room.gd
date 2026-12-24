extends RefCounted
## Details that remain when the roof lifts away. Keep the centre of the room
## open so the child can see the letter, the work table and the way outside.

const MEAL := Vector3(.4, 0, 1.28)
const TABLE := MEAL + Vector3(1.6, .1, -1.2)
# The front of the runner is kept clear between the two place settings.
const BREAD_PLATE := TABLE + Vector3(0, .766, .49)
const DELIVERY := Vector3(1.52, .1, 2.35)
const LETTER := Vector3(-1.43, .69, 2.44)
const CAT := Vector3(-3.06, .1, 2.05)
const CALENDAR := Vector3(-.75, 1.67, -2.895)
const MIRROR := Vector3(3.02, .1, 2.2)
const PEGS := Vector3(3.86, 0, .88)
const Shell := preload("res://scripts/world/regions/cottage.gd")
const Hearth := preload("res://scripts/world/hearth.gd")
const Sewn := preload("res://scripts/world/sewn_thing.gd")


static func build(room: Node3D) -> void:
	# A low dado around the plaster walls, with a narrow polished top rail.
	for side: float in [-1.0, 1.0]:
		MeshKit.box(room, Vector3(0.075, 0.63, 5.74), Vector3(side * 3.88, 0.405, 0), "wood")
		MeshKit.box(room, Vector3(0.11, 0.09, 5.8), Vector3(side * 3.87, 0.74, 0), "wood_dark")
		Shell.window(room, Vector3(side * 3.875, 1.55, -1.0), -side * PI / 2, false)
	MeshKit.box(room, Vector3(7.73, 0.63, 0.08), Vector3(0, 0.405, -2.87), "wood")
	MeshKit.box(room, Vector3(7.76, 0.09, 0.12), Vector3(0, 0.74, -2.86), "wood_dark")
	Shell.window(room, Vector3(1.25, 1.55, -2.88), 0, false)
	_book_nook(room)
	_bedroom(room)
	_rug(room)
	_kitchen(room)
	_fern(room, Vector3(2.13, 0.1, -2.42), 0.86)


static func _fern(room: Node3D, at: Vector3, s: float) -> void:
	MeshKit.cylinder(room, 0.25 * s, 0.18 * s, 0.36 * s, at + Vector3.UP * 0.18 * s, "cloth_red", 12)
	MeshKit.cylinder(room, 0.28 * s, 0.275 * s, 0.085 * s, at + Vector3.UP * 0.34 * s, "hair_red", 12)
	MeshKit.cylinder(room, 0.25 * s, 0.25 * s, 0.025 * s, at + Vector3.UP * 0.382 * s, "soil_dark", 12)
	Props.place(room, "fern", at + Vector3.UP * 0.37 * s, 0.2, s * 0.79)
	Props.place(room, "plant", at + Vector3.UP * 0.38 * s, 0.4, s * 0.88)


static func _book_nook(room: Node3D) -> void:
	# Keep the shelf clear of the back wall so the pot sits inside the room.
	Props.place(room, "bookshelf", Vector3(-0.6, 0.1, -2.57))


## Bedtime books over the headboard. Nothing here asks to be touched, so the
## bed has its corner to itself.
static func _bed_shelf(room: Node3D) -> void:
	MeshKit.box(room, Vector3(1.38, 0.085, 0.38), Vector3(-3, 1.54, -2.68), "wood_dark")
	var spines := ["felt_blue", "cloth_red", "cloth_gold", "pine", "cloth_cream", "cloth_blue"]
	for i in spines.size():
		var x := -3.54 + i * 0.11
		var h := 0.37 + 0.06 * sin(2.4 * i)
		MeshKit.box(room, Vector3(0.103, h, 0.24), Vector3(x, 1.58 + h / 2, -2.66), spines[i])
		MeshKit.box(room, Vector3(0.1, 0.025, 0.013), Vector3(x, 1.65, -2.537), "gold")
	_fern(room, Vector3(-2.56, 1.58, -2.65), 0.48)


static func _bedroom(room: Node3D) -> void:
	_bed_shelf(room)
	# Patchwork on the blue blanket. Keep the pillow and headboard visible.
	for row in 4:
		for col in 4:
			var p := Vector3(-3.0 + (col - 1.5) * 0.238, 0.427, -1.735 + row * 0.23)
			var cloth := "cloth_cream" if (row + col) % 2 else ("cloth_blue" if row % 2 else "cloth_red")
			MeshKit.box(room, Vector3(0.236, 0.034, 0.227), p, cloth)
			if (row + col) % 2:
				MeshKit.box(room, Vector3(0.096, 0.009, 0.096), p + Vector3.UP * 0.02, "cloth_gold", false, PI / 4)
	# The child's own quilt and pillow, once they are sewn (room games 3, 52).
	Sewn.place(room, 3, Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(1, 1.25, 1)), Vector3(-3, .49, -1.39)), 1.0)
	Sewn.place(room, 52, Transform3D(Basis(Vector3.RIGHT, -.85), Vector3(-3, .68, -2.17)), .64)
	MeshKit.box(room, Vector3(0.99, 0.056, 0.16), Vector3(-3, 0.45, -1.965), "felt_blue")
	MeshKit.box(room, Vector3(0.96, 0.01, 0.035), Vector3(-3, 0.48, -1.943), "cloth_cream")
	var lamp := Vector3(-1.96, 0.69, -2.47)
	MeshKit.box(room, Vector3(0.55, 0.52, 0.53), lamp - Vector3.UP * 0.32, "wood", true)
	MeshKit.box(room, Vector3(0.65, 0.08, 0.6), lamp - Vector3.UP * 0.04, "wood_dark")
	MeshKit.cylinder(room, 0.05, 0.15, 0.25, lamp + Vector3.UP * 0.125, "felt_blue", 10)
	MeshKit.cylinder(room, 0.135, 0.235, 0.23, lamp + Vector3.UP * 0.34, "lantern", 12)
	MeshKit.cylinder(room, 0.14, 0.14, 0.03, lamp + Vector3.UP * 0.46, "cloth_gold", 12)
	Hearth.lamp(room, lamp + Vector3.UP * 0.34, 0.58, 0.115)


static func _rug(room: Node3D) -> void:
	# Join the bands edge to edge in a single surface. Seven stacked discs
	# left just 3 mm between colours, less than a depth step on some tablets.
	var center := Vector3(-.94, 0.115, .83)
	var bands := ["felt_blue", "cloth_cream", "cloth_red", "cloth_gold", "cloth_cream", "felt_blue", "cloth_blue"]
	var radius := [1.67, 1.59, 1.53, 1.28, 1.22, 1.15, 1.09, 0.0]
	var rim := PackedVector3Array()
	for i in 48:
		var angle := TAU * i / 48
		rim.append(Vector3(cos(angle), 0, 0.695 * sin(angle)))
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_normal(Vector3.UP)
	for i in bands.size():
		cloth.set_color(Palette.color(bands[i]))
		var hem := Vector3.DOWN * 0.015 if i == 0 else Vector3.ZERO
		for k in rim.size():
			var a := rim[k - 1]
			var b := rim[k]
			cloth.add_vertex(a * radius[i] + hem)
			cloth.add_vertex(b * radius[i] + hem)
			cloth.add_vertex(a * radius[i + 1])
			if radius[i + 1] > 0.0:
				cloth.add_vertex(a * radius[i + 1])
				cloth.add_vertex(b * radius[i] + hem)
				cloth.add_vertex(b * radius[i + 1])
	cloth.index()
	var rug := MeshInstance3D.new()
	rug.mesh = cloth.commit()
	rug.material_override = Style.flat(Color.WHITE, {"use_vertex_color": true, "pattern": 8})
	rug.position = center
	room.add_child(rug)
	for i in 30:
		var a := i * TAU / 30.0
		var p := center + Vector3(1.405 * cos(a), 0.006, 0.979 * sin(a))
		MeshKit.box(room, Vector3(0.092, 0.007, 0.092), p, "cloth_cream" if i % 2 else "cloth_gold", false, PI / 4 - a)


static func _kitchen(room: Node3D) -> void:
	# A runner between the two place settings, clear of the plates and jug.
	MeshKit.box(room, Vector3(0.29, 0.01, 1.5), TABLE + Vector3.UP * .756, "cloth_cream")
	MeshKit.box(room, Vector3(0.29, 0.29, 0.015), MEAL + Vector3(1.6, 0.713, -0.444), "cloth_cream")
	for x: float in [1.5, 1.7]:
		MeshKit.box(room, Vector3(0.025, 0.01, 1.51), MEAL + Vector3(x, 0.861, -1.2), "cloth_red")
		MeshKit.box(room, Vector3(0.025, 0.304, 0.015), MEAL + Vector3(x, 0.713, -0.438), "cloth_red")
	# A cast iron stove with a firebox and a shelf for the water jug.
	MeshKit.box(room, Vector3(0.9, 0.9, 0.7), Vector3(3.3, 0.45, -2.4), "dark", true)
	MeshKit.box(room, Vector3(1.38, 0.08, 0.8), Vector3(3.07, 0.9, -2.42), "stone_dark")
	MeshKit.box(room, Vector3(0.59, 0.35, 0.06), Vector3(3.3, 0.52, -2.04), "stone_dark")
	MeshKit.box(room, Vector3(0.45, 0.2, 0.04), Vector3(3.3, 0.52, -2.0), "lantern")
	for x: float in [3.15, 3.25, 3.35, 3.45]:
		MeshKit.box(room, Vector3(0.036, 0.23, 0.05), Vector3(x, 0.52, -1.97), "dark")
	MeshKit.cylinder(room, 0.1, 0.1, 1.72, Vector3(3.5, 1.8, -2.64), "dark", 8)
	Props.place(room, "stew_pot", Vector3(3.31, 0.94, -2.35))
	MeshKit.cylinder(room, 0.1, 0.14, 0.25, Vector3(2.7, 1.065, -2.4), "cloth_blue", 12)
	MeshKit.cylinder(room, 0.13, 0.085, 0.095, Vector3(2.7, 1.23, -2.4), "felt_blue", 12)
	MeshKit.cylinder(room, 0.094, 0.094, 0.01, Vector3(2.7, 1.281, -2.4), "glass_blue", 12)


## Match both placemats in the activity, in the order the child learned.
static func place_settings(parent: Node3D) -> void:
	for x: float in [1.18, 2.04]:
		var at := Vector3(x, 0.869, -0.86)
		MeshKit.box(parent, Vector3(0.58, 0.012, 0.59), at + Vector3(-0.015, -0.01, -0.06), "cloth_tan")
		MeshKit.box(parent, Vector3(0.092, 0.018, 0.23), at + Vector3(-0.24, 0.009, 0), "cloth_red")
		MeshKit.box(parent, Vector3(0.012, 0.006, 0.23), at + Vector3(-0.26, 0.02, 0), "cloth_cream")
		MeshKit.box(parent, Vector3(0.02, 0.019, 0.19), at + Vector3(-0.165, 0.01, 0.017), "dark")
		MeshKit.box(parent, Vector3(0.048, 0.016, 0.028), at + Vector3(-0.165, 0.01, -0.058), "dark")
		for i in 3:
			MeshKit.box(parent, Vector3(0.01, 0.012, 0.066), at + Vector3(-0.183 + 0.018 * i, 0.01, -0.083), "dark")
		MeshKit.cylinder(parent, 0.139, 0.118, 0.015, at + Vector3.UP * 0.008, "felt_blue", 18)
		Props.place(parent, "plate", at + Vector3.UP * 0.015, 0, 0.83)
		MeshKit.box(parent, Vector3(0.021, 0.019, 0.19), at + Vector3(0.174, 0.01, 0.017), "dark")
		MeshKit.sphere(parent, 0.034, at + Vector3(0.174, 0.014, -0.079), "dark", Vector3(1, 0.5, 1.36), 8, 4)
		var cup := at + Vector3(0.17, 0.067, -0.235)
		MeshKit.cylinder(parent, 0.074, 0.059, 0.135, cup, "cloth_cream", 12)
		MeshKit.cylinder(parent, 0.077, 0.077, 0.023, cup + Vector3.UP * 0.057, "felt_blue", 12)
		MeshKit.cylinder(parent, 0.061, 0.061, 0.007, cup + Vector3.UP * 0.069, "cloth_blue", 12)


## The envelope uses the cream paper and wax seal of the HUD picture.
static func letter_stand(room: Node3D, letter: Node3D) -> void:
	var at := LETTER
	for x: float in [-0.31, 0.31]:
		MeshKit.box(room, Vector3(0.08, 0.6, 0.36), at + Vector3(x, -0.34, 0), "wood_dark")
	MeshKit.box(room, Vector3(0.57, 0.16, 0.37), at + Vector3(0, -0.16, 0), "wood")
	MeshKit.box(room, Vector3(0.82, 0.085, 0.51), at - Vector3.UP * 0.04, "wood_dark")
	MeshKit.box(letter, Vector3(0.57, 0.027, 0.365), at + Vector3.UP * 0.02, "flour")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(letter, Vector3(0.33, 0.01, 0.018), at + Vector3(side * 0.14, 0.038, -0.07), "wood_dark", false, side * 0.62)
	MeshKit.cylinder(letter, 0.076, 0.076, 0.032, at + Vector3(0, 0.049, 0.035), "awning_red", 10)
