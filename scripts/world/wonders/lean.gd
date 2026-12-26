extends Node
## While the child plays with something small, the view leans in over it. It
## comes back by itself: at once when the child walks on or opens something,
## and a while after the last touch.

const STEP := 0.45 # metres a child may shift without meaning to go

var _frame := {}
var _stood := Vector3.ZERO
var _left := 0.0


func _init() -> void:
	name = "Lean"
	set_process(false)


## Looks at `point` (world space) from `distance` metres, `pitch` degrees down,
## until `seconds` from now. `more` may hold a yaw or an fov for the rig.
func over(point: Vector3, pitch: float, distance: float, seconds: float, more := {}) -> void:
	var child := get_tree().get_first_node_in_group("player") as Player
	if child == null or child.walk_goal() != null or not GameState.is_exploring():
		return
	var fresh := _frame.is_empty()
	_stood = child.global_position
	_left = seconds
	# The rig holds this very dictionary, so a later touch moves the view on.
	_frame.merge(more, true)
	_frame.merge({"leans": true, "pitch": pitch, "distance": distance, "height": 0.0, "beyond": point - _stood}, true)
	if fresh:
		get_tree().call_group("camera_rig", "push_zone", _frame)
		set_process(true)


## The game itself has moved the child a little: that isn't walking on.
func moved() -> void:
	var child := get_tree().get_first_node_in_group("player") as Player
	if child:
		_stood = child.global_position


## There is still something to see: not back yet.
func linger(seconds: float) -> void:
	_left = maxf(_left, seconds)


func is_over() -> bool:
	return not _frame.is_empty()


func let_go() -> void:
	set_process(false)
	if not _frame.is_empty():
		get_tree().call_group("camera_rig", "pop_zone", _frame)
		_frame = {}


func _process(delta: float) -> void:
	_left -= delta
	var child := get_tree().get_first_node_in_group("player") as Player
	if _left <= 0.0 or child == null or not GameState.is_exploring() or child.global_position.distance_to(_stood) > STEP:
		let_go()


func _exit_tree() -> void:
	let_go()
