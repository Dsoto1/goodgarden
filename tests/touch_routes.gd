extends RefCounted


static func run(suite: Node, world: World) -> void:
	var child := world.player
	var roads := world.get_node("Roads")
	var size := child.get_viewport().get_visible_rect().size
	for i in roads._gates.size():
		var gate: Array = roads._gates[i]
		var center: Vector3 = gate[1].global_position - Vector3.UP * 1.5
		var f: Vector2 = Roadside.spot(Roads.GATES[i][0], Roads.GATES[i][1] + 2.0, 0.0).dir
		var outward := Vector3(f.x, 0, f.y)
		for side: int in [-1, 0, 1]:
			var spot := center - outward * 0.55 + outward.cross(Vector3.UP) * side * 1.42
			spot.y = Terrain.height(spot.x, spot.z) + 0.1
			child.teleport(spot, 0)
			for frame in 10:
				await child.get_tree().physics_frame
			world.rig.snap()
			var start := child.global_position
			var tap := child.camera.unproject_position(start - outward * 2.35)
			child._pointer_at(tap.clamp(Vector2(64, 40), size * Vector2(0.91, 0.94)), true)
			for frame in 54:
				await child.get_tree().physics_frame
			suite.check((start - child.global_position).dot(outward) > 1.5, "retreat by tap at gate %d, side %d" % [i, side])
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = size * 0.5
	child._unhandled_input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = press.position + Vector2.DOWN * 80
	child._input(drag)
	suite.check(child._pad.visible and child._stick.y > 0.9, "drag steers the child")
	press.pressed = false
	child._input(press)
	suite.check(not child._pad.visible and child._stick.is_zero_approx() and child.walk_goal() == null, "lifting a finger ends steering without a tap")
	await _people_in_the_way(suite, world)


## Whoever stands on the way is walked round, by tap and by steering, and
## nothing the child brushes against holds her fast.
static func _people_in_the_way(suite: Node, world: World) -> void:
	var child := world.player
	var tree := child.get_tree()
	var road: Vector3 = world.anchor("farmlands_arrive").global_position
	var goal := road + Vector3(0, 0.1, 3.0)
	var there := road + Vector3(0, 0.8, 1.5)
	var late := []
	for how: Vector2 in [Vector2(0, 0), Vector2(0.12, 0.4), Vector2(-0.25, 0.785), Vector2(0.4, 1.42)]: # how far aside, and turned
		var someone := MeshKit.solid(world, Vector3(0.5, 1.6, 0.5), there + Vector3(how.x, 0, 0), how.y, MeshKit.LAYER_CHARACTER)
		child.teleport(road + Vector3(0, 0.1, 0.3), 0.0)
		await tree.physics_frame
		child.walk_to(goal)
		for frame in 150:
			await tree.physics_frame
			if child.walk_goal() == null:
				break
		if child.global_position.distance_to(goal) > 0.4:
			late.append(how)
		someone.free()
	suite.check(late.is_empty(), "a tapped walk goes round whoever stands on the way %s" % str(late))
	var fence := MeshKit.solid(world, Vector3(0.2, 1.6, 3.0), there + Vector3(0.6, 0, 0))
	var by_it := MeshKit.solid(world, Vector3(0.5, 1.6, 0.5), there + Vector3(0.05, 0, 0), 0.0, MeshKit.LAYER_CHARACTER)
	child.teleport(road + Vector3(0, 0.1, 0.3), 0.0)
	await tree.physics_frame
	child.walk_to(goal)
	for frame in 40:
		await tree.physics_frame
	suite.check(child.global_position.x < there.x - 0.2, "on the side that is free")
	child.walk_to(by_it.global_position - Vector3(0, 0.7, 0))
	for frame in 90:
		await tree.physics_frame
	suite.check(child.walk_goal() == null and child._sidesteps == 0, "a tap right where somebody stands ends beside them")
	fence.free()
	by_it.free()
	var post := MeshKit.solid(world, Vector3(0.4, 1.6, 0.4), there, 0.2)
	child.teleport(road + Vector3(0, 0.1, 0.6), 0.0)
	await tree.physics_frame
	var on := Vector3.BACK.rotated(Vector3.UP, -child.camera.global_rotation.y)
	child._steering = true
	child._stick = Vector2(on.x, on.z)
	for frame in 75:
		await tree.physics_frame
	child._steering = false
	child._stick = Vector2.ZERO
	suite.check(child.global_position.z > there.z + 0.25, "steering at a post slides past it")
	post.free()
	child.stop()
