extends RefCounted
## On the first day of the farm, reach each basket and walk into its meadow.
## Use a separate visitor for the snack check so it never interrupts a job.

const Snack := preload("res://scripts/world/farm_snack.gd")


static func run(suite: Node, world: World) -> void:
	var farm: Region = world.regions.farmlands
	var entry := world.anchor("farmlands_arrive").global_position
	var open := true
	var friends := 0
	var faces := {}
	var attached := true
	var apart := true
	var gates: Array[Vector3] = []
	var baskets := farm.find_children("Snack_*", "", false, false)
	suite.check(world.regions.valley.find_children("Snack_*", "", false, false).is_empty(), "the fold keeps its lambs without a duplicate farm")
	suite.check(baskets.size() == 3, "an apple, a carrot and a hay basket on the farm lane")
	for bin: Snack in baskets:
		for known in gates:
			apart = apart and known.distance_to(bin.global_position) >= 9.0
		gates.append(bin.global_position)
		var points: Array[Vector3] = [bin._spot.global_position]
		for guest in bin._guests:
			points.append(farm.to_global(guest.home))
			friends += 1
			var face := guest.model.find_child("Cheeks", true, false) as MeshInstance3D
			if not face or not face.get_parent() is BoneAttachment3D:
				attached = false
				continue
			attached = attached and face.mesh == faces.get(bin._kind, face.mesh)
			faces[bin._kind] = face.mesh
		for at in points:
			var route := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, entry, at, true)
			if route.is_empty() or Vector2(route[-1].x-at.x, route[-1].z-at.z).length() > .35:
				open = false
	suite.check(open and friends == 6, "a walking path from the farmhouse lane to every basket and animal")
	suite.check(apart and gates.size() == 3, "the baskets are a walk apart on three different pastures")
	suite.check(attached and faces.size() == 3, "one shared sculpted face per species follows the head bone")
	var cow := farm.get_node("PenSign_cow") as PenSign
	var milk := farm.get_node("PenSign_farm_cows") as PenSign
	suite.check(cow.animals().size() == 3 and cow.animals() == milk.animals(), "both word boards call the same three cows")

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
