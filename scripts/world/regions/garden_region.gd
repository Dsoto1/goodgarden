class_name GardenRegion
extends Region
## Miriam's garden: three raised beds inside a fence. Bed 1 is the child's
## bean row. Its look is derived entirely from the "garden.bed_1" fact and
## the current day, so the row grows across days and survives reloads.

# Leave the gate, Miriam’s greeting spot and the bread route where they
# were. The growing ground now starts beyond a shared walk by her cottage.
const EAST := 9.0
const SHED := Vector3(7.48, 0, -6.26)
const COTTAGE := Vector3(-3.5, 0, -5.32)
const STEP := COTTAGE + Vector3(-.67, 0, 1.98)
const CUTTING := COTTAGE + Vector3(1.30, 0, 2.16)
const CAN := Vector3(-1.5, 0, 3.63)
const FLOWER_PAIRS := "discovery.room.visit_59"
const GATE_X := -6.0
const GATE_POST := 1.45
const NORTH := -7.45
const SOUTH := 6.82
const BED_X := 3.76
const BED_LENGTH := 7.0
const BED_ROWS := {"cabbages": -4.12, "flowers": 0.0, "bed_1": 3.92}
const FLOWER_BOX := Vector3(-5.52, 0.0, 3.36)

var _visits := preload("res://scripts/world/bloom_visits.gd").new()
var _bed_1_plants: Node3D
var _bean_flowers: Array[Vector3] = [] # where a bee can land
var _bed_1_ready: Node3D
var _weeds: Node3D # weeds in the bean row, from week 3 until they are pulled
var _border: Node3D # the flower border along the south fence, once planted
var _pattern: Array = []
var _flower_tray: Node3D # the tray of flowers waiting to be planted
var _garland: Node3D
var _birdhouse: Node3D # the birdhouse the child built with Mr. Amos
var _nesting: Node3D # a bird at its door, from the day after it went up
var _bean_baskets: Node3D # the harvested beans, in baskets by the row

## The flower border runs along the inside of the south fence.
const BORDER_Z := 6.14
const BORDER_FROM := -3.7
const BORDER_TO := 2.3


