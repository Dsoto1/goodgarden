extends RefCounted
## Run the glade on its own clock. Leave the calendar and travel alone.

const Meadow := preload("res://scripts/world/meadow_friends.gd")


static func run(suite: Node, main: Main) -> void:
	var woods := main.world.regions.wilderness as WildernessRegion
	suite.check(not woods.is_processing() and woods._kin.is_empty(), "closed woods have no animal clock or wildlife models")
	for i in 5:
		woods._glade(Vector3.ZERO, .05, false)
		suite.eq(woods._kin.size(), i + 1, "only one new animal per tick")
	var kinds := []
	var surfaces := 0
	var triangles := 0
	var clear := true
	var cut := []
	for member in woods._kin:
		kinds.append(member.kind)
		for part: MeshInstance3D in member.find_children("*", "MeshInstance3D", true, false):
			surfaces += part.mesh.get_surface_count()
			triangles += part.mesh.get_faces().size() / 3
		if not member._paint.get_shader_parameter("stays_whole"):
			cut.append(member.kind)
		clear = clear and member.find_children("*", "CollisionObject3D", true, false).is_empty()
	suite.eq(kinds, ["squirrel", "fox", "doe", "fawn", "deer"], "two small friends and a deer family")
	suite.check(surfaces == 5 and triangles < 11500, "each glade animal takes one small surface")
	suite.eq(cut, ["doe", "fawn", "deer"], "the camera can see the child through the deer")
	suite.check(clear, "wildlife cannot take taps or block the child's walk")
	var squirrel := woods._kin[0]
	var paw := squirrel._rig.get_bone_rest(5).origin
	squirrel.watch(.4, squirrel.position + Vector3(0, 0, 8), .1, false)
	suite.check(squirrel._rig.get_bone_pose_position(5).y > paw.y, "the squirrel lifts its acorn")
	squirrel.watch(.4, squirrel.position + Vector3.BACK, .1, false)
	suite.check(squirrel._rig.get_bone_pose_position(5) == paw, "a child nearby gets a pause in the nibbling")
	var doe := woods._kin[2]
	var fawn := woods._kin[3]
	var before := doe.position
	woods._glade(doe.position + Vector3.BACK, .1, false)
	clear = clear and doe.position == before
	squirrel.watch(1.02, squirrel.position + Vector3.BACK, .1, false)
	var blink := squirrel._blink
	woods._glade(Vector3.ZERO, .1, true)
	suite.check(doe.position == before and blink == 1.0 and squirrel._blink == 0.0 and squirrel._rig.get_bone_pose_rotation(1).is_equal_approx(Quaternion.IDENTITY), "Less Motion holds all poses with open eyes")
	# More than a full walk, twice past the planting spot.
	for tick in 340:
		woods._glade(Vector3.ZERO, .1, false)
		var gap := fawn.position.distance_to(doe.position)
		clear = clear and gap > 1.35 and gap < 1.7
		for i in range(2, 5):
			var at := woods._kin[i].position
			clear = clear and at.distance_to(Vector3(1.5, 0, -5)) > 1.6 and absf(at.x - at.z) / sqrt(2.0) > 2.5
	suite.check(clear and before.distance_to(doe.position) > .12, "the fawn follows the doe well clear of the trail and the child's planting")
	var meadow := main.world.get_node("MeadowFriends") as Meadow
	var rabbit := meadow._rabbit
	var count := 0
	for part: MeshInstance3D in rabbit.find_children("*", "MeshInstance3D", true, false):
		count += part.mesh.get_faces().size() / 3
	suite.check(count < 3000 and rabbit._ears.size() == 2, "the painted cottontail keeps both flicking ears on a lighter model")
