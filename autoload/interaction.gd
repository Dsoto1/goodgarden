extends Node
## InteractionService: finds the interactable the child is closest to and
## facing, and routes keyboard, gamepad, mouse and touch to the same call.

signal focus_changed(target: Interactable)
signal interacted(target: Interactable)

signal play_changed

## While a game takes place in the world, only its own actions compete for
## attention. The village itself keeps moving. Nothing here goes in a save.
var _leave: Callable
var _choices: Array[Interactable] = []
var focused: Interactable
var _all: Array[Interactable] = []


func playing() -> bool:
	return _leave.is_valid()


func begin_play(leave: Callable, choices: Array[Interactable]) -> bool:
	if playing():
		return false
	_leave = leave
	_choices.assign(choices)
	_leave.get_object().tree_exiting.connect(end_play.bind(leave))
	_change_play()
	return true


func end_play(leave: Callable) -> void:
	if _leave != leave:
		return
	_leave.get_object().tree_exiting.disconnect(end_play.bind(leave))
	_leave = Callable()
	_choices.clear()
	_change_play()


func _change_play() -> void:
	clear_focus()
	_around.clear()
	_around_at = Vector3.INF
	play_changed.emit()


func leave_play() -> void:
	if playing() and GameState.is_exploring():
		_leave.call()


func can_choose(target: Interactable) -> bool:
	return not playing() or target in _choices


func register(target: Interactable) -> void:
	if not _all.has(target):
		_all.append(target)
		_around_at = Vector3.INF


func unregister(target: Interactable) -> void:
	_all.erase(target)
	_around.erase(target)
	_nearby.erase(target)
	if focused == target:
		_set_focus(null)


## How far away usable things glow, and how many at once.
const NEARBY_METRES := 7.0
const NEARBY_MAX := 6
## A little above every fence (they stop the child at up to 1.2 m).
const OVER_FENCES := Vector3(0, 1.4, 0)
var _nearby: Array[Interactable] = []
var _nearby_tick := 0
## The few of the valley's hundreds of things that may come into reach before
## the next look round, five times a second: neither the child nor a hen gets
## farther than STRIDE by then.
const STRIDE := 2.5
var _around: Array[Interactable] = []
var _around_at := Vector3.INF # where the child was for that look


## Called by the player each physics frame while exploring.
func update_focus(from: Vector3, facing: Vector3) -> void:
	_nearby_tick += 1
	if _nearby_tick % 12 == 0:
		_update_nearby(from)
		if is_instance_valid(focused):
			focused.set_highlighted(true) # stops glowing once done today
	elif from.distance_squared_to(_around_at) > 1.0:
		_look_round(from)
	var best: Interactable = null
	var best_score := INF
	for target in _around:
		# Distance first: it is cheap, and rules out nearly everything, so the
		# availability check (tree visibility, world-state conditions) only runs
		# for the few things in reach.
		var to := target.global_position - from
		to.y = 0.0
		var dist := to.length()
		if dist > target.reach or not target.is_available():
			continue
		# Prefer what the child faces, but never ignore something right beside them.
		var facing_penalty := 0.0
		if dist > 0.3 and facing.length() > 0.1:
			facing_penalty = (1.0 - facing.normalized().dot(to / dist)) * 0.8
		# What is still to do comes before a job already finished today, and
		# today's own job before another at the same stall.
		var score := dist + facing_penalty + (1.0 if target.finished_today() else 0.0) - (0.6 if target.is_next() else 0.0)
		# A second animal can wander right underfoot between the pat
		# and the invitation. Keep the invitation while facing it close
		# up. Explicit taps on other animals bypass focus as usual.
		if target.icon == "come_home" and dist <= 1.0 and facing_penalty <= 0.3:
			score -= 1.0
		if score < best_score:
			best_score = score
			best = target
	_set_focus(best)


