extends RefCounted
## Tobias and Miriam share one warm loaf. The caller owns both clocks and
## animates the neighbours first, so pausing the visit also stops the steam.

const Poses := preload("res://scripts/world/work_poses.gd")
const Bakery := preload("res://scripts/world/friendship_bread.gd")
const Tools := preload("res://scripts/world/work_props.gd")
const B := BodyMesh.Bone
const DURATION := 7.6
## Angle the crust so both neighbours can see the three cuts, even in profile.
const TURN := -0.65
const CARRY := Vector3(0, 1.095, -0.352)
## Across the front of the basket, on the apples beside the handle.
const NEST := Vector3(0.031, -0.035, -0.111)
const TILT := -0.17

var loaf := Node3D.new()
var _baker: CharacterModel
var _gardener: CharacterModel
var _steam: MultiMeshInstance3D
var _carrying := false
var _engaged := false


func _init(baker: CharacterModel, gardener: CharacterModel) -> void:
	_baker = baker
	_gardener = gardener
	loaf.name = "WarmLoaf"
	_baker.add_child(loaf)
	# The same scored, seeded crust as the bread at the child's doorstep.
	var crust := Node3D.new()
	crust.scale = Vector3(0.63, 0.66, 0.60)
	crust.position = -Bakery.CROWN * crust.scale
	loaf.add_child(crust)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Bakery._loaf(st, crust)
	st.generate_normals()
	var cuts := MeshInstance3D.new()
	cuts.mesh = st.commit()
	cuts.material_override = Style.flat(Color.WHITE, {"use_vertex_color": true})
	crust.add_child(cuts)
	StaticBatch.bake_accessories(loaf)
	loaf.hide()


func carry(time: float) -> void:
	loaf.show()
	loaf.position = CARRY + Vector3.UP * 0.012 * sin(_baker._phase * 2.0)
	loaf.rotation = Vector3(0, PI + TURN, 0)
	_hold(1.0)
	_wisps(time, 1.0)


## Offer with two hands. Make room in the middle for Miriam's free hand.
func _hold(weight: float) -> void:
	_carrying = weight > 0.0
	_baker._pose(B.L_HAND, Vector3.ZERO)
	if weight <= 0.0:
		return
	for side: int in [-1, 1]:
		var edge := Vector3(side * 0.155, 0, 0).rotated(Vector3.UP, TURN)
		var wrist := loaf.position + Vector3(0, -0.068, 0.087) + edge
		Poses.reach(_baker, side > 0, wrist, weight)
		_hand(_baker, B.R_HAND if side > 0 else B.L_HAND, Vector3(-side * 0.41, 0.0, -0.9), weight)


## The arm solver stops at the wrist. Turn the palm under the loaf or keep
## the basket level independently of the bend of the elbow.
static func _hand(actor: CharacterModel, bone: int, direction: Vector3, weight: float) -> void:
	var sk := actor._skeleton
	var forearm := sk.get_bone_global_pose(bone - 1).basis.get_rotation_quaternion()
	var local := forearm.inverse() * Quaternion(Vector3.DOWN, direction.normalized())
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(local, weight))