func build() -> void:
	# Fence with a gate gap on the west side, facing the home path.
	Props.fence(self, "fence_wood", Vector3(GATE_X, 0, NORTH), Vector3(EAST, 0, NORTH))
	Props.fence(self, "fence_wood", Vector3(GATE_X, 0, SOUTH), Vector3(EAST, 0, SOUTH))
	Props.fence(self, "fence_wood", Vector3(EAST, 0, NORTH), Vector3(EAST, 0, SOUTH))
	Props.fence(self, "fence_wood", Vector3(GATE_X, 0, NORTH), Vector3(GATE_X, 0, -GATE_POST))
	Props.fence(self, "fence_wood", Vector3(GATE_X, 0, GATE_POST), Vector3(GATE_X, 0, SOUTH))
	# Autumn's leaves blow up against it from the valley side.
	preload("res://scripts/world/wonders/leaf_drifts.gd").along(self, Vector3(-6.08, 0, 2.3), Vector3(-6.08, 0, 6.2), Vector3.LEFT, 170)
	for z: float in [-GATE_POST, GATE_POST]:
		MeshKit.box(self, Vector3(0.2, 2.3, 0.2), Vector3(GATE_X, 1.15, z), "wood")
	MeshKit.box(self, Vector3(0.3, 0.2, 3.22), Vector3(GATE_X, 2.3, 0), "wood")
	MeshKit.roof(self, 0.9, 0.4, 3.45, Vector3(GATE_X, 2.6, 0), "roof_thatch")

	for bed_name: String in BED_ROWS:
		_bed_frame(BED_ROWS[bed_name])
	_cabbages(BED_ROWS["cabbages"])
	for i in 7:
		Props.place(self, "flowers_a" if i % 2 == 0 else "flowers_b", Vector3(BED_X - 3.0 + i * 1.0, 0.28, BED_ROWS["flowers"]), i * 1.3, 0.8)
	# Save one of the visitors for flowers the child has planted.
	add_child(_visits)
	for i in 2:
		var b := Wanderer.new().setup(AnimalModel.make("butterfly"), 40 + i)
		b.gait = "flutter"
		b.radius = 1.5 + i * 0.5
		b.position = Vector3(BED_X - 2.0 + i * 2.0, 0.3, BED_ROWS["flowers"])
		add_child(b)

	# The child's bed: plants are rebuilt from world facts in sync_with_world().
	_bed_1_plants = group_node("Bed1Plants")
	_bed_1_ready = group_node("Bed1Ready")
	var z1: float = BED_ROWS["bed_1"]
	for i in 6:
		MeshKit.box(_bed_1_ready, Vector3(BED_LENGTH - 0.4, 0.02, 0.06), Vector3(BED_X, 0.31, z1 - 0.4 + i * 0.16), "soil_dark")
	MeshKit.box(_bed_1_ready, Vector3(0.3, 0.12, 0.2), Vector3(BED_X - 3.8, 0.06, z1 + 0.9), "cloth_cream")
	MeshKit.box(_bed_1_ready, Vector3(0.9, 0.04, 0.06), Vector3(BED_X - 2.9, 0.33, z1 + 0.7), "wood_light")
	var bed_use := Interactable.create(self, Vector3(BED_X, 0, z1 + 1.2), "Look at the bean row", _on_bed_used, 0.9, 1.1)
	bed_use.set_meta(&"activity", "garden_bean_row")
	bed_use.round_thing(Vector3(BED_X, 0.2, z1), Vector2(2.4, 0.4))
	bed_use.reach = 2.2
	bed_use.focus_point = position + Vector3(BED_X, 0.3, z1)
	var focus := Marker3D.new()
	focus.position = Vector3(BED_X, 0.3, z1)
	focus.add_to_group("activity_focus")
	add_child(focus)

	# Shed, barrel and tools.
	_cottage()
	_potting_shed(SHED)
	Props.place(self, "barrel", Vector3(-.19, 0, -6.47), 0.0, 1.2)
	Props.place(self, "bucket", Vector3(-1.0, 0, -6.48), 0.4)
	Props.place(self, "wheelbarrow", Vector3(5.17, 0, -6.45), 1.4)
	Props.place(self, "crate_lettuce", Vector3(8.2, 0, -1.8), 0.2)
	Props.place(self, "crate_carrots", Vector3(8.2, 0, -0.8), -0.1)
	Props.place(self, "sack", Vector3(-5.33, 0, 5.98), 0.5)
	Props.place(self, "tree_b", Vector3(3.0, 0, -9.08), 0.3) # north of the fence, not beside the lane to the bridge
	Props.place(self, "tree_a", Vector3(14.4, 0, 6.0), 1.1) # east of the beds, clear of their view
	Props.place(self, "mushroom", Vector3(10.4, 0, 7.3), 0.4)
	Props.place(self, "fern", Vector3(-6.6, 0, -3.4), 0.2)
	CraftedProps.watering_can(self, CAN, 2.4)
	# From day 4 the beans are thirsty: the watering can starts the watering.
	var water := Interactable.create(self, CAN, "Water the beans", func() -> void:
		get_tree().call_group("main", "start_activity_here", "garden_water", position + Vector3(BED_X, 0.3, BED_ROWS["bed_1"])), 0.6, 1.0)
	water.round_thing(CAN + Vector3.UP * .18, Vector2(0.45, 0.36))
	water.conditions = [{"day_at_least": 4}, {"fact": "garden.bed_1", "exists": true}]
	water.guide_jobs.append("garden_water")
	# From the second week the beans are tall enough to measure, block by block.
	var measure_at := Vector3(BED_X + BED_LENGTH / 2.0 + 0.9, 0, BED_ROWS["bed_1"] + 0.5)
	MeshKit.box(self, Vector3(0.4, 0.25, 0.3), measure_at + Vector3(0, 0.125, -0.5), "wood_light")
	# In the third week, measuring again shows how much they have grown.
	var measure := Interactable.create(self, measure_at, "Measure the bean plants", func() -> void:
		var id := "garden_measure_again" if Days.current_day >= 19 and ActivityRunner.can_start("garden_measure_again") else "garden_measure"
		get_tree().call_group("main", "start_activity_here", id, position + Vector3(BED_X, 0.5, BED_ROWS["bed_1"])), 0.6, 1.2)
	measure.round_thing(measure_at + Vector3(0, 0.13, -0.5), Vector2(0.42, 0.26))
	measure.conditions = [{"day_at_least": 9}, {"fact": "garden.bed_1", "exists": true}]
	measure.set_meta(&"activity", "garden_measure")
	measure.guide_jobs.append("garden_measure_again")
	# Miss Miriam's magnifying glass, for looking closely at the bean leaves.
	var look_at := Vector3(BED_X - BED_LENGTH / 2.0 - 0.74, 0, BED_ROWS["bed_1"] + 0.03)
	var look := Interactable.create(self, look_at, "Look closely at the bean leaves", func() -> void:
		get_tree().call_group("main", "start_activity_here", "garden_look_closely", position + Vector3(BED_X, 0.5, BED_ROWS["bed_1"])), 0.6, 1.2)
	look.round_thing(Vector3(BED_X - BED_LENGTH / 2.0 + 0.4, 0.3, BED_ROWS["bed_1"]), Vector2(0.9, 0.5)) # the near end of the row
	# Keep the leaf free for walking and looking at the row after the notebook is filled.
	look.conditions = [{"day_at_least": 5}, {"fact": "garden.bed_1", "exists": true}, {"fact": "garden.looked_closely_day", "is_today": false}]
	look.guide_jobs.append("garden_look_closely")
	# From the third week weeds come up in the bean row; a basket waits for them.
	_weeds = group_node("Weeds")
	var weed_at := Vector3(BED_X + 1.8, 0, 1.92)
	MeshKit.cylinder(_weeds, 0.22, 0.17, 0.26, weed_at + Vector3(0.5, 0.13, 0), "wood_light", 10)
	for k in 9:
		var wx := BED_X - 3.0 + k * 0.75
		var wz: float = BED_ROWS["bed_1"] - 0.4 + (k % 3) * 0.4
		# A scruffy clump: a dark rosette with spiky leaves sticking up.
		MeshKit.sphere(_weeds, 0.13, Vector3(wx, 0.32, wz), "leaf", Vector3(1, 0.5, 1), 6, 3)
		for leaf in 4:
			var blade := MeshKit.box(_weeds, Vector3(0.05, 0.36, 0.1), Vector3(wx + (leaf - 1.5) * 0.06, 0.44, wz), "leaf")
			blade.rotation = Vector3(0.3 * (leaf % 2 * 2 - 1), leaf * 0.8, (leaf - 1.5) * 0.45)
	var weed := Interactable.create(self, weed_at, "Pull the weeds", func() -> void:
		get_tree().call_group("main", "start_activity_here", "garden_weed", position + Vector3(BED_X, 0.5, BED_ROWS["bed_1"])), 0.6, 1.0)
	weed.round_thing(weed_at + Vector3(0.5, 0.13, 0), Vector2(0.46, 0.26))
	weed.conditions = [{"day_at_least": 16}, {"fact": "garden.bed_1", "exists": true}, {"fact": "garden.weeded_day", "exists": false}]
	weed.guide_jobs.append("garden_weed")
	# A strip of soil along the south fence, for a flower border in a pattern.
	MeshKit.box(self, Vector3(BORDER_TO - BORDER_FROM + 0.4, 0.06, 0.5), Vector3((BORDER_FROM + BORDER_TO) / 2.0, 0.03, BORDER_Z), "soil_dark")
	add_clearing(Vector3((BORDER_FROM + BORDER_TO) / 2.0, 0, BORDER_Z), Vector2(BORDER_TO - BORDER_FROM + 0.6, 0.8))
	_border = group_node("FlowerBorder")
	_flower_tray = group_node("FlowerTray")
	var tray_at := Vector3(BORDER_FROM - 0.7, 0, BORDER_Z - 0.1)
	MeshKit.box(_flower_tray, Vector3(0.6, 0.1, 0.4), tray_at + Vector3(0, 0.05, 0), "wood")
	for k in 6:
		var colour: String = ["cloth_red", "cloth_gold", "cloth_blue"][k % 3]
		MeshKit.sphere(_flower_tray, 0.07, tray_at + Vector3(-0.2 + (k % 3) * 0.2, 0.18, -0.09 + (k / 3) * 0.18), colour, Vector3(1, 0.6, 1), 6, 3)
	var plant_border := Interactable.create(self, tray_at + Vector3(0, 0, -0.6), "Plant the flower border", func() -> void:
		get_tree().call_group("main", "start_activity_here", "garden_flower_border", position + Vector3(-0.7, 0.3, BORDER_Z)), 0.6, 1.0)
	plant_border.round_thing(tray_at + Vector3(0, 0.11, 0), Vector2(0.6, 0.22))
	plant_border.conditions = [{"day_at_least": 18}, {"fact": "garden.border", "exists": false}]
	plant_border.guide_jobs.append("garden_flower_border")
	add_activity_focus(Vector3(-0.7, 0.3, BORDER_Z))
	CraftedProps.scarecrow(self, Vector3(6.67, 0, 6.03), 0.3)
	# The birdhouse from Mr. Amos's workshop, on a post by the north fence.
	_birdhouse = group_node("Birdhouse")
	var bh := Vector3(.52, 0, -6.98)
	MeshKit.box(_birdhouse, Vector3(0.1, 1.8, 0.1), bh + Vector3(0, 0.9, 0), "wood_dark")
	MeshKit.box(_birdhouse, Vector3(0.44, 0.06, 0.44), bh + Vector3(0, 1.8, 0), "wood")
	MeshKit.box(_birdhouse, Vector3(0.36, 0.36, 0.36), bh + Vector3(0, 2.01, 0), "wood_light")
	MeshKit.roof(_birdhouse, 0.5, 0.22, 0.46, bh + Vector3(0, 2.3, 0), "roof_red")
	MeshKit.sphere(_birdhouse, 0.07, bh + Vector3(0, 2.05, 0.18), "dark", Vector3(1, 1, 0.2), 8, 3)
	# At harvest, the picked beans wait in baskets at the end of the row.
	_bean_baskets = group_node("BeanBaskets")
	for k in 3:
		var bb := Vector3(BED_X - BED_LENGTH / 2.0 - 0.5 + k * 0.55, 0, BED_ROWS["bed_1"] - 1.2)
		MeshKit.cylinder(_bean_baskets, 0.22, 0.17, 0.24, bb + Vector3(0, 0.12, 0), "wood_light", 10)
		MeshKit.sphere(_bean_baskets, 0.19, bb + Vector3(0, 0.26, 0), "leaf_light", Vector3(1, 0.4, 1), 8, 3)
	_nesting = group_node("Nesting")
	var bird := AnimalModel.make("bird")
	bird.position = bh + Vector3(0.08, 1.84, 0.26)
	bird.scale = Vector3.ONE * 1.8
	_nesting.add_child(bird)
	# Miriam's mustard plant, grown from the tiniest seed, in the corner by the fence.
	CraftedProps.mustard_plant(self, Vector3(8.3, 0, 1.2), 11, 1.9)
	CraftedProps.mustard_plant(self, Vector3(8.53, 0, 1.93), 5, 1.4)
	var mustard := Interactable.create(self, Vector3(7.96, 0, 1.37), "Look at the mustard plant", func() -> void:
		get_tree().call_group("main", "show_caption", tr("Miss Miriam's mustard plant. It grew from a seed smaller than a crumb, and now it is taller than you!")), 0.6, 2.1)
	mustard.round_thing(Vector3(8.35, 0.4, 1.51), Vector2(0.5, 0.8)) # its leaves: thin stems would let the light through
	mustard.reach = 1.6
	# Bees for the beans' flowers, just outside the fence.
	CraftedProps.bee_skeps(self, Vector3(-1.2, 0, -8.93), PI)

	for z: float in BED_ROWS.values():
		add_clearing(Vector3(BED_X, 0, z), Vector2(BED_LENGTH + 0.6, 1.8))
	add_clearing(SHED, Vector2(2.72, 2.18))
	add_clearing(Vector3(-.51, 0, -6.47), Vector2(1.86, 1.4))
	add_clearing(Vector3(-4.0, 0, 0.0), Vector2(2.25, 5.4))
	# Leave the painted front of Miriam's flower box clear in its close-up.
	add_clearing(FLOWER_BOX + Vector3.RIGHT * 0.4, Vector2(1.75, 1.65))
	# From the lane, through the gate, up to the beds.
	path([Vector3(-8.4, 0, -0.3), Vector3(-7.0, 0, 0.2), Vector3(-5.0, 0, -0.1), Vector3(-4.06, 0, 0.0), Vector3(-1.0, 0, -0.05)], 1.3)
	path([Vector3(-4.06, 0, 0.0), Vector3(-4.24, 0, -1.64), STEP], 1.05)
	path([Vector3(-1.0, 0, -0.05), Vector3(-.73, 0, -2.1), Vector3(-.75, 0, -5.41)], .86)
	add_anchor("garden_gate", Vector3(-7.6, 0, 0), -PI / 2.0)
	add_anchor("garden_miriam", Vector3(-4.16, 0, 1.26), -PI / 2.0)
	add_anchor("garden_seeds", Vector3(2.6, 0, -6.15), 0.0)
	var centre := Vector3((GATE_X + EAST) * .5, 1, (NORTH + SOUTH) * 0.5)
	var extent := Vector3(EAST - GATE_X, 3, SOUTH - NORTH)
	add_discovery_zone(centre, extent)
	add_camera_zone(centre, extent, {"pitch": 29.0, "height": 1.35, "distance": 9.25, "fov": 54.0, "yaw": 0.0})
	VillageStories.site(self) # Miss Miriam's old wildflower border


