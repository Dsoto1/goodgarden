extends Node
## InteractionService: finds the interactable the child is closest to and
## facing, and routes keyboard, gamepad, mouse and touch to the same call.

signal focus_changed(target: Interactable)
signal interacted(target: Interactable)

var focused: Interactable
var _all: Array[Interactable] = []


func register(target: Interactable) -> void:
	if not _all.has(target):
		_all.append(target)


func unregister(target: Interactable) -> void:
	_all.erase(target)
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


## Called by the player each physics frame while exploring.
func update_focus(from: Vector3, facing: Vector3) -> void:
	_nearby_tick += 1
	if _nearby_tick % 12 == 0:
		_update_nearby(from)
		if is_instance_valid(focused):
			focused.set_highlighted(true) # stops glowing once done today
	var best: Interactable = null
	var best_score := INF
	for target in _all:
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
		# What is still to do comes before a job already finished today.
		var score := dist + facing_penalty + (1.0 if target.finished_today() else 0.0)
		# A second animal can wander right underfoot between the pat
		# and the invitation. Keep the invitation while facing it close
		# up. Explicit taps on other animals bypass focus as usual.
		if target.icon == "come_home" and dist <= 1.0 and facing_penalty <= 0.3:
			score -= 1.0
		if score < best_score:
			best_score = score
			best = target
	_set_focus(best)


## Small fingers and trackpads rarely land on the thing itself. A tap on the
## ground counts as a tap on something usable when it lands close to it on
## screen (within TAP_SLACK of the screen's height) and on the ground (within
## TAP_GROUND metres). Doors are left out, so walking past a house never
## takes the child inside by surprise.
const TAP_SLACK := 0.075
const TAP_GROUND := 1.6

func near_tap(camera: Camera3D, screen_pos: Vector2, ground: Vector3, from := Vector3.INF) -> Interactable:
	if camera == null:
		return null
	var slack := TAP_SLACK * camera.get_viewport().get_visible_rect().size.y
	var best: Interactable = null
	var best_px := slack
	for target in _all:
		var flat := target.global_position - ground
		flat.y = 0.0
		if flat.length() > TAP_GROUND + target.reach * 0.25:
			continue
		# Already standing beside it: a tap on the grass means "walk on".
		if from != Vector3.INF:
			var here := target.global_position - from
			here.y = 0.0
			if here.length() <= target.reach + 0.5:
				continue
		var top := target.global_position + Vector3.UP * target.tap_height()
		if camera.is_position_behind(target.global_position) or camera.is_position_behind(top):
			continue
		# Distance on screen to the thing, from its foot to its marker.
		var px := Geometry2D.get_closest_point_to_segment(screen_pos, camera.unproject_position(target.global_position), camera.unproject_position(top)).distance_to(screen_pos)
		# Something already done today needs a closer tap than something new:
		# a flower for one friend at the picnic must not sit the child down again.
		if px < best_px and target.done_today():
			px *= 2.0
		if px >= best_px or not target.is_available() or target.is_door():
			continue
		best_px = px
		best = target
	return best


func clear_focus() -> void:
	_set_focus(null)
	_mark_nearby([])


## The closest few things on offer within NEARBY_METRES glow softly.
func _update_nearby(from: Vector3) -> void:
	var close: Array = []
	for target in _all:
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
	if not GameState.is_exploring():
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
