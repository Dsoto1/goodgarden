extends Region
## The village: a market square around a fountain, with stalls, the bakery,
## the workshop and houses around its edge, neighbours about their day, and
## the north road to an overlook where Bellhaven can be seen.

const VillageArt := preload("res://scripts/world/village_art.gd")
const Fountain := preload("res://scripts/world/village_fountain.gd")
const WindowLight := preload("res://scripts/world/window_light.gd")
const StallCover := preload("res://scripts/world/stall_cover.gd")

## The market square: an even octagon of cobbles (corner radius, metres).
## Wide enough for the chalk parade to go right round the fountain.
const SQUARE_RADIUS := 8.4
## Stalls in two tidy rows facing each other across the fountain:
## [position, awning] for bread, greens, fruit and pantry. Leave room
## for a lane between their counters and the festival parade's loop.
const STALLS := [
	[Vector3(-5.6, 0, -2.3), "awning_blue"],
	[Vector3(-5.6, 0, 2.3), "awning_red"],
	[Vector3(5.6, 0, -2.3), "awning_green"],
	[Vector3(5.6, 0, 2.3), "awning_red"],
]

var _pantry_labels: Node3D # labels on Mrs. Ruth's pantry shelf, once made
var _ruth_window: Node3D # Mrs. Ruth's mended window, once mended
var _broken_window: Node3D # the empty window frame waiting at the workshop
var _shape_boxes: Node3D # the sorted shape boxes on the workbench
var _egg_trays: Node3D # Mrs. Ruth's eggs for sale, from the market week
var _bellhaven_sign: Node3D
var _cart: Node3D # the cart packed for Bellhaven, until it goes
var _tables: Node3D # the long table and benches for the Harvest Supper
var _table_pattern: Node3D # the pattern painted along the table's edge
var _place_settings: Node3D
var _feast: Node3D # food on the table, from the pies
var _pies: Node3D
var _loaves: Node3D
var _jugs: Node3D
var _flags_up: Node3D # the harvest bunting the child made, across the square
var _sam: Node3D # Mrs. Ruth's grandson, come from Bellhaven for the supper
var _guests: Node3D # friends from the wider world, at the Spring Festival

## Where to sit down: a paved corner on the lawn west of the square, by the
## yellow house, and one east of it, by the blue house. A metre at least from
## every way, so that nobody meets a bench who only walks by.
const RESTS := [Vector3(-9.3, 0, -2.4), Vector3(9.9, 0, -3.35)]

## The long table for the Harvest Supper, north of the fountain.
const LONG_TABLE := Vector3(0, 0, -4.6)

## The workshop's jobs, by the day each is first offered.
const WORKSHOP_JOBS := [[29, "workshop_shapes"], [30, "workshop_window"], [31, "workshop_order"], [32, "workshop_planks"], [33, "workshop_birdhouse"]]
## Mr. Tobias's market-week jobs at the bread stall.
const BREAD_STALL_JOBS := [[37, "market_scales"], [39, "market_count_coins"], [40, "market_stall_day"]]
## What ChristmasTown dresses: the market stalls, the lanterns' posts, and the
## flour cart that makes room for the big tree.
var stalls: Array[Node3D] = []
## What lies on each, measured for the cloth over it at night (StallCover).
var goods: Array[Array] = []
var birds: Array[Wanderer] = []
var lantern_posts: Array[Vector3] = []
var flour_cart: Node3D
var _shared_apples: MeshInstance3D
var _stall_labels: Node3D # the labels the child made for Tobias's stall
var _baking: Node3D # the fire and fresh loaves, on baking day
## Villagers by id: [wanderer, home position, home radius, current anchor id].
var _villagers := {}
var shoppers: Array[Wanderer] = []
var dough: MeshInstance3D
var fresh_bread: Node3D
var overlook: Interactable
## The flour cart by the workshop. Its load and one of its wheels belong to a
## story (CartWheel).
const CART := Vector3(4.0, 0, -10.6)
const CART_TURN := -0.2
const LOOKOUT := Vector3(-3.0, 0, -15.8)
const Kept := preload("res://scripts/world/kept_pattern.gd")
const KeptArt := preload("res://scripts/world/kept_art.gd")


