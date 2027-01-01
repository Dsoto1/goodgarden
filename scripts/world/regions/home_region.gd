extends Region
## The child's cottage and yard: today's letter, the supper table (practical
## life), and the bed where a day ends. Interior-lite: the roof and front wall
## lift away while the child is inside.

const CatBed := preload("res://scripts/world/cat_bed.gd")
const Cottage := preload("res://scripts/world/regions/cottage.gd")
const Room := preload("res://scripts/world/regions/cottage_room.gd")
const MEAL := Room.MEAL
const BedroomMirror := preload("res://scripts/world/bedroom_mirror.gd")
const ChildProfile := preload("res://scripts/child_profile.gd")
const Supper := preload("res://scripts/world/regions/supper.gd")
const Sunspot := preload("res://scripts/world/sunspot.gd")
## The pets' pen (PetPen): in front of the big tree, well north of the fig tree
## story spot (Zacchaeus, (-9.2, 0, 2.7)) so the two never share a tap and the
## play camera, following a child at the gate, looks over the fig tree's crown
## and past the orchard row into the pen.
const PEN_AT := Vector3(-10.0, 0, -3.6)

var _letter: Node3D
var _letter_use: Interactable
var _nickname: Label3D
var _table_settings: Node3D
var _supper: Supper
var _vase: Node3D
var _blank_boards: Node3D # boards waiting on the sign bench
var _poured: Node3D # glasses of water on the table, on a day the water is poured
var _shopping: Node3D # what the child bought at the market today, on the table
var _nest_eggs: Node3D # eggs waiting in the nest box, until collected today
var _egg_baskets: Node3D # the baskets of eggs, on a day they are collected
## The little surprises in the jobs at home (a hidden egg, a thirsty cat).
var surprises: HomeSurprises
## What the child has grown, found and caught, kept by the west wall.
var keepsakes: HomeKeepsakes
var sunspot: Sunspot
var _cat: Wanderer
var _cat_look := {}
var _bed: CatBed


