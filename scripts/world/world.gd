class_name World
extends Node3D
## Assembles the explorable world: sky and light, regions from
## content/world/regions.json, the child's avatar and camera, and NPCs placed
## by the day definition. Also owns the world's mood (outdoor, home, chapel).

const DayLight := preload("res://scripts/world/day_light.gd")
const MOODS := {
	"outdoor": {"sun": 0.81, "ambient": 0.245, "ambient_color": Color("bfddff"), "chapel_light": 0.0},
	"home": {"sun": 0.42, "ambient": 0.31, "ambient_color": Color("ffeaca"), "chapel_light": 0.0},
	"chapel": {"sun": 0.27, "ambient": 0.24, "ambient_color": Color("f4d7ae"), "chapel_light": 1.6},
}

## Each finished step of the build in `_ready`, as a fraction of the whole
## (for the loading cover). Emitted synchronously: the build never waits.
signal build_progress(fraction: float)

var visits := preload("res://scripts/world/visits.gd").new()
var household := preload("res://scripts/world/household.gd").new()
var regions: Dictionary = {} # id -> Region
var player: Player
var rig: CameraRig
var sun: DirectionalLight3D
var environment: Environment
var npcs: Dictionary = {} # id -> NPC
var mood := "outdoor"
var raining := false # Same weather state as the landscape, refreshed when the day changes.
var _budget := preload("res://scripts/world/frame_budget.gd").new()
var _light_transition: Tween
var sounds := preload("res://scripts/world/valley_sounds.gd").new()
var fireflies := preload("res://scripts/world/firefly_clearings.gd").new()
var air := preload("res://scripts/world/valley_air.gd").new()
var window_light := preload("res://scripts/world/window_light.gd").new()
var friendships := preload("res://scripts/world/friendships.gd").new()
var christmas := ChristmasTown.new()
var lives := AnimalLives.new() # what the animals do while a child is near
var stories := VillageStories.new() # the neighbours' own habits and stories


func _ready() -> void:
	add_to_group("mood_listeners")
	add_to_group("world")
	Style.apply_settings()
	if Quality.adaptive():
		_budget.finest = clampi(int(Settings.get_value("picture_finest")), -1, 0)
		_budget.level = clampi(int(Settings.get_value("picture_level")), _budget.finest, _budget.LAST)
	Quality.apply_viewport(get_viewport(), _budget.level)
	get_viewport().size_changed.connect(_resize_world)
	set_process(Quality.adaptive())
	Settings.changed.connect(_on_setting_changed)
	_build_environment()
	_water_bodies()
	var entries: Array = Content.get_world("regions").get("regions", [])
	# Regions take about three quarters of the time, then the shared pieces.
	var steps := entries.size() + 4
	for i in entries.size():
		_load_region(entries[i])
		build_progress.emit((i + 1.0) / steps)
	_build_roads()
	preload("res://scripts/world/contact_shade.gd").build(self)
	_bake_navigation()
	build_progress.emit((entries.size() + 1.0) / steps)
	_grow_ground_cover()
	build_progress.emit((entries.size() + 2.0) / steps)
	var waysides := Waysides.new()
	waysides.name = "Waysides"
	add_child(waysides)
	waysides.build()
	# Hundreds of small pieces along the roads: merged into a few meshes per
	# patch, as the places are (the map's landmarks stay apart).
	StaticBatch.merge(waysides, 40.0)
	var roadside := Roadside.new()
	roadside.name = "Roadside"
	add_child(roadside)
	roadside.build()
	roadside.follow(get_node("Roads"))
	build_progress.emit((steps - 1.0) / steps)
	var wildflowers := Wildflowers.new()
	wildflowers.name = "Wildflowers"
	add_child(wildflowers)
	wildflowers.build()
	var piano := FloorPiano.new()
	piano.name = "FloorPiano"
	piano.position = FloorPiano.PLACE
	add_child(piano)
	piano.build()
	var seeds := SeedGarden.new()
	seeds.name = "SeedGarden"
	add_child(seeds)
	seeds.build()
	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.build(77, Quality.value("forest_density"))
	build_progress.emit(1.0)
	player = Player.new()
	player.floor_piano = piano
	player.name = "Player"
	add_child(player)
	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.target = player
	rig.farm = regions.farmlands
	player.camera = rig.camera
	_spawn_npcs()
	add_child(visits)
	visits.build(self)
	add_child(household)
	household.build(self)
	_place_player()
	rig.arrive(visits.view_at(player.global_position))
	_build_snowfall()
	weather = Weather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.build(player)
	add_child(air)
	add_child(fireflies)
	_mark_snow_holes()
	_apply_snow()
	_prepare_evening()
	Days.day_started.connect(_start_morning)
	SaveService.player_provider = player.save_state
	Days.day_started.connect(func(_d: int) -> void: _place_npcs())
	friendships.name = "Friendships"
	add_child(friendships)
	stories.name = "VillageStories"
	add_child(stories)
	_neighbourhood()
	add_child(window_light)
	add_child(preload("res://scripts/world/nesting_birds.gd").new())
	add_child(preload("res://scripts/world/mustard_shrub.gd").new())
	add_child(preload("res://scripts/world/story_discoveries.gd").new())
	add_child(preload("res://scripts/world/prayer_garden.gd").new())
	add_child(preload("res://scripts/world/meadow_friends.gd").new())
	add_child(preload("res://scripts/world/free_time.gd").new())
	var ladybird := preload("res://scripts/world/ladybird.gd").new()
	ladybird.name = "Ladybird"
	add_child(ladybird)
	var playmates := preload("res://scripts/world/playmates.gd").new()
	playmates.name = "Playmates"
	add_child(playmates)
	add_child(PetFollower.new())
	_limit_detail_range()
	if _budget.level > 0:
		_cover_reach()
	add_child(sounds)
	add_child(preload("res://scripts/world/village_evening.gd").new())
	add_child(lives)
	christmas.name = "ChristmasTown"
	add_child(christmas)
	christmas.build(self)


