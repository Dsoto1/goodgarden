class_name WayRound
extends RefCounted
## A short way past something the walking map doesn't show: a neighbour with a
## basket, a chair pulled out, the corner of a crate. Feels out the ground
## round the child, a quarter of a metre at a time, with a body of the same
## size, until it finds a spot further along on the way.

const STEP := 0.25
const REACH := 14 # steps each way
const SIZE := 0.23 # a hair wider than the child, not to scrape along
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const SOLID := MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE | MeshKit.LAYER_CHARACTER

var _space: PhysicsDirectSpaceState3D
var _body := PhysicsShapeQueryParameters3D.new()
var _ground := PhysicsRayQueryParameters3D.new()
var _from := Vector3.ZERO
var _floor := {} # step -> the height of the ground there
var _came := {} # step -> the step before it


## The waypoints to follow instead of `path` (where the child was walking), or
## none when there is no way on. With `thing`, anywhere in its reach will do.
static func find(child: CharacterBody3D, path: PackedVector3Array, thing: Interactable = null) -> PackedVector3Array:
	return WayRound.new()._find(child, path, thing)


func _find(child: CharacterBody3D, path: PackedVector3Array, thing: Interactable) -> PackedVector3Array:
	_space = child.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = SIZE
	shape.height = 1.1
	_body.shape = shape
	_body.collision_mask = SOLID
	_ground.collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE
	_from = child.global_position
	# The way on from here, step by step, as far as this looks.
	var ahead: Array[Vector2i] = []
	var leg: Array[int] = [] # which waypoint each step leads to
	var at := _from
	for i in path.size():
		var to := path[i] - at
		to.y = 0.0
		var n := maxi(1, roundi(to.length() / STEP))
		for k in range(1, n + 1):
			var step := _step(at + to * k / n)
			if maxi(absi(step.x), absi(step.y)) > REACH:
				break
			ahead.append(step)
			leg.append(i)
		at = path[i]
		if ahead.is_empty() or leg[-1] != i or ahead[-1] != _step(at):
			break
	while not ahead.is_empty() and _taken(ahead[-1]):
		ahead.pop_back()
	_feel_out(ahead[-1] if not ahead.is_empty() else _step(path[path.size() - 1]))
	for k in range(ahead.size() - 1, 1, -1):
		if _came.has(ahead[k]):
			var out := _route(ahead[k])
			out.append_array(path.slice(leg[k]))
			return out
	# The way on is closed. Come as near as possible, or near enough to the thing.
	var goal := path[path.size() - 1]
	var best := Vector2i.ZERO
	var least := Vector2(goal.x - _from.x, goal.z - _from.z).length() - 0.3
	for step: Vector2i in _came:
		var p := _place(step)
		var d := Vector2(goal.x - p.x, goal.z - p.z).length()
		if thing and Vector2(thing.global_position.x - p.x, thing.global_position.z - p.z).length() <= thing.reach - 0.1:
			d -= 100.0
		if d < least:
			least = d
			best = step
	if best == Vector2i.ZERO:
		return PackedVector3Array()
	var near := _route(best)
	var last := _step(goal)
	if maxi(absi(last.x), absi(last.y)) > REACH:
		near.append(goal) # too far off to tell yet: look again from there
	return near


## Spreads out from the child, the likeliest way to `aim` first (A*), until it
## gets there or has been everywhere.
func _feel_out(aim: Vector2i) -> void:
	_floor[Vector2i.ZERO] = _from.y
	_came[Vector2i.ZERO] = Vector2i.ZERO
	var walked := {Vector2i.ZERO: 0.0}
	var next_up: Array[Array] = [[Vector2i.ZERO]] # by how long the whole way is, in half steps
	var done := {}
	var k := 0
	while k < next_up.size():
		if next_up[k].is_empty():
			k += 1
			continue
		var here: Vector2i = next_up[k].pop_back()
		if done.has(here):
			continue
		done[here] = true
		if here == aim:
			return
		for side: Vector2i in SIDES:
			var step := here + side
			if done.has(step) or maxi(absi(step.x), absi(step.y)) > REACH or is_nan(_stand(step, _floor[here])):
				continue
			var way: float = walked[here] + side.length()
			if way < float(walked.get(step, INF)):
				walked[step] = way
				_came[step] = here
				var row := maxi(k, int((way + (aim - step).length() - aim.length()) * 2.0))
				while next_up.size() <= row:
					next_up.append([])
				next_up[row].append(step)


## Whether something stands on `step`, somewhere ahead and perhaps higher up.
func _taken(step: Vector2i) -> bool:
	var p := _from + Vector3(step.x, 0, step.y) * STEP
	_ground.from = p + Vector3.UP * 3.0
	_ground.to = p + Vector3.DOWN * 3.0
	var hit := _space.intersect_ray(_ground)
	_body.transform.origin = hit.get("position", p) + Vector3.UP * 0.62
	return hit.is_empty() or not _space.intersect_shape(_body, 1).is_empty()


## The height of the ground at `step` if the child can stand there, coming
## from ground at `y`. NAN if not.
func _stand(step: Vector2i, y: float) -> float:
	if not _floor.has(step):
		var p := _from + Vector3(step.x * STEP, y - _from.y, step.y * STEP)
		_ground.from = p + Vector3.UP * 0.9
		_ground.to = p + Vector3.DOWN * 0.9
		var hit := _space.intersect_ray(_ground)
		var height := NAN
		if not hit.is_empty() and hit.normal.y > 0.7:
			_body.transform.origin = hit.position + Vector3.UP * 0.62
			if _space.intersect_shape(_body, 1).is_empty():
				height = hit.position.y
		_floor[step] = height
	return _floor[step] if absf(_floor[step] - y) < 0.3 else NAN


## The way to `step`, straight wherever nothing stands between.
func _route(step: Vector2i) -> PackedVector3Array:
	var steps: Array[Vector2i] = [step]
	while steps[-1] != Vector2i.ZERO:
		steps.append(_came[steps[-1]])
	steps.reverse()
	var out := PackedVector3Array()
	var k := 0
	while k < steps.size() - 1:
		var next := steps.size() - 1
		while next > k + 1 and not _clear(_place(steps[k]), _place(steps[next])):
			next -= 1
		out.append(_place(steps[next]))
		k = next
	return out


func _clear(a: Vector3, b: Vector3) -> bool:
	# The cast looks straight through whatever it touches to begin with, and
	# the child is leaning on something right now. So take the first bit alone.
	if a.is_equal_approx(_from):
		a = a.move_toward(b, 0.1)
	_body.transform.origin = a + Vector3.UP * 0.62
	_body.motion = b - a
	return _space.intersect_shape(_body, 1).is_empty() and _space.cast_motion(_body)[0] >= 1.0


func _step(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x - _from.x) / STEP), roundi((p.z - _from.z) / STEP))


func _place(step: Vector2i) -> Vector3:
	return Vector3(_from.x + step.x * STEP, _floor[step], _from.z + step.y * STEP)
