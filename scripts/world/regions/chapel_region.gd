extends Region
## The village chapel with a children's Atrium inside: low shelves of
## Scripture materials, a work table, and a prayer corner. Entering shifts
## World into its quiet mood (light, sound, a calmer HUD). Nothing here is
## scored or timed.

const ChapelArt := preload("res://scripts/world/regions/chapel_art.gd")
const Hearth := preload("res://scripts/world/hearth.gd")

var light: OmniLight3D
var _garland: Node3D
var _rose := preload("res://scripts/world/regions/rose_window.gd").new()


func build() -> void:
	# Three rooms: the Main Hall (the nave, for worship and prayer), the Atrium
	# to the east (the children's Scripture materials) and a small Library to
	# the west, joined by open doorways. Nave 7 x 10 m, door to the south.
	MeshKit.box(self, Vector3(7, 0.1, 10), Vector3(0, 0.05, 0), "wood_light")
	MeshKit.box(self, Vector3(7.2, 3.4, 0.25), Vector3(0, 1.7, -5), "stone", true)
	for side: float in [-1.0, 1.0]:
		# Side walls with a doorway into each wing.
		MeshKit.box(self, Vector3(0.25, 3.4, 4.1), Vector3(side * 3.5, 1.7, -2.95), "stone", true)
		MeshKit.box(self, Vector3(0.25, 3.4, 4.1), Vector3(side * 3.5, 1.7, 2.95), "stone", true)
		MeshKit.box(self, Vector3(0.25, 1.0, 1.8), Vector3(side * 3.5, 2.9, 0), "stone")
		for x: float in [-0.95, 0.95]:
			MeshKit.box(self, Vector3(0.36, 2.4, 0.16), Vector3(side * 3.5, 1.2, x), "stone_dark")
		for z: float in [-3.7, 3.7]:
			MeshKit.box(self, Vector3(0.4, 0.45, 2.7), Vector3(side * 3.6, 0.22, z), "stone_dark")
		for z: float in [-3.31, 3.32]:
			ChapelArt.window(self, Vector3(side * 3.64, 0.88, z), side * PI / 2, 0.93)
			ChapelArt.window(self, Vector3(side * 3.36, 0.92, z), -side * PI / 2)
		for z: float in [-2.95, 2.95]:
			MeshKit.box(self, Vector3(0.1, 0.61, 4.0), Vector3(side * 3.36, 0.39, z), "wood")
			MeshKit.box(self, Vector3(0.16, 0.08, 4.05), Vector3(side * 3.35, 0.72, z), "wood_dark")
		for z: float in [-4.3, 4.4]:
			MeshKit.box(self, Vector3(0.5, 2.6, 0.55), Vector3(side * 3.85, 1.3, z), "stone_dark")
			MeshKit.box(self, Vector3(0.42, 0.5, 0.5), Vector3(side * 3.8, 2.75, z), "stone_dark").rotation.z = side * 0.5
	var cutaway := group_node("Cutaway")
	# Lift the walls for the camera, but leave the front door as the way out.
	for x: float in [-2.2, 2.2]:
		MeshKit.box(cutaway, Vector3(2.6, 3.4, 0.25), Vector3(x, 1.7, 5), "stone")
		MeshKit.solid(self, Vector3(2.6, 3.4, 0.25), Vector3(x, 1.7, 5), 0, MeshKit.LAYER_INVISIBLE)
		MeshKit.solid(cutaway, Vector3(2.6, 3.4, 0.25), Vector3(x, 1.7, 5), 0, MeshKit.LAYER_FRONT)
	MeshKit.solid(cutaway, Vector3(5.6, 2.4, 10.8), Vector3(0, 4.6, 0), 0, MeshKit.LAYER_FRONT)
	ChapelArt.entrance(cutaway)
	ChapelArt.roof(cutaway, Vector3(0, 3.4, 0), 7.8, 2.6, 10.8)
	ChapelArt.rose(cutaway, Vector3(0, 4.5, 5.47), 0.88, _rose)
	ChapelArt.belfry(self)
	# From the grove the camera comes in front of the belfry and the nave's
	# corners, never beside them.
	MeshKit.solid(self, Vector3(5.0, 6.0, 2.2), Vector3(0, 3.0, -6.2), 0.0, MeshKit.LAYER_ROOF)
	MeshKit.solid(self, Vector3(9.8, 6.0, 1.0), Vector3(0, 3.0, -4.9), 0.0, MeshKit.LAYER_ROOF)
	MeshKit.box(self, Vector3(2.4, 0.1, 1.08), Vector3(0, 0.05, 5.54), "stone")
	MeshKit.box(self, Vector3(2.62, 0.06, 0.4), Vector3(0, 0.03, 6.22), "stone_dark")
	_wing(cutaway, -1.0, 3.1) # Library
	_wing(cutaway, 1.0, 4.1) # Atrium

	_main_hall()
	_atrium(Vector3(5.55, 0, 0))
	_library(Vector3(-5.05, 0, 0))

	for at: Vector3 in [Vector3(0, 2.8, 0), Vector3(5.55, 2.4, 0), Vector3(-5.05, 2.4, 0)]:
		var l := OmniLight3D.new()
		l.position = at
		l.light_color = Color("ffd9a0")
		l.omni_range = 8.0 if at.x == 0.0 else 5.0
		l.light_energy = 0.0
		l.add_to_group("chapel_light")
		add_child(l)
		if light == null:
			light = l

	# Outside.
	for f: Array in [[-4.24, 6.28, "flowers_a"], [-2.74, 6.45, "flowers_b"], [2.54, 6.08, "flowers_b"], [3.39, 6.44, "flowers_a"], [-5.4, 3.1, "bush_flowers"], [6.8, 3.19, "bush"]]:
		Props.place(self, f[2], Vector3(f[0], 0, f[1]), f[0])
	# Stepping stones from the village path up to the door.
	for i in 3:
		Props.place(self, "stepping_stone" if i % 2 == 0 else "stepping_stone_b", Vector3(0.1 * (i % 2), 0, 7.2 + i * 1.0), i * 0.7)
	Props.place(self, "tree_a", Vector3(-8.6, 0, 4.6), 0.7)
	CraftedProps.birdbath(self, Vector3(-3.54, 0, 5.88))
	for side: float in [-1.0, 1.0]:
		CraftedProps.flower_pot(self, Vector3(side * 1.68, 0, 5.8), "flower_white", 1.1)
	Props.place(self, "tree_b", Vector3(-13.2, 0, -11.5), 0.2) # past the grove, not between it and the camera
	_pew(Vector3(5.54, 0, 3.25), true)

	add_clearing(Vector3(0.5, 0, 0), Vector2(15.2, 10.8))
	add_clearing(Vector3(0, 0, -6.2), Vector2(2.8, 2.8))
	path([Vector3(0, 0, 5.3), Vector3(0.1, 0, 8.2)], 2.4)
	clearings.append({"a": Vector2(position.x, position.z + 6.5), "b": Vector2(position.x, position.z + 10.0), "width": 1.6})
	add_anchor("chapel_door", Vector3(0, 0, 7.2), 0.0)
	Days.day_started.connect(func(_d: int) -> void: _ring_if_sunday())
	_ring_if_sunday.call_deferred()
	# On Sundays the neighbours gather on either side of the path to the door.
	add_anchor("chapel_miriam", Vector3(-1.9, 0, 8.6), -PI / 2.0 - 0.3)
	add_anchor("chapel_tobias", Vector3(1.9, 0, 8.2), PI / 2.0 + 0.2)
	add_anchor("chapel_ruth", Vector3(2.5, 0, 9.6), PI / 2.0 + 0.6)
	add_anchor("chapel_amos", Vector3(-2.6, 0, 9.9), -PI / 2.0 - 0.6)
	add_discovery_zone(Vector3(0, 1, 2), Vector3(16, 3, 16))
	# One interior across all three rooms, so the roofs stay lifted while the
	# child walks between them.
	StaticBatch.merge(cutaway, 40.0) # the cutaway hides and shows as one
	cutaway.add_child(preload("res://scripts/world/regions/chapel_bell.gd").new())
	_garland = Node3D.new()
	_garland.name = "HarvestGarland"
	cutaway.add_child(_garland)
	add_interior("chapel", Vector3(0, 1.5, -0.2), Vector3(6.6, 3, 9.4), [cutaway]).add_box(Vector3(5.55, 1.5, 0), Vector3(3.9, 3, 4.5)).add_box(Vector3(-5.05, 1.5, 0), Vector3(2.9, 3, 4.5))
	add_camera_zone(Vector3(0, 1.5, -0.2), Vector3(6.6, 3, 9.4), {"pitch": 56.0, "distance": 9.5, "fov": 44.0}).add_box(Vector3(5.55, 1.5, 0), Vector3(3.9, 3, 4.5)).add_box(Vector3(-5.05, 1.5, 0), Vector3(2.9, 3, 4.5))
	add_place_zone("chapel_hall", Vector3(0, 1.5, -0.2), Vector3(6.6, 3, 9.4))
	add_place_zone("atrium", Vector3(5.55, 1.5, 0), Vector3(3.7, 3, 4.4))
	add_place_zone("library", Vector3(-5.05, 1.5, 0), Vector3(2.7, 3, 4.4))


