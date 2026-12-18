extends RefCounted
## Bend at the hips and knees, then settle both hands on the lap.
## Coordinates below are in the skeleton's unscaled, forward (-Z) space.

const B := BodyMesh.Bone
const Hands := preload("res://scripts/world/work_poses.gd")


static func pose(model: CharacterModel, hip: float, ground: bool, t: float, occupied: bool, still: bool) -> void:
	var sk := model._skeleton
	var upper := -sk.get_bone_rest(B.L_SHIN).origin.y
	var lower := -sk.get_bone_rest(B.L_FOOT).origin.y
	# Lean as the knees fold and straighten a little once at rest.
	var lean := (0.12 if ground else 0.08) * t + 0.25 * sin(PI * t)
	model._pose(B.SPINE, Vector3(-lean, 0, 0))
	for side: float in [-1.0, 1.0]:
		var leg := B.L_THIGH if side < 0 else B.R_THIGH
		var spread := -side * t * (0.18 if ground else 0.065)
		var shin := 0.0
		var shoe := 0.0
		if ground:
			# One knee tucked up a little higher. Roll onto the heels as
			# the shoes slide forward, keeping the soles above the grass.
			shin = (1.16 + side * 0.1) * t
			shoe = maxf(0.0, shin - 0.56)
		else:
			# A grown-up on the same stool can plant both feet. A child
			# can dangle their shoes, with a very small alternating swing.
			var dangle := smoothstep(0.016, 0.145, hip - lower - 0.08)
			var swing := 0.0 if still else dangle * 0.115 * side * sin(3.3 * model._time)
			shin = (0.11 + swing) * t
			shoe = -0.12 * t * dangle
		# Project the sole from the ankle. Use either its heel or its toe,
		# whichever is lower, then solve the thigh angle for that floor.
		var heel := 0.08 * cos(shoe) + (0.073 if shoe > 0.0 else -0.19) * sin(shoe)
		var bend := acos(clampf((hip - heel - lower * cos(shin)) / upper, -1.0, 1.0))
		if not ground:
			bend = maxf(bend, 1.54 * t)
		model._pose(leg, Vector3(bend, spread, 0))
		model._pose(leg + 1, Vector3(shin - bend, 0, 0))
		model._pose(leg + 2, Vector3(shoe - shin, 0, 0))
		if side > 0 and occupied:
			continue
		var knee := sk.get_bone_global_pose(leg + 1).origin
		var palm := knee + Vector3(side * 0.015, 0.122, 0.069)
		Hands.reach(model, side > 0, palm * model._height, t)
		var hand := B.L_HAND if side < 0 else B.R_HAND
		var wrist := sk.get_bone_global_pose(hand - 1).basis
		var rest := Basis.from_euler(Vector3(1.30 if ground else 1.43, side * 0.29, 0))
		sk.set_bone_pose_rotation(hand, Quaternion.IDENTITY.slerp((wrist.inverse() * rest).get_rotation_quaternion(), t))