func _neighbourhood() -> void:
	var routine := preload("res://scripts/world/neighbour_day.gd")
	var village: Region = regions.village
	routine.new().attach(self, npcs.miriam, "miriam")
	for id: String in village._villagers:
		routine.new().attach(self, village._villagers[id][0], id)
	for i in village.shoppers.size():
		routine.new().attach(self, village.shoppers[i], "", i)
	var delivery := preload("res://scripts/world/bread_delivery.gd").new()
	delivery.name = "BreadDelivery"
	add_child(delivery)
	var hellos := preload("res://scripts/world/market_hellos.gd").new()
	hellos.name = "MarketHellos"
	add_child(hellos)


## Signs and name boards can't be read from far off, and each is a draw of
## its own: stop drawing them beyond LABEL_RANGE (the map's own labels, on
## the map layer, keep theirs).
const LABEL_RANGE := 30.0


func _limit_detail_range() -> void:
	for n in find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if l.visibility_range_end == 0.0 and l.layers != Waysides.MAP_LAYER:
			l.visibility_range_end = LABEL_RANGE
			l.visibility_range_end_margin = 2.0
	# The lower follow camera can see right across the village. Keep the
	# skyline, skip small props inside distant homes and on the far roads.
	# Leave character parts and the map layer at their own ranges.
	var tier := Quality.tier()
	if tier == "high":
		return
	for region: Region in regions.values():
		for mi: MeshInstance3D in region.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.visibility_range_end != 0.0 or mi.layers == Waysides.MAP_LAYER or mi.skin != null:
				continue
			if mi.get_parent() is BoneAttachment3D or mi.get_parent() is Skeleton3D:
				continue
			var extent := (mi.mesh.get_aabb().size * mi.global_basis.get_scale()).length()
			if extent > 0.0 and extent < 1.45:
				mi.visibility_range_end = (27.0 if tier == "low" else 37.0) + extent * 10.0
				mi.visibility_range_end_margin = 3.0


## A method rather than a lambda, so the connection ends when the world is freed.
func _on_setting_changed(key: String) -> void:
	if key == "reduced_motion":
		Style.apply_settings()
		_apply_snow()
	elif key == "scenery_quality":
		_budget.level = 0
		_budget.finest = -1
		_budget.reset_samples()
		Settings.set_value("picture_level", 0)
		Settings.set_value("picture_finest", -1)
		set_process(_has_to_watch())
		_apply_budget()
		air.refresh(mood == "outdoor")
	elif key == Christmas.KEY:
		christmas.refresh()
		_apply_snow(true)
		sounds.refresh()


func _resize_world() -> void:
	get_viewport().scaling_3d_scale = Quality.render_scale(get_window().size, Quality.tier(), _budget.level)


func _process(delta: float) -> void:
	# A child waiting on a bench should see the sun go down too. Menus,
	# bedtime and other kinds of reflection leave the free afternoon alone.
	var resting := GameState.mode() == GameState.Mode.REFLECTION and player != null and player.is_sitting()
	if (not GameState.is_exploring() and not resting) or get_viewport().disable_3d:
		_budget.reset_samples()
		return
	if free_play >= 0.0:
		_play_on(delta)
	if Quality.adaptive() and _budget.sample(delta, not rig.soon_drawn()):
		# Start there next time, rather than find it again on the doorstep.
		Settings.set_value("picture_level", _budget.level)
		Settings.set_value("picture_finest", _budget.finest)
		_apply_budget()


func _apply_budget() -> void:
	Quality.apply_viewport(get_viewport(), _budget.level)
	_shadow_quality()
	_cover_reach()


## Keep the same meadow and flowers near the child. Only change how far away
## patches are drawn, never rebuild the world during play.
func _cover_reach() -> void:
	var reach: float = Quality.value("cover_range")
	if _budget.level > 0:
		reach = 19.0 if _budget.level == 1 else 16.0
	for child in get_children():
		if child is GroundCover:
			for patch in child.get_children():
				if patch is MultiMeshInstance3D:
					patch.visibility_range_end = reach


func _exit_tree() -> void:
	SaveService.player_provider = Callable()


