extends RefCounted
## A way the child can't take yet looks like the rest of the valley's edge:
## no road, no sign, no fence, nobody along it, and Bellhaven only a pale
## shape in the mist. It all appears once the road opens (Roads, Roadside,
## Waysides, MapPanel).


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var roads: Roads = world.get_node("Roads")
	var roadside: Node = world.get_node("Roadside")
	var waysides: Waysides = world.get_node("Waysides")
	var land: ShaderMaterial = world.regions["valley"].land_material
	var known := Discovery.to_save()
	var day_was := Days.current_day
	var calm: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true) # ways open at once, until the last check
	Discovery.from_save({"home": 1})

	_go(roads, 1)
	suite.check(roads.painted().all(func(m: float) -> bool: return m == 0.0) and int(land.get_shader_parameter("road_count")) == 0, "on day one no road leads out of the valley")
	suite.check(roads._gates.all(func(g: Array) -> bool: return g[0].visible and g[1].collision_layer != 0), "every way out is grown over, and still stops the child")
	suite.check(roadside.find_children("Signpost_*", "", false, false).all(func(n: Node) -> bool: return not n.visible) and not roadside.get_node("FirstSign").visible, "no signpost names a place to go")
	suite.check(roadside.find_children("Traveller_*", "", false, false).all(func(n: Node) -> bool: return not n.visible and not n.can_process()), "and nobody walks the closed roads")
	var named: Array[String] = []
	for l: Label3D in world.find_children("*", "Label3D", true, false):
		if l.is_visible_in_tree() and l.layers != Waysides.MAP_LAYER and l.global_position.x < 900.0:
			for name: String in ["Wilderness", "Farm", "Lake", "Sea", "Bellhaven", "Monastery", "Mountains"]:
				if l.text.contains(name):
					named.append(l.text)
	suite.check(named.is_empty(), "nothing in the valley names a closed place (%s)" % [named])
	suite.check(roads._mist == 1.0 and not world.regions["city"].visible and not waysides._waiting["city"].visible, "Bellhaven keeps to the mist")
	var bluebells := waysides._waiting["city"].get_node("Bellflowers") as MultiMeshInstance3D
	suite.check(not bluebells.is_visible_in_tree() and bluebells.multimesh.instance_count > 0, "the flower trail waits for the city road")
	var hedge := roads._brambles
	suite.check(hedge.size() == 2 and hedge[0].position.x == hedge[1].position.x, "the two banks of flowers meet over the hidden road")
	var forest := world.get_node("Forest") as Forest
	var north := forest.get_node("Bellflowers") as MultiMeshInstance3D
	var bend := forest.get_node("BellhavenWood") as MultiMeshInstance3D
	suite.check(north.multimesh.instance_count == 2 and north.multimesh.mesh.get_surface_count() == 1 and bend.multimesh.mesh.get_surface_count() == 1, "the entire wood uses two single-surface meshes")
	suite.check(bend.multimesh.mesh.get_faces().size() < north.multimesh.mesh.get_faces().size() / 2, "trees beyond the gate cost less than half the triangles")
	var room := INF
	for tree: Vector4 in Forest.GLADES:
		room = minf(room, Terrain.road_distance(tree.x,tree.y) - tree.z*.75)
	suite.check(room > Roads.VERGE, "all woodland trunks stand beyond the walkable road")
	suite.check(world.regions["bellhaven"].visible, "its far towers still show, faintly")
	suite.check(not MapPanel.wider_world_open(), "and the map is only the valley")
	var places: Array = JournalPanel.found_sections(true)[0][1]
	suite.check(places.size() == 3 and JournalPanel.found_sections()[0][1].size() == JournalPanel.FOUND_PLACES.size(), "the journal's page lists only places the child can reach, while its star waits for them all")
	var thicket: Node3D = roads._gates[1][0]
	var tall := 0.0
	for m: Node3D in thicket.find_children("*", "GeometryInstance3D", true, false):
		if m is MultiMeshInstance3D or (m as MeshInstance3D).mesh != null:
			var box: AABB = m.global_transform * (m as GeometryInstance3D).get_aabb()
			tall = maxf(tall, box.end.y - (roads._gates[1][1].global_position.y - 1.5))
	suite.check(tall > 0.4 and tall < 1.35, "the flowers in the gap are low enough to see over (%.2f m)" % tall)

	_go(roads, 22)
	suite.check(is_equal_approx(roads.painted()[Roadside.WILD], Roads.road_length(Roadside.WILD)) and is_equal_approx(roads.painted()[Roadside.FARM], Roads.road_length(Roadside.FARM)), "the wilderness joins the farm road on its morning")
	var sign: Node3D = roadside.get_node("Signpost_wilderness")
	suite.check(sign.visible and not roads._gates[0][0].visible and roads._gates[0][1].collision_layer == 0, "with its sign, and the way clear")
	suite.check(sign.find_children("*", "Interactable", false, false)[0].is_in_group(HappeningHints.GROUP), "a new road is something happening today")
	suite.check(world.regions["wilderness"].visible and world.regions["farmlands"].visible and not world.regions["lake"].visible, "both open places are drawn")
	var pins := await _wide_map(suite, main)
	suite.eq(pins.map(func(b: Button) -> String: return b.text), ["The Valley", "The Wilderness", "The Farmlands"], "the wide map shows where the child can go, and no more")

	_go(roads, 29)
	suite.check(not sign.find_children("*", "Interactable", false, false)[0].is_in_group(HappeningHints.GROUP), "a week later the sign is just a sign")
	pins = await _wide_map(suite, main)
	suite.check(pins.size() == 3 and pins[2].text == "The Farmlands" and not pins[2].disabled, "the farm stays open")
	_go(roads, 36)
	pins = await _wide_map(suite, main)
	suite.check(pins.size() == 4 and pins[3].text == "The Lake" and pins[3].disabled, "a place on the calendar waits faintly on the map")

	_go(roads, 57)
	suite.check(is_equal_approx(roads.painted()[Roadside.COAST], 66.0) and roads.painted()[Roadside.MOUNTAINS] == 0.0, "the coast road goes as far as the monastery's turning")
	suite.check(roadside.get_node("FirstSign").visible and not roadside.get_node("Signpost_coast").visible, "and its sign says the monastery, not yet the sea")
	suite.check(roads._gates[4][0].visible and roads._gates[4][1].collision_layer != 0, "past the turning it is grown over")
	suite.check(roadside.get_node("Traveller_coast").visible and not roadside.get_node("Wonder_frog").visible and not roadside.get_node("Bench_coast").visible, "with nothing showing beyond")
	suite.check(bluebells.is_visible_in_tree(), "open road has its flowering verges")
	suite.check(hedge[0].position.x < -Roads.VERGE and hedge[1].position.x > Roads.VERGE, "Less motion opens the whole path immediately")
	suite.check(roads._mist == 0.0 and waysides._waiting["city"].visible and world.regions["city"].visible, "Bellhaven has come out of the mist")

	_go(roads, 71)
	var full := true
	for i in Terrain.ROADS.size():
		full = full and is_equal_approx(roads.painted()[i], Roads.road_length(i))
	# The paint adds the cottage turn ahead of the first farm segment.
	# Every road still fits in the terrain shader's roads[48].
	var painted := Roads.segments(roads.painted())
	var expected := Terrain.road_segments().size() + Roads.CART_TURN.size()
	suite.check(full and painted.size() == expected and painted.size() <= 48, "in the end every road and the cottage turn are there")
	suite.check(roadside.get_node("Signpost_coast").visible and not roadside.get_node("FirstSign").visible, "and every sign")

	# A parade that opens Bellhaven early: the mist rolls close, then lifts.
	_go(roads, 47)
	suite.check(roads._mist == 1.0, "the mist is back for this check")
	Settings.set_value("reduced_motion", false)
	GameState.reset(GameState.Mode.EXPLORE)
	WorldState.set_fact("parade.road.city", 47)
	suite.check(roads._reveal != null and roads.rolling_in > 0.0 and not waysides._waiting["city"].visible, "the watchtower waits until the mist can hide it")
	roads._reveal.custom_step(roads.rolling_in*.5)
	suite.check(hedge[1].position.x > 0. and hedge[1].position.x < Roads.VERGE, "the hedge eases apart in the mist")
	roads._reveal.custom_step(roads.rolling_in*.5)
	suite.check(roads._mist > 1.5, "the mist closes in first")
	roads._reveal.custom_step(2.2)
	suite.check(roads._mist < 1.6 and roads.painted()[Roadside.CITY] > 1.0 and roads.painted()[Roadside.CITY] < Roads.road_length(Roadside.CITY), "then lifts as the road draws itself out")
	if roads._reveal and roads._reveal.is_valid():
		roads._reveal.custom_step(10.0)
	suite.check(roads._mist == 0.0 and is_equal_approx(roads.painted()[Roadside.CITY], Roads.road_length(Roadside.CITY)), "until the city stands clear")
	await _walk_through_wood(suite, world)
	WorldState.clear_fact("parade.road.city")

	Settings.set_value("reduced_motion", true)
	Discovery.from_save(known)
	Days.current_day = day_was
	roads.sync()
	Settings.set_value("reduced_motion", calm)


