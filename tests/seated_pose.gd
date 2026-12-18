extends RefCounted
## Exercise the child's real rig, including the two joints on either side
## of a bend. Measurements use the model root rather than a camera angle.

const B := BodyMesh.Bone


static func run(suite: Node) -> void:
	var look := preload("res://scripts/child_profile.gd").look({"outfit": "dress", "gender": "girl"})
	var child := CharacterModel.new().build(look)
	suite.add_child(child)
	var sk := child._skeleton
	child.animate(0.0, 0.0, true)
	var standing := child.eye_height()
	child.seat_pose(0.35, false, 0.5)
	child.animate(0.1, 0.0, true)
	var midway := child.eye_height()
	child.seat_pose(0.35, false, 1.0)
	child.animate(0.1, 0.0, true)
	var knee := sk.get_bone_global_pose(B.L_SHIN).origin * child._height
	var ankle := sk.get_bone_global_pose(B.L_FOOT).origin * child._height
	var wrist := sk.get_bone_global_pose(B.L_HAND).origin * child._height
	suite.check(standing > midway and midway > child.eye_height(), "the gardener lowers into the seat")
	suite.check(knee.z < -0.2 and knee.y > 0.35 and ankle.y < knee.y - 0.2, "legs bend over the front of the bench")
	suite.check(wrist.distance_to(knee) < 0.12 and wrist.y > knee.y, "the free hand rests over the knee")
	suite.check(is_equal_approx(child._hem.get_shader_parameter("support"), 0.35 / child._height), "the pinafore folds at seat height")
	child.animate(0.55, 0.0, true)
	suite.check((sk.get_bone_global_pose(B.L_FOOT).origin * child._height).is_equal_approx(ankle), "Less motion holds dangling feet still")
	child.animate(0.65, 0.0)
	suite.check((sk.get_bone_global_pose(B.L_FOOT).origin * child._height).distance_to(ankle) > 0.001, "the shoes swing gently over the edge")
	child.seat_pose(0.35, false, 0.0)
	child.animate(0.1, 0.0, true)
	suite.check(is_equal_approx(child.eye_height(), standing) and sk.get_bone_pose_rotation(B.L_HAND).is_equal_approx(Quaternion.IDENTITY), "the child stands with relaxed hands")
	var planted := true
	for i in range(1, 11):
		child.seat_pose(0.0, true, i / 10.0)
		child.animate(0.04, 0.0)
		for foot: int in [B.L_FOOT, B.R_FOOT]:
			var heel := sk.get_bone_global_pose(foot) * Vector3(0, -0.078, 0.07)
			planted = planted and absf(heel.y) < 0.01
	suite.check(planted, "both heels stay on the ground as the gardener sits in the grass")
	suite.check(sk.get_bone_global_pose(B.L_SHIN).origin.y > sk.get_bone_global_pose(B.R_SHIN).origin.y, "one knee rests a little higher")
	child.sit(0.0)
	child.animate(0.2, 1.8)
	suite.check(child._seat == 0 and sk.get_bone_global_pose(B.R_FOOT).origin.z > -0.37, "walking takes over from a ground pose")
	child.free()