## A sunflower in the thatch, pressed-flower colours on the door and a pair
## of matching flowers either side of the door after the child's visit.
func _cottage() -> void:
	var house := CraftedProps.cottage(self, COTTAGE, 0, 7, Vector2(3.72, 3.14))
	house.name = "MiriamCottage"
	add_clearing(COTTAGE, Vector2(4.3, 3.74))
	add_clearing(CUTTING, Vector2(1.25, 1.12))
	# Glazed porch door. Its bright boards fit inside the dark door frame.
	for i in 5:
		MeshKit.box(house, Vector3(.142, 1.56, .021), Vector3(-.67 + (i-2)*.148, 1.13, 1.663), "way_pine" if i % 2 else "pine")
	MeshKit.sphere(house, .056, Vector3(-.386, 1.11, 1.71), "gold")
	MeshKit.box(house, Vector3(.36,.36,.032), Vector3(-.67,1.49,1.69), "wood_light").rotation.z = PI/4
	MeshKit.box(house, Vector3(.274,.274,.03), Vector3(-.67,1.49,1.721), "lantern").rotation.z = PI/4
	for x: float in [-1.18,-.16]:
		MeshKit.box(house, Vector3(.114,1.91,.13), Vector3(x,1.16,1.64), "wood_dark")
	MeshKit.box(house, Vector3(1.26,.123,.17), Vector3(-.67,2.088,1.638), "wood")
	var pane := Vector3(0, 3.34, 1.949)
	for i in 10:
		var angle := TAU * i / 10
		MeshKit.sphere(house, .124, pane + Vector3(.36,0,0).rotated(Vector3.BACK, angle),
			"flower_yellow" if i % 2 else "way_honey", Vector3(1.66,.87,.48), 7, 3).rotation.z = angle
	MeshKit.cylinder(house, .291,.291,.106,pane,"wood_dark",16).rotation.x = PI/2
	MeshKit.cylinder(house, .226,.226,.117,pane,"lantern",16).rotation.x = PI/2
	for j in 2:
		MeshKit.box(house, Vector3(.036,.48,.033),pane+Vector3.BACK*.068,"wood").rotation.z = PI/2 * j
	preload("res://scripts/world/flowering_vine.gd").new().grow(house, PackedVector3Array([
		Vector3(-1.82,.28,1.69), Vector3(-1.68,1.22,1.69), Vector3(-1.8,2.1,1.69),
		Vector3(-1.39,2.52,1.69), Vector3(-.66,2.55,1.69), Vector3(-.12,2.4,1.69)
	]), Color("ff9e95"), 59)
	_garland = group_node("PairedFlowers")
	_garland.position = COTTAGE
	for side in [-1,1]:
		for j in 3:
			var pos := Vector3(-.67 + side*.526, .88 + j*.354, 1.739)
			var paint: String = ["flower_yellow","cloth_red","flower_blue"][j]
			for k in 5:
				var petal := Vector3(.084,0,0).rotated(Vector3.BACK,k*TAU/5)
				MeshKit.sphere(_garland,.068,pos+petal,paint,Vector3.ONE,6,3)
			MeshKit.sphere(_garland,.066,pos+Vector3.BACK*.04,"cloth_cream",Vector3.ONE,6,3)
	StaticBatch.bake_accessories(_garland, true)
	_garland.get_node("Batched").add_to_group(DrawAhead.GROUP)
	_garland.visible = int(WorldState.get_fact(FLOWER_PAIRS, 0)) == 2


