extends RefCounted
## On the first morning, every gate and basket is reachable from the fold.
## Use a separate visitor for the snack check so it never interrupts a job.

const Snack := preload("res://scripts/world/farm_snack.gd")


static func run(suite: Node, world: World) -> void:
	var valley: Region = world.regions.valley
	var open := true
	var friends := 0
	var faces := {}
	var attached := true
	var baskets := valley.find_children("Snack_*", "", false, false)
	suite.check(baskets.size() == 3, "an apple, a carrot and a hay basket on the farm lane")
	for bin: Snack in baskets:
		var points: Array[Vector3] = [bin._spot.global_position]
		for guest in bin._guests:
			points.append(valley.to_global(guest.home))
			friends += 1
			var face := guest.model.find_child("Cheeks", true, false) as MeshInstance3D
			if not face or not face.get_parent() is BoneAttachment3D:
				attached = false
				continue
			attached = attached and face.mesh == faces.get(bin._kind, face.mesh)
			faces[bin._kind] = face.mesh
		for at in points:
			var route := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, Vector3(25.6,0,-22.5), at, true)
			if route.is_empty() or Vector2(route[-1].x-at.x, route[-1].z-at.z).length() > .35:
				open = false
	suite.check(open and friends == 5, "a walking path from the lambs to every basket and animal")
	suite.check(attached and faces.size() == 3, "one shared sculpted face per species follows the head bone")

	var holder := Region.new()
	suite.add_child(holder)
	var pig := Wanderer.new().setup(AnimalModel.make("pig"), 88)
	holder.add_child(pig)
	Snack.place(holder, Vector3.ZERO, "pig", [pig])
	var snack := holder.get_node("Snack_pig") as Snack
	snack._spot.trigger()
	snack._spot.trigger()
	suite.check(snack._serving == 1 and pig.is_visiting() and snack._mouthful.visible, "a second tap during a visit leaves the first apple to eat")
	holder.free()