func build() -> void:
	WindowLight.start()
	# The market square: an even octagon of cobbles with the fountain at its
	# heart, stalls in two rows facing each other across it, and the south side
	# open to the road from the bridge.
	var square := square_outline()
	_square(square)
	Fountain.new().build(self, Vector3.ZERO)
	add_child(preload("res://scripts/world/wonders/fountain_fish.gd").new())
	add_child(preload("res://scripts/world/wonders/fountain_boats.gd").new())
	preload("res://scripts/world/wonders/answering_bells.gd").place(self)
	preload("res://scripts/world/wonders/well_bucket.gd").place(self)
	SoundSpot.looping(self, "fountain", Vector3(0, 1.0, 0), 13.0, -6.0)
	SoundSpot.calling(self, "hens", Vector3(14.3, 0.4, 9.8), 18.0, Vector2(9, 20), -8.0)
	Props.place(self, "well", Vector3(6.4, 0, 6.0), -0.6, 0.85)
	for i in STALLS.size():
		var at: Vector3 = STALLS[i][0]
		var side := signf(at.x)
		# West stalls face east, east stalls face west: both toward the fountain.
		_stall(at, -side * PI / 2.0, STALLS[i][1], i)
		# Spare stock stacked neatly behind each stall, on the cobbles.
		Props.place(self, ["barrel", "crate", "barrel", "crate"][i], at + Vector3(side * 1.05, 0, -0.45), 0.0)
		Props.place(self, "sack", at + Vector3(side * 1.05, 0, 0.45), side * 0.3)
		# Where a neighbour stands to mind the stall, at its fountain side.
		if i == 3:
			add_anchor("egg_stall_ruth", at + Vector3(0.6, 0, 1.7), PI / 2.0) # behind her egg table
		else:
			add_anchor(["bread_stall_tobias", "veg_stall", "market_miriam"][i], at + Vector3(-side * 1.2, 0, 1.3 * (1 if at.z > 0 else -1)), side * PI / 2.0)
	_market_week()
	# Two places to sit, each a paved corner of its own between the houses. The
	# square, the roads into it and the ways to the doors have no bench.
	for corner: Vector3 in RESTS:
		_rest(corner)
	# A lantern at every other corner.
	for k in [1, 3, 5, 7]:
		var corner: Vector2 = square[k]
		_lantern(Vector3(corner.x, 0, corner.y) * 0.92)

	# The child's paper flags for Lantern Night, from the lantern at the corner
	# to the bread stall.
	Kept.place(self, "lantern_flags", Transform3D.IDENTITY, KeptArt.paper_flags.bind(Vector3(-5.96, 2.46, -3.17), Vector3(-2.96, 2.4, -7.14)))

	var bakery := VillageArt.building(self, "bakery", Vector3(-7.5, 0, -12.5), 0.0)
	_room_door(bakery, "Go into the bakery", "village_bakery", "village_bakery_door")
	# Tobias's work outside the bakery: the kneading trough, and the
	# neighbours' bread baskets waiting on a plank table.
	var trough := CraftedProps.kneading_trough(self, Vector3(-9.5, 0, -9.95), 0.0)
	dough = trough.get_node("Dough")
	# The domed bread oven stands beside the bakery, with wood stacked for the fire.
	Props.place(self, "bread_oven", Vector3(-3.5, 0, -12.2), -0.25)
	_baking_day(Vector3(-3.5, 0, -12.2))
	CraftedProps.woodpile(self, Vector3(-1.9, 0, -12.9), PI / 2.0 - 0.25)
	var table := Vector3(-4.7, 0, -9.7)
	add_activity_focus(table + Vector3(0, 0.7, 0))
	MeshKit.box(self, Vector3(1.9, 0.06, 0.6), table + Vector3(0, 0.62, 0), "wood", false, -0.2)
	for x: float in [-0.75, 0.75]:
		MeshKit.box(self, Vector3(0.08, 0.6, 0.5), table + Vector3(0, 0.3, 0) + Vector3(x, 0, 0).rotated(Vector3.UP, -0.2), "wood_dark", false, -0.2)
	MeshKit.solid(self, Vector3(1.9, 0.7, 0.6), table + Vector3(0, 0.35, 0), -0.2)
	for i in [0, 2]:
		CraftedProps.bread_basket(self, table + Vector3(0, 0.65, 0) + Vector3(-0.62 + i * 0.62, 0, 0).rotated(Vector3.UP, -0.2), i * 0.9).scale = Vector3.ONE * 0.62
	fresh_bread = preload("res://scripts/world/work_props.gd").make(self, "bread")
	fresh_bread.position = table + Vector3(0, 0.669, 0.03)
	fresh_bread.rotation.y = -0.2
	StaticBatch.mark_live(fresh_bread)
	# Buildings stand back from the square, so there is a little stroll to each door.
	var workshop := VillageArt.building(self, "workshop", Vector3(8.0, 0, -13.0), 0.0)
	_room_door(workshop, "Go into the workshop", "village_workshop", "village_workshop_door")
	# Houses close round the square at easy angles, as in a village that grew.
	VillageArt.building(self, "yellow", Vector3(-12.4, 0, -0.3), PI / 2.0 - 0.1)
	# (The blue one stands back, clear of the view of Mr. Amos's yard.)
	VillageArt.building(self, "blue", Vector3(13.8, 0, -0.8), -PI / 2.0 + 0.08)
	VillageArt.building(self, "red", Vector3(-13.4, 0, -10.6), PI / 4.0 + 0.1)
	VillageArt.building(self, "corner", Vector3(13.8, 0, -10.6), -PI / 4.0)
	# Two cottages: one by the lane to the sheepfold, one by the river path.
	var east_cottage := CraftedProps.cottage(self, Vector3(11.6, 0, 6.8), -PI / 2.0 - 0.12, 2, Vector2(3.4, 4.0), "roof_red")
	add_clearing(east_cottage.position, Vector2(5.2, 5.2))
	# See over the wool cottage on the way to the sheep. Keep north up.
	add_camera_zone(Vector3(11.8, 1, 2.6), Vector3(8.3, 3, 3.6),
		{"pitch": 40.0, "height": 1.9, "distance": 9.1, "beyond": Vector3(0, 0, -1.02)})
	# North of the river path to the Chapel (which runs at about z 7 here), so
	# the path stays open.
	var west_cottage := CraftedProps.cottage(self, Vector3(-14.0, 0, 4.2), PI / 2.0 + 0.08, 5, Vector2(3.2, 3.2), "roof_thatch")
	add_clearing(west_cottage.position, Vector2(4.6, 4.6))
	# Lift the string onto two short finials, above the view to Bellhaven.
	var left := bakery.position + Vector3(3.0, 4.63, 2.27)
	var right := workshop.position + Vector3(-2.43, 4.63, 2.42)
	for top: Vector3 in [left,right]:
		MeshKit.cylinder(self,.046,.069,1.38,top-Vector3.UP*.58,"wood_dark")
		MeshKit.sphere(self,.101,top+Vector3.UP*.154,"gold")
	_bunting(left,right)
	for p: Array in [[-9.4, 3.4], [10.5, -4.7], [-10.0, -3.8]]: # two of them beside the benches
		_planter(Vector3(p[0], 0, p[1]))
	Props.place(self, "lumber", Vector3(12.0, 0, -5.4), 0.4, 0.8)
	Props.place(self, "wheelbarrow", Vector3(13.0, 0, -6.2), 2.2)
	Props.place(self, "bucket", Vector3(5.6, 0, 6.8))
	# Hiding places (HideAndSeek): bushes, since a tree here filled the view
	# from the paths to the Grove and the sheepfold.
	Props.place(self, "bush_flowers", Vector3(-17.2, 0, 2.6), 0.5, 1.75)
	Props.place(self, "bush_flowers", Vector3(13.4, 0, 9.4), 1.2, 1.75)
	_village_life()
	for f: Array in [[-7.4, 8.4, "flowers_a"], [8.4, 9.0, "flowers_b"], [-3.2, 8.9, "bush_flowers"], [3.4, 9.0, "flowers_a"]]:
		Props.place(self, f[2], Vector3(f[0], 0, f[1]), f[0])

	# Short paths from the square to every door.
	for door: Array in [
		[Vector3(-4.9, 0, -6.0), Vector3(-7.3, 0, -8.2), Vector3(-8.1, 0, -9.55)], # bakery
		[Vector3(5.0, 0, -6.4), Vector3(6.5, 0, -8.2), Vector3(7.2, 0, -9.39)], # workshop
		[Vector3(-7.6, 0, -0.2), Vector3(-9.0, 0, 0.25), Vector3(-10.1, 0, 0.6)], # yellow house
		[Vector3(7.4, 0, -0.6), Vector3(9.4, 0, -1.25), Vector3(11.4, 0, -1.35)], # blue house
		[Vector3(-7.4, 0, -3.4), Vector3(-9.4, 0, -5.8), Vector3(-10.5, 0, -7.5), Vector3(-10.9, 0, -9.15)], # tall red house
		[Vector3(7.2, 0, -3.4), Vector3(9.4, 0, -5.8), Vector3(11.4, 0, -7.55), Vector3(12.6, 0, -8.45)], # corner house
		[Vector3(6.6, 0, 4.0), Vector3(8.2, 0, 5.2), Vector3(9.0, 0, 6.5)], # east cottage
		[Vector3(-5.6, 0, 5.6), Vector3(-9.0, 0, 5.0), Vector3(-11.8, 0, 4.8)], # west cottage
	]:
		path(door, 1.3)

	# North road between the bakery and workshop to the overlook.
	path([Vector3(0.2, 0, -7.0), Vector3(0.3, 0, -10.5), Vector3(-0.2, 0, -13.0), Vector3(0, 0, -15.2)], 2.0, "cobble")
	# A low wall along the overlook, open in the middle where the road to
	# Bellhaven goes on north.
	for x: float in [-4.35, 4.35]:
		MeshKit.box(self, Vector3(4.3, 0.7, 0.6), Vector3(x, 0.35, -17.2), "stone", true)
	add_clearing(Vector3(0, 0, -15.6), Vector2(8, 2.6))
	_bench(LOOKOUT, 0.0)
	overlook = Interactable.create(self, LOOKOUT, "Sit and look at the sky", _watch_sky, 0.66, 1.35)
	overlook.round_thing(LOOKOUT + Vector3(0, 0.45, 0), Vector2(1.6, 0.9))
	overlook.icon = "lens"
	overlook.reach = 1.65
	overlook.is_seat = true
	# Nest the sign beside the parapet, clear of the view through the gap. It
	# goes up when the road opens (Roads).
	_bellhaven_sign = group_node("BellhavenSign")
	# Beyond the low wall, clear of the bench and the Christmas spruce.
	CraftedProps.signpost(_bellhaven_sign, Vector3(2.6, 0, -17.98), [["Bellhaven", 0.0]], -0.2)
	StaticBatch.merge(_bellhaven_sign, INF) # some thirty pieces, drawn as one
	add_camera_zone(Vector3(0, 1, -14.5), Vector3(11, 3, 4.5), {"pitch": 5.8, "distance": 7.38, "height": 1.40, "fov": 54.0})
	add_anchor("village_overlook", Vector3(0, 0, -14.5), 0.0)

	_villager("tobias", World.look_for("tobias"), Vector3(-8.4, 0, -8.2), 1.2)
	_villager("ruth", World.look_for("ruth"), Vector3(7.0, 0, 5.2), 0.8)
	_villager("amos", World.look_for("amos"), Vector3(10.0, 0, -8.6), 0.8)
	_harvest_square()
	_workshop_yard(Vector3(10.8, 0, -9.9))
	preload("res://scripts/world/trade_traces.gd").build(self)
	_pantry_shelf(Vector3(8.7, 0, 4.3))
	# Neighbours going about their day (ambient, no conversation yet).
	var folk: Array = Content.get_world("characters").get("villagers", [])
	var spots := [Vector3(-3.6, 0, 5.6), Vector3(3.8, 0, -5.2), Vector3(-3.4, 0, -5.8), Vector3(1.6, 0, 6.2), Vector3(7.2, 0, 0.8)]
	for i in folk.size():
		var w := Wanderer.new().setup(CharacterModel.new().build(folk[i]), 300 + i)
		w.position = spots[i % spots.size()]
		w.radius = 3.0
		w.speed = 0.55
		w.pause_range = Vector2(2, 6)
		add_child(w)
		shoppers.append(w)
		MeshKit.solid(w, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0), 0.0, MeshKit.LAYER_CHARACTER)
	for i in 4:
		var bird := Wanderer.new().setup(AnimalModel.make("bird"), 60 + i)
		bird.gait = "hop"
		bird.speed = 0.6
		bird.radius = 3.0
		bird.position = Vector3(-3 + i * 2.0, 0, 2.4 - (i % 2) * 4.8)
		add_child(bird)
		birds.append(bird)

	add_anchor("village_plaza", Vector3(0, 0, 7.0), 0.0)
	add_discovery_zone(Vector3(0, 1, -3), Vector3(36, 3, 28))
	VillageStories.site(self) # Mr. Tobias's harvest loaf corner, the cart, Mrs. Ruth's quilt