## On Sunday mornings the bells ring out over the valley.
func _ring_if_sunday() -> void:
	if not Days.is_sunday() or not is_inside_tree():
		return
	var morning := Days.current_day
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and Days.current_day == morning:
		SoundSpot.once(self, "bells", Vector3(0, 7.0, -2.0), 140.0, -3.0)


## The pattern made with Mrs. Ruth hangs round the doorway. Older gardens
## recorded the day alone, so they get the original two-colour garland.
func sync_with_world() -> void:
	_rose.sync()
	_garland.visible = WorldState.has_fact("season3.harvest_garland_day")
	if not _garland.visible or _garland.get_child_count() > 0:
		return
	var pattern: Variant = WorldState.get_fact("season3.garland_pattern")
	if not pattern is Array or pattern.is_empty():
		pattern = ["flower_yellow", "flower_red"]
	var colors := {"flower_red": "awning_red", "flower_yellow": "flower_yellow", "flower_blue": "flower_blue"}
	var count := 12 if pattern.size() == 4 else 10
	for i in count:
		var angle := PI * i / (count - 1)
		var pos := Vector3(-1.13 * cos(angle), 2.18 + 1.02 * sin(angle), 5.48)
		MeshKit.sphere(_garland, 0.23, pos, "pine", Vector3(1, 1, 0.55))
		var color: String = colors.get(pattern[i % pattern.size()], "flower_yellow")
		for k in 5:
			var a := TAU * k / 5
			MeshKit.sphere(_garland, 0.085, pos + Vector3(cos(a) * 0.09, sin(a) * 0.09, 0.12), color)
		MeshKit.sphere(_garland, 0.063, pos + Vector3(0, 0, 0.19), "cloth_cream")
	StaticBatch.merge(_garland, 40.0)


