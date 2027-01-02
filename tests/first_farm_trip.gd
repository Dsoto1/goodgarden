extends RefCounted
## A sleepy first week still leads to the same invitation. Exercise the real
## letter, trip, station, board, visible answer and way home in a fresh save.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var farm: FarRegion = world.regions.farmlands
	var calm: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	var entry := world.anchor("farmlands_arrive").global_position
	var feed := farm.get_node("JobSpot_farm_feed/FarmWork")
	var nest := farm.get_node("JobSpot_farm_chick/FarmWork")
	var wheat := farm.get_node("JobSpot_farm_sheaves/FarmWork")
	for day in range(1, 8):
		Days.start_day(day)
		suite.check(not farm.visible and not world.travel_to("farmlands") and not world.travel_to("farmhouse"), "the farm and its kitchen wait on day %d" % day)
	suite.check(not feed.is_visible_in_tree() and not nest.is_visible_in_tree(), "no floating materials on the other side of a closed road")
	var road := world.get_node("Roadside")
	var barn: Node3D = road.get_node("Signpost_farmlands")
	var cottage: Node3D = road.get_node("WayHome")
	var mill: Waysides = world.get_node("Waysides")
	var land: ShaderMaterial = world.regions.valley.land_material
	var rails: Node3D = mill.get_node("Waiting_farmlands/PastureRails")
	suite.check(not rails.is_visible_in_tree(), "the pasture banks stay quiet while the road is closed")
	suite.check(not barn.visible and not cottage.visible and not mill._sails.is_visible_in_tree() and land.get_shader_parameter("cart_lane") == Vector2i.ZERO, "the cart lane, signs and sails wait until Monday")
	Discovery.from_save({"home": 1})
	Days.start_day(8)
	await suite.frames(3)
	suite.check(Discovery.map_unlocked() and farm.visible and Roads.place_open("farmhouse"), "Monday opens the farm, the kitchen and a way back even after a quiet week")
	var sign := barn.find_children("*", "Interactable", false, false)[0] as Interactable
	suite.check(barn.visible and sign.is_available() and not sign.is_in_group(HappeningHints.GROUP), "on Monday the wheel tracks invite a discovery without an edge arrow")
	suite.check(nest.is_visible_in_tree() and feed.is_visible_in_tree() and not wheat.is_visible_in_tree(), "a hen and the cows come first")
	var path := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, world.anchor("home_door").global_position, entry, true)
	suite.check(path.size() > 1 and path[-1].distance_to(entry) < 1.0, "Farm Road connects the home doorstep to the farm on the first morning")
	var wheels: Vector2i = land.get_shader_parameter("cart_lane")
	suite.check(wheels.y - wheels.x == Roads.CART_TURN.size() + Terrain.ROADS[1].size() - 1, "paint both tracks from the cottage path to the farm")
	suite.check(rails.is_visible_in_tree() and rails.get_child_count() == 1 and rails.get_child(0) is MeshInstance3D and rails.find_children("*", "CollisionObject3D", true, false).is_empty(), "four runs of pasture fence share one mesh and no touch blockers")
	var roads: Roads = world.get_node("Roads")
	var tracks := Roads.segments(roads.painted())
	var drift := 0.0
	for stop: Vector2 in Terrain.ROADS[Roadside.FARM]:
		var offset := INF
		for i in range(wheels.x, wheels.y):
			var piece := tracks[i]
			offset = minf(offset, stop.distance_to(Geometry2D.get_closest_point_to_segment(stop, Vector2(piece.x, piece.y), Vector2(piece.z, piece.w))))
		drift = maxf(drift, offset)
	var join := tracks[wheels.y - 1]
	suite.check(drift < .55 and Vector2(join.z, join.w).distance_to(Vector2(entry.x, entry.z)) < .8, "the wheels surround each walking stop and reach the yard path")
	suite.check(mill._sails.is_visible_in_tree() and not mill.is_processing(), "the mill opens with its road and stays still with less motion")
	# A 4:3 Christmas walk in Less Motion hit the valley plane under this exact
	# join in Farm Road. Exercise the recovery even on machines where the
	# original ray rounds to the other side of the triangle.
	var eye := Vector3(10.72956, 4.817807, 24.21392)
	var seam := Vector3(2.125, 3.439958, 33.0)
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + (seam - eye).normalized() * 200.0, MeshKit.LAYER_GROUND)
	var lane := world.player._check_road_surface(ray, Vector3(-19.35725, 0, 54.93543))
	suite.check(lane.distance_to(seam) < .05, "a tap over a seam stays on the visible hill")
	var flat := Vector3(0, 0, 5)
	var down := PhysicsRayQueryParameters3D.create(flat + Vector3.UP * 4, flat + Vector3.DOWN, MeshKit.LAYER_GROUND)
	suite.check(world.player._check_road_surface(down, flat) == flat, "plain ground keeps the original tap")
	var arr := main.world.player.global_position
	var letter := InvitationCard.new()
	main._overlay_root.add_child(letter)
	letter.show_invitation(Invitations.pending_id)
	await suite.frames(3)
	var walk := letter.find_child("WalkFarm", true, false) as Button
	suite.check(walk and walk.is_visible_in_tree() and not walk.disabled, "the morning letter offers a walk alongside the map")
	var visit := letter.find_child("VisitFarm", true, false) as Button
	suite.check(visit and visit.is_visible_in_tree() and not visit.disabled and world.player.global_position.distance_to(arr) < 1.0, "the first visit is a choice")
	if not visit:
		letter.close()
	else:
		visit.pressed.emit()
	await suite.wait(.45)
	suite.check(world.player.global_position.distance_to(entry) < 1 and GameState.is_exploring(), "one choice brings the child to Mrs. Hannah's lane")
	preload("res://tests/village_farm.gd").run(suite, world)
	var job: Dictionary = TodaysWork.next_in(TodaysWork.today())
	var destination := GuideBird.find_spot(job, entry)
	suite.check(job.get("activity") == "farm_feed" and destination and farm.is_ancestor_of(destination), "the first task has a real destination beside the cows")
	var work := GuideBird.find_spot({"activity": "farm_chick"}, entry)
	suite.check(work != null and farm.is_ancestor_of(work), "the nest has its own invitation")
	if work:
		world.player.teleport(work.global_position + Vector3(0, .05, -.6), PI)
		await suite.frames(3)
		world.rig.arrive()
		var target := world.player._thing_at(world.rig.camera.unproject_position(nest.global_position + Vector3.UP*.55))
		suite.check(target == work, "a finger on the nest selects the egg")
		work.trigger()
		await suite.frames(3)
		suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "farm_chick", "an optional life cycle lesson opens here")
		if ActivityRunner.is_running():
			var board: Variant = ActivityRunner.workspace.step
			for card: DragPiece in board.cards:
				suite._drop(card, board.places[card.get_meta("order")].center())
			await suite.wait(3)
			suite.check(not ActivityRunner.is_running() and nest.has_node("Finished/Batched") and not work.is_available(), "the hen’s story leaves a chick in the nest with no repeat prompt")
	Days.start_day(9)
	await suite.frames(3)
	suite.check(wheat.is_visible_in_tree() and nest.has_node("Waiting/Batched"), "next morning the wheat is ready and a new egg waits")
	var map := MapPanel.new()
	main._overlay_root.add_child(map)
	map.show_map()
	await suite.frames(3)
	var back := map.find_child("FarmTrip", true, false) as Button
	suite.check(back and back.text == "Home", "a single Home button on the map out here")
	if back:
		back.pressed.emit()
	else:
		map.close()
	await suite.wait(.45)
	suite.check(world.player.global_position.distance_to(world.anchor("home_door").global_position) < 1, "one tap returns to the cottage")
	await _find_sign(suite, world, barn)
	await _by_sign(suite, world, barn, entry)
	await _by_sign(suite, world, cottage, world.anchor("home_door").global_position)
	Settings.set_value("reduced_motion", calm)