## The land below the horizon (the sky shader's ground_color).
const GROUND_BELOW := Color("7f9f68")


## A painted sky with soft drifting clouds (Binbun Skies, adapted: see
## assets/third_party/binbun/skies), in the storybook's colours. Its cloud
## noise is generated here at a modest size, so it is quick to make on tablets.
func _painted_sky() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/third_party/binbun/skies/sky.gdshader")
	m.set_shader_parameter("sky_day", Color("4d8ed8"))
	m.set_shader_parameter("horizon_day", Color("f3dfbf"))
	# Always day: the low afternoon sun mustn't turn the horizon to sunset.
	m.set_shader_parameter("sky_sunset", Color("4d8ed8"))
	m.set_shader_parameter("horizon_sunset", Color("f3dfbf"))
	m.set_shader_parameter("horizon_exponent", 14.0)
	m.set_shader_parameter("use_directional_light", true)
	m.set_shader_parameter("cloud_color", Color(1.0, 0.98, 0.94))
	m.set_shader_parameter("cloud_tiling", Vector2(0.35, 0.35))
	m.set_shader_parameter("wind_speed", Vector2(0.05, 0.05) if not Settings.get_value("reduced_motion") else Vector2.ZERO)
	m.set_shader_parameter("cloud_density", 0.55)
	m.set_shader_parameter("cloud_depth", 0.0)
	m.set_shader_parameter("cloud_shape_exponent", 0.2)
	m.set_shader_parameter("cloud_occlude_exponent", 1.6)
	m.set_shader_parameter("sun_scale", 0.04)
	m.set_shader_parameter("sun_strength", 3.0)
	m.set_shader_parameter("sun_color", Color(1, 0.93, 0.6))
	m.set_shader_parameter("ground_color", GROUND_BELOW)
	m.set_shader_parameter("cloud_tex_01", _cloud_noise(FastNoiseLite.TYPE_SIMPLEX, 4, 6, 0.2))
	m.set_shader_parameter("cloud_tex_02", _cloud_noise(FastNoiseLite.TYPE_PERLIN, 0, 8, 0.4))
	var dark := _cloud_noise(FastNoiseLite.TYPE_VALUE, 1, 1, 0.2, 64)
	m.set_shader_parameter("night_noise_01", dark)
	m.set_shader_parameter("night_noise_02", dark)
	return m


static func _cloud_noise(kind: FastNoiseLite.NoiseType, seed_value: int, octaves: int, skirt: float, size := 512) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = kind
	noise.seed = seed_value
	noise.fractal_octaves = octaves
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.seamless_blend_skirt = skirt
	tex.noise = noise
	return tex


func _build_environment() -> void:
	environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = _painted_sky()
	# As the clouds drift, the engine would paint the whole sky anew into its
	# reflection in every frame. Nothing in the valley is a mirror: a small
	# one, done a part at a time, looks the same (at most 2 of 255 apart).
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = MOODS["outdoor"]["ambient_color"]
	environment.ambient_light_energy = MOODS["outdoor"]["ambient"]
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.115
	environment.adjustment_saturation = 1.105
	environment.fog_enabled = true
	environment.fog_aerial_perspective = 0.24
	environment.fog_sky_affect = 0.08
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)
	sun = DirectionalLight3D.new()
	# Golden afternoon: a lower, warm sun with longer shadows.
	sun.rotation_degrees = Vector3(-34, -42, 0)
	sun.light_color = SUN_DAY
	sun.light_energy = MOODS["outdoor"]["sun"]
	sun.shadow_enabled = true
	add_child(sun)
	_shadow_quality()


func _shadow_quality() -> void:
	var high := Quality.tier() == "high"
	RenderingServer.global_shader_parameter_set(&"gg_detail", 1.0 if high else (0.6 if Quality.tier() == "medium" and _budget.level < 2 else 0.0))
	# Keep the baked contact shade beneath objects even when a struggling
	# device cannot afford another render pass for real-time shadows.
	var shadows: bool = _budget.level < 2
	if sun.shadow_enabled != shadows:
		light_shadows(shadows)
	sun.directional_shadow_max_distance = Quality.value("shadow_distance") if _budget.level <= 0 else 16.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if high else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_split_1 = 0.38
	sun.directional_shadow_blend_splits = high
	sun.shadow_bias = 0.044
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.4 if high else 1.0


## The same light with or without real-time shadows (see _without_shadow_pass).
func light_shadows(on: bool) -> void:
	sun.shadow_enabled = on
	_refresh_light(false)


## The sea beyond the river's mouth, and the lake in the south-eastern hills.
func _water_bodies() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 1200)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	sea.mesh = plane
	sea.position = Vector3(Terrain.SEA_X - 40.0 + 450.0, Terrain.SEA_LEVEL, 0)
	sea.material_override = Style.material("water", {"sea_x": Terrain.SEA_X})
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	var disc := CylinderMesh.new()
	disc.top_radius = Terrain.LAKE_RADIUS + 1.5
	disc.bottom_radius = Terrain.LAKE_RADIUS + 1.5
	disc.height = 0.02
	disc.radial_segments = 48
	lake.mesh = disc
	lake.position = Vector3(Terrain.LAKE.x, Terrain.LAKE_LEVEL, Terrain.LAKE.y)
	lake.material_override = Style.material("water", {"lake_radius": Terrain.LAKE_RADIUS})
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)