## A single-storey wing off one side of the nave (`side` -1 west, 1 east),
## `width` metres deep, with its own window and a roof that lifts away inside.
func _wing(cutaway: Node3D, side: float, width: float) -> void:
	var cx := side * (3.5 + width / 2.0)
	var outer := side * (3.5 + width)
	MeshKit.box(self, Vector3(width, 0.1, 4.8), Vector3(cx, 0.05, 0), "wood_light")
	MeshKit.box(self, Vector3(0.25, 3.0, 4.8), Vector3(outer, 1.5, 0), "stone", true)
	MeshKit.box(self, Vector3(width, 3.0, 0.25), Vector3(cx, 1.5, -2.4), "stone", true)
	MeshKit.box(cutaway, Vector3(width, 3.0, 0.25), Vector3(cx, 1.5, 2.4), "stone")
	MeshKit.solid(self, Vector3(width, 3.0, 0.25), Vector3(cx, 1.5, 2.4), 0, MeshKit.LAYER_INVISIBLE)
	MeshKit.solid(cutaway, Vector3(width, 4.2, 0.25), Vector3(cx, 2.1, 2.4), 0, MeshKit.LAYER_FRONT)
	MeshKit.box(self, Vector3(0.4, 0.45, 5.0), Vector3(outer + side * 0.1, 0.22, 0), "stone_dark")
	ChapelArt.window(self, Vector3(outer + side * 0.14, 0.78, 0), side * PI / 2)
	ChapelArt.roof(cutaway, Vector3(cx, 3, 0), width + 0.5, 1.3, 5.4)
	MeshKit.solid(self, Vector3(width, 1.3, 0.8), Vector3(cx, 3.65, -2.3), 0.0, MeshKit.LAYER_ROOF)
	MeshKit.box(cutaway, Vector3(width + 0.08, 0.44, 0.22), Vector3(cx, 0.22, 2.47), "stone_dark")
	if side < 0:
		ChapelArt.window(cutaway, Vector3(cx, 0.65, 2.55), 0, 1.08)
	else:
		for x: float in [-0.75, 0.75]:
			ChapelArt.window(cutaway, Vector3(cx + x, 0.85, 2.55), 0, 0.91)


