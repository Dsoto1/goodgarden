extends RefCounted
## A room stands on a floor of its own, far off the land. On the map the child
## is at the door of the house.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var player := world.player
	var start := player.global_position
	var yaw := player.rotation.y
	suite.check(world.outdoors(start) == start, "outdoors the child is where the child is")
	var lost := world.visits.doors.keys().filter(func(n: int) -> bool: return world.anchor("outside_%d" % n) == null)
	suite.check(world.visits.doors.size() > 50 and lost.is_empty(), "every painted door has a step outside (%s)" % [lost])
	for number: int in [1, 33]:
		world.visits._prepare(number)
		_at_the_door(suite, world, world.visits.active)
	for id: String in ["village_bakery", "village_workshop", "farmhouse", "city_library", "scriptorium", "ship_cabin", "shepherd_hut"]:
		_at_the_door(suite, world, world.regions[id])
	for at: Array in [["village_bakery", false], ["ship_cabin", true]]:
		var room := world.regions[at[0]] as RoomRegion
		player.teleport(world.anchor(room.region_id + "_arrive").global_position, 0)
		var map := MapPanel.new()
		main.add_overlay(map)
		map.show_map()
		await suite.frames(2)
		var step := world.anchor(room.doorstep).global_position
		var marks := map.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is MapPanel.YouAreHere and not n.is_queued_for_deletion())
		suite.check(map._wide == at[1] and marks.size() == 1 and marks[0].position.distance_to(map.map_point(step)) < 1.0, "%s: the map opens on its own page with the child at the door" % at[0])
		if not at[1]:
			var seen: Vector2 = map._camera.unproject_position(step)
			suite.check(seen.distance_to(map.map_point(step)) < 1.0, "the bakery's door is inside the picture, not at its edge")
			map._look("mill", false)
			suite.check(not map._path.prints.is_empty() and map._walk.visible, "from a room the way to the mill starts at the door")
		map.close()
		await suite.frames(2)
	# Next to the sheep, right at the fishing spot, on the bridge.
	for id: String in MapPanel.LANDMARKS:
		player.teleport(GuideBird.landmark_point(id) + Vector3(0, 0, -5 if id == "sheep" else 0), 0)
		var map := MapPanel.new()
		main.add_overlay(map)
		map.show_map()
		var badge: Control = map._badges[id]
		var middle := badge.position + badge.size / 2.0
		var place := map.map_point(GuideBird.landmark_point(id))
		suite.check(absf(middle.y - place.y) < 1.0 and middle.distance_to(place) < 70.0 and middle.distance_to(map.map_point(player.global_position)) >= badge.size.x / 2.0 + 24.0, "%s stays on its bank, beside the child" % id)
		map.close()
		await suite.frames(2)
	player.teleport(start, yaw)
	await suite.frames(2)


static func _at_the_door(suite: Node, world: World, room: RoomRegion) -> void:
	var step := world.anchor(room.doorstep)
	suite.check(step != null and world.outdoors(world.anchor(room.region_id + "_arrive").global_position) == step.global_position and step.global_position.x < 900.0, "%s is found at its door" % room.region_id)