## Small fingers and trackpads rarely land on the thing itself, and things
## stand close together. All lengths on the screen are parts of its height.
const FINGER := 0.025 # how far a tap strays from where it was meant to go
const TAP_LEAST := 0.07 # to a finger nothing is smaller than this
const TAP_SLACK := 0.075 # so far beside a thing still counts, with the ground there within TAP_GROUND of it
const TAP_FAR := 0.035 # and so far with the ground there somewhere else, as beside a friend's head
const TAP_BESIDE := 0.02 # and so far for a child who already stands by it
const TAP_GROUND := 1.6 # metres
const TAP_METRES := 45.0 # nothing farther off is worth a look
const SEAT_LEAST := 0.04 # a seat is its own size to a finger, and never less than this


## What a tap at `screen_pos` was most likely meant for, null for the ground.
## A finger that lands between a small thing and a big one, or on a hen before
## a sign, may mean either: the likelier one covers more of the finger for its
## size. What today's letter asks for is likelier than anything else, and
## something still to do than something done today; a thing close by than one
## far off, or one half hidden behind another.
## `ground` is the ground under the finger, `from` where the child stands.
## Doors need a tap on the door itself, so walking past a house never takes
## the child inside by surprise. So do seats: nobody is sat down on the way.
func near_tap(camera: Camera3D, screen_pos: Vector2, ground: Vector3, from := Vector3.INF) -> Interactable:
	if camera == null:
		return null
	var tall := camera.get_viewport().get_visible_rect().size.y
	var here := from if from != Vector3.INF else camera.global_position
	var likely := []
	for target in _choices if playing() else _all:
		var away := _flat(target.global_position - here)
		if away > TAP_METRES:
			continue
		var beside := from != Vector3.INF and away <= target.reach + 0.5
		var gap := INF
		var cover := 0.0
		for patch in target.patches(camera):
			var wide := _at_least(patch, TAP_LEAST * tall)
			var edge := wide if beside else patch
			if target.is_seat:
				edge = _at_least(patch, SEAT_LEAST * tall)
			gap = minf(gap, screen_pos.distance_to(screen_pos.clamp(edge.position, edge.end)))
			cover = maxf(cover, _covers(screen_pos.x, wide.position.x, wide.end.x, FINGER * tall) * _covers(screen_pos.y, wide.position.y, wide.end.y, FINGER * tall) / wide.get_area())
		var slack := TAP_FAR
		if target.is_door() or target.is_seat:
			slack = 0.0
		elif beside:
			slack = TAP_BESIDE # a tap on the grass means "walk on"
		elif _flat(target.global_position - ground) <= TAP_GROUND + target.reach * 0.25:
			slack = TAP_SLACK
		if target.leaves_room:
			slack = minf(slack, TAP_BESIDE)
		if gap > slack * tall or not target.is_available():
			continue
		if target.is_next():
			cover *= 3.0
		elif not target.is_offered() or target.is_seat:
			cover *= 0.3
		# After playing once, an untried hello can otherwise beat even
		# a finger right on Rosie or the sun. Keep the extra area small.
		if target.is_in_group("square_game") and screen_pos.distance_to(camera.unproject_position(target.middle())) < tall * .016:
			cover *= 10.0
		likely.append([cover / (1.0 + away * away / 144.0), target, gap == 0.0, camera.global_position.distance_to(target.middle())])
	for back: Array in likely:
		for front: Array in likely:
			if front[2] and front[3] < back[3] - 0.5:
				back[0] *= 0.5
	likely.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for pair: Array in likely:
		if in_view(camera, pair[1], from):
			return pair[1]
	return null


static func _at_least(patch: Rect2, across: float) -> Rect2:
	var more := (Vector2.ONE * across - patch.size).max(Vector2.ZERO) / 2.0
	return patch.grow_individual(more.x, more.y, more.x, more.y)


## How much of a finger aimed at `at` falls between `a` and `b` (the usual
## bell curve, near enough).
static func _covers(at: float, a: float, b: float, spread: float) -> float:
	return 1.0 / (1.0 + exp(1.7 * (at - b) / spread)) - 1.0 / (1.0 + exp(1.7 * (at - a) / spread))


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Whether one sees `target` from the camera, or a house or a wall hides it.
func in_view(camera: Camera3D, target: Interactable, from: Vector3) -> bool:
	for at: Vector3 in [target.middle(), target.marker_position()]:
		var hit := solid_beyond(camera, at - camera.global_position, from, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF | MeshKit.LAYER_FRONT)
		# A thing's own table or stall doesn't hide it.
		if hit.is_empty() or camera.global_position.distance_to(hit.position) > camera.global_position.distance_to(at) - 1.2:
			return true
	return false


