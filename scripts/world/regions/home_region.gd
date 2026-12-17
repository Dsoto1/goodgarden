extends Region
## The child's cottage and yard: today's letter, the supper table (practical
## life), and the bed where a day ends. Interior-lite: the roof and front wall
## lift away while the child is inside.

var _letter: Node3D
var _letter_use: Interactable
var _table_settings: Node3D
var _vase: Node3D
var _smoke: GPUParticles3D
var _blank_boards: Node3D # boards waiting on the sign bench
var _name_signs: Node3D # the signs the child has made
var _poured: Node3D # glasses of water on the table, on a day the water is poured
var _shopping: Node3D # what the child bought at the market today, on the table
var _nest_eggs: Node3D # eggs waiting in the nest box, until collected today
var _egg_baskets: Node3D # the baskets of eggs, on a day they are collected
## The little surprises in the jobs at home (a hidden egg, a supper guest).
var surprises: HomeSurprises
## What the child has grown, found and caught, kept by the west wall.
var keepsakes: HomeKeepsakes


func build() -> void:
	# Floor and walls (8 x 6 m, door facing the camera to the south).
	MeshKit.box(self, Vector3(8, 0.1, 6), Vector3(0, 0.05, 0), "wood_light")
	MeshKit.box(self, Vector3(8.2, 2.6, 0.2), Vector3(0, 1.3, -3), "plaster", true)
	MeshKit.box(self, Vector3(0.2, 2.6, 6), Vector3(-4, 1.3, 0), "plaster", true)
	MeshKit.box(self, Vector3(0.2, 2.6, 6), Vector3(4, 1.3, 0), "plaster", true)
	for x: float in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(0.25, 2.6, 0.25), Vector3(x * 4, 1.3, 3), "wood_dark")
		MeshKit.box(self, Vector3(0.25, 2.6, 0.25), Vector3(x * 4, 1.3, -3), "wood_dark")
	var cutaway := group_node("Cutaway")
	for x: float in [-2.35, 2.35]:
		MeshKit.box(cutaway, Vector3(3.3, 2.6, 0.2), Vector3(x, 1.3, 3), "plaster", true)
		MeshKit.box(cutaway, Vector3(0.9, 0.8, 0.06), Vector3(x, 1.5, 3.12), "glass")
		MeshKit.box(cutaway, Vector3(1.1, 0.1, 0.16), Vector3(x, 1.05, 3.15), "wood_dark")
	MeshKit.box(cutaway, Vector3(1.4, 0.5, 0.2), Vector3(0, 2.35, 3), "plaster")
	MeshKit.box(cutaway, Vector3(1.6, 0.14, 0.3), Vector3(0, 2.1, 3.05), "wood_dark")
	MeshKit.roof(cutaway, 7.0, 1.9, 9.0, Vector3(0, 3.55, 0), "roof_red", PI / 2.0)
	MeshKit.box(cutaway, Vector3(0.7, 1.6, 0.7), Vector3(2.4, 4.0, -1.2), "stone")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(0.06, 0.8, 0.9), Vector3(side * 4.12, 1.5, 0), "glass")
	_cottage_details(cutaway)
	# Doorstep and a little path.
	MeshKit.box(self, Vector3(1.6, 0.12, 0.8), Vector3(0, 0.06, 3.5), "stone")

	# Bed (end the day).
	Props.place(self, "bed", Vector3(-3.0, 0.1, -1.9))
	var bed := Interactable.create(self, Vector3(-2.9, 0, -0.5), "Rest until morning", func() -> void:
		get_tree().call_group("main", "request_rest"), 0.6, 1.4)
	bed.reach = 1.6

	# Supper table (practical life) with two stools.
	Props.place(self, "table", Vector3(1.6, 0.1, -1.2))
	for dx: float in [-1.05, 1.05]:
		Props.place(self, "stool", Vector3(1.6 + dx, 0.1, -1.2))
	# A jug on the kitchen counter: pouring water for supper.
	MeshKit.cylinder(self, 0.09, 0.11, 0.24, Vector3(2.75, 1.04, -2.45), "cloth_blue", 10)
	_shopping = group_node("Shopping")
	MeshKit.sphere(_shopping, 0.09, Vector3(2.15, 0.93, -1.0), "bread", Vector3(1, 0.7, 1), 8, 4)
	MeshKit.sphere(_shopping, 0.05, Vector3(2.35, 0.92, -0.95), "white", Vector3(1, 1.3, 1), 6, 4)
	_poured = group_node("PouredGlasses")
	for k in 3:
		MeshKit.cylinder(_poured, 0.045, 0.04, 0.12, Vector3(1.25 + k * 0.35, 0.9, -1.2), "glass_blue", 8)
	_dress_up_peg(Vector3(3.86, 0, 1.4))
	var pour := Interactable.create(self, Vector3(2.75, 0, -1.6), "Pour water for supper", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_pour_water", Vector3(2.75, 1.0, -2.4) + position), 0.6, 1.5)
	pour.conditions = [{"not": {"fact": "home.poured_day", "is_today": true}}]
	pour.guide_jobs.append("home_pour_water")
	var table := Interactable.create(self, Vector3(1.6, 0, -0.4), "Set the table", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_set_table", Vector3(1.6, 0.8, -1.2) + position), 0.7, 1.5)
	table.conditions = [{"not": {"fact": "home.table_set_day", "is_today": true}}]
	table.guide_jobs.assign(["home_set_table", "home.table_set_day"])
	table.reach = 1.8
	_table_settings = group_node("TableSettings")
	for dx: float in [-0.4, 0.4]:
		Props.place(_table_settings, "plate", Vector3(1.6 + dx, 0.86, -0.9))
		Props.place(_table_settings, "bowl", Vector3(1.6 + dx + 0.22, 0.86, -1.15))
		MeshKit.box(_table_settings, Vector3(0.12, 0.01, 0.18), Vector3(1.6 + dx - 0.25, 0.86, -0.9), "cloth_red")
	_vase = group_node("Vase")
	MeshKit.cylinder(_vase, 0.06, 0.08, 0.2, Vector3(1.6, 0.96, -1.45), "cloth_blue", 8)
	MeshKit.flowers(_vase, Vector3(1.6, 0.76, -1.45), 0.05, 4, 3)

	# Today's letter on a little stand by the door.
	MeshKit.box(self, Vector3(0.6, 0.6, 0.4), Vector3(-1.3, 0.3, 2.5), "wood")
	_letter = group_node("Letter")
	MeshKit.box(_letter, Vector3(0.36, 0.03, 0.26), Vector3(-1.3, 0.63, 2.5), "cloth_cream")
	MeshKit.cylinder(_letter, 0.05, 0.05, 0.02, Vector3(-1.3, 0.65, 2.5), "roof_red", 8)
	_letter_use = Interactable.create(self, Vector3(-1.3, 0, 2.2), "Read the letter", func() -> void:
		get_tree().call_group("main", "open_invitation", Invitations.pending_id), 0.6, 1.1)
	_letter_use.reach = 1.6
	_letter_use.add_to_group("letter_stand")

	# Shelf, stove and rug for a lived-in feel.
	Props.place(self, "bookshelf", Vector3(-0.6, 0.1, -2.85))
	Props.place(self, "jar", Vector3(2.6, 0.1, -2.6))
	Props.place(self, "picture", Vector3(1.6, 1.4, -2.88))
	Props.place(self, "cutting_board", Vector3(3.3, 0.92, -2.4))
	MeshKit.box(self, Vector3(0.9, 0.9, 0.7), Vector3(3.3, 0.45, -2.4), "dark", true)
	MeshKit.cylinder(self, 0.1, 0.1, 1.8, Vector3(3.5, 1.8, -2.6), "dark", 6)
	Props.place(self, "rug_stripes", Vector3(-0.6, 0.1, 0.6))

	# Yard.
	for f: Array in [[-3.2, 4.0, "flowers_a"], [-2.0, 4.4, "flowers_b"], [-3.6, 3.6, "bush_flowers"], [2.2, 4.3, "flowers_b"], [3.3, 4.0, "flowers_a"], [3.7, 3.6, "bush"]]:
		Props.place(self, f[2], Vector3(f[0], 0, f[1]), f[0])
	Props.place(self, "tree_a", Vector3(-6.5, 0, -1.5), 0.2, 1.1)
	Props.place(self, "tree_b", Vector3(-6, 0, 4.5), 1.0)
	Props.place(self, "lumber", Vector3(-5.6, 0, 1.2), PI / 2.0, 0.7)
	_build_coop(Vector3(-6.5, 0, 8.5))
	# Everyday life around the house: letters, firewood, washing.
	CraftedProps.letterbox(self, Vector3(3.4, 0, 6.6), PI)
	CraftedProps.flower_pot(self, Vector3(1.3, 0, 3.9), "flower_pink")
	CraftedProps.flower_pot(self, Vector3(1.8, 0, 4.05), "flower_yellow", 0.8)
	CraftedProps.flower_pot(self, Vector3(-3.6, 0, 4.0), "flower_blue", 1.1)
	CraftedProps.woodpile(self, Vector3(-4.75, 0, -1.9), PI / 2.0)
	CraftedProps.chopping_block(self, Vector3(-5.5, 0, -3.6), 0.6)
	# The washing hangs in the back garden, never between the camera and the door.
	CraftedProps.clothesline(self, Vector3(-1.6, 0, -5.6), Vector3(2.6, 0, -5.9))
	var cat := Wanderer.new().setup(AnimalModel.make("cat"), 3)
	cat.position = Vector3(1.8, 0, 5.2)
	cat.radius = 1.2
	cat.speed = 0.35
	cat.pause_range = Vector2(6, 14)
	add_child(cat)
	AnimalMoments.pettable(cat, "Pet the cat", ["The cat purrs and rubs against your hand.", "Purr, purr. The cat stays to be petted."], "purr")
	SoundSpot.calling(cat, "meow", Vector3(0, 0.3, 0), 10.0, Vector2(30, 70), -10.0)
	_sign_bench(Vector3(-3.9, 0, 6.6))
	keepsakes = HomeKeepsakes.new()
	keepsakes.name = "Keepsakes"
	add_child(keepsakes)
	keepsakes.build()
	surprises = HomeSurprises.new()
	surprises.name = "Surprises"
	add_child(surprises)
	surprises.build(self, cat)

	add_clearing(Vector3(0, 0, 0.3), Vector2(8.8, 7.4))
	add_clearing(Vector3(-6.5, 0, 8.5), Vector2(2.6, 2.4))
	# Wake facing the stand, in reach of the letter and clear of the bed.
	add_anchor("home_spawn", Vector3(-0.4, 0.1, 1.1), PI - 0.65)
	add_anchor("home_door", Vector3(0, 0, 5.0), 0.0)
	add_discovery_zone(Vector3(0, 1, 2), Vector3(12, 3, 10))
	# The see-through walls and roof hide and show as one, so their pieces can
	# be drawn as a few merged meshes.
	StaticBatch.merge(cutaway, 40.0)
	add_interior("home", Vector3(0, 1.2, 0), Vector3(7.6, 2.4, 5.6), [cutaway])
	add_camera_zone(Vector3(0, 1.2, 0), Vector3(7.6, 2.4, 5.6), {"pitch": 55.0, "distance": 10.5, "height": 0.8, "fov": 42.0})


## Timber framing, a stone footing, shuttered windows with flower boxes, a
## ridge beam and a smoking chimney: the small things that make it a home.
func _cottage_details(cutaway: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 4.12
		MeshKit.box(self, Vector3(0.08, 0.16, 6.2), Vector3(x, 2.5, 0), "wood_dark")
		MeshKit.box(self, Vector3(0.08, 0.12, 6.2), Vector3(x, 0.95, 0), "wood_dark")
		MeshKit.box(self, Vector3(0.22, 0.4, 6.3), Vector3(side * 4.05, 0.2, 0), "stone")
		for z: float in [-2.0, 2.0]:
			var brace := MeshKit.box(self, Vector3(0.07, 1.6, 0.1), Vector3(x, 1.72, z), "wood_dark")
			brace.rotation.x = 0.55 * side * signf(z)
		_window_trim(self, Vector3(x + side * 0.03, 1.5, 0), PI / 2.0, 0.9)
	MeshKit.box(self, Vector3(8.3, 0.16, 0.08), Vector3(0, 2.5, -3.12), "wood_dark")
	MeshKit.box(self, Vector3(8.4, 0.4, 0.22), Vector3(0, 0.2, -3.05), "stone")
	for x: float in [-2.35, 2.35]:
		MeshKit.box(cutaway, Vector3(3.3, 0.16, 0.08), Vector3(x, 2.5, 3.12), "wood_dark")
		MeshKit.box(cutaway, Vector3(3.3, 0.4, 0.22), Vector3(x, 0.2, 3.05), "stone")
		_window_trim(cutaway, Vector3(x, 1.5, 3.14), 0.0, 0.9)
	_front_door(cutaway)
	MeshKit.box(cutaway, Vector3(0.3, 0.12, 9.2), Vector3(0, 4.5, 0), "wood_dark").rotation.y = PI / 2.0
	var smoke := _chimney_smoke()
	smoke.position = Vector3(2.4, 4.9, -1.2)
	cutaway.add_child(smoke)


## The front door: a framed doorway with a lintel, a plank door on iron
## hinges swung open, a round handle, a little roofed hood on brackets and a
## lantern, so it clearly reads as the way in.
func _front_door(cutaway: Node3D) -> void:
	for x: float in [-0.75, 0.75]:
		MeshKit.box(cutaway, Vector3(0.16, 2.2, 0.28), Vector3(x, 1.1, 3.06), "wood_dark")
	MeshKit.box(cutaway, Vector3(1.7, 0.18, 0.3), Vector3(0, 2.25, 3.06), "wood_dark")
	# The door, hinged on the left post and swung out, away from the window.
	var leaf := Node3D.new()
	leaf.name = "DoorLeaf"
	leaf.position = Vector3(-0.66, 0.08, 3.24)
	leaf.rotation.y = -2.0
	add_child(leaf)
	for i in 4:
		MeshKit.box(leaf, Vector3(0.315, 2.0, 0.06), Vector3(0.17 + i * 0.33, 1.0, 0), "wood" if i % 2 == 0 else "wood_light")
	for y: float in [0.35, 1.65]:
		MeshKit.box(leaf, Vector3(1.24, 0.14, 0.05), Vector3(0.66, y, -0.05), "wood_dark")
		MeshKit.box(leaf, Vector3(0.62, 0.06, 0.02), Vector3(0.31, y, 0.04), "dark") # iron strap hinge
	MeshKit.sphere(leaf, 0.06, Vector3(1.16, 1.0, 0.07), "gold", Vector3.ONE, 8, 4)
	# A little roofed hood over the door, on two brackets.
	MeshKit.roof(cutaway, 1.9, 0.42, 0.95, Vector3(0, 2.62, 3.62), "roof_red")
	for x: float in [-0.78, 0.78]:
		var bracket := MeshKit.box(cutaway, Vector3(0.08, 0.08, 0.7), Vector3(x, 2.25, 3.42), "wood_dark")
		bracket.rotation.x = 0.6
	MeshKit.box(self, Vector3(0.16, 0.22, 0.16), Vector3(1.15, 1.95, 3.24), "lantern")
	MeshKit.box(self, Vector3(0.06, 0.06, 0.16), Vector3(1.15, 2.1, 3.16), "wood_dark")


## Frame, shutters and a flower box around a window centred at `at`.
func _window_trim(parent: Node3D, at: Vector3, yaw: float, width: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	parent.add_child(root)
	MeshKit.box(root, Vector3(width + 0.16, 0.08, 0.08), Vector3(0, 0.44, 0.04), "wood_dark")
	MeshKit.box(root, Vector3(width + 0.16, 0.08, 0.08), Vector3(0, -0.44, 0.04), "wood_dark")
	MeshKit.box(root, Vector3(0.05, 0.8, 0.06), Vector3(0, 0, 0.05), "wood_dark")
	for s: float in [-1.0, 1.0]:
		MeshKit.box(root, Vector3(0.4, 0.82, 0.05), Vector3(s * (width / 2.0 + 0.24), 0, 0.06), "cloth_blue")
	MeshKit.box(root, Vector3(width + 0.1, 0.18, 0.22), Vector3(0, -0.56, 0.14), "wood")
	for i in 3:
		Props.place(root, "flowers_a" if i % 2 == 0 else "flowers_b", Vector3(-0.3 + i * 0.3, -0.48, 0.14), i * 1.7, 0.45)


## Soft, slow chimney smoke. Stilled when the child chooses "Less motion".
func _chimney_smoke() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 4.0
	p.emitting = not Settings.get_value("reduced_motion")
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.3, 1, 0)
	mat.spread = 12.0
	mat.initial_velocity_min = 0.35
	mat.initial_velocity_max = 0.55
	mat.gravity = Vector3(0.12, 0.05, 0)
	mat.scale_min = 0.6
	mat.scale_max = 1.1
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	var tex := CurveTexture.new()
	tex.curve = curve
	mat.scale_curve = tex
	p.process_material = mat
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	puff.radial_segments = 8
	puff.rings = 4
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.95, 0.95, 0.97, 0.45)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = smoke_mat
	p.draw_pass_1 = puff
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke = p
	Settings.changed.connect(_on_setting_changed)
	return p


func _on_setting_changed(key: String) -> void:
	if key == "reduced_motion":
		_smoke.emitting = not Settings.get_value("reduced_motion")


func _build_coop(at: Vector3) -> void:
	MeshKit.box(self, Vector3(1.6, 1.0, 1.2), at + Vector3(0, 0.7, 0), "wood", true)
	MeshKit.roof(self, 1.5, 0.6, 1.9, at + Vector3(0, 1.5, 0), "roof_thatch", PI / 2.0)
	var hens: Array[Wanderer] = []
	for i in 3:
		var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 20 + i)
		hen.position = at + Vector3(-1.0 + i * 1.0, 0, 1.6)
		hen.radius = 2.0
		hen.speed = 0.5
		add_child(hen)
		hens.append(hen)
		# Each hen has a name, so the child can say hello to her.
		var hen_name := str(HomeSurprises.HENS[i])
		hen.name = hen_name
		AnimalMoments.pettable(hen, "Pet %s" % hen_name, ["%s clucks softly and fluffs up her feathers." % hen_name, "%s tilts her head at you. Cluck, cluck!" % hen_name], "hens", -8.0)
	AnimalMoments.grain_bin(self, at + Vector3(1.4, 0, -0.7), at + Vector3(0.4, 0, 2.2), hens)
	# A nest box on the coop's west side. From the third week the child
	# collects the eggs and counts them into baskets to share.
	var nest := at + Vector3(-1.05, 0, 0.1)
	MeshKit.box(self, Vector3(0.5, 0.35, 0.8), nest + Vector3(0, 0.6, 0), "wood_dark")
	MeshKit.box(self, Vector3(0.44, 0.06, 0.74), nest + Vector3(-0.02, 0.8, 0), "roof_thatch")
	_nest_eggs = group_node("NestEggs")
	for k in 4:
		MeshKit.sphere(_nest_eggs, 0.05, nest + Vector3(-0.06 + (k % 2) * 0.1, 0.87, -0.25 + k * 0.16), "cloth_cream", Vector3(1, 1.3, 1), 6, 3)
	_egg_baskets = group_node("EggBaskets")
	for k in 3:
		var b := nest + Vector3(-0.7, 0, -0.5 + k * 0.5)
		MeshKit.cylinder(_egg_baskets, 0.16, 0.12, 0.16, b + Vector3(0, 0.08, 0), "wood_light", 8)
		for e in 2:
			MeshKit.sphere(_egg_baskets, 0.045, b + Vector3(-0.04 + e * 0.08, 0.18, 0), "cloth_cream", Vector3(1, 1.3, 1), 6, 3)
	var collect := Interactable.create(self, nest + Vector3(-0.6, 0, 0.6), "Collect the eggs", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_eggs", position + nest + Vector3(0, 0.8, 0)), 0.6, 1.2)
	collect.conditions = [{"day_at_least": 15}, {"not": {"fact": "home.eggs_day", "is_today": true}}]
	collect.guide_jobs.append("home_eggs")
	add_activity_focus(nest + Vector3(0, 0.8, 0))


## The sign bench in the yard: blank boards and a box of wooden letters.
## From day 2 the child can make name signs for the animals here; once made,
## the boards are gone from the bench and the signs stand by their homes.
func _sign_bench(at: Vector3) -> void:
	MeshKit.box(self, Vector3(1.2, 0.08, 0.6), at + Vector3(0, 0.62, 0), "wood")
	for x: float in [-0.5, 0.5]:
		MeshKit.box(self, Vector3(0.08, 0.6, 0.5), at + Vector3(x, 0.3, 0), "wood_dark")
	MeshKit.solid(self, Vector3(1.2, 0.9, 0.6), at + Vector3(0, 0.45, 0))
	MeshKit.box(self, Vector3(0.36, 0.08, 0.24), at + Vector3(0.3, 0.7, 0.05), "wood_dark")
	_blank_boards = group_node("BlankBoards")
	for k in 3:
		MeshKit.box(_blank_boards, Vector3(0.4, 0.03, 0.2), at + Vector3(-0.28, 0.68 + k * 0.03, -0.02 + k * 0.02), "wood_light").rotation.y = (k - 1) * 0.15
	var make := Interactable.create(self, at + Vector3(0, 0, 0.75), "Make name signs for the animals", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_animal_signs", position + at + Vector3(0, 0.7, 0)), 0.7, 1.4)
	make.conditions = [{"day_at_least": 2}, {"fact": "home.signs", "exists": false}]
	make.guide_jobs.append("home_animal_signs")
	add_activity_focus(at + Vector3(0, 0.7, 0))
	_name_signs = group_node("NameSigns")


func sync_with_world() -> void:
	_blank_boards.visible = not WorldState.has_fact("home.signs")
	_poured.visible = WorldState.matches([{"fact": "home.poured_day", "is_today": true}])
	_shopping.visible = WorldState.matches([{"fact": "home.bought_day", "is_today": true}])
	var eggs_today := WorldState.matches([{"fact": "home.eggs_day", "is_today": true}])
	_nest_eggs.visible = Days.current_day >= 15 and not eggs_today
	_egg_baskets.visible = eggs_today
	CraftedProps.sync_name_signs(_name_signs, {"hen": [Vector3(-5.3, 0, 9.5), 0.3], "cat": [Vector3(2.6, 0, 4.7), -0.2]})
	_letter.visible = Invitations.has_unread()
	_letter_use.enabled = Invitations.has_unread()
	var set_today := WorldState.matches([{"fact": "home.table_set_day", "is_today": true}])
	_table_settings.visible = set_today
	# On later days the table is cleared, but a little vase stays as a memory of the work.
	_vase.visible = WorldState.has_fact("home.table_set_day") and not set_today


func _ready() -> void:
	super._ready()
	Invitations.delivered.connect(func(_id: String) -> void: sync_with_world())
	Invitations.opened.connect(func(_id: String) -> void: sync_with_world())


## A row of pegs by the door with hats hanging on them: the child can dress
## up (a straw hat, a cap, a scarf, a daisy crown, and a shirt of any colour).
func _dress_up_peg(at: Vector3) -> void:
	MeshKit.box(self, Vector3(0.06, 0.16, 1.3), at + Vector3(0, 1.55, 0), "wood_dark")
	for k in 3:
		var peg := at + Vector3(-0.08, 1.55, -0.45 + k * 0.45)
		MeshKit.cylinder(self, 0.025, 0.025, 0.12, peg, "wood", 6).rotation.z = PI / 2.0
	MeshKit.cylinder(self, 0.2, 0.2, 0.02, at + Vector3(-0.2, 1.42, -0.45), "roof_thatch", 12).rotation.z = PI / 2.0
	MeshKit.sphere(self, 0.12, at + Vector3(-0.14, 1.45, 0.0), "cloth_blue", Vector3(0.6, 1.0, 1.0), 8, 4)
	MeshKit.box(self, Vector3(0.04, 0.5, 0.16), at + Vector3(-0.12, 1.28, 0.45), "cloth_red")
	var it := Interactable.create(self, at + Vector3(-0.7, 0, 0), "Dress up", func() -> void:
		get_tree().call_group("main", "open_dress_up"), 0.6, 1.8)
	it.reach = 1.6