## A sign that sits past the beds can be reached with short ground taps.
static func _find_sign(suite: Node, world: World, barn: Node3D) -> void:
	var child := world.player
	var camera := world.rig.camera
	var miriam := world.regions.garden as GardenRegion
	var south := maxf(SeedGarden.FRONT, miriam.global_position.z + GardenRegion.SOUTH)
	suite.check(barn.global_position.z > south + 3.0 and not camera.is_position_in_frustum(barn.global_position + Vector3.UP * 1.49), "the barn sign waits south of both gardens, out of the doorway view")
	var clear := true
	for mark: Vector2 in [Vector2(3.25, 5.19), Vector2(5.67, 5.4), Vector2(6.28, 8.1), Vector2(6.25, 11.5), Vector2(5.30, 13.3)]:
		var point := Vector3(mark.x, Terrain.height(mark.x, mark.y), mark.y)
		var pos := camera.unproject_position(point)
		clear = clear and camera.is_position_in_frustum(point) and not child._thing_at(pos)
		child._pointer_at(pos)
		for frame in 160:
			await child.get_tree().physics_frame
			if child.walk_goal() == null:
				break
		await suite.frames(12)
		clear = clear and child.global_position.distance_to(point) < .72
	suite.check(clear, "the path between the two gardens takes taps all the way to the bend")


static func _by_sign(suite: Node, world: World, post: Node3D, end: Vector3) -> void:
	var child := world.player
	var camera := world.rig.camera
	var point := post.to_global(Vector3.UP * 1.49)
	var tap := camera.unproject_position(point)
	var pick := child._thing_at(tap)
	suite.check(camera.is_position_in_frustum(point) and pick and pick.get_parent() == post, "the painted board answers from the path at " + post.name)
	child._pointer_at(tap)
	var south := child.global_position.z
	var crossed := false
	var jump := 0.
	var last := camera.global_rotation.y
	for i in 1740:
		await child.get_tree().physics_frame
		var p := child.global_position
		south = minf(south, p.z)
		if p.z > 33. and p.z < 34. and absf(p.x - 2.) < .8:
			crossed = true
		jump = maxf(jump, absf(wrapf(camera.global_rotation.y - last, -PI, PI)))
		last = camera.global_rotation.y
		if child.walk_goal() == null:
			break
	if post.name == "Signpost_farmlands":
		suite.check(south > SeedGarden.FRONT, "the barn sign takes the child straight up the hill without walking back to the porch")
	suite.check(crossed and rad_to_deg(jump) < 3., "the child follows the bend without a camera flip at " + post.name)
	suite.check(child.global_position.distance_to(end) < .65 and GameState.is_exploring(), "the walk finishes without a map or conversation from " + post.name)
	await suite.frames(8)