## Cobbles laid in the square's outline, edged with a kerb of larger stones.
## The square's corners, an even octagon with flat sides facing the four roads.
static func square_outline() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for k in 8:
		var a := PI / 8.0 + k * PI / 4.0
		pts.append(Vector2(cos(a), sin(a)) * SQUARE_RADIUS)
	return pts


func _square(outline: Array[Vector2], stone := 0.5) -> void:
	var pts := PackedVector2Array(outline)
	var tris := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in tris.size():
		var q := pts[tris[i]]
		st.set_uv(q / 4.0)
		# Above the paths (laid at 0.03) that run into it, so where they meet the
		# square covers them instead of flickering against them.
		st.add_vertex(Vector3(q.x, 0.055, q.y))
	MeshKit._instance(self, st.commit(), Vector3.ZERO, "cobble")
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := int(a.distance_to(b) / stone)
		for k in n:
			var q := a.lerp(b, (k + 0.5) / n)
			MeshKit.box(self, Vector3(0.46, 0.08, 0.3), Vector3(q.x, 0.04, q.y), "stone", false, atan2(b.x - a.x, b.y - a.y) + PI / 2.0)
	var box := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		box = box.expand(q)
	add_clearing(Vector3(box.get_center().x, 0, box.get_center().y), box.size)


## The small things that make it lived in, as in the concept art: a washing
## line and hens behind the east cottage, a cat by the fountain, barrels and
## pots by the doors, a hand cart, and low stone walls along the road in.
func _village_life() -> void:
	CraftedProps.clothesline(self, Vector3(14.6, 0, 5.35), Vector3(14.6, 0, 8.6), "village")
	for i in 3:
		var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 70 + i)
		hen.gait = "hop"
		hen.speed = 0.35
		hen.radius = 1.4
		hen.position = Vector3(14.0 + i * 0.5, 0, 10.0 - i * 0.4)
		add_child(hen)
	var cat := Wanderer.new().setup(AnimalModel.make("cat"), 77)
	cat.speed = 0.3
	cat.radius = 2.0
	cat.pause_range = Vector2(6, 14)
	cat.position = Vector3(2.4, 0, -4.4)
	add_child(cat)
	AnimalMoments.pettable(cat, "Pet the cat", ["The cat purrs and rubs against your hand.", "Purr, purr. The cat stays to be petted."], "purr")
	# The village dog, a friendly pug who potters about the square.
	var dog := Wanderer.new().setup(AnimalModel.make("dog"), 78)
	dog.speed = 0.5
	dog.radius = 2.4
	dog.pause_range = Vector2(3, 8)
	dog.position = Vector3(-1.0, 0, 5.6)
	add_child(dog)
	var pet_dog := AnimalMoments.pettable(dog, "Pet the dog", ["The little dog wags its tail and hops about.", "The dog sits for a pat, then hops with joy."], "dog", -10.0)
	# After a pat, the little dog comes along for a walk round the valley.
	var pat := pet_dog.action
	pet_dog.action = func() -> void:
		pat.call()
		if not dog.is_following():
			dog.start_following(get_tree().get_first_node_in_group("player") as Node3D, 240.0)
			# The pat's own words can still be up. Never replace a new reply.
			var main := get_tree().get_first_node_in_group("main") as Main
			var pat_words := main.hud.caption_text() if main and main.hud else ""
			get_tree().create_timer(3.2).timeout.connect(func() -> void:
				if not is_instance_valid(dog) or not dog.is_following() or not GameState.is_exploring() or Interaction.playing():
					return
				var child := dog.follow as Player
				if child and child.approaching():
					return
				if is_instance_valid(main) and main.hud and main.hud.caption_text() not in ["", pat_words]:
					return
				get_tree().call_group("main", "show_caption", tr("The little dog wants to come along with you!"), 3.5))
	for b: Array in [[Vector3(-10.6, 0, 1.8), "barrel"], [Vector3(10.02, 0, 0.6), "barrel"], [Vector3(9.9, 0, 5.4), "crate"], [Vector3(-16.0, 0, 2.2), "barrel"]]:
		Props.place(self, b[1], b[0], b[0].x)
	for f: Array in [[Vector3(9.8, 0, 7.9), "flower_pink"], [Vector3(-12.1, 0, 2.5), "flower_yellow"], [Vector3(-9.85, 0, -1.25), "flower_white"], [Vector3(10.45, 0, -2.2), "flower_yellow"]]:
		CraftedProps.flower_pot(self, f[0], f[1])
	# In Christmas Mode the cart makes room here for the big tree.
	flour_cart = group_node("FlourCart")
	flour_cart.set_meta(preload("res://scripts/world/contact_shade.gd").STANDS_FOR, true)
	StaticBatch.merge(CraftedProps.hand_cart(flour_cart, CART, CART_TURN, false, false), INF)
	# Low dry-stone walls either side of the road up from the bridge.
	CraftedProps.stone_wall(self, Vector3(-2.6, 0, 8.0), Vector3(-2.9, 0, 10.6), 1)
	CraftedProps.stone_wall(self, Vector3(2.0, 0, 8.2), Vector3(2.4, 0, 10.8), 2)
	# Three village children who play hide-and-seek with the child.
	var friends := HideAndSeek.new()
	friends.name = "HideAndSeek"
	add_child(friends)
	friends.build()
	# Skipping stones on the river bank below the square.
	var skipping := StoneSkipping.new()
	skipping.name = "StoneSkipping"
	add_child(skipping)
	skipping.build(friends)
	# Sunday lunch at the long table, after chapel.
	var lunch := SundayLunch.new()
	lunch.name = "SundayLunch"
	add_child(lunch)
	lunch.build(self, LONG_TABLE, friends)