func _on_fact_changed(key: String, value: Variant) -> void:
	super._on_fact_changed(key, value)
	if key == FLOWER_PAIRS:
		_garland.visible = value == 2


## The workroom stands behind the cabbages with its own apron of ground.
func _potting_shed(at: Vector3) -> void:
	var shed := Node3D.new()
	add_child(shed)
	shed.position = at
	MeshKit.box(shed, Vector3(2.18, 1.94, 1.66), Vector3.UP * 0.97, "wood_dark", true)
	MeshKit.roof(shed, 2.62, 0.83, 2.1, Vector3.UP * 2.35, "roof_red", PI / 2.0)
	for i in 12:
		MeshKit.box(shed, Vector3(0.168, 1.86, 0.045), Vector3(-0.99 + i * 0.18, 0.95, 0.84), "wood_light" if i % 4 else "wood")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(shed, Vector3(0.12, 1.97, 0.11), Vector3(side * 1.06, 0.985, 0.868), "wood_dark")
	for height: float in [0.09, 1.86]:
		MeshKit.box(shed, Vector3(2.32, 0.14, 0.105), Vector3(0, height, 0.88), "wood_dark")
	MeshKit.box(shed, Vector3(0.96, 1.74, 0.11), Vector3(-0.4, 0.87, 0.926), "wood_dark")
	MeshKit.box(shed, Vector3(0.8, 1.62, 0.06), Vector3(-0.4, 0.81, 0.985), "cloth_green")
	for y: float in [0.24, 1.37]:
		MeshKit.box(shed, Vector3(0.74, 0.09, 0.035), Vector3(-0.4, y, 1.03), "wood_light")
	MeshKit.box(shed, Vector3(0.09, 1.24, 0.034), Vector3(-0.4, 0.8, 1.028), "wood_light").rotation.z = -0.55
	MeshKit.sphere(shed, 0.066, Vector3(-0.106, 0.79, 1.055), "gold")
	var window := Vector3(0.56, 1.18, 0.925)
	MeshKit.box(shed, Vector3(0.72, 0.79, 0.08), window, "wood_dark")
	for x: float in [-0.147, 0.147]:
		for y: float in [-0.16, 0.16]:
			MeshKit.box(shed, Vector3(0.25, 0.28, 0.035), window + Vector3(x, y, 0.05), "glass_blue")
	MeshKit.box(shed, Vector3(0.87, 0.1, 0.32), window + Vector3(0, -0.41, 0.067), "wood")
	CraftedProps.flower_pot(shed, Vector3(0.58, 0.82, 1.045), "flower_yellow", 0.73)
	# A rose trained up the jamb and across the lintel.
	for i in 14:
		var where := Vector3(-1.08+.228*maxi(i-5,0),.65+.249*mini(i,5)+.05*cos(i*2.),1.063)
		MeshKit.sphere(shed,.131,where,"leaf" if i%2 else "pine",Vector3(1.36,.8,.69),6,4).rotation.z=sin(i*2.)
		if i%3==1:
			for j in 5:
				var offset := Vector3(.076,0,0).rotated(Vector3.BACK,j*TAU/5)
				MeshKit.sphere(shed,.067,where+offset+Vector3.BACK*.091,"flower_pink",Vector3.ONE,6,4)
			MeshKit.sphere(shed,.063,where+Vector3.BACK*.123,"gold",Vector3.ONE,6,4)