func build() -> void:
	var cutaway := group_node("Cutaway")
	Cottage.build(self, cutaway)
	Room.build(self)

	# Bed (end the day).
	Props.place(self, "bed", Vector3(-3.0, 0.1, -1.9))
	var bed := Interactable.create(self, Vector3(-2.9, 0, -0.5), "Rest until morning", func() -> void:
		get_tree().call_group("main", "request_rest"), 0.6, 1.4)
	bed.round_thing(Vector3(-3.0, 0.5, -1.9), Vector2(1.2, 0.8))
	bed.reach = 1.6
	bed.guide_jobs.append(GuideBird.BED)
	_bed_light(Vector3(-3.0, 0.74, -1.72))
	# Each thing to do has a part of the room to itself. The calendar hangs in
	# the middle of the back wall, straight ahead on waking and from the door.
	WallCalendar.make(self, Room.CALENDAR)
	# Face the rug, leaving a little of the oval turned toward the doorway.
	BedroomMirror.build(self, Room.MIRROR, deg_to_rad(-72.0))

	# Supper table (practical life) with two stools.
	Props.place(self, "table", Room.TABLE)
	for dx: float in [-1.05, 1.05]:
		Props.place(self, "stool", MEAL + Vector3(1.6 + dx, 0.1, -1.2))
	# The other stool is for a family member. Keep the table job itself
	# on the open side, separate from the child's place.
	RestSpots.offer(self, MEAL + Vector3(0.55, 0.45, -1.2), -PI / 2.0, "Sit at the table",
		MEAL + Vector3(1.53, 0.85, -1.2), 4.05, 22.0, -9.0, 0.37).round_thing(MEAL + Vector3(.55,.34,-1.2), Vector2(.46,.41))
	_shopping = group_node("Shopping")
	MeshKit.sphere(_shopping, 0.09, Vector3(2.04, 0.92, -1.76), "bread", Vector3(1.35, 0.7, 1), 8, 4)
	MeshKit.sphere(_shopping, 0.05, Vector3(2.22, 0.92, -1.76), "white", Vector3(1, 1.3, 1), 6, 4)
	_poured = group_node("PouredGlasses")
	for k in 3:
		MeshKit.cylinder(_poured, 0.065, 0.05, 0.16, Vector3(1.25 + k * 0.35, 0.94, -1.51), "glass_blue", 8)
	_dress_up_peg(Room.PEGS)
	var pour := Interactable.create(self, Vector3(2.75, 0, -1.6), "Pour water for supper", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_pour_water", Vector3(2.75, 1.0, -2.4) + position), 0.6, 1.5)
	pour.round_thing(Vector3(2.75, .84, -2.4), Vector2(1.16, 1.16))
	pour.conditions = [{"not": {"fact": "home.poured_day", "is_today": true}}]
	pour.guide_jobs.append("home_pour_water")
	var table := Interactable.create(self, MEAL + Vector3(1.6, 0, -0.4), "Set the table", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_set_table", MEAL + Vector3(1.6, 0.8, -1.2) + position), 0.7, 1.5)
	table.round_thing(MEAL + Vector3(1.6, 0.7, -1.2), Vector2(1.22, 0.8))
	table.tap_box(MEAL + Vector3(1.6,.88,-1.2), Vector3(1.39,.32,1.44))
	table.conditions = [{"not": {"fact": "home.table_set_day", "is_today": true}}]
	table.guide_jobs.assign(["home_set_table", "home.table_set_day"])
	table.reach = 1.8
	_table_settings = group_node("TableSettings")
	Room.place_settings(_table_settings)
	StaticBatch.merge(_table_settings, 40.0)
	_supper = Supper.new()
	_supper.name = "Supper"
	add_child(_supper)
	_vase = group_node("Vase")
	MeshKit.cylinder(_vase, 0.06, 0.08, 0.2, Vector3(1.6, 0.96, -1.18), "cloth_blue", 8)
	MeshKit.flowers(_vase, Vector3(1.6, 0.76, -1.18), 0.05, 4, 3)

	# Plates, groceries, flowers and finished meals travel with the table.
	for part: Node3D in [_table_settings,_vase,_supper,_shopping,_poured]:
		part.position += MEAL

	_letter = group_node("Letter")
	Room.letter_stand(self, _letter)
	StaticBatch.merge(_letter, 40.0)
	_letter_use = Interactable.create(self, Room.LETTER + Vector3(0, -.69, -.44), "Read the letter", func() -> void:
		get_tree().call_group("main", "open_invitation", Invitations.pending_id), 0.6, 1.1)
	_letter_use.round_thing(Room.LETTER - Vector3.UP * .31, Vector2(.85, .75))
	_letter_use.tap_box(Room.LETTER, Vector3(.87, .21, .59))
	_letter_use.reach = 1.6
	_letter_use.add_to_group("letter_stand")

	# Yard.
	preload("res://scripts/world/cottage_garden.gd").prepare(self)
	for f: Array in [[-3.2, 4.0, "flowers_a"], [-2.0, 4.4, "flowers_b"], [-3.6, 3.6, "bush_flowers"], [2.2, 4.3, "flowers_b"], [3.3, 4.0, "flowers_a"], [3.7, 3.6, "bush"]]:
		Props.place(self, f[2], Vector3(f[0], 0, f[1]), f[0])
	# No tree stands in the yard: from the pets' pen or the hens it would fill
	# the view. The big one is behind the pen, by the river (ValleyRegion).
	Props.place(self, "lumber", Vector3(-5.6, 0, 1.2), PI / 2.0, 0.7)
	_wall_beds()
	_build_coop(HomeSurprises.COOP)
	# Everyday life around the house: letters, firewood, washing.
	_nameplate(CraftedProps.letterbox(self, Vector3(3.4, 0, 6.6), PI))
	CraftedProps.flower_pot(self, Vector3(1.3, 0, 3.9), "flower_pink")
	CraftedProps.flower_pot(self, Vector3(1.8, 0, 4.05), "flower_yellow", 0.8)
	CraftedProps.flower_pot(self, Vector3(-3.6, 0, 4.0), "flower_blue", 1.1)
	CraftedProps.woodpile(self, Vector3(-4.75, 0, -1.9), PI / 2.0)
	CraftedProps.chopping_block(self, Vector3(-5.5, 0, -3.6), 0.6)
	preload("res://scripts/world/wonders/ladybug_boat.gd").place(self)
	preload("res://scripts/world/wonders/window_pictures.gd").place(self)
	# The washing hangs in the back garden, never between the camera and the door.
	CraftedProps.clothesline(self, Vector3(-1.6, 0, -5.6), Vector3(2.6, 0, -5.9), "home")
	# The yard cat is the child's own from the start (see Pets): it wears the
	# coat and collar chosen on its card, and hides while it walks along.
	_cat_look = Pets.look("cat")
	var cat := Wanderer.new().setup(PetModel.make("cat", _cat_look), 3)
	cat.name = "Cat"
	cat.position = Vector3(1.8, 0, 5.2)
	cat.radius = 1.2
	cat.speed = 0.35
	cat.pause_range = Vector2(6, 14)
	cat.set_meta(&"pet_kind", "cat")
	cat.add_to_group("home_pets")
	add_child(cat)
	_cat = cat
	PetMoments.pettable(cat, "cat")
	_bed = CatBed.new()
	_bed.name = "CatBasket"
	_bed.position = PetFollower.BASKET
	add_child(_bed)
	Settings.changed.connect(func(key: String) -> void:
		if key == Christmas.KEY:
			_sync_cat()) # a red ribbon
	SoundSpot.calling(cat, "meow", Vector3(0, 0.3, 0), 10.0, Vector2(30, 70), -10.0)
	_sign_bench(HomeSurprises.WORKBENCH)
	keepsakes = HomeKeepsakes.new()
	keepsakes.name = "Keepsakes"
	add_child(keepsakes)
	keepsakes.build()
	var shelf := preload("res://scripts/world/keepsake_shelf.gd").new()
	shelf.name = "KeepsakeShelf"
	add_child(shelf)
	preload("res://scripts/world/learning_tree.gd").offer(self)
	surprises = HomeSurprises.new()
	surprises.name = "Surprises"
	add_child(surprises)
	surprises.build(self, cat)
	# The sun catcher at the window, and its light on the rug.
	sunspot = Sunspot.new()
	sunspot.name = "Sunspot"
	add_child(sunspot)
	sunspot.build(self, cat)

	add_clearing(Vector3(0, 0, 0.3), Vector2(8.8, 7.4))
	add_clearing(HomeSurprises.COOP + Vector3(.2,0,.25), Vector2(4.1,2.96))
	add_clearing(HomeSurprises.WORKBENCH, Vector2(1.8,1.3))
	# The pets' pen in the west yard, there from the first day (see PetPen).
	PetPen.make(self, PEN_AT)
	add_clearing(PEN_AT + Vector3(0, 0, 0.3), PetPen.SIZE + Vector2(1.2, 1.6))
	# Wake facing the stand, in reach of the letter and clear of the bed.
	add_anchor("home_spawn", Vector3(-0.4, 0.1, 1.1), PI - 0.65)
	add_anchor("home_door", Vector3(0, 0, 5.0), 0.0)
	add_discovery_zone(Vector3(0, 1, 2), Vector3(12, 3, 10))
	# The see-through walls and roof hide and show as one, so their pieces can
	# be drawn as a few merged meshes.
	StaticBatch.merge(cutaway, 40.0)
	var indoors := add_interior("home", Vector3(0, 1.2, 0), Vector3(7.6, 2.4, 5.6), [cutaway])
	indoors.player_entered.connect(sunspot.come_in)
	indoors.player_exited.connect(sunspot.leave)
	add_camera_zone(Vector3(0, 1.2, 0), Vector3(7.6, 2.4, 5.6), {"pitch": 48.0, "distance": 10.5, "height": 0.91, "fov": 42.0})


## The lamp by the bed gathers on the quilt once the night comes (the shader
## goes by gg_night). By day it isn't there at all.
func _bed_light(at: Vector3) -> void:
	var glow := MeshInstance3D.new()
	glow.name = "BedLight"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.5, 3.1)
	glow.mesh = sheet
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/bed_glow.gdshader")
	glow.material_override = ink
	glow.position = at
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible = false
	glow.add_to_group("night_lights")
	glow.add_to_group(DrawAhead.GROUP)
	add_child(glow)
	var settle := func(key := "reduced_motion") -> void:
		if key == "reduced_motion":
			ink.set_shader_parameter("pulse", 0.0 if Settings.get_value("reduced_motion") else 1.0)
	settle.call()
	Settings.changed.connect(settle)


## Flowers along the east wall and round its back corner. They keep the child
## on the paths, out from under the eaves, where the roof would fill the view
## or the camera cut through the kitchen.
func _wall_beds() -> void:
	for bed: Array in [[Vector3(4.55, 0, 0.05), Vector2(0.8, 6.0), 6], [Vector3(3.95, 0, -4.5), Vector2(2.0, 3.0), 7]]:
		var at: Vector3 = bed[0]
		var size: Vector2 = bed[1]
		MeshKit.box(self, Vector3(size.x + 0.14, 0.1, size.y + 0.14), at + Vector3.UP * 0.05, "wood_dark")
		MeshKit.box(self, Vector3(size.x, 0.14, size.y), at + Vector3.UP * 0.07, "soil")
		MeshKit.solid(self, Vector3(size.x + 0.14, 0.5, size.y + 0.14), at + Vector3.UP * 0.25)
		for k: int in bed[2]:
			var along: float = (k + 0.5) / float(bed[2]) - 0.5
			var across := 0.28 * size.x * (k % 2 * 2 - 1) if size.x > 1.0 else 0.0
			Props.place(self, ["flowers_a", "bush_flowers", "flowers_b"][k % 3], at + Vector3(across, 0.12, along * (size.y - 0.4)), k * 1.7, 0.75)


## A cream enamel plaque hung from the letterbox shelf. The nickname is
## lettering on the prop only, never a spoken prompt or a translation key.
func _nameplate(letterbox: Node3D) -> void:
	var plate := Node3D.new()
	plate.name = "Nameplate"
	plate.position = Vector3(0, 0.69, -0.11)
	plate.rotation.y = PI
	letterbox.add_child(plate)
	StaticBatch.mark_live(plate)
	# The same daisy as the mirror, just above the letter slot.
	var center := Vector3(0, 0.634, 0.114)
	for k in 6:
		var angle := k * TAU / 6
		var offset := Vector3(-sin(angle), cos(angle), 0) * 0.041
		MeshKit.sphere(plate, 0.031, center + offset, "flower_white", Vector3(0.7, 1, 0.45)).rotation.z = angle
	MeshKit.sphere(plate, 0.029, center + Vector3.BACK * 0.015, "gold")
	MeshKit.box(plate, Vector3(0.91, 0.054, 0.23), Vector3(0, 0.301, -0.068), "wood")
	for side: float in [-1.0, 1.0]:
		MeshKit.cylinder(plate, 0.019, 0.019, 0.14, Vector3(side * 0.373, 0.22, 0), "gold")
		MeshKit.sphere(plate, 0.059, Vector3(side * 0.59, 0, 0.054), "gold", Vector3(1, 1, 0.5))
	for layer: Array in [[0.196, "wood_dark", 0.0], [0.17, "gold", 0.018], [0.148, "flour", 0.034]]:
		var panel := MeshKit.capsule(plate, layer[0], 1.18 + layer[0], Vector3(0, 0, layer[2]), layer[1], Vector3(0, 0, PI / 2))
		panel.scale.z = 0.16
	StaticBatch.merge(plate, INF)
	_nickname = Label3D.new()
	_nickname.name = "Nickname"
	_nickname.font = UiStyle.font()
	_nickname.font_size = 96
	_nickname.outline_size = 0
	_nickname.modulate = UiStyle.INK
	_nickname.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_nickname.position = Vector3(0, 0.013, 0.072)
	_nickname.visibility_range_end = 18.0
	plate.add_child(_nickname)
	_sync_nameplate()


func _sync_nameplate() -> void:
	_nickname.text = ChildProfile.nickname()
	_nickname.get_parent().visible = not _nickname.text.is_empty()
	var width := _nickname.font.get_string_size(_nickname.text, HORIZONTAL_ALIGNMENT_CENTER, -1, _nickname.font_size).x
	_nickname.pixel_size = minf(0.00295, 1.0 / maxf(width, 1.0))


func _on_fact_changed(key: String, value: Variant) -> void:
	super(key, value)
	if key == "player.name":
		_sync_nameplate()
	if key.begins_with("pets.cat.") or key == "home.signs":
		_sync_cat()


func _sync_cat() -> void:
	if _bed:
		_bed.sync()
	var look := Pets.look("cat")
	if not is_instance_valid(_cat) or look == _cat_look:
		return
	_cat_look = look
	var old := _cat.model
	_cat.model = PetModel.make("cat", look)
	_cat.add_child(_cat.model)
	_cat.move_child(_cat.model, 0)
	old.queue_free()


func _build_coop(at: Vector3) -> void:
	MeshKit.box(self, Vector3(1.6, 1.0, 1.2), at + Vector3(0, 0.7, 0), "wood", true)
	# A little sister to the cottage, with a scalloped tile roof, a round
	# vent, plank door and short ladder. Only the box above blocks walking.
	MeshKit.roof(self, 2.09, .72, 1.57, at + Vector3(0,1.55,0), "roof_red")
	MeshKit.roof(self, 1.86, .635, .064, at + Vector3(0,1.50,.804), "wood_light")
	for side: float in [-1.,1.]:
		MeshKit.box(self, Vector3(1.29,.096,.13), at+Vector3(side*.52,1.548,.843), "cloth_cream").rotation.z = -side*.608
		MeshKit.box(self, Vector3(.115,1.24,.11), at+Vector3(side*.735,.62,.58), "wood_dark")
		MeshKit.box(self, Vector3(.29,.62,.045), at+Vector3(side*.475,.666,.637), "pine")
		for y: float in [.46,.86]:
			MeshKit.box(self, Vector3(.30,.06,.05), at+Vector3(side*.475,y,.673), "leaf")
	MeshKit.box(self, Vector3(1.73,.11,.11), at+Vector3(0,1.16,.67), "wood_dark")
	MeshKit.cylinder(self,.183,.183,.056,at+Vector3(0,1.437,.856),"wood_dark",12).rotation.x = PI/2
	MeshKit.cylinder(self,.126,.126,.05,at+Vector3(0,1.437,.897),"gold",12).rotation.x = PI/2
	for pin: float in [-.13,.13]:
		MeshKit.box(self, Vector3(.056,.31,.046), at+Vector3(0,1.437,.944+pin*.02),"wood_dark").rotation.z = PI/4*signf(pin)
	MeshKit.box(self, Vector3(.52,.57,.05), at+Vector3(0,.518,.614),"soil_dark")
	MeshKit.cylinder(self,.258,.258,.057,at+Vector3(0,.791,.61),"soil_dark",14).rotation.x = PI/2
	MeshKit.box(self, Vector3(.57,.065,.69), at+Vector3(0,.146,.931),"wood_light").rotation.x = .316
	for i in 4:
		MeshKit.box(self, Vector3(.55,.035,.057), at+Vector3(0,.266-i*.05,.72+i*.15),"wood_dark").rotation.x = .316
	var hens: Array[Wanderer] = []
	for i in 3:
		var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 20 + i)
		# Leave the centre clear. A hen on the ramp wins taps meant
		# for the door, especially on the way back from the roost.
		hen.position = at + [Vector3(-1.53,0,1.97),Vector3(-2.77,0,1.44),Vector3(1.83,0,1.96)][i]
		hen.radius = .80 if i==0 else 1.03
		hen.speed = 0.5
		add_child(hen)
		hens.append(hen)
		# Each hen has a name, so the child can say hello to her.
		var hen_name := str(HomeSurprises.HENS[i])
		hen.name = hen_name
		hen.set_meta(&"animal_kind", "hen") # petting her isn't petting the cat
		AnimalMoments.pettable(hen, "Pet %s" % hen_name, ["%s clucks softly and fluffs up her feathers." % hen_name, "%s tilts her head at you. Cluck, cluck!" % hen_name], "hens", -8.0)
	# The grain falls on the grass beside the bin: a child who comes along the
	# path stands north of it, and grain in front of the coop was out of the picture.
	AnimalMoments.grain_bin(self, at + Vector3(2.1, 0, -0.4), at + Vector3(2.85, 0, -0.2), hens)
	# Beside the ladder: it hides neither the door nor the nest nor the grain.
	PenSign.make(self, "hen", at + Vector3(0.95, 0, 1.0), 0.0, at + Vector3(0.9, 0, 2.2))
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
	collect.round_thing(nest + Vector3(0, 0.64, 0), Vector2(0.5, 0.5))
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
	# Wood letters and the little pot of paint stay with this bench.
	for i in 3:
		MeshKit.box(self,Vector3(.072,.048,.07),at+Vector3(.20+i*.084,.758,.045),["cloth_red","cloth_gold","cloth_blue"][i])
	MeshKit.cylinder(self,.099,.083,.18,at+Vector3(.43,.753,-.142),"felt_blue",8)
	for i in 2:
		MeshKit.cylinder(self,.017,.014,.29,at+Vector3(.4+i*.069,.91,-.14),"wood_light",6).rotation.z = .25-i*.5
		MeshKit.sphere(self,.033,at+Vector3(.365+i*.14,1.055,-.14),"cloth_red" if i else "cloth_gold",Vector3(1,1.6,1),6,3)
	_blank_boards = group_node("BlankBoards")
	for k in 3:
		MeshKit.box(_blank_boards, Vector3(0.4, 0.03, 0.2), at + Vector3(-0.28, 0.68 + k * 0.03, -0.02 + k * 0.02), "wood_light").rotation.y = (k - 1) * 0.15
	var make := Interactable.create(self, at + Vector3(0, 0, 0.75), "Make name signs for the animals", func() -> void:
		get_tree().call_group("main", "start_activity_here", "home_animal_signs", position + at + Vector3(0, 0.7, 0)), 0.7, 1.4)
	make.round_thing(at + Vector3(0, 0.36, 0), Vector2(1.2, 0.72))
	make.conditions = [{"day_at_least": 2}, {"fact": "home.signs", "exists": false}]
	make.guide_jobs.append("home_animal_signs")
	add_activity_focus(at + Vector3(0, 0.7, 0))


func sync_with_world() -> void:
	_blank_boards.visible = not WorldState.has_fact("home.signs")
	_poured.visible = WorldState.matches([{"fact": "home.poured_day", "is_today": true}])
	_shopping.visible = WorldState.matches([{"fact": "home.bought_day", "is_today": true}])
	var eggs_today := WorldState.matches([{"fact": "home.eggs_day", "is_today": true}])
	_nest_eggs.visible = Days.current_day >= 15 and not eggs_today
	_egg_baskets.visible = eggs_today
	_letter.visible = Invitations.has_unread()
	_letter_use.enabled = Invitations.has_unread()
	var set_today := WorldState.matches([{"fact": "home.table_set_day", "is_today": true}])
	_table_settings.visible = set_today
	_supper.sync(set_today, eggs_today)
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
	it.on_wall(at + Vector3(-0.03, 1.42, 0), Vector2(1.3, 0.62), -PI / 2.0)
	it.reach = 1.6