func _watch_sky() -> void:
	var world := get_parent() as World
	var child := world.player
	var here := to_global(LOOKOUT)
	var seat := here + Vector3(-0.18, 0.49, -0.08)
	child.model.look_at_point(here + Vector3(0.6, 3.4, -5.0))
	var sky := world.environment.sky.sky_material as ShaderMaterial
	var stars := create_tween().set_loops()
	stars.tween_method(func(t: float) -> void: sky.set_shader_parameter("sitting_time", t), 0.0, 84.0, 84.0)
	get_tree().call_group("main", "take_seat", seat, 0.0, false, here + Vector3(0.6, 1.87, 0),
		2.42, -23.0, 2.0, here + Vector3(0.6, 1.52, 1.0), func() -> void:
		stars.kill()
		sky.set_shader_parameter("sitting_time", -1.0)
		child.model.look_at_point(null))


## A few cobbles with a kerb like the square's, and a bench at their outer end,
## turned to the fountain.
func _rest(corner: Vector3) -> void:
	var outward := signf(corner.x)
	var outline: Array[Vector2] = []
	for k in 8:
		var a := PI / 8.0 + k * PI / 4.0
		outline.append(Vector2(corner.x + cos(a) * 1.05, corner.z + sin(a) * 1.2))
	_square(outline, 0.38)
	var at := corner + Vector3(outward * 0.42, 0, 0)
	var yaw := atan2(at.x, at.z)
	_bench(at, yaw)
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	# The view comes from the north, between the houses.
	var use := RestSpots.offer(self, at + Vector3.UP * 0.49 + ahead * 0.075, yaw, "Sit and watch the market",
		at + Vector3.UP * 1.1 + ahead * 1.16, 4.18, 15.0, rad_to_deg(yaw) + outward * 28.0, 0.63)
	# As wide as one sees it, nearly end on.
	use.round_thing(at + Vector3.UP * 0.45, Vector2(absf(cos(yaw)) * 1.6 + absf(sin(yaw)) * 0.5, 0.9))