func _bed_frame(z: float) -> void:
	MeshKit.box(self, Vector3(BED_LENGTH, 0.28, 1.3), Vector3(BED_X, 0.14, z), "soil", false)
	for dz: float in [-0.7, 0.7]:
		MeshKit.box(self, Vector3(BED_LENGTH + 0.2, 0.35, 0.12), Vector3(BED_X, 0.17, z + dz), "wood")
	for dx: float in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(0.12, 0.35, 1.5), Vector3(BED_X + dx * BED_LENGTH / 2.0, 0.17, z), "wood")
	MeshKit.solid(self, Vector3(BED_LENGTH + 0.2, 0.8, 1.5), Vector3(BED_X, 0.4, z))


func _cabbages(z: float) -> void:
	for i in 7:
		var x := BED_X - 3.0 + i
		MeshKit.sphere(self, 0.28, Vector3(x, 0.38, z), "leaf_light", Vector3(1.0, 0.7, 1.0), 7, 4)
		MeshKit.sphere(self, 0.18, Vector3(x, 0.45, z), "leaf", Vector3.ONE, 6, 3)


func _on_bed_used() -> void:
	if ActivityRunner.can_start("garden_bean_row"):
		# Planting is offered through Miriam, who explains what the row needs.
		var miriam := get_tree().get_first_node_in_group("npc_miriam") as NPC
		if miriam and miriam.visible:
			miriam.talk.trigger()
			return
	get_tree().call_group("main", "show_caption", _describe_bed())