func give(t: float) -> void:
	_engaged = true
	loaf.show()
	var offer := smoothstep(0.54, 1.84, t)
	var take := smoothstep(2.24, 3.35, t)
	var smell := smoothstep(2.75, 3.42, t) * (1.0 - smoothstep(4.02, 4.65, t))
	var tuck := smoothstep(4.38, 5.52, t)
	var thanks := smoothstep(5.44, 6.28, t) * (1.0 - smoothstep(6.93, DURATION, t))
	var bow := smoothstep(6.05, 6.62, t) * (1.0 - smoothstep(6.62, 7.29, t))

	Poses.lean(_baker, 0.22 * offer * (1.0 - take) + 0.16 * bow)
	Poses.lean(_gardener, 0.22 * offer * (1.0 - take) + 0.055 * smell + 0.07 * thanks)
	# Raise the basket into reach and then let it settle back at her side.
	var lift := smoothstep(3.91, 4.72, t) * (1.0 - smoothstep(5.83, 6.94, t))
	Poses.reach(_gardener, true, Vector3(0.097, 1.09, -0.226), lift)
	_hand(_gardener, B.R_HAND, Vector3.DOWN, lift)
	var sk := _gardener._skeleton
	var hand := sk.global_transform * sk.get_bone_global_pose(B.R_HAND)
	var nest := hand * Transform3D(Basis(Vector3.BACK, TILT), NEST)
	var meeting := _baker.to_global(CARRY).lerp(_baker.to_global(Vector3(0.032, 1.17, -0.54)), offer)
	var warm := _gardener.to_global(Vector3(-0.055, 1.216 + 0.061 * smell, -0.351))
	var centre := meeting.lerp(warm, take)
	var tilt := Basis(Vector3.UP, TURN) * Basis(Vector3.BACK, 0.14 * smell)
	loaf.global_transform = Transform3D(_gardener.global_basis * tilt, centre).interpolate_with(nest, tuck)
	loaf.position.y += 0.059 * sin(PI * tuck)
	_wisps(t, 1.0 - tuck)
	_hold(1.0 - smoothstep(2.24, 2.96, t))
	# Support from below, then slip her hand round to guide the crust
	# past the handle. Release once the loaf rests on the fruit.
	var grasp := smoothstep(1.17, 2.08, t) * (1.0 - smoothstep(5.53, 6.2, t))
	var wrist := Vector3(-0.053, -0.107, 0.075).lerp(Vector3(-0.159, 0.038, 0.022), tuck)
	_gardener._pose(B.L_HAND, Vector3.ZERO)
	Poses.reach(_gardener, false, _gardener.to_local(loaf.global_position) + wrist, grasp)
	_hand(_gardener, B.L_HAND, Vector3(0.37, 0, -0.95).lerp(Vector3(0.73, -0.4, -0.52), tuck), grasp)
	Poses.reach(_gardener, false, Vector3(-0.098, 1.136, -0.205), thanks)
	_hand(_gardener, B.L_HAND, Vector3(0.87, 0.47, -0.1), thanks)
	_faces(t)


func _faces(t: float) -> void:
	var miriam := _gardener.global_position + Vector3.UP * _gardener.eye_height()
	var tobias := _baker.global_position + Vector3.UP * _baker.eye_height()
	_baker.look_at_point(loaf.global_position if t > 1.8 and t < 2.68 else miriam)
	_gardener.look_at_point(loaf.global_position if (t > 0.71 and t < 3.79) or (t > 4.59 and t < 5.57) else tobias)
	_baker.set_talking(smoothstep(0.32, 0.54, t) * (1.0 - smoothstep(1.83, 2.06, t)))
	_gardener.set_talking(smoothstep(4.12, 4.38, t) * (1.0 - smoothstep(6.01, 6.33, t)))
	_baker.set_expression("joy" if t > 3.73 and t < 4.72 else "smile")
	if t > 0.71 and t < 1.69:
		_gardener.set_expression("wonder")
	elif (t > 2.92 and t < 4.13) or (t > 5.74 and t < 6.62):
		_gardener.set_expression("joy")
	else:
		_gardener.set_expression("smile")


## Two curls rising from the warm cuts, in one small draw.
func _wisps(t: float, strength: float) -> void:
	if not _steam:
		_steam = Tools.particles(loaf, "flour", 24)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color("fff4db65")
		_steam.material_override = material
	_steam.visible = strength > 0.02 and not Settings.get_value("reduced_motion")
	if not _steam.visible:
		return
	for i in 24:
		var side := -1.0 if i < 12 else 1.0
		var f := (i % 12) / 12.0
		var curl := sin(7.3 * f - 4.1 * t + side)
		var p := Vector3(side * 0.062 + 0.02 * curl, 0.089 + f * 0.178, 0.012 * curl)
		var w := 0.011 * (1.0 - f * f) * strength
		_steam.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, 0.015, w)), p))


func pause() -> void:
	if is_instance_valid(loaf):
		loaf.hide()
	# The ordinary walk cycle only rotates right wrists (basket, tools).
	# Release the extra wrist rotations before anyone goes back to work.
	if _carrying and is_instance_valid(_baker):
		_baker._pose(B.L_HAND, Vector3.ZERO)
	_carrying = false
	if _engaged:
		if is_instance_valid(_gardener):
			_gardener._pose(B.L_HAND, Vector3.ZERO)
		for actor: CharacterModel in [_baker, _gardener]:
			if is_instance_valid(actor):
				actor.look_at_point(null)
				actor.set_expression("smile")
				actor.set_talking(0.0)
		_engaged = false


## Also called when continuing a day after the exchange. Keep just one
## baked mesh following the basket, with no running animation or timers.
func finish() -> void:
	pause()
	if is_instance_valid(_steam):
		_steam.free()
	if loaf.get_parent() != _gardener._r_hand:
		loaf.reparent(_gardener._r_hand, false)
	loaf.transform = Transform3D(Basis(Vector3.BACK, TILT), NEST)
	loaf.show()


func clear() -> void:
	pause()
	if is_instance_valid(loaf):
		loaf.free()