func _grow_ground_cover() -> void:
	var clearings: Array[Dictionary] = []
	for region: Region in regions.values():
		clearings.append_array(region.clearings)
	var cover := GroundCover.new()
	cover.name = "GroundCover"
	add_child(cover)
	var area := ValleyRegion.BOUNDS.grow(10.0)
	var density: float = Quality.value("cover_density")
	var reserved := preload("res://scripts/world/story_discoveries.gd").clearings()
	# Keep tufts from breaking through the key faces in spring.
	var piano_size := Vector2(FloorPiano.KEY_W * FloorPiano.WHITE.size(), FloorPiano.KEY_L)
	var keys := {"rect": Rect2(Vector2(FloorPiano.PLACE.x, FloorPiano.PLACE.z) - piano_size*.5, piano_size).grow(.44)}
	reserved.append(keys)
	cover.build(area, clearings, density, 2024, reserved)
	clearings.append_array(reserved)
	cover.borders(clearings)
	cover.fringe_paths(clearings, density, 2025)
	for far: Region in regions.values():
		if far is FarRegion and not far is RoomRegion:
			var a := (far as FarRegion).area
			var far_cover := GroundCover.new()
			far_cover.name = "GroundCover_" + far.region_id
			add_child(far_cover)
			far_cover.build(Rect2(Vector2(far.position.x, far.position.z) + a.position, a.size).grow(4.0), clearings, density, far.region_id.hash())


## The roads out of the valley, walkable to each place (see Roads).
func _build_roads() -> void:
	var areas: Array[Rect2] = []
	for far: Region in regions.values():
		if far is FarRegion and not far is RoomRegion:
			var a := (far as FarRegion).area
			areas.append(Rect2(Vector2(far.position.x, far.position.z) + a.position, a.size))
	var roads := Roads.new()
	roads.name = "Roads"
	roads.ground = regions.valley.land_material
	add_child(roads)
	roads.ways_changed.connect(_show_open_places)
	roads.build(areas)


## A place the child can't visit yet isn't drawn at all, neither past the
## hills nor on the map (Bellhaven's far towers are their own vista).
func _show_open_places() -> void:
	for far: Region in regions.values():
		if far is FarRegion and not far is RoomRegion:
			far.visible = Roads.place_open(far.region_id)
	var waysides := get_node_or_null("Waysides") as Waysides
	if waysides:
		waysides.sync_landmarks((get_node("Roads") as Roads).rolling_in)


## Bakes walkable ground from the static colliders of every region, so tap-to-walk
## goes around fences and walls and through doors and gates.
func _bake_navigation() -> void:
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = &"navigation_source"
	add_to_group("navigation_source")
	nav.agent_radius = 0.25
	nav.agent_height = 1.3
	nav.agent_max_climb = 0.2 # (a bench or a step is something to walk round)
	nav.cell_size = 0.25
	nav.cell_height = 0.1
	# Everything solid is read once, for all the places.
	var solids := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, solids, self)
	# Each reaches half a metre out, to meet the roads' (Roads._bake).
	var b := ValleyRegion.BOUNDS.grow(0.5)
	nav.filter_baking_aabb = AABB(Vector3(b.position.x, -1, b.position.y), Vector3(b.size.x, 4, b.size.y))
	NavigationServer3D.map_set_edge_connection_margin(get_world_3d().navigation_map, 0.75)
	_add_walking_ground("Navigation", nav, solids)
	# Each place in the wider world gets walking ground of its own.
	for far: Region in regions.values():
		if not far is FarRegion:
			continue
		var a := (far as FarRegion).area.grow(0.5)
		var far_nav: NavigationMesh = nav.duplicate()
		far_nav.filter_baking_aabb = AABB(far.position + Vector3(a.position.x, -1, a.position.y), Vector3(a.size.x, 5, a.size.y))
		_add_walking_ground("Navigation_" + far.region_id, far_nav, solids)


## The walking map at `at`: the rooms behind the painted doors have their own.
func walking_map(at: Vector3) -> RID:
	return visits.ground if at.x > visits.X - 100.0 else get_world_3d().navigation_map


func _add_walking_ground(id: String, nav: NavigationMesh, solids: NavigationMeshSourceGeometryData3D) -> void:
	NavigationServer3D.bake_from_source_geometry_data(nav, solids)
	WalkMesh.tidy(nav)
	var region := NavigationRegion3D.new()
	region.name = id
	region.navigation_mesh = nav
	add_child(region)