func _describe_bed() -> String:
	var bed: Variant = active_bed()
	if bed == null and Days.current_day >= SECOND_SEASON and Days.current_day < SPRING_PLANTING:
		return tr("The bed is resting for the winter, under its blanket of soil.")
	if bed == null:
		return tr("The soil is smooth and ready. A little bag of bean seeds sits at the end of the row.")
	match growth_stage(bed):
		0: return tr("Little mounds of soil cover the seeds. They're resting.")
		1: return tr("Tiny green loops are pushing up through the soil!")
		2: return tr("The baby bean plants have opened their first leaves.")
		_:
			if has_pods(bed):
				return tr("The bean plants are climbing their poles, and little green beans are hanging down!")
			return tr("The bean plants are climbing their poles. The beans come later, after the flowers.")


## The first season's row ("garden.bed_1") grows until the harvest; from the
## second season the bed rests through the winter, is made ready again just
## before the spring planting, and then shows the new row ("garden.bed_spring").
const SECOND_SEASON := 85
const SPRING_PLANTING := 160


## The row the bed shows today, or null while it rests or waits to be sown.
static func active_bed() -> Variant:
	if WorldState.has_fact("garden.bed_spring"):
		return WorldState.get_fact("garden.bed_spring")
	if Days.current_day >= SECOND_SEASON:
		return null
	return WorldState.get_fact("garden.bed_1")


