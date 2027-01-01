extends RefCounted
## From the rug, look in the glass. From the door, tap the flower on
## its crown a second time without opening the hat rack behind it.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var home: Region = world.regions.home
	var mirror := home.get_node("BedroomMirror") as Node3D
	var spot := main.get_tree().get_first_node_in_group("bedroom_mirror") as Interactable
	var front := home.to_local(spot.global_position) - mirror.position
	suite.check(front.x < -.45 and front.normalized().dot(mirror.basis.z) > .98, "the child stands on the rug side of the glass")
	var hit := PhysicsRayQueryParameters3D.create(mirror.to_global(Vector3(.53, 1, .5)), mirror.to_global(Vector3(.53, 1, -.5)), MeshKit.LAYER_OBSTACLE)
	suite.check(not world.get_world_3d().direct_space_state.intersect_ray(hit).is_empty(), "the turned frame still has a solid upright")
	var pegs := home.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool: return it.prompt == "Dress up")[0] as Interactable
	for flower in [false, true]:
		var at := Vector3(.2, .1, 2.11) if flower else Vector3(-.3, .1, .65)
		world.player.teleport(home.to_global(at), 0.0)
		await suite.frames(15)
		world.rig.arrive()
		world.rig.snap()
		var camera := world.rig.camera
		var glass := camera.unproject_position(mirror.to_global(Vector3(0, 1.05, .1)))
		var daisy := camera.unproject_position(mirror.to_global(Vector3(0, 1.83, -.046)))
		suite.eq(world.player._thing_at(glass), spot, "a tap on the glass finds the mirror")
		suite.eq(world.player._thing_at(daisy), spot, "the daisy means the mirror even after a first visit")
		suite.eq(world.player._thing_at(camera.unproject_position(pegs.middle())), pegs, "the hat pegs remain accessible")
		world.player._pointer_at(daisy if flower else glass)
		await suite.wait(2.4)
		suite.check(is_instance_valid(main.creator), "the child walks to the mirror and opens it")
		if is_instance_valid(main.creator):
			main.creator.close()
			await suite.frames(3)
		suite.check(GameState.is_exploring(), "closing the mirror gives walking back")