## The first solid thing one sees along `look`, on `layers`. What stands right
## between the camera and the child doesn't count, as one sees through it
## (see_through.gdshaderinc), nor does the open front of a room.
func solid_beyond(camera: Camera3D, look: Vector3, from: Vector3, layers: int) -> Dictionary:
	var eye := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + look.normalized() * 200.0, layers)
	var space := camera.get_world_3d().direct_space_state
	var rig := camera.get_parent() as CameraRig
	var ahead := -camera.global_basis.z * Vector3(1, 0, 1)
	var skipped: Array[RID] = []
	while true:
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or from == Vector3.INF or (hit.position - from).dot(ahead.normalized()) > -0.5:
			return hit
		var sight := Geometry3D.get_closest_point_to_segment(hit.position, eye, from + Vector3.UP * 0.85)
		if not (rig and rig.indoors()) and sight.distance_to(hit.position) > 1.4:
			return hit
		skipped.append(hit.rid)
		ray.exclude = skipped
	return {}


func clear_focus() -> void:
	_set_focus(null)
	_mark_nearby([])


func _look_round(from: Vector3) -> void:
	_around_at = from
	_around.clear()
	for target in _choices if playing() else _all:
		var to := target.global_position - from
		var most := maxf(target.reach + STRIDE, NEARBY_METRES)
		if to.x * to.x + to.z * to.z <= most * most:
			_around.append(target)


## The closest few things on offer within NEARBY_METRES glow softly.
func _update_nearby(from: Vector3) -> void:
	_look_round(from)
	var close: Array = []
	for target in _around:
		var to := target.global_position - from
		to.y = 0.0
		var d := to.length_squared()
		if d <= NEARBY_METRES * NEARBY_METRES:
			close.append([d, target])
	close.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep: Array[Interactable] = []
	for pair: Array in close:
		if keep.size() >= NEARBY_MAX:
			break
		var t: Interactable = pair[1]
		# Benches are everywhere and need no pointing out.
		if t.from_afar and t.has_marker() and t.is_offered() and PromptIcons.for_prompt(t.prompt, t.icon) != "sit" and _in_sight(from, t):
			keep.append(t)
	_mark_nearby(keep)


## No wall between the child and the thing: whatever is inside the cottage
## stays unmarked while the child walks round the back of it. The look goes over
## the fences: animals in a pen and beds in the garden glow from outside too.
func _in_sight(from: Vector3, t: Interactable) -> bool:
	var space := t.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from + OVER_FENCES, t.global_position + OVER_FENCES)
	query.collision_mask = MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	# A thing's own table or stall doesn't count as a wall.
	return hit.is_empty() or Vector2(hit.position.x - t.global_position.x, hit.position.z - t.global_position.z).length() < 1.2


func _mark_nearby(keep: Array[Interactable]) -> void:
	for t in _nearby:
		if is_instance_valid(t) and t not in keep:
			t.set_nearby(false)
	for t in keep:
		t.set_nearby(true)
	_nearby = keep


## The things now glowing (for tests).
func nearby() -> Array[Interactable]:
	var out: Array[Interactable] = []
	for t in _nearby:
		if is_instance_valid(t):
			out.append(t)
	return out


func interact_focused() -> void:
	if focused and focused.is_available():
		interact(focused)


func interact(target: Interactable) -> void:
	if not GameState.is_exploring() or not can_choose(target):
		return
	interacted.emit(target)
	if not target.gift_name.is_empty() and Gifts.count() > 0:
		Gifts.give(target)
		return
	target.trigger()


func _set_focus(target: Interactable) -> void:
	if target == focused:
		return
	if is_instance_valid(focused):
		focused.set_highlighted(false)
	focused = target
	if focused:
		focused.set_highlighted(true)
	focus_changed.emit(focused)