func _bench(at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	MeshKit.box(root, Vector3(1.6, 0.08, 0.45), Vector3(0, 0.45, 0), "wood", false)
	MeshKit.box(root, Vector3(1.6, 0.4, 0.07), Vector3(0, 0.7, 0.2), "wood", false)
	for x: float in [-0.65, 0.65]:
		MeshKit.box(root, Vector3(0.08, 0.45, 0.4), Vector3(x, 0.22, 0), "wood_dark")
	MeshKit.solid(root, Vector3(1.6, 0.9, 0.5), Vector3(0, 0.45, 0.05))


## The door marker stays at the threshold even where awnings or lights
## extend past the front wall. The return anchor faces the square.
func _room_door(b: Node3D, prompt: String, room_id: String, anchor: String) -> void:
	var front := b.transform * (b.get_node("Entrance") as Node3D).position
	RoomRegion.door(self, front, prompt, room_id)
	add_anchor(anchor, front + Vector3(0, 0, 1.2).rotated(Vector3.UP, b.rotation.y), b.rotation.y + PI)


## Market stall: counter, produce, and a striped awning.
func _stall(at: Vector3, rot: float, awning: String, index: int) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = rot
	add_child(root)
	VillageArt.stall(root, awning)
	stalls.append(root)
	var laid := preload("res://scripts/world/market_goods.gd").new().lay(root, index)
	goods.append(StallCover.measure(laid, root))
	if index == 2:
		_shared_apples = laid.get_node("ApplesForNeighbours")
	if index != 0:
		return
	_stall_labels = Node3D.new()
	_stall_labels.name = "StallLabels"
	root.add_child(_stall_labels)
	# From Thursday of the first week the child can label what's on it.
	var label := Interactable.create(root, Vector3(0, 0, 1.2), "Label the market stall", func() -> void:
		_open_stall(0)
		get_tree().call_group("main", "start_activity_here", "market_labels", root.global_position + Vector3(0, 1.0, 0)), 0.7, 1.6)
	label.round_thing(Vector3(0, 0.9, 0.3), Vector2(1.0, 0.5)) # the goods on the counter
	label.conditions = [{"day_at_least": 4}, {"fact": "village.stall_labels", "exists": false}]
	label.guide_jobs.append("market_labels")
	# From the second week the child can shop here, counting out coins.
	var shop := Interactable.create(root, Vector3(0.7, 0, 1.2), "Buy food for supper", func() -> void:
		_open_stall(0)
		get_tree().call_group("main", "start_activity_here", "market_buy", root.global_position + Vector3(0, 1.0, 0)), 0.7, 1.6)
	# From the bridge the two halves are almost one behind the other.
	# Stagger the targets across the counter, from the edge of the nut
	# bowl to the back of the bread basket, including the picture above it.
	shop.round_thing(Vector3(.55, 1., .27), Vector2(.68, .4))
	shop.conditions = [{"day_at_least": 8}, {"not": {"fact": "home.bought_day", "is_today": true}}]
	shop.guide_jobs.append("market_buy")
	# In the market week Mr. Tobias has work here: weighing, counting, minding.
	var help := Interactable.create(root, Vector3(-0.7, 0, 1.2), "Help at the bread stall", func() -> void:
		_open_stall(0)
		_start_job(BREAD_STALL_JOBS, root.global_position + Vector3(0, 1.0, 0), tr("Mr. Tobias has everything in hand today.")), 0.7, 1.6)
	help.round_thing(Vector3(-.6, .91, -.16), Vector2(.68, .4))
	help.conditions = [{"day_at_least": 37}]
	for job: Array in BREAD_STALL_JOBS:
		help.guide_jobs.append(job[1])


## Late in the day a cloth lies over it, but nothing is ever closed.
func _open_stall(stall: int) -> void:
	get_tree().call_group("village_evening", "uncover", stall)


## Little card labels hung on the front of Tobias's stall, one under each
## thing the child labelled ("bun", "jam", ...).
func _sync_stall_labels() -> void:
	if _stall_labels == null:
		return
	var made: Variant = WorldState.get_fact("village.stall_labels", [])
	var spots := {"bun": -0.58, "jam": -0.2, "egg": 0.2, "nut": 0.55}
	for word: String in spots:
		var have := _stall_labels.get_node_or_null("Label_" + word)
		var want: bool = made is Array and word in made
		if want and have == null:
			var tag := Node3D.new()
			tag.name = "Label_" + word
			tag.position = Vector3(spots[word], 0.64, 0.394)
			_stall_labels.add_child(tag)
			MeshKit.box(tag, Vector3(0.33, 0.17, 0.014), Vector3.ZERO, "cloth_cream")
			var text := Label3D.new()
			text.text = word
			text.font = UiStyle.font()
			text.font_size = 64
			text.pixel_size = 0.00235
			text.modulate = Color("3b3430")
			text.outline_size = 0
			text.position = Vector3(0, 0.013, 0.011)
			tag.add_child(text)
		elif not want and have:
			have.free()


func _lantern(at: Vector3) -> void:
	lantern_posts.append(at)
	MeshKit.box(self, Vector3(0.1, 2.4, 0.1), at + Vector3(0, 1.2, 0), "wood_dark")
	MeshKit.box(self, Vector3(0.4, 0.06, 0.06), at + Vector3(0.15, 2.35, 0), "wood_dark")
	VillageArt.lantern(self, at + Vector3(0.30, 2.09, 0), 0.065)


## A string of little coloured flags between two points.
func _bunting(a: Vector3, b: Vector3) -> void:
	var span := b - a
	var count := int(span.length() / 0.45)
	var colors := ["cloth_red", "flower_yellow", "cloth_blue", "cloth_cream", "cloth_green"]
	var yaw := atan2(span.x, span.z)
	var previous := a
	for i in count:
		var t := (i + 1.0) / count
		var next := a + span * t - Vector3.UP * (sin(t * PI) * 0.47)
		var mid := (previous + next) * 0.5
		var length := next.distance_to(previous)
		var cord := MeshKit.box(self, Vector3(0.026, 0.026, length + 0.01), mid, "wood_dark", false, yaw)
		cord.rotation.x = asin((previous.y - next.y) / length)
		var flag := MeshKit.roof(self, 0.32, 0.36, 0.025, mid - Vector3.UP * 0.18, colors[i % colors.size()], yaw + PI / 2.0)
		flag.rotation.z = PI
		previous = next


func _planter(at: Vector3) -> void:
	MeshKit.box(self, Vector3(1.0, 0.45, 0.5), at + Vector3(0, 0.22, 0), "wood")
	MeshKit.box(self, Vector3(0.9, 0.05, 0.42), at + Vector3(0, 0.44, 0), "soil")
	Props.place(self, "flowers_a", at + Vector3(-0.22, 0.44, 0), 0.4, 0.55)
	Props.place(self, "flowers_b", at + Vector3(0.24, 0.44, 0), 1.3, 0.5)


func _villager(id: String, look: Dictionary, at: Vector3, wander_radius: float) -> void:
	var w := Wanderer.new().setup(CharacterModel.new().build(look), id.hash())
	w.name = id.capitalize()
	w.position = at
	w.radius = wander_radius
	w.speed = 0.6
	w.pause_range = Vector2(3, 7)
	w.talk_dialogue_id = id
	add_child(w)
	_villagers[id] = [w, at, wander_radius, ""]
	MeshKit.solid(w, Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0), 0.0, MeshKit.LAYER_CHARACTER)
	var talk := Interactable.create(w, Vector3.ZERO, "Talk to %s" % Dialogue.character_name(id), func() -> void: Dialogue.start(id), 0.7, 1.95 * float(look.get("height", 1.0)))
	talk.reach = 2.2
	talk.gift_name = Dialogue.character_name(id)
	talk.guide_jobs.append("npc.%s.greeted_day" % id)
	if id == "tobias":
		talk.guide_jobs.append("bakery_baskets")
	elif id == "ruth":
		talk.guide_jobs.append("npc.ruth.card")


func sync_with_world() -> void:
	if _bellhaven_sign:
		_bellhaven_sign.visible = Roads.place_open("city")
	_sync_stall_labels()
	if _shared_apples:
		# A few mornings after sharing, the neighbours can still take an apple.
		var picked := int(WorldState.get_fact("harvest.apples", -10))
		_shared_apples.visible = picked > 0 and Days.current_day > picked and Days.current_day <= picked + 3
	if _pantry_labels:
		_pantry_labels.visible = WorldState.has_fact("village.pantry_labels")
	if _tables:
		_sync_harvest()
	if _ruth_window:
		_ruth_window.visible = WorldState.has_fact("workshop.window")
		_broken_window.visible = Days.current_day >= 30 and not WorldState.has_fact("workshop.window")
		_shape_boxes.visible = WorldState.has_fact("workshop.shapes_day")
		_egg_trays.visible = Days.current_day >= 36
	# On some days a neighbour waits somewhere else (Mrs. Ruth at the
	# sheepfold, Mr. Tobias at the mill), as the day's "npcs" anchors say.
	for id: String in _villagers:
		var v: Array = _villagers[id]
		var anchor_id := Days.npc_anchor(id)
		if anchor_id == v[3]:
			continue
		var w: Wanderer = v[0]
		var a := _find_anchor(anchor_id)
		if a == null and not anchor_id.is_empty():
			continue # that place isn't built yet; try again on the next sync
		v[3] = anchor_id
		if a:
			w.relocate(a.global_position, 0.4, a.global_rotation.y)
		else:
			w.relocate(to_global(v[1]), v[2])
	if _baking:
		var baked: Variant = WorldState.get_fact("village.baked_day")
		_baking.visible = baked != null and int(baked) == Days.current_day