func _load_region(entry: Dictionary) -> void:
	var scene: PackedScene = load(str(entry["scene"]))
	if scene == null:
		push_error("World: missing region scene %s" % entry["scene"])
		return
	var region: Region = scene.instantiate()
	region.region_id = str(entry["id"])
	region.display_name = tr(str(entry.get("name", entry["id"])))
	var o: Array = entry.get("origin", [0, 0, 0])
	region.position = Vector3(o[0], o[1], o[2])
	if entry.has("site"):
		region.position = Terrain.site_center(str(entry["site"]))
	elif entry.get("on_terrain", false):
		region.position.y = Terrain.height(o[0], o[2])
	# Clear the view of doorways before the trees are batched.
	if region is FarRegion:
		for number: int in visits.HOMES:
			if visits.HOMES[number][0] == region.region_id:
				region.doorways.append(visits.threshold(region, number))
	add_child(region)
	regions[region.region_id] = region
	StaticBatch.merge(region, 40.0)
	if region.region_id == "bellhaven":
		for vi: VisualInstance3D in region.find_children("*", "VisualInstance3D", true, false):
			vi.layers = Waysides.VISTA_LAYER


func anchor(anchor_id: String) -> Marker3D:
	for m in get_tree().get_nodes_in_group("anchors"):
		if m.get_meta("anchor_id", "") == anchor_id:
			return m
	return null


## Where in the land `at` is. A room stands on a floor of its own, far off the
## map: there it is the step outside its door.
func outdoors(at: Vector3) -> Vector3:
	var exit := GuideBird.room_exit(get_tree(), at)
	var step := anchor((exit.get_parent() as RoomRegion).doorstep) if exit else null
	return step.global_position if step else at


func _place_player() -> void:
	var saved: Dictionary = SaveService.loaded_player
	if saved.has("position"):
		var p: Array = saved["position"]
		var here := Vector3(p[0], p[1], p[2])
		# The old web build autosaved a new garden beside the bed. Only
		# move that untouched start, never a spot a child has walked to.
		var old_start := Days.current_day == 1 and Invitations.pending_id == "inv_day_001" \
			and Journal.entries().is_empty() and Vector2(here.x, here.z).is_equal_approx(Vector2(-2, -0.6))
		if absf(here.x - visits.X) < 7 and not visits.restore(here):
			move_player_to_anchor("home_spawn")
			return
		if not old_start:
			player.teleport(open_spot(here), float(saved.get("facing", 0.0)))
			return
	move_player_to_anchor("home_spawn")


## The nearest spot the child fits: a windmill or a flower bed may have moved
## since the game was saved, and nobody wakes up inside it, unable to walk. Nor
## out in the hills, where the roads' verges once had gaps to slip through.
func open_spot(here: Vector3) -> Vector3:
	var roads := get_node("Roads") as Roads
	here = roads.back_from_the_hills(here)
	var body := CapsuleShape3D.new()
	body.radius = 0.18
	body.height = 0.9
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	for ring in 17:
		for k in maxi(ring * 6, 1):
			var at := here + Vector3(ring * 0.25, 0, 0).rotated(Vector3.UP, TAU * k / maxi(ring * 6, 1))
			query.transform.origin = at + Vector3(0, 0.62, 0)
			if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty() and roads.within(at):
				return at
	return here


func move_player_to_anchor(anchor_id: String) -> void:
	var a := anchor(anchor_id)
	if a:
		player.teleport(a.global_position, a.global_rotation.y)
		if weather: # not while the world is still being put together
			settle()
		rig.arrive(visits.view_at(player.global_position))


## The child has been put down somewhere else in one step. The view, the light
## and the name of the place change with them. Left to the engine, that came
## three frames late, and the view then flew all the way from a room to its
## door, nearly 2 km over the land.
func settle() -> void:
	var at := player.global_position + Vector3.UP * 0.5
	var zones := get_tree().get_nodes_in_group(&"zones").filter(is_ancestor_of)
	for now: bool in [false, true]:
		for zone: Zone in zones:
			if zone.holds(at) == now:
				zone.cross(now)


## Fast travel from the map: to places the child has been, and to places in
## the wider world once they have opened.
func travel_to(region_id: String) -> bool:
	if region_id == "my_garden":
		move_player_to_anchor("my_garden")
		return true
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if entry["id"] != region_id or not entry.has("arrive"):
			continue
		if not (Discovery.is_discovered(region_id) or is_open(entry)):
			return false
		move_player_to_anchor(str(entry["arrive"]))
		return true
	return false


## A place in the wider world is open once its "open_when" conditions hold.
static func is_open(entry: Dictionary) -> bool:
	if not entry.get("reachable", true) or not entry.has("open_when"):
		return false
	return WorldState.matches(entry["open_when"]) or earned_road(entry)


## Doors along the newly opened road must work on the same afternoon.
static func earned_road(entry: Dictionary) -> bool:
	var road: String = entry.get("parade_road", entry.get("id", ""))
	return not road.is_empty() and WorldState.has_fact("parade.road." + road)


func _spawn_npcs() -> void:
	var miriam := NPC.create("miriam", look_for("miriam"), "miriam")
	add_child(miriam)
	npcs["miriam"] = miriam
	_place_npcs()


## A character's look from content/world/characters.json.
static func look_for(character_id: String) -> Dictionary:
	return Content.get_world("characters").get("characters", {}).get(character_id, {}).get("look", {})