## The Main Hall: pews either side of a red runner, the altar with its cross
## and candles, a lectern with the open Bible, and a cushion for sitting quietly.
func _main_hall() -> void:
	ChapelArt.window_light(self, _rose.light)
	_rose.easel(self)
	MeshKit.box(self, Vector3(1.0, 0.012, 7.4), Vector3(0, 0.11, 0.9), "cloth_red")
	for side: float in [-1.0, 1.0]:
		ChapelArt.window(self, Vector3(side * 1.83, 0.94, -4.84), 0, 1.09)
		MeshKit.box(self, Vector3(0.055, 0.01, 7.37), Vector3(side * 0.41, 0.12, 0.9), "cloth_gold")
		for z: float in [-2.58, 4.39]:
			MeshKit.box(self, Vector3(0.15, 0.01, 0.15), Vector3(side * 0.18, 0.12, z), "cloth_cream", false, PI / 4)
		for z: float in [1.7, 3.1]:
			_pew(Vector3(side * 1.65, 0, z))
	# Ivory hanging behind the cross, with a gold hem on either side.
	MeshKit.box(self, Vector3(1.52, 0.07, 0.09), Vector3(0, 3.23, -4.8), "wood_dark")
	MeshKit.box(self, Vector3(1.22, 2.1, 0.02), Vector3(0, 2.15, -4.85), "cloth_cream")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(0.055, 2.1, 0.03), Vector3(side * 0.53, 2.15, -4.84), "cloth_gold")
		CraftedProps.flower_pot(self, Vector3(side * 1.24, 0.22, -4.16), "flower_white")
	# Altar.
	MeshKit.box(self, Vector3(3.2, 0.12, 1.6), Vector3(0, 0.16, -4.1), "stone")
	MeshKit.box(self, Vector3(1.4, 0.8, 0.7), Vector3(0, 0.6, -4.1), "wood", true)
	MeshKit.box(self, Vector3(1.5, 0.04, 0.8), Vector3(0, 1.02, -4.1), "white")
	MeshKit.box(self, Vector3(0.3, 0.42, 0.03), Vector3(0, 0.78, -3.7), "cloth_green")
	for x: float in [-0.5, 0.5]:
		MeshKit.cylinder(self, 0.06, 0.08, 0.06, Vector3(x, 1.07, -4.2), "gold", 8)
		MeshKit.cylinder(self, 0.035, 0.035, 0.3, Vector3(x, 1.25, -4.2), "white", 8)
		MeshKit.sphere(self, 0.03, Vector3(x, 1.43, -4.2), "lantern", Vector3(0.8, 1.4, 0.8), 6, 3)
		Hearth.lamp(self, Vector3(x, 1.43, -4.2), 0.38, 1.045)
	MeshKit.box(self, Vector3(0.42, 0.06, 0.3), Vector3(0, 1.07, -4.0), "roof_red")
	MeshKit.box(self, Vector3(0.12, 1.3, 0.06), Vector3(0, 2.4, -4.793), "wood_dark")
	MeshKit.box(self, Vector3(0.7, 0.12, 0.06), Vector3(0, 2.65, -4.78), "wood_dark")
	# Lectern with the open Bible.
	MeshKit.box(self, Vector3(0.12, 1.0, 0.12), Vector3(-2.0, 0.6, -3.0), "wood_dark")
	MeshKit.box(self, Vector3(0.5, 0.06, 0.4), Vector3(-2.0, 0.1, -3.0), "wood_dark")
	var top := MeshKit.box(self, Vector3(0.6, 0.05, 0.45), Vector3(-2.0, 1.15, -3.0), "wood")
	top.rotation.x = -0.35
	for x: float in [-0.13, 0.13]:
		var page := MeshKit.box(self, Vector3(0.25, 0.02, 0.34), Vector3(-2.0 + x, 1.19, -3.0), "white")
		page.rotation.x = -0.35
		page.rotation.z = -x * 0.6
	MeshKit.solid(self, Vector3(0.6, 1.2, 0.5), Vector3(-2.0, 0.6, -3.0))
	Props.place(self, "cushion", Vector3(0, 0.1, -3.0))
	var sit := Interactable.create(self, Vector3(0, 0, -2.6), "Sit quietly", _sit_at_altar, 0.5, 1.2)
	sit.round_thing(Vector3(0, 0.18, -3.0), Vector2(0.6, 0.24)) # the cushion
	sit.reach = 1.5
	sit.is_seat = true