## 0 = just sown, 1 = sprouts, 2 = seedlings, 3 = climbing plants.
static func growth_stage(bed: Dictionary) -> int:
	return clampi(Days.current_day - int(bed.get("planted_day", Days.current_day)), 0, 3)


## Days from sowing until the first beans hang down. The plants grow fast in
## the game, but pods take weeks, as they do in a real garden (the first row
## is picked on day 71).
const POD_DAYS := 40


## True once a watered row has had time to grow beans.
static func has_pods(bed: Dictionary) -> bool:
	return WorldState.get_fact("garden.watered") != null and Days.current_day - int(bed.get("planted_day", Days.current_day)) >= POD_DAYS


func sync_with_world() -> void:
	_bean_baskets.visible = WorldState.has_fact("harvest.beans") and Days.current_day < SECOND_SEASON
	var built: Variant = WorldState.get_fact("workshop.birdhouse")
	_birdhouse.visible = built != null
	_nesting.visible = built != null and Days.current_day > int(built)
	_weeds.visible = Days.current_day >= 16 and WorldState.has_fact("garden.bed_1") and not WorldState.has_fact("garden.weeded_day")
	var perches: Array[Vector3] = []
	_sync_border(perches)
	var bed: Variant = active_bed()
	# Ready to sow: before the first planting, and again for the spring one.
	_bed_1_ready.visible = bed == null and (Days.current_day < SECOND_SEASON or Days.current_day >= SPRING_PLANTING)
	var stage := growth_stage(bed) if bed != null else 0
	var watered: Variant = WorldState.get_fact("garden.watered")
	if due(_bed_1_plants, [bed, stage, WorldState.has_fact("garden.looked_closely_day"), WorldState.has_fact("garden.measured"), watered != null, watered != null and int(watered) == Days.current_day, bed != null and has_pods(bed)]):
		_bean_flowers.clear()
		if bed != null:
			_plant_beans(bed, stage)
	perches.append_array(_bean_flowers)
	_visits.visit(perches)