## Mrs. Ruth's pantry shelf by her cottage door: a pot, a pan, a cup and a
## lid. From the third week the child makes labels for it; once made, little
## cream labels hang along the shelf's edge.
func _pantry_shelf(at: Vector3) -> void:
	var r := Node3D.new()
	r.name = "PantryShelf"
	r.position = at
	r.rotation.y = -0.6
	add_child(r)
	for x: float in [-0.55, 0.55]:
		MeshKit.box(r, Vector3(0.08, 1.4, 0.36), Vector3(x, 0.7, 0), "wood_dark")
	for y: float in [0.45, 0.95, 1.38]:
		MeshKit.box(r, Vector3(1.18, 0.05, 0.38), Vector3(0, y, 0), "wood")
	MeshKit.solid(r, Vector3(1.2, 1.4, 0.4), Vector3(0, 0.7, 0))
	MeshKit.cylinder(r, 0.13, 0.11, 0.2, Vector3(-0.3, 0.58, 0), "stone_dark", 10)
	MeshKit.cylinder(r, 0.14, 0.14, 0.04, Vector3(0.28, 0.5, 0), "stone_dark", 10)
	MeshKit.cylinder(r, 0.05, 0.04, 0.1, Vector3(-0.28, 1.03, 0), "cloth_cream", 8)
	MeshKit.cylinder(r, 0.12, 0.12, 0.02, Vector3(0.28, 0.99, 0), "stone_dark", 10)
	_pantry_labels = Node3D.new()
	_pantry_labels.name = "PantryLabels"
	StaticBatch.mark_live(_pantry_labels)
	r.add_child(_pantry_labels)
	for k in 4:
		MeshKit.box(_pantry_labels, Vector3(0.16, 0.07, 0.01), Vector3(-0.3 + (k % 2) * 0.58, 0.4 + (k / 2) * 0.5, 0.2), "cloth_cream")
	var use := Interactable.create(r, Vector3(0, 0, 0.8), "Help Mrs. Ruth label her pantry", func() -> void:
		get_tree().call_group("main", "start_activity_here", "village_pantry", r.global_position + Vector3(0, 0.9, 0)), 0.7, 1.7)
	use.round_thing(Vector3(0, 0.7, 0), Vector2(1.2, 1.4))
	use.conditions = [{"day_at_least": 17}, {"fact": "village.pantry_labels", "exists": false}]
	use.guide_jobs.append("village_pantry")


## Mr. Amos's yard beside the workshop: a workbench where the child helps
## with the week's jobs, an empty window frame waiting for its panes, and,
## once sorted, little boxes of wooden shapes.
func _workshop_yard(at: Vector3) -> void:
	MeshKit.box(self, Vector3(1.8, 0.08, 0.7), at + Vector3(0, 0.8, 0), "wood_light")
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.28, 0.28]:
			MeshKit.box(self, Vector3(0.08, 0.8, 0.08), at + Vector3(x, 0.4, z), "wood_dark")
	MeshKit.solid(self, Vector3(1.8, 0.9, 0.7), at + Vector3(0, 0.45, 0))
	# Tools on the bench: a saw and a mallet.
	MeshKit.box(self, Vector3(0.24, 0.045, 0.71), at + Vector3(-0.57, 0.8625, 0), "wood")
	MeshKit.box(self, Vector3(0.5, 0.01, 0.12), at + Vector3(-0.12, 0.85, -0.15), "stone_dark").rotation.y = 0.3
	MeshKit.box(self, Vector3(0.12, 0.03, 0.2), at + Vector3(0.17, 0.85, -0.06), "wood_dark").rotation.y = 0.3
	MeshKit.cylinder(self, 0.06, 0.06, 0.16, at + Vector3(0.5, 0.92, -0.12), "wood", 8).rotation.z = PI / 2.0
	CraftedProps.woodpile(self, at + Vector3(0.4, 0, -2.2), PI / 2.0)
	_shape_boxes = group_node("ShapeBoxes")
	for k in 3:
		var colour: String = ["cloth_blue", "cloth_red", "cloth_gold"][k]
		MeshKit.box(_shape_boxes, Vector3(0.22, 0.1, 0.18), at + Vector3(0.1 + k * 0.26, 0.89, 0.15), "wood")
		MeshKit.box(_shape_boxes, Vector3(0.16, 0.04, 0.12), at + Vector3(0.1 + k * 0.26, 0.95, 0.15), colour)
	_broken_window = group_node("BrokenWindow")
	var frame := at + Vector3(-1.4, 0, 0.3)
	for side: float in [-0.4, 0.4]:
		MeshKit.box(_broken_window, Vector3(0.08, 1.0, 0.06), frame + Vector3(side, 0.55, 0), "wood")
	for y: float in [0.06, 1.04]:
		MeshKit.box(_broken_window, Vector3(0.88, 0.08, 0.06), frame + Vector3(0, y, 0), "wood")
	var work := Interactable.create(self, at + Vector3(0, 0, 0.9), "Work with Mr. Amos", func() -> void:
		_start_job(WORKSHOP_JOBS, position + at + Vector3(0, 0.9, 0), tr("The workbench is tidy. Mr. Amos has no job for you just now.")), 0.7, 1.4)
	work.round_thing(at + Vector3(0, 0.45, 0), Vector2(1.8, 0.9))
	work.conditions = [{"day_at_least": 29}]
	for job: Array in WORKSHOP_JOBS:
		work.guide_jobs.append(job[1])
	add_activity_focus(at + Vector3(0, 0.9, 0))
	add_clearing(at, Vector2(4.0, 2.4))
	# Mrs. Ruth's mended window, its coloured panes in a new frame, by her door.
	_ruth_window = group_node("RuthWindow")
	# Leaning against the wall by the pantry shelf, waiting to be fitted.
	var win := Vector3(9.95, 0, 4.25)
	var leaning := Node3D.new()
	leaning.position = win
	leaning.rotation = Vector3(-0.22, -0.6, 0)
	_ruth_window.add_child(leaning)
	MeshKit.box(leaning, Vector3(0.9, 1.0, 0.06), Vector3(0, 0.5, 0), "wood")
	for k in 6:
		var pane: String = ["cloth_blue", "cloth_gold", "cloth_red", "cloth_green", "cloth_blue", "cloth_gold"][k]
		MeshKit.box(leaning, Vector3(0.24, 0.26, 0.02), Vector3(-0.28 + (k % 3) * 0.28, 0.35 + (k / 3) * 0.3, 0.035), pane)


