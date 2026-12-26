extends RefCounted
## Places to sit. A child who taps to walk on must never be sat down: benches
## stand clear of every way, and only a tap on the seat itself means it.

## Where a child mostly stands on the village square (its middle is 0, 0).
const PLACES := [Vector2(0, 7), Vector2(0, 9.5), Vector2(0, 4.2), Vector2(3.9, 2.3), Vector2(-3.6, 5.2), Vector2(3.8, 4.4), Vector2(0.2, -4.5), Vector2(0.3, -8.6), Vector2(4.6, -6.2)]


static func run(suite: Node) -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames()
	main.start_new_game()
	await suite.frames(3)
	await _apart(suite, main.world)
	await _walking_by(suite, main.world)
	await _sitting(suite, main)
	main.quit_to_title()
	await suite.frames(2)
	main.queue_free()
	await suite.frames(2)


## Metres from `at` to the edge of the nearest path.
static func _from_path(world: World, at: Vector3) -> float:
	var here := Vector2(at.x, at.z)
	var least := INF
	for region: Region in world.find_children("*", "Region", true, false):
		for strip: Dictionary in region.clearings:
			if strip.has("a"): # laid with a margin of 0.3 (Region.path)
				least = minf(least, Geometry2D.get_closest_point_to_segment(here, strip.a, strip.b).distance_to(here) - (strip.width - 0.3) / 2.0)
	return least


static func _apart(suite: Node, world: World) -> void:
	var near := []
	var count := 0
	for spot: Interactable in Interaction._all:
		if spot.is_seat:
			count += 1
			if _from_path(world, spot.global_position) < 0.5:
				near.append("%s %s" % [spot.prompt, spot.global_position])
		elif PromptIcons.for_prompt(spot.prompt, spot.icon) == "sit":
			near.append("%s isn't marked as a seat" % spot.prompt)
	suite.check(count >= 20 and near.is_empty(), "all %d seats know that they are seats, and none stands in the way on a path %s" % [count, near])
	var village: Region = world.regions.village
	for corner: Vector3 in village.RESTS:
		var at := village.to_global(corner)
		# Its paving reaches 1.2 m from its middle.
		suite.check(_from_path(world, at) > 1.3 and Vector2(corner.x, corner.z).length() > village.SQUARE_RADIUS + 0.8, "the resting place at %s keeps clear of the square and the ways (%.1f m)" % [corner, _from_path(world, at)])


## Of the whole view, hardly a tap sits the child down on the way.
static func _walking_by(suite: Node, world: World) -> void:
	var child := world.player
	var village: Region = world.regions.village
	var most := 0.0
	var where := Vector2.ZERO
	for place: Vector2 in PLACES:
		child.teleport(village.to_global(Vector3(place.x, 0.05, place.y)), 0.0)
		world.rig.snap()
		await suite.get_tree().physics_frame
		var size := child.get_viewport().get_visible_rect().size
		var sat := 0
		for y in 15:
			for x in 24:
				var under := child._thing_at(Vector2((x + 0.5) / 24.0, (y + 0.5) / 15.0) * size)
				sat += int(under != null and under.is_seat)
		if sat / 360.0 >= most:
			most = sat / 360.0
			where = place
	suite.check(most < 0.02, "wherever the child stands on the square, seats take at most %.1f%% of the view (at %s)" % [most * 100.0, where])


static func _sitting(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var village: Region = world.regions.village
	for corner: Vector3 in village.RESTS:
		var bench: Interactable = null
		for spot: Interactable in Interaction._all:
			if spot.is_seat and spot.global_position.distance_to(village.to_global(corner)) < 1.0:
				bench = spot
		suite.check(bench != null, "a bench stands in the corner at %s" % corner)
		if bench == null:
			continue
		child.teleport(village.to_global(Vector3(signf(corner.x) * 7.4, 0.05, corner.z + 1.6)), 0.0)
		world.rig.snap()
		await suite.get_tree().physics_frame
		var on := child.camera.unproject_position(bench.middle())
		var tall := child.get_viewport().get_visible_rect().size.y
		var beside := 0
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var edge: Rect2 = bench.patches(child.camera)[0]
			beside += int(child._thing_at(edge.get_center() + way * (edge.size / 2.0 + Vector2.ONE * 0.03 * tall)) == bench)
		suite.check(child._thing_at(on) == bench and beside == 0, "a tap on the bench means the bench, a tap beside it the way there (%d)" % beside)
		child._pointer_at(on)
		suite.check(GameState.is_exploring() and child.walk_goal() != null, "the child walks over first")
		for i in 240:
			if not GameState.is_exploring():
				break
			await suite.get_tree().physics_frame
		suite.check(GameState.mode() == GameState.Mode.REFLECTION and main.music.seated, "and sits down to watch the market")
		if main._stand_button:
			main._stand_button.pressed.emit()
		await suite.frames(2)
		suite.check(GameState.is_exploring() and not main.music.seated, "standing up is one tap")
		child.stop()