func _sit_at_altar() -> void:
	# Keep the cross, candles and child together in frame. Stop the
	# see-through in front of the cushion, well short of the altar itself.
	var seat := to_global(Vector3(0, 0.28, -3.0))
	get_tree().call_group("main", "take_seat", seat, 0.0, true,
		to_global(Vector3(0.12, 1.39, -3.74)), 5.05, 21.0, 37.0, seat + Vector3(0, 0.57, 0.5))


func _pew(at: Vector3, outside := false) -> void:
	if not outside:
		var side := signf(at.x)
		RestSpots.offer(self, at + Vector3(-side * 0.32, 0.49, -0.08), 0.0, "Sit in the pew",
			at + Vector3(-side * 0.8, 1.19, -1.14), 5.0, 17.0, -side * 22.0, 0.6)
	var back := -0.22 if outside else 0.22
	MeshKit.box(self, Vector3(2.08, 0.095, 0.13), at + Vector3(0, 1.04, back), "wood_dark")
	MeshKit.box(self, Vector3(2.0, 0.08, 0.45), at + Vector3(0, 0.45, 0), "wood")
	for x: float in [-0.76, 0.76]:
		MeshKit.box(self, Vector3(0.1, 0.1, 0.08), at + Vector3(x, 0.77, back), "gold").rotation.z = PI / 4
	MeshKit.box(self, Vector3(2.0, 0.5, 0.06), at + Vector3(0, 0.78, back), "wood")
	for x: float in [-0.95, 0.95]:
		MeshKit.box(self, Vector3(0.07, 0.95, 0.5), at + Vector3(x, 0.48, 0.02), "wood_dark")
	MeshKit.solid(self, Vector3(2.0, 0.95, 0.55), at + Vector3(0, 0.48, 0.02))


## The Atrium: the shelf of Scripture materials and a low work table on a rug,
## everything at a child's height.
func _atrium(c: Vector3) -> void:
	# The work table sits to the south, leaving a clear way from the doorway
	# to the shelf.
	Props.place(self, "rug_oval", c + Vector3(-0.95, 0.1, 1.45))
	Props.place(self, "table_low", c + Vector3(-0.95, 0.1, 1.45))
	MeshKit.box(self, Vector3(1.2, 0.01, 0.75), c + Vector3(-0.95, 0.44, 1.45), "felt_blue")
	preload("res://scripts/world/regions/chapel_keepsake.gd").install(self, c + Vector3(-0.95, 0.445, 1.45))
	# A rose above the stories and a matching pair of small windows.
	ChapelArt.rose(self, c + Vector3(-0.3, 2.13, -2.24), 0.67, _rose)
	for side: float in [-1.0, 1.0]:
		ChapelArt.window(self, c + Vector3(-0.3 + side * 1.12, 1.47, -2.24), 0, 0.6)
		ChapelArt.window(self, c + Vector3(1.9, 1.36, side * 1.06), -PI / 2, 0.72)
	# Two shelves: the stories of God's people and of Jesus' life along the
	# east wall, and the parables Jesus told along the north wall.
	_shelf(c + Vector3(1.6, 0, 0), 4.0)
	_material_trays(c + Vector3(1.6, 0.88, 0), "east", 3.7)
	_shelf(c + Vector3(-0.3, 0, -1.97), 2.9, true)
	_material_trays(c + Vector3(-0.3, 0.88, -1.97), "north", 2.7)
	MeshKit.cylinder(self, 0.12, 0.1, 0.2, c + Vector3(0.95, 0.15, 1.95), "roof_red", 8)
	MeshKit.sphere(self, 0.26, c + Vector3(0.95, 0.45, 1.95), "leaf", Vector3.ONE, 8, 5)