## Weeks 7-12 in the village: the cart packed for Bellhaven on the north
## road, then the Harvest Supper taking shape in the square: the long table
## and benches the child helped build, their painted edge, the bunting, the
## place settings, the food, and finally everyone together.
func _harvest_square() -> void:
	_cart = group_node("BellhavenCart")
	var cart := CraftedProps.hand_cart(_cart, Vector3(3.5, 0, -13.7), 0.2, false)
	for k in 5:
		MeshKit.box(cart, Vector3(0.3, 0.22, 0.3), Vector3(-0.3 + (k % 3) * 0.3, 0.7, -0.3 + (k / 3) * 0.5), "cloth_tan" if k % 2 == 0 else "wood_light")
	_tables = group_node("SupperTables")
	var t := LONG_TABLE
	MeshKit.box(_tables, Vector3(5.0, 0.08, 1.0), t + Vector3(0, 0.76, 0), "wood_light")
	for x: float in [-2.3, 0.0, 2.3]:
		for z: float in [-0.4, 0.4]:
			MeshKit.box(_tables, Vector3(0.08, 0.76, 0.08), t + Vector3(x, 0.38, z), "wood_dark")
	for z: float in [-0.95, 0.95]:
		MeshKit.box(_tables, Vector3(4.8, 0.06, 0.34), t + Vector3(0, 0.45, z), "wood")
		for x: float in [-2.1, 2.1]:
			MeshKit.box(_tables, Vector3(0.08, 0.45, 0.28), t + Vector3(x, 0.22, z), "wood_dark")
	MeshKit.solid(_tables, Vector3(5.0, 0.9, 2.3), t + Vector3(0, 0.45, 0))
	var rest := RestSpots.offer(_tables, t + Vector3(-1.86, 0.48, 0.94), 0.0, "Sit at the long table",
		t + Vector3(-0.82, 0.92, 0), 4.9, 24.0, -48.0, 0.6)
	rest.name = "TableSeat"
	_table_pattern = group_node("TablePattern")
	_place_settings = group_node("PlaceSettings")
	for k in 8:
		var x := -2.0 + (k % 4) * 1.33
		var z := -0.3 if k < 4 else 0.3
		MeshKit.cylinder(_place_settings, 0.15, 0.15, 0.02, t + Vector3(x, 0.81, z), "cloth_cream", 12)
		MeshKit.cylinder(_place_settings, 0.04, 0.035, 0.1, t + Vector3(x + 0.22, 0.85, z), "cloth_blue", 8)
	_feast = group_node("Feast")
	# The feast on the long table: a cake in the middle, bread, cheese and fruit.
	for k in 3:
		var at := t + Vector3(-1.6 + k * 1.6, 0.8, 0)
		MeshKit.cylinder(_feast, 0.2, 0.16, 0.08, at + Vector3(0, 0.04, 0), "wood_light", 10)
		Props.place(_feast, ["food_loaf", "food_cake", "food_cheese_wheel"][k], at + Vector3(0, 0.08, 0), k * 0.6)
	for p: Array in [["food_grapes", Vector3(-0.8, 0.8, 0.05)], ["food_bread_round", Vector3(0.8, 0.8, 0.05)],
			["food_apple_red", Vector3(-2.1, 0.8, 0.12)], ["food_pear", Vector3(2.1, 0.8, -0.1)], ["food_honey", Vector3(-0.4, 0.8, -0.2)]]:
		Props.place(_feast, str(p[0]), t + (p[1] as Vector3), 0.4)
	# Harvest Home is prepared in stages. Six places for the six guests,
	# a row of loaves, and the blue milk jugs the child filled.
	_pies = group_node("HarvestPies")
	_loaves = group_node("HarvestLoaves")
	_jugs = group_node("HarvestJugs")
	for x: float in [-1.5, 0.0, 1.5]:
		for z: float in [-0.3, 0.3]:
			var at := t + Vector3(x, 0.81, z)
			MeshKit.cylinder(_pies, 0.18, 0.15, 0.025, at, "cloth_cream", 12)
			MeshKit.cylinder(_pies, 0.135, 0.12, 0.06, at + Vector3.UP * 0.04, "bread", 3)
			MeshKit.cylinder(_pies, 0.11, 0.11, 0.02, at + Vector3.UP * 0.075, "dough", 3)
		Props.place(_loaves, "food_bread_round" if x == 0 else "food_loaf", t + Vector3(x, 0.8, 0), 0.2)
	for x: float in [-2.15, -0.75, 0.75, 2.15]:
		var at := t + Vector3(x, 0.8, 0)
		MeshKit.cylinder(_jugs, 0.14, 0.12, 0.24, at + Vector3.UP * 0.12, "cloth_blue", 12)
		MeshKit.cylinder(_jugs, 0.09, 0.14, 0.09, at + Vector3.UP * 0.285, "cloth_blue", 12)
		MeshKit.cylinder(_jugs, 0.11, 0.09, 0.06, at + Vector3.UP * 0.36, "glass_blue", 12)
		MeshKit.cylinder(_jugs, 0.086, 0.086, 0.01, at + Vector3.UP * 0.39, "white", 12)
		MeshKit.box(_jugs, Vector3(0.1, 0.14, 0.055), at + Vector3(0.15, 0.2, 0), "cloth_blue")
	for course: Node3D in [_pies, _loaves, _jugs]:
		StaticBatch.merge(course, 12.0)
	_flags_up = group_node("Bunting")
	var poles := [Vector3(-5.4, 0, -5.4), Vector3(5.4, 0, 5.4), Vector3(5.4, 0, -5.4), Vector3(-5.4, 0, 5.4)]
	for p: Vector3 in poles:
		MeshKit.cylinder(_flags_up, 0.05, 0.06, 3.6, p + Vector3(0, 1.8, 0), "wood_dark", 6)
	for pair: Array in [[0, 1], [2, 3]]:
		var a: Vector3 = poles[pair[0]] + Vector3(0, 3.5, 0)
		var b: Vector3 = poles[pair[1]] + Vector3(0, 3.5, 0)
		for k in 22:
			var f := (k + 0.5) / 22.0
			var at := a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.9, 0)
			var flag := MeshKit.box(_flags_up, Vector3(0.22, 0.26, 0.01), at - Vector3(0, 0.14, 0), "cloth_red")
			flag.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI / 2.0
			flag.set_meta(&"index", k)
	_sam = group_node("Sam")
	var sam := CharacterModel.new().build(World.look_for("sam"))
	sam.position = t + Vector3(0, 0, 1.45)
	_sam.add_child(sam)
	sam.add_child(preload("res://scripts/world/visiting_neighbour.gd").new())
	# The Spring Festival (the second season's end): the friends from every
	# place beyond the valley, gathered round the long table.
	_guests = group_node("FestivalGuests")
	var guests := ["hannah", "finn", "greta", "elias", "mara", "silas"]
	for i in guests.size():
		var guest := CharacterModel.new().build(World.look_for(guests[i]))
		var side := 1.0 if i % 2 == 0 else -1.0
		guest.position = t + Vector3(-3.4 + (i / 2) * 3.4, 0, side * 2.3)
		guest.rotation.y = 0.0 if side > 0 else PI
		_guests.add_child(guest)
		guest.add_child(preload("res://scripts/world/visiting_neighbour.gd").new())
	for id: String in ["miriam", "ruth", "tobias", "amos"]:
		var i := ["miriam", "ruth", "tobias", "amos"].find(id)
		var side := 1.0 if i < 2 else -1.0
		add_anchor("supper_" + id, t + Vector3(-1.5 + (i % 2) * 3.0, 0, side * 1.45), 0.0 if side > 0 else PI)


func _sync_harvest() -> void:
	_cart.visible = WorldState.has_fact("community.cart_packed") and not WorldState.has_fact("community.cart_sent")
	var lunch := SundayLunch.on_now()
	var spring := Days.current_day in [165, 166, 167]
	var autumn := Days.current_day >= 246 and Days.current_day <= 251
	# A child can skip building the table. Never leave a feast floating
	# over bare cobbles, or bring back last year's pies for the next party.
	_tables.visible = WorldState.has_fact("project.tables") or lunch or spring or autumn or Days.current_day in [82, 83]
	_tables.get_node("TableSeat").enabled = not lunch
	_place_settings.visible = lunch or (spring and WorldState.has_fact("season2.festival_table_day")) or (Days.current_day <= 84 and _tables.visible and WorldState.has_fact("harvest.table_set"))
	_feast.visible = _tables.visible and Days.current_day <= 84 and WorldState.has_fact("harvest.pies")
	_pies.visible = autumn and WorldState.has_fact("season3.harvest_pies_day")
	_loaves.visible = autumn and WorldState.has_fact("season3.harvest_loaves_day")
	_jugs.visible = autumn and WorldState.has_fact("season3.harvest_jugs_day")
	var festival := Days.current_day in [166, 167, 250, 251] # the Spring Festival and Harvest Home
	_sam.visible = (WorldState.has_fact("harvest.invitations") and Days.current_day >= 82 and Days.current_day <= 84) or festival
	_guests.visible = festival
	var flags: Variant = WorldState.get_fact("harvest.bunting")
	_flags_up.visible = flags is Array
	if flags is Array and not (flags as Array).is_empty():
		var colours := {"flag_red": "cloth_red", "flag_yellow": "cloth_gold", "flag_blue": "cloth_blue", "flag_green": "cloth_green"}
		for c in _flags_up.get_children():
			if c.has_meta(&"index"):
				var m := c as MeshInstance3D
				m.material_override = Palette.mat(str(colours.get(str(flags[int(c.get_meta(&"index")) % flags.size()]), "cloth_red")))
	# The pattern the child painted, in little squares along the table's edge.
	var painted: Variant = WorldState.get_fact("project.painted")
	if painted is Array and _table_pattern.get_child_count() == 0 and not (painted as Array).is_empty():
		var shades := {"shape_circle": "cloth_gold", "shape_square": "cloth_blue", "shape_triangle": "cloth_red"}
		for k in 16:
			MeshKit.box(_table_pattern, Vector3(0.16, 0.06, 0.01), LONG_TABLE + Vector3(-2.3 + k * 0.307, 0.74, 0.51), str(shades.get(str(painted[k % painted.size()]), "cloth_red")))
	_table_pattern.visible = _tables.visible