func place_npcs() -> void:
	_place_npcs()


func _place_npcs() -> void:
	for id: String in npcs:
		var npc: NPC = npcs[id]
		if npc.routine and npc.routine.gone:
			continue # at home for the night
		var a := anchor(Days.npc_anchor(id))
		npc.visible = a != null
		npc.talk.enabled = a != null
		if a:
			npc.global_position = a.global_position
			npc.rotation.y = a.global_rotation.y


# --- Mood ---------------------------------------------------------------

func on_mood_entered(new_mood: String) -> void:
	set_mood(new_mood)


func on_mood_exited(old_mood: String) -> void:
	if mood == old_mood:
		set_mood("outdoor")


func set_mood(new_mood: String) -> void:
	if new_mood == mood or not MOODS.has(new_mood):
		return
	mood = new_mood
	window_light.on_mood_entered(mood)
	_apply_snow(true)
	sounds.refresh()
	get_tree().call_group("hud", "set_quiet", new_mood == "chapel")


## The winter weeks: snow lies over the land as deep as the day says (the
## shaders read gg_snow), the grass is under it, and on snowy days flakes
## drift down around the child (not indoors, and not with "Less motion").
func _apply_snow(blend := false) -> void:
	var snow := Days.snow()
	RenderingServer.global_shader_parameter_set(&"gg_snow", snow)
	RenderingServer.global_shader_parameter_set(&"gg_christmas", 1.0 if Christmas.on() else 0.0)
	RenderingServer.global_shader_parameter_set(&"gg_autumn", 1.0 if Days.season() == "Autumn" and not Christmas.on() else 0.0)
	raining = Days.raining()
	RenderingServer.global_shader_parameter_set(&"gg_rain", 1.0 if raining else 0.0)
	# The land below the horizon, beyond the edge of the world, is snowy too.
	var sky_mat := environment.sky.sky_material as ShaderMaterial
	sky_mat.set_shader_parameter("ground_color", GROUND_BELOW.lerp(Color("cfd6e2"), snow))
	for cover in find_children("GroundCover*", "GroundCover", false, false):
		(cover as Node3D).visible = snow < 0.5
	if _snowfall:
		_snowfall.emitting = Days.snowing() and mood == "outdoor" and not Settings.get_value("reduced_motion")
		_snowfall.visible = _snowfall.emitting
	if weather:
		weather.apply(mood == "outdoor", sky_mat)
	air.refresh(mood == "outdoor")
	fireflies.refresh(mood == "outdoor", evening)
	_refresh_light(blend)


## Keep the cool sky fill independent of the sun. A rainy afternoon can
## still be readable, and coming out of a room never resets the sunset.
func _refresh_light(blend: bool, keep_transition := false) -> void:
	var rain := Days.raining()
	var outside := mood == "outdoor"
	var m: Dictionary = MOODS[mood]
	var direct: float = m.sun
	var bounce: float = m.ambient
	var sky_fill: Color = m.ambient_color
	var snow_dusk := Days.snow() * evening * (1.0 - night) if outside else 0.0
	var moon := smoothstep(0.45, 1.0, night)
	if outside:
		# Keep an amber rim on the roofs while the shaded grass cools.
		var twilight := smoothstep(0.4, 1.0, evening) * (0.35 if rain else 1.0)
		direct *= Weather.sun_factor() * (1.0 - 0.20 * evening - 0.20 * Days.snow() - 0.36 * twilight + 0.115 * snow_dusk)
		bounce += (0.16 if rain else 0.0) - 0.045 * twilight
		# A snowfield reflects the remaining light back into the shade.
		# Ease out of winter's noon sun reduction as the sun sets.
		bounce += .087 * snow_dusk
		sky_fill = sky_fill.lerp(Color("b9b7ff"), evening).lerp(Color("dae5ff"), snow_dusk)
		if night > 0.0:
			# The last of the sun goes first, then the moon comes out.
			direct = lerpf(direct * (1.0 - smoothstep(0.0, 0.45, night)), m.sun * 0.30 * Weather.sun_factor(), moon)
			bounce = lerpf(bounce, bounce * 0.86, night)
			sky_fill = sky_fill.lerp(Color("92a9ef"), night)
	elif mood == "home" and night > 0.0:
		# Indoors the lamps are lit; what one sees of the garden lies in the dark.
		direct *= 1.0 - 0.62 * night
		bounce *= 1.0 - 0.10 * night
		sky_fill = sky_fill.lerp(Color("b3a4ea"), night * 0.85)
	RenderingServer.global_shader_parameter_set(&"gg_dusk", evening)
	RenderingServer.global_shader_parameter_set(&"gg_night", night)
	RenderingServer.global_shader_parameter_set(&"gg_lamps", lamps)
	var sunlight := SUN_DAY.lerp(SUN_EVENING, evening).lerp(MOONLIGHT, smoothstep(0.38, 0.5, night))
	var shade := _shade_color()
	RenderingServer.global_shader_parameter_set(&"gg_shadow_tint", shade)
	if not sun.shadow_enabled:
		var same := _without_shadow_pass(sunlight.srgb_to_linear() * direct, sky_fill.srgb_to_linear() * bounce, shade)
		direct = maxf(0.001, maxf(same[0].r, maxf(same[0].g, same[0].b)))
		bounce = maxf(0.001, maxf(same[1].r, maxf(same[1].g, same[1].b)))
		sunlight = (same[0] / direct).linear_to_srgb()
		sky_fill = (same[1] / bounce).linear_to_srgb()
	environment.fog_density = 0.008 if rain else lerpf(0.0033, 0.0044, evening)
	environment.fog_light_color = Color("a5c3d4") if rain else Color("a0cce5").lerp(Color("ecada7"), evening)
	environment.fog_light_color = environment.fog_light_color.lerp(Color("4a5796"), night)
	if snow_dusk > 0.0:
		environment.fog_light_color = environment.fog_light_color.lerp(Color("ffd5bb"), .48 * snow_dusk)
		environment.fog_density *= 1.0 - .18 * snow_dusk
	sun.light_color = sunlight
	sun.rotation_degrees = Vector3(lerpf(-41.0, -16.5, evening), lerpf(-42.0, -153.0, evening), 0.0)
	if night > 0.45:
		sun.rotation_degrees = Vector3(-34.0, -148.0, 0.0)
	if _light_transition and _light_transition.is_running():
		if keep_transition:
			return
		_light_transition.kill()
	if blend and not Settings.get_value("reduced_motion"):
		_light_transition = create_tween().set_parallel(true)
		_light_transition.tween_property(sun, "light_energy", direct, 0.8)
		_light_transition.tween_property(environment, "ambient_light_energy", bounce, 0.8)
		_light_transition.tween_property(environment, "ambient_light_color", sky_fill, 0.8)
		for lamp in get_tree().get_nodes_in_group("chapel_light"):
			_light_transition.tween_property(lamp, "light_energy", m.chapel_light, 0.8)
	else:
		sun.light_energy = direct
		environment.ambient_light_energy = bounce
		environment.ambient_light_color = sky_fill
		for lamp in get_tree().get_nodes_in_group("chapel_light"):
			lamp.light_energy = m.chapel_light