## The Library: bookshelves, a reading nook with cushions and a lamp, and a
## shelf of books a child can open and have read aloud.
func _library(c: Vector3) -> void:
	for i in 2:
		CraftedProps.bookcase(self, c + Vector3(-0.72 + i * 1.38, 0.1, -1.98), PI, 7 + i)
	CraftedProps.bookcase(self, c + Vector3(-1.22, 0.1, 1.1), PI / 2.0, 3)
	Props.place(self, "rug_oval", c + Vector3(0.2, 0.1, 0.4))
	for p: Vector3 in [Vector3(-0.2, 0.1, 1.2), Vector3(0.6, 0.1, 1.4)]:
		Props.place(self, "cushion", c + p)
	# A small reading table with a lamp and a stack of books.
	var t := c + Vector3(-0.95, 0, -0.75)
	MeshKit.cylinder(self, 0.32, 0.32, 0.05, t + Vector3(0, 0.55, 0), "wood", 14)
	MeshKit.cylinder(self, 0.05, 0.08, 0.5, t + Vector3(0, 0.3, 0), "wood_dark", 8)
	MeshKit.cylinder(self, 0.04, 0.06, 0.3, t + Vector3(0.12, 0.72, -0.05), "gold", 8)
	MeshKit.cylinder(self, 0.08, 0.15, 0.14, t + Vector3(0.12, 0.92, -0.05), "lantern", 10)
	Hearth.lamp(self, t + Vector3(0.12, 0.92, -0.05), 0.5, 0.585)
	Props.place(self, "books", t + Vector3(-0.12, 0.58, 0.1), 0.4)
	MeshKit.solid(self, Vector3(0.7, 0.6, 0.7), t + Vector3(0, 0.3, 0))
	var read := Interactable.create(self, c + Vector3(0.1, 0, -0.2), "Choose a book", func() -> void:
		get_tree().call_group("main", "open_library"), 0.5, 1.3)
	read.round_thing(t + Vector3(0, 0.5, 0), Vector2(0.7, 1.0)) # the reading table and its lamp
	read.reach = 1.85
	read.icon = "book"
	read.tap_box(c + Vector3(0, 1.05, -1.9), Vector3(2.9, 2.1, 0.78))
	read.tap_box(c + Vector3(-1.2, 1.05, 1.1), Vector3(0.8, 2.1, 1.55))
	read.tap_box(t + Vector3(0, 0.53, 0), Vector3(0.93, 1.04, 0.93))


func _shelf(at: Vector3, length: float, along_x := false) -> void:
	var body := Vector3(length, 0.85, 0.6) if along_x else Vector3(0.6, 0.85, length)
	var band := Vector3(length, 0.04, 0.62) if along_x else Vector3(0.62, 0.04, length)
	MeshKit.box(self, body, at + Vector3(0, 0.43, 0), "wood", true)
	MeshKit.box(self, band, at + Vector3(0, 0.45, 0), "wood_dark")