## The child's row of beans, as it stands today.
func _plant_beans(bed: Dictionary, stage: int) -> void:
	var z1: float = BED_ROWS["bed_1"]
	var positions: Array = bed.get("positions", [])
	if positions.is_empty():
		for i in int(bed.get("holes", 4)):
			positions.append((i + 1.0) / (int(bed.get("holes", 4)) + 1.0))
	# Board row 80..940 maps onto the soil from the west end to the east end.
	for f: Variant in positions:
		var x := BED_X - BED_LENGTH / 2.0 + 0.2 + float(f) * (BED_LENGTH - 0.4)
		var at := Vector3(x, 0.28, z1)
		match stage:
			0:
				MeshKit.sphere(_bed_1_plants, 0.16, at, "soil_dark", Vector3(1.0, 0.35, 1.0), 6, 3)
			1:
				for k in 2:
					var sprout := MeshKit.cylinder(_bed_1_plants, 0.02, 0.025, 0.18, at + Vector3(k * 0.1 - 0.05, 0.08, 0), "sprout", 4)
					sprout.rotation.z = 0.5 - k
			2:
				MeshKit.cylinder(_bed_1_plants, 0.025, 0.03, 0.35, at + Vector3(0, 0.17, 0), "sprout", 5)
				MeshKit.sphere(_bed_1_plants, 0.1, at + Vector3(-0.08, 0.36, 0), "leaf_light", Vector3(1.0, 0.4, 0.7), 6, 3)
				MeshKit.sphere(_bed_1_plants, 0.1, at + Vector3(0.08, 0.36, 0), "leaf_light", Vector3(1.0, 0.4, 0.7), 6, 3)
			_:
				MeshKit.cylinder(_bed_1_plants, 0.025, 0.03, 1.6, at + Vector3(0, 0.8, 0), "wood_light", 4)
				for h in 4:
					MeshKit.sphere(_bed_1_plants, 0.14, at + Vector3(0.08 * (1 - (h % 2) * 2), 0.35 + h * 0.3, 0.05), "leaf", Vector3(1.0, 0.6, 0.8), 6, 3)
				MeshKit.sphere(_bed_1_plants, 0.05, at + Vector3(0.1, 1.2, 0.1), "bean_flower", Vector3.ONE, 5, 3)
				_bean_flowers.append(at + Vector3(0.1, 1.26, 0.1))
	# The ladybird the child found stays on the bean leaves.
	if WorldState.has_fact("garden.looked_closely_day") and stage >= 2 and positions.size() > 1:
		var bug := Vector3(BED_X - BED_LENGTH / 2.0 + 0.2 + float(positions[1]) * (BED_LENGTH - 0.4) + 0.12, 0.66, z1 + 0.06)
		MeshKit.sphere(_bed_1_plants, 0.035, bug, "cloth_red", Vector3(1, 0.6, 1.2), 6, 3)
		MeshKit.sphere(_bed_1_plants, 0.015, bug + Vector3(0, 0.005, -0.04), "dark", Vector3.ONE, 4, 2)
	# Once measured, a notched measuring stick stays at the end of the row.
	if WorldState.has_fact("garden.measured"):
		var stick_at := Vector3(BED_X + BED_LENGTH / 2.0 + 0.15, 0, z1 + 0.35)
		MeshKit.box(_bed_1_plants, Vector3(0.06, 1.5, 0.04), stick_at + Vector3(0, 0.75, 0), "wood_light")
		for k in 7:
			MeshKit.box(_bed_1_plants, Vector3(0.1, 0.015, 0.05), stick_at + Vector3(0.02, 0.2 + k * 0.2, 0), "wood_dark")
	# Watered today: dark, damp soil round each plant. Weeks after sowing,
	# the watered plants hang with pods.
	var watered: Variant = WorldState.get_fact("garden.watered")
	if watered != null:
		for f: Variant in positions:
			var x := BED_X - BED_LENGTH / 2.0 + 0.2 + float(f) * (BED_LENGTH - 0.4)
			if int(watered) == Days.current_day:
				MeshKit.sphere(_bed_1_plants, 0.3, Vector3(x, 0.285, z1), "soil_dark", Vector3(1.0, 0.03, 0.8), 10, 2)
			if stage >= 3 and has_pods(bed):
				for k in 3:
					var pod := MeshKit.cylinder(_bed_1_plants, 0.018, 0.025, 0.2, Vector3(x + 0.12 - k * 0.12, 0.65 + k * 0.28, z1 + 0.12), "leaf_light", 5)
					pod.rotation.z = 0.25
	# A little wooden label at the row's end, the child's mark on the garden.
	MeshKit.box(_bed_1_plants, Vector3(0.04, 0.4, 0.04), Vector3(BED_X - BED_LENGTH / 2.0 + 0.1, 0.45, z1 + 0.5), "wood_light")
	MeshKit.box(_bed_1_plants, Vector3(0.22, 0.14, 0.03), Vector3(BED_X - BED_LENGTH / 2.0 + 0.1, 0.62, z1 + 0.5), "cloth_cream")


## The flower border, planted in the child's pattern.
func _sync_border(perches: Array[Vector3]) -> void:
	var unit: Variant = WorldState.get_fact("garden.border")
	_flower_tray.visible = Days.current_day >= 18 and unit == null
	# Keep the flower heads and nectar points in sync without rebuilding
	# forty-eight pieces every time a neighbouring plant is watered.
	var pattern: Array = unit if unit is Array else []
	var changed := pattern != _pattern
	if changed:
		_pattern = pattern.duplicate()
		for c in _border.get_children():
			c.free()
	if pattern.is_empty():
		return
	var colours := {"flower_red": "cloth_red", "flower_yellow": "cloth_gold", "flower_blue": "cloth_blue"}
	var n := 12
	for i in n:
		var at := Vector3(BORDER_FROM + (BORDER_TO - BORDER_FROM) * i / (n - 1.0), 0, BORDER_Z)
		if i % 4 == 1:
			perches.append(at + Vector3.UP * 0.55)
		if not changed:
			continue
		MeshKit.cylinder(_border, 0.015, 0.02, 0.42, at + Vector3(0, 0.21, 0), "sprout", 4)
		MeshKit.sphere(_border, 0.14, at + Vector3(0, 0.46, 0), str(colours.get(str(pattern[i % pattern.size()]), "cloth_red")), Vector3(1, 0.55, 1), 8, 3)
		MeshKit.sphere(_border, 0.05, at + Vector3(0, 0.5, 0), "cloth_cream", Vector3(1, 0.6, 1), 5, 2)
		MeshKit.sphere(_border, 0.11, at + Vector3(0.06, 0.1, 0.03), "leaf", Vector3(1, 0.5, 1), 5, 2)
	if changed:
		StaticBatch.bake_accessories(_border)