## Linear light in the folds of the scenery. Mix the pigments once when
## the light changes, so both rendering tiers use exactly the same fill.
func _shade_color() -> Vector3:
	if mood == "chapel":
		return Vector3(.092, .082, .139)
	if mood == "home":
		return Vector3(.097, .083, .116).lerp(Vector3(.067, .085, .155), night)
	var violet := Vector3(.059, .078, .134).lerp(Vector3(.103, .086, .149), evening)
	return violet.lerp(Vector3(.078, .105, .183), night)


## The sun and sky that look the same without real-time shadows. With them
## the engine draws the sunlight as a layer of its own, added to the finished
## picture, and that comes out far brighter than sun and sky mixed in one go:
## on a slow tablet summer went dull and the snow turned grey.
static func _without_shadow_pass(sunlight: Color, sky: Color, shade: Vector3) -> Array[Color]:
	const LIT := 0.8 # how much of the sun the open ground gets (storybook light())
	var out: Array[Color] = [Color.BLACK, Color.BLACK]
	for i in 3:
		var dark := _layered(sky[i], shade[i]) - shade[i]
		var bright := _layered(sky[i], sunlight[i] * LIT + shade[i] * (1.0 - LIT))
		# (An evening sun has less blue than the shade. The shade keeps its lavender.)
		out[0][i] = maxf(0.0, bright - dark - shade[i] * (1.0 - LIT)) / LIT
		out[1][i] = dark
	return out


## Two lights drawn one over the other on the screen, as one light.
static func _layered(a: float, b: float) -> float:
	return pow(pow(a, 1.0 / 2.2) + pow(b, 1.0 / 2.2), 2.2)


## Resting before the night has come must not turn the new morning gold.
func _start_morning(_day: int) -> void:
	evening = 0.0
	lamps = 0.0
	set_night(0.0)
	weather.evening = 0.0
	_apply_snow()
	_prepare_evening()
	sounds.refresh()


## A returning child finds the light they left, without another fanfare. A day
## without a letter is free play from the morning on.
func _prepare_evening() -> void:
	free_play = DayLight.kept(Days.current_day)
	if free_play < 0.0 and (_free_day() or TodaysWork.all_done()):
		free_play = 0.0
	_light_in = 0.0
	if free_play >= 0.0:
		_light_the_day()
	set_process(_has_to_watch())


## The day's work is done: the rest of it belongs to the child.
func begin_free_play() -> void:
	if free_play < 0.0:
		free_play = 0.0
		DayLight.keep(Days.current_day, 0.0)
		set_process(true)


## Straight on to the sunset (for tests and pictures).
func begin_evening() -> void:
	free_play = maxf(free_play, DayLight.daylight(_free_day()))
	set_process(true)


func _free_day() -> bool:
	return str(Days.definition().get("invitation", "")).is_empty()


