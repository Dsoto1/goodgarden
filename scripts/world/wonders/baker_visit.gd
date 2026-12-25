extends Node
## Mr. Tobias leaves his loaves for a moment, walks over, and looks at what
## the child has made. He nods, sometimes he sets his own hand beside it, and
## he smiles at the child before he goes back to his work.

## His hand is down on `where` (in world space).
signal touched(where: Vector3)

const B := BodyMesh.Bone
const Work := preload("res://scripts/world/work_poses.gd")
const PACE := 0.9 # metres a second
const DEEP := 0.25 # metres his knees give
const LOOKS := 2.3 # seconds, when he only looks
const REACHES := 3.7

var who: Wanderer

var _spot := Vector3.ZERO
var _facing := 0.0
var _sight := Vector3.ZERO
var _where := Vector3.INF
var _home := Vector3.ZERO
var _there := false
var _goes := false # back again
var _t := 0.0
var _down := false


## Comes to `spot` (in his own room's space) and turns to `facing`, to look at
## `sight`; with a place for his hand, both in world space, or INF.
func come(person: Wanderer, spot: Vector3, facing: float, sight: Vector3, where := Vector3.INF) -> void:
	stop()
	who = person
	who.routine = self
	_spot = spot
	_facing = facing
	_sight = sight
	_where = where
	_home = who.position
	_there = false
	_goes = false
	_t = 0.0
	_down = false


func is_on() -> bool:
	return who != null


func is_there() -> bool:
	return who != null and _there and not _goes


## At any point: he strolls about as he always does.
func stop() -> void:
	if who == null:
		return
	if is_instance_valid(who):
		who.routine = null
		var model := who.model as CharacterModel
		model.look_at_point(null)
		model.set_expression("smile")
	who = null


## Moves him, in place of his usual pottering (see Wanderer).
func step(delta: float) -> bool:
	var model := who.model as CharacterModel
	var calm: bool = Settings.get_value("reduced_motion")
	if not _there or _goes:
		var to := (_home if _goes else _spot) - who.position
		to.y = 0.0
		if to.length() > 0.05:
			who.position += to.limit_length(PACE * delta)
			who.rotation.y = lerp_angle(who.rotation.y, atan2(-to.x, -to.z), minf(delta * 5.0, 1.0))
			if not _goes and to.length() < 1.2:
				model.look_at_point(_sight)
				model.set_expression("delighted")
			else:
				model.look_at_point(null)
			model.animate(delta, PACE, calm)
			return true
		if _goes:
			stop()
			return true
		_there = true
	_t += delta
	var reaches := _where != Vector3.INF
	var long := REACHES if reaches else LOOKS
	who.rotation.y = lerp_angle(who.rotation.y, _facing, minf(delta * 6.0, 1.0))
	var child := get_tree().get_first_node_in_group("player") as Player
	if _t > long - 0.3 and child:
		model.look_at_point(child.global_position + Vector3.UP * child.model.eye_height())
		model.set_expression("joy")
	else:
		model.look_at_point(_sight)
		model.set_expression("joy" if reaches and _t > 0.9 else "delighted")
	model.animate(delta, 0.0, calm)
	if reaches:
		var over := smoothstep(0.9, 1.7, _t) * (1.0 - smoothstep(2.3, 3.1, _t))
		if over > 0.0:
			_bend_down(model, over)
		if not _down and _t > 1.75:
			_down = true
			touched.emit(_where)
	# He nods, once or twice.
	if _t > long and _t < long + 1.3:
		_tip(model, B.HEAD, -0.24 * maxf(0.0, sin((_t - long) * 7.0)) * smoothstep(long, long + 0.2, _t))
	if _t > long + 1.6:
		_goes = true
		model.set_expression("smile")
	return true


## He is tall and the table is low. His knees give, his back bends, and he
## keeps his chin up to see what he is doing.
func _bend_down(model: CharacterModel, over: float) -> void:
	var sk := model._skeleton
	var leg := sk.get_bone_rest(B.L_SHIN).origin.length() + sk.get_bone_rest(B.L_FOOT).origin.length()
	var down := DEEP / model._height * over
	var knee := acos(clampf(1.0 - down / leg, 0.0, 1.0))
	for thigh: int in [B.L_THIGH, B.R_THIGH]:
		model._pose(thigh, Vector3(knee, 0, 0))
		model._pose(thigh + 1, Vector3(-2.0 * knee, 0, 0))
		model._pose(thigh + 2, Vector3(knee, 0, 0))
	sk.set_bone_pose_position(B.HIPS, sk.get_bone_pose_position(B.HIPS) + Vector3.DOWN * down)
	Work.lean(model, 0.72 * over)
	_tip(model, B.NECK, 0.45 * over)
	Work.reach(model, true, who.to_local(_where) + Vector3.UP * 0.04, over)


func _tip(model: CharacterModel, bone: int, angle: float) -> void:
	model._skeleton.set_bone_pose_rotation(bone, model._skeleton.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, angle))
