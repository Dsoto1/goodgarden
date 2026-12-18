extends RefCounted
## Reaches are expressed in metres in front of the person, not screen
## coordinates. Solve the elbow in the plane of the wrist and a low, outward
## pole. Even at the edge of the bench the sleeves keep their true length.

const B := BodyMesh.Bone


static func reach(model: CharacterModel, right: bool, target: Vector3, weight := 1.0) -> void:
	var arm := B.R_ARM if right else B.L_ARM
	var sk := model._skeleton
	var local := sk.get_bone_global_pose(B.CHEST).affine_inverse() * (target / model._height)
	var aim := local - sk.get_bone_rest(arm).origin
	var upper := sk.get_bone_rest(arm + 1).origin
	var lower := sk.get_bone_rest(arm + 2).origin
	var d := clampf(aim.length(), 0.065, upper.length() + lower.length() - 0.0005)
	var axis := aim.normalized()
	var pole := Vector3(0.55 if right else -0.55, -1, 0.38).slide(axis).normalized()
	var along := (upper.length_squared() - lower.length_squared() + d * d) / (2.0 * d)
	var elbow := axis * along + pole * sqrt(maxf(0.0, upper.length_squared() - along * along))
	var first := Quaternion(upper.normalized(), elbow.normalized())
	var second := Quaternion(lower.normalized(), (first.inverse() * (axis * d - elbow)).normalized())
	sk.set_bone_pose_rotation(arm, sk.get_bone_pose_rotation(arm).slerp(first, weight))
	sk.set_bone_pose_rotation(arm + 1, sk.get_bone_pose_rotation(arm + 1).slerp(second, weight))


static func lean(model: CharacterModel, angle: float) -> void:
	model._pose(B.SPINE, Vector3(-angle * 0.72, 0, 0))
	model._pose(B.CHEST, Vector3(-angle * 0.28, 0, 0))


static func wave(model: CharacterModel, t: float) -> void:
	var lift := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(1.23, 1.63, t))
	var sway := sin((t - 0.32) * 11.0)
	var side := -1.0 if model._carrying or model._flowers else 1.0
	var arm := B.R_ARM if side > 0 else B.L_ARM
	model._pose(arm, Vector3(1.32 * lift, 0, side * (0.1 + 0.97 * lift)))
	model._pose(arm + 1, Vector3(0.15 + lift * 1.76, 0, side * lift * (0.42 * sway - 0.25)))
	model._pose(B.CHEST, Vector3(0, -side * 0.14 * lift, -side * 0.06 * lift))


static func carry(model: CharacterModel, prop: Node3D, kind: String, offset: Vector3) -> void:
	var bag := kind == "flour"
	prop.position = Vector3(0, 1.028, -0.324 if bag else -0.39) + offset
	for s in [-1, 1]:
		reach(model, s > 0, prop.position + Vector3(s * (0.17 if bag else 0.222), -0.035, 0.048))


static func sprinkle(model: CharacterModel, can: Node3D, pour: float, clock: float) -> void:
	# Tilt around the loop in her left hand. The end of the spout, not
	# a fixed spot in the air, defines where each stream starts.
	var hand := Vector3(-0.27, 0.89 + 0.328 * pour, -0.268 - 0.092 * pour)
	can.rotation = Vector3(-0.12 - 0.79 * pour, -0.14 + 0.13 * sin(clock * 2.35), 0)
	can.position = hand - can.basis * Vector3(0, 0.14, 0.25)
	lean(model, 0.125 * pour)
	reach(model, false, hand)


static func offer_hand(model: CharacterModel, butterfly: Node3D, t: float, duration: float) -> void:
	var hand := Vector3(-0.28, 1.235, -0.445)
	var approach := 1.0 - smoothstep(0.0, 1.54, t)
	var depart := smoothstep(duration - 1.67, duration, t)
	var flight := approach + depart
	reach(model, false, hand, 1.0 - smoothstep(0.22, 0.96, flight))
	# Settle on the actual fingertips, including Miriam's height and sleeve.
	var fingers := model._skeleton.get_bone_global_pose(B.L_HAND).origin * model._height
	butterfly.position = fingers + Vector3(0, 0.075, -0.033) + Vector3((approach - depart) * 0.64, flight * (0.71 + sin(t * 6) * 0.14), -0.62 * flight)
	butterfly.scale = Vector3.ONE * (1.21 - smoothstep(0.8, 1.0, flight) * 1.209)
	butterfly.rotation = Vector3(0.17, sin(t * 1.8) * 0.78, 0.0)
	var flap := lerpf(0.54 + 0.31 * sin(t * 4.0), 0.56 + 0.67 * sin(t * 15.2), smoothstep(0.0, 0.16, flight))
	butterfly.get_node("Wing0").rotation.z = -flap
	butterfly.get_node("Wing1").rotation.z = flap


static func knead(model: CharacterModel, dough: MeshInstance3D, t: float, effort: float) -> void:
	var press := pow(0.5 + 0.5 * sin(t * 4.4), 1.4) * effort
	var fold := cos(t * 4.4) * effort
	lean(model, 0.37 * effort + 0.26 * press)
	dough.scale = Vector3(1.12 + press * 0.12, 0.5 - 0.125 * press, 0.6 + 0.08 * press)
	dough.position.z = 0.023 * fold
	for side in [-1, 1]:
		var hand := Vector3(side * 0.122, 1.049 - 0.102 * press, -0.54 + fold * 0.068)
		reach(model, side > 0, hand, effort)


static func plane(model: CharacterModel, tool: Node3D, t: float, effort: float) -> void:
	var stroke := 0.5 + 0.5 * sin(t * 4.8)
	var lift := maxf(0, -cos(t * 4.8)) * 0.048
	tool.position = Vector3(-0.03, 0.886 + lift, -0.425 - 0.207 * stroke)
	lean(model, (0.35 + stroke * 0.34) * effort)
	reach(model, false, tool.position + Vector3(-0.032, 0.109, -0.062), effort)
	reach(model, true, tool.position + Vector3(0.032, 0.12, 0.085), effort)