## Today's job from a neighbour's list ([[first day, activity], ...]): the
## day's own job if it is one of them, or else the latest one offered so
## far that can be done again.
func _start_job(jobs: Array, focus: Vector3, none_text: String) -> void:
	var primary := str(Days.definition().get("primary_activity", ""))
	var pick := ""
	for j: Array in jobs:
		if str(j[1]) == primary and ActivityRunner.can_start(primary):
			pick = primary
	if pick.is_empty():
		for j: Array in jobs:
			if Days.current_day >= int(j[0]) and ActivityRunner.can_start(str(j[1])):
				pick = str(j[1])
	if pick.is_empty():
		get_tree().call_group("main", "show_caption", none_text)
		return
	get_tree().call_group("main", "start_activity_here", pick, focus)


## The market week (from day 36): Mrs. Ruth sells eggs at the east stall,
## and Miss Miriam does her shopping at the vegetable stall.
func _market_week() -> void:
	# Mrs. Ruth's own little egg table, beside the east stall.
	var eggs_at: Vector3 = STALLS[3][0] + Vector3(-0.2, 0, 1.7)
	_egg_trays = group_node("EggTrays")
	MeshKit.box(_egg_trays, Vector3(1.2, 0.06, 0.6), eggs_at + Vector3(0, 0.7, 0), "wood_light")
	for x: float in [-0.5, 0.5]:
		MeshKit.box(_egg_trays, Vector3(0.07, 0.7, 0.5), eggs_at + Vector3(x, 0.35, 0), "wood_dark")
	for k in 3:
		var tray := eggs_at + Vector3(-0.38 + k * 0.38, 0.73, 0)
		MeshKit.box(_egg_trays, Vector3(0.3, 0.05, 0.36), tray + Vector3(0, 0.025, 0), "wood")
		for e in 4:
			MeshKit.sphere(_egg_trays, 0.05, tray + Vector3(-0.07 + (e % 2) * 0.14, 0.1, -0.08 + (e / 2) * 0.16), "cloth_cream", Vector3(1, 1.3, 1), 6, 3)
	var sign := Label3D.new()
	sign.text = tr("Eggs")
	sign.font = UiStyle.font()
	sign.font_size = 72
	sign.pixel_size = 0.005
	sign.modulate = Color("8a2f26")
	sign.outline_size = 0
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.position = eggs_at + Vector3(0, 1.15, 0)
	_egg_trays.add_child(sign)
	var sell := Interactable.create(self, eggs_at + Vector3(-0.9, 0, 0), "Help Mrs. Ruth sell eggs", func() -> void:
		get_tree().call_group("main", "start_activity_here", "market_sell_eggs", position + eggs_at + Vector3(0, 0.9, 0)), 0.7, 1.4)
	sell.round_thing(eggs_at + Vector3(0, 0.45, 0), Vector2(1.2, 0.9))
	sell.conditions = [{"day_at_least": 36}, {"not": {"fact": "market.eggs_day", "is_today": true}}]
	sell.guide_jobs.append("market_sell_eggs")
	var veg_at: Vector3 = STALLS[2][0]
	var shop := Interactable.create(self, veg_at + Vector3(-1.3, 0, -0.2), "Do Miss Miriam's shopping", func() -> void:
		get_tree().call_group("main", "start_activity_here", "market_list", position + veg_at + Vector3(0, 1.0, 0)), 0.7, 1.6)
	shop.round_thing(veg_at + Vector3(-0.3, 0.9, 0), Vector2(1.0, 0.5))
	shop.conditions = [{"day_at_least": 38}, {"not": {"fact": "market.list_day", "is_today": true}}]
	shop.guide_jobs.append("market_list")


func _find_anchor(anchor_id: String) -> Node3D:
	if anchor_id.is_empty():
		return null
	for a in get_tree().get_nodes_in_group("anchors"):
		if a.name == "Anchor_%s" % anchor_id:
			return a
	return null


## From day 9, the day after the mill (once there is flour), the oven is
## where the bread is baked. On baking day a fire glows in its mouth and
## fresh loaves cool beside it.
func _baking_day(oven: Vector3) -> void:
	var bake := Interactable.create(self, oven + Vector3(-0.3, 0, 1.4), "Bake bread with Mr. Tobias", func() -> void:
		get_tree().call_group("main", "start_activity_here", "oven_bake", position + oven + Vector3(0, 0.8, 0.4)), 0.7, 1.7)
	bake.round_thing(oven + Vector3(0, 0.75, 0), Vector2(1.3, 1.5))
	bake.conditions = [{"day_at_least": 9}, {"fact": "village.flour_day", "exists": true}]
	bake.guide_jobs.append("oven_bake")
	add_activity_focus(oven + Vector3(0, 0.8, 0.4))
	_baking = group_node("BakingDay")
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a3c")
	glow.light_energy = 1.6
	glow.omni_range = 2.6
	glow.position = oven + Vector3(0, 0.75, 0.5)
	_baking.add_child(glow)
	MeshKit.sphere(_baking, 0.18, oven + Vector3(-0.12, 0.62, 0.32), "flower_yellow", Vector3(1.3, 0.6, 0.8), 8, 4)
	MeshKit.sphere(_baking, 0.12, oven + Vector3(0.1, 0.6, 0.34), "roof_red", Vector3(1.2, 0.7, 0.8), 8, 4)
	# A board of fresh loaves cooling on a crate beside the oven.
	var board := oven + Vector3(1.25, 0, 0.9)
	MeshKit.box(_baking, Vector3(0.6, 0.5, 0.45), board + Vector3(0, 0.25, 0), "wood_dark")
	MeshKit.box(_baking, Vector3(0.7, 0.04, 0.5), board + Vector3(0, 0.52, 0), "wood_light")
	for k in 3:
		MeshKit.sphere(_baking, 0.12, board + Vector3(-0.2 + k * 0.2, 0.6, 0), "roof_thatch", Vector3(1.1, 0.7, 1.0), 8, 4)
