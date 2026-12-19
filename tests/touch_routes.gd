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