## A little model on each tray showing its story, so a child who can't read
## can still find the one they want.
func _tray_picture(at: Vector3, kind: String) -> void:
	var r := Node3D.new()
	r.position = at
	add_child(r)
	match kind:
		"donkey":
			MeshKit.box(r, Vector3(0.2, 0.09, 0.08), Vector3(0, 0.13, 0), "stone")
			MeshKit.box(r, Vector3(0.07, 0.1, 0.06), Vector3(-0.12, 0.2, 0), "stone")
			for x: float in [-0.07, 0.07]:
				for z: float in [-0.03, 0.03]:
					MeshKit.box(r, Vector3(0.025, 0.09, 0.025), Vector3(x, 0.045, z), "dark")
		"mustard":
			MeshKit.cylinder(r, 0.008, 0.012, 0.28, Vector3(0, 0.14, 0), "leaf", 5)
			for p: Vector3 in [Vector3(0, 0.3, 0), Vector3(-0.06, 0.25, 0.02), Vector3(0.06, 0.24, -0.02), Vector3(0.03, 0.28, 0.04)]:
				MeshKit.sphere(r, 0.035, p, "flower_yellow", Vector3.ONE, 6, 3)
		"bowl":
			MeshKit.cylinder(r, 0.12, 0.08, 0.08, Vector3(0, 0.04, 0), "roof_red", 10)
			MeshKit.sphere(r, 0.11, Vector3(0, 0.1, 0), "cloth_cream", Vector3(1, 0.55, 1), 10, 5)
		"sheep":
			_little_sheep(r, Vector3.ZERO)
		"boat":
			MeshKit.box(r, Vector3(0.28, 0.06, 0.12), Vector3(0, 0.05, 0), "wood")
			MeshKit.cylinder(r, 0.008, 0.008, 0.24, Vector3(0, 0.18, 0), "wood_dark", 4)
			MeshKit.box(r, Vector3(0.01, 0.14, 0.1), Vector3(0.02, 0.2, 0), "white")
		"storm":
			# A little boat tipped on a big blue wave.
			MeshKit.box(r, Vector3(0.3, 0.05, 0.16), Vector3(0, 0.025, 0), "cloth_blue")
			var tipped := Node3D.new()
			tipped.rotation.z = 0.3
			tipped.position = Vector3(0, 0.05, 0)
			r.add_child(tipped)
			MeshKit.box(tipped, Vector3(0.22, 0.05, 0.1), Vector3(0, 0.03, 0), "wood")
			MeshKit.cylinder(tipped, 0.007, 0.007, 0.2, Vector3(0, 0.15, 0), "wood_dark", 4)
		"loaves":
			MeshKit.cylinder(r, 0.13, 0.1, 0.07, Vector3(0, 0.035, 0), "roof_thatch", 10)
			for p: Vector3 in [Vector3(-0.05, 0.08, -0.03), Vector3(0.05, 0.08, -0.02), Vector3(0, 0.08, 0.05), Vector3(-0.02, 0.11, 0), Vector3(0.06, 0.1, 0.05)]:
				MeshKit.sphere(r, 0.04, p, "roof_thatch", Vector3(1, 0.7, 1), 6, 3)
		"shepherd":
			MeshKit.cylinder(r, 0.04, 0.06, 0.2, Vector3(-0.06, 0.1, 0), "cloth_cream", 8)
			MeshKit.sphere(r, 0.035, Vector3(-0.06, 0.23, 0), "skin_2", Vector3.ONE, 8, 4)
			MeshKit.cylinder(r, 0.006, 0.006, 0.26, Vector3(-0.12, 0.13, 0), "wood_dark", 4)
			_little_sheep(r, Vector3(0.08, 0, 0.02), 0.7)
		"world":
			# The world God made: blue seas and green land.
			MeshKit.sphere(r, 0.11, Vector3(0, 0.12, 0), "water", Vector3.ONE, 12, 6)
			for p: Vector3 in [Vector3(0.05, 0.17, 0.06), Vector3(-0.07, 0.1, 0.06), Vector3(0.02, 0.06, -0.09)]:
				MeshKit.sphere(r, 0.045, p, "leaf", Vector3(1, 0.6, 1), 6, 3)
		"ark":
			MeshKit.box(r, Vector3(0.3, 0.07, 0.13), Vector3(0, 0.05, 0), "wood_dark")
			MeshKit.box(r, Vector3(0.16, 0.07, 0.09), Vector3(0, 0.12, 0), "wood")
			MeshKit.box(r, Vector3(0.19, 0.025, 0.12), Vector3(0, 0.17, 0), "roof_red")
		"manger":
			for x: float in [-0.08, 0.08]:
				MeshKit.box(r, Vector3(0.02, 0.1, 0.1), Vector3(x, 0.05, 0), "wood_dark")
			MeshKit.box(r, Vector3(0.22, 0.06, 0.11), Vector3(0, 0.11, 0), "wood")
			MeshKit.box(r, Vector3(0.2, 0.02, 0.09), Vector3(0, 0.145, 0), "roof_thatch")
			MeshKit.sphere(r, 0.05, Vector3(0.02, 0.17, 0), "cloth_cream", Vector3(1.4, 0.7, 0.8), 8, 4)
			MeshKit.sphere(r, 0.028, Vector3(-0.07, 0.18, 0), "skin_2", Vector3.ONE, 8, 4)
		"children":
			# Three little children in a row.
			for k in 3:
				var x := (k - 1) * 0.08
				MeshKit.cylinder(r, 0.026, 0.035, 0.12, Vector3(x, 0.06, 0), ["cloth_red", "cloth_gold", "cloth_green"][k], 8)
				MeshKit.sphere(r, 0.026, Vector3(x, 0.15, 0), "skin_2", Vector3.ONE, 8, 4)
		"tree":
			MeshKit.cylinder(r, 0.015, 0.022, 0.16, Vector3(0, 0.08, 0), "trunk", 6)
			MeshKit.sphere(r, 0.1, Vector3(0, 0.22, 0), "leaf", Vector3(1, 0.85, 1), 8, 5)
		"wheat":
			for k in 5:
				var p := Vector3((k - 2) * 0.03, 0, (k % 2) * 0.03 - 0.015)
				MeshKit.cylinder(r, 0.004, 0.004, 0.2, p + Vector3(0, 0.1, 0), "roof_thatch", 4)
				MeshKit.sphere(r, 0.016, p + Vector3(0, 0.22, 0), "gold", Vector3(1, 2.2, 1), 6, 3)
		"embrace":
			# A father with his arms round his son, home again.
			MeshKit.cylinder(r, 0.04, 0.06, 0.2, Vector3(-0.03, 0.1, 0), "cloth_cream", 8)
			MeshKit.sphere(r, 0.035, Vector3(-0.03, 0.23, 0), "skin_2", Vector3.ONE, 8, 4)
			MeshKit.cylinder(r, 0.035, 0.05, 0.17, Vector3(0.05, 0.085, 0), "cloth_red", 8)
			MeshKit.sphere(r, 0.032, Vector3(0.05, 0.2, 0), "skin_2", Vector3.ONE, 8, 4)
		"tomb":
			# A rock tomb with its round stone rolled aside, facing the room.
			MeshKit.sphere(r, 0.14, Vector3(0, 0.06, 0), "stone", Vector3(1.1, 0.9, 0.8), 10, 5)
			MeshKit.box(r, Vector3(0.07, 0.09, 0.02), Vector3(0, 0.045, 0.11), "dark")
			MeshKit.cylinder(r, 0.05, 0.05, 0.02, Vector3(0.11, 0.05, 0.1), "stone_dark", 12).rotation.x = PI / 2.0