func _has_to_watch() -> bool:
	return Quality.adaptive() or free_play >= 0.0 and free_play < DayLight.over(_free_day())


func _play_on(delta: float) -> void:
	var free_day := _free_day()
	if free_play >= DayLight.over(free_day):
		return
	var before := free_play
	free_play += delta
	# Four small steps a second are smoother than an eye can tell.
	_light_in -= delta
	var sunset := DayLight.daylight(free_day)
	if before < sunset and free_play >= sunset:
		get_tree().call_group("mood_listeners", "begin_evening")
	if _light_in <= 0.0 or free_play >= DayLight.over(free_day):
		_light_in = 0.25
		DayLight.keep(Days.current_day, free_play)
		if free_play >= sunset:
			_light_the_day()
	if not _has_to_watch():
		set_process(false)


func _light_the_day() -> void:
	var free_day := _free_day()
	set_night(DayLight.night(free_play, free_day))
	set_evening(DayLight.evening(free_play, free_day), DayLight.lamps(free_play, free_day))


## How far the night has come after the golden evening. The child can always
## see where to go: it is a clear night with a moon.
func set_night(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	var fell := night < NIGHT_IS_HERE and value >= NIGHT_IS_HERE
	if (night > 0.0) != (value > 0.0) and is_inside_tree():
		get_tree().call_group("night_lights", "set_visible", value > 0.0)
	night = value
	if weather:
		weather.night = night
	if fell and free_play >= 0.0 and is_inside_tree():
		get_tree().call_group("mood_listeners", "on_night")


## `lit`: how many of the windows and lanterns shine; without it as many as
## the hour asks for.
func set_evening(value: float, lit := value) -> void:
	var was_dusk := evening >= fireflies.DUSK
	evening = clampf(value, 0.0, 1.0)
	lamps = clampf(lit, 0.0, 1.0)
	if was_dusk != (evening >= fireflies.DUSK):
		fireflies.refresh(mood == "outdoor", evening)
		sounds.refresh()
	if weather:
		weather.evening = evening
		weather.paint_sky(environment.sky.sky_material)
	# A door can open halfway through sunset. Let the room finish its
	# blend instead of snapping to full lamplight on the very next frame.
	_refresh_light(false, true)


## How far the golden evening light has come (0 is day, 1 is evening).
var evening := 0.0
## How far the night after it has come.
var night := 0.0
const NIGHT_IS_HERE := 0.6
## How many of the windows and lanterns are lit, from the first to the last.
var lamps := 0.0
## Seconds of play since the day's work was done, or -1 while there is some left.
var free_play := -1.0
var _light_in := 0.0
const SUN_DAY := Color("ffe1b5")
const SUN_EVENING := Color("ffab60")
const MOONLIGHT := Color("a9c1ff")
var _snowfall: CPUParticles3D
var weather: Weather


func _build_snowfall() -> void:
	_snowfall = CPUParticles3D.new()
	_snowfall.name = "Snowfall"
	_snowfall.emitting = false
	_snowfall.amount = int(360 * clampf(Quality.value("forest_density"), 0.4, 1.0))
	_snowfall.lifetime = 7.0
	_snowfall.preprocess = 7.0
	_snowfall.local_coords = false
	_snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snowfall.emission_box_extents = Vector3(14, 0.5, 14)
	_snowfall.direction = Vector3(0.15, -1, 0.05)
	_snowfall.spread = 12.0
	_snowfall.gravity = Vector3(0, -0.6, 0)
	_snowfall.initial_velocity_min = 0.6
	_snowfall.initial_velocity_max = 1.1
	_snowfall.scale_amount_min = 0.6
	_snowfall.scale_amount_max = 1.2
	var flake := QuadMesh.new()
	flake.size = Vector2(0.09, 0.09)
	# Round and soft at the edge, like down.
	var down := GradientTexture2D.new()
	down.width = 32
	down.height = 32
	down.fill = GradientTexture2D.FILL_RADIAL
	down.fill_from = Vector2(0.5, 0.5)
	down.fill_to = Vector2(1.0, 0.5)
	down.gradient = Gradient.new()
	down.gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.95])
	down.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.95)
	m.albedo_texture = down
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.material = m
	_snowfall.mesh = flake
	_snowfall.position = Vector3(0, 7, 0)
	_snowfall.add_to_group(DrawAhead.GROUP)
	player.add_child(_snowfall)


## Snow never lies indoors: the interiors' floor plans go to the shaders.
func _mark_snow_holes() -> void:
	var holes: Array[Vector4] = []
	for region: Region in regions.values():
		for zone in region.interiors:
			for shape in zone.find_children("*", "CollisionShape3D", false, false):
				var cs := shape as CollisionShape3D
				var half := (cs.shape as BoxShape3D).size / 2.0
				var c := cs.global_position
				holes.append(Vector4(c.x - half.x, c.z - half.z, c.x + half.x, c.z + half.z))
	for i in 4:
		RenderingServer.global_shader_parameter_set(StringName("gg_snow_hole_%d" % i), holes[i] if i < holes.size() else Vector4.ZERO)