## At the valley edge the two navigation meshes overlap. Walk both ways
## and check the whole journey, since the old detour still arrived on time.
static func _walk_through_wood(suite: Node, world: World) -> void:
	var child := world.player
	var back := child.global_position
	var yaw := child.rotation.y
	var village := Vector3(6, 0, -46.7)
	var wood := Vector3(6.45, 0, -52)
	var bend := Vector3(6.8, Terrain.height(6.8, -56), -56)
	for leg: Array in [[village, wood], [wood, village], [village, bend]]:
		var start: Vector3 = leg[0]
		var end: Vector3 = leg[1]
		child.teleport(start, 0)
		for frame in 10:
			await child.get_tree().physics_frame
		world.rig.snap()
		child._pointer_at(child.camera.unproject_position(end))
		var straight := true
		for frame in 240:
			await child.get_tree().physics_frame
			var z := child.global_position.z
			if z < minf(start.z, end.z) - 0.35 or z > maxf(start.z, end.z) + 0.35:
				straight = false
			if child.walk_goal() == null:
				break
		suite.check(straight and child.global_position.distance_to(end) < 0.5, "one tap through Bellhaven Wood, without doubling back (%s to %s)" % [start, end])
	child.teleport(back, yaw)
	world.rig.snap()


static func _go(roads: Roads, day: int) -> void:
	Days.current_day = day
	roads.sync()
	roads.ways_changed.emit()


## The buttons on the wide map: every place it names.
static func _wide_map(suite: Node, main: Main) -> Array:
	var map := MapPanel.new()
	main._overlay_root.add_child(map)
	map.show_map()
	map.show_wide(true)
	await suite.frames(2)
	var out := map._pins.get_children().filter(func(n: Node) -> bool: return n is Button)
	var copy := []
	for b: Button in out:
		var plain := Button.new()
		plain.text = b.text
		plain.disabled = b.disabled
		copy.append(plain)
	map.close()
	await suite.frames(2)
	(func() -> void:
		for b: Button in copy:
			if is_instance_valid(b):
				b.free()).call_deferred()
	return copy