func _little_sheep(r: Node3D, at: Vector3, s := 1.0) -> void:
	for p: Vector3 in [Vector3(-0.04, 0.09, 0), Vector3(0.04, 0.09, 0), Vector3(0, 0.11, 0)]:
		MeshKit.sphere(r, 0.055 * s, at + p * s, "white", Vector3.ONE, 8, 4)
	MeshKit.sphere(r, 0.03 * s, at + Vector3(-0.09, 0.11, 0) * s, "dark", Vector3.ONE, 6, 3)
	for x: float in [-0.04, 0.04]:
		MeshKit.cylinder(r, 0.008 * s, 0.008 * s, 0.06 * s, at + Vector3(x, 0.03, 0) * s, "dark", 4)


## One tray per material listed in content/world/atrium_shelf.json for
## `shelf` ("east": a shelf running north-south; "north": one running
## east-west), spread over `length` metres and centred on `base`.
func _material_trays(base: Vector3, shelf: String, length: float) -> void:
	var items: Array = Content.get_world("atrium_shelf").get("items", []).filter(func(it: Dictionary) -> bool: return str(it.get("shelf", "east")) == shelf)
	if items.is_empty():
		return
	var north := shelf == "north"
	# Trays share the shelf's length, closer together as more are added.
	var spacing := minf(1.0, length / items.size())
	var along := Vector3(1, 0, 0) if north else Vector3(0, 0, 1)
	# Where the child stands to choose: in front of the tray, on the floor.
	var stand := Vector3(0, -0.88, 0.9) if north else Vector3(-0.9, -0.88, 0)
	for i in items.size():
		var item: Dictionary = items[i]
		var at := base + along * (i - (items.size() - 1) / 2.0) * spacing
		MeshKit.box(self, Vector3(spacing * 0.8, 0.06, 0.5) if north else Vector3(0.5, 0.06, spacing * 0.8), at, "wood_light")
		MeshKit.box(self, Vector3(spacing * 0.7, 0.02, 0.44) if north else Vector3(0.44, 0.02, spacing * 0.7), at + Vector3(0, 0.04, 0), item.get("tray_color", "cloth_cream"))
		_tray_picture(at + Vector3(0, 0.05, 0), str(item.get("picture", "")))
	# One broad target for each shelf. Choose the actual story from covers.
	var use := Interactable.create(self, base + stand, "Choose a story", func() -> void:
		get_tree().call_group("main", "open_story_shelf", shelf, to_global(Vector3(4.6, 0.6, 1.45))), 0.28, 1.5)
	use.icon = "book"
	use.reach = 2.1
	use.tap_box(base + Vector3.DOWN * 0.15, Vector3(length + 0.15, 1.46, 0.88) if north else Vector3(0.88, 1.46, length + 0.15))
	for item: Dictionary in items:
		use.guide_jobs.append(item.activity)
