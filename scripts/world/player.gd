class_name Player
extends CharacterBody3D
## The child's avatar. Moves with keys/stick relative to the camera, or walks
## to wherever the child taps/clicks. Tapping a thing walks over and uses it.
## No jumping, running or stamina: calm, forgiving movement.

const SPEED := 3.4
const ACCEL := 14.0
const STEERING_ACCEL := 24.0
const ARRIVE_DISTANCE := 0.25
## Over a fence or a table one sees the ground behind it: a tap there means that
## ground, up to this far behind. A tap on a wall or a tree means the tree.
const SEE_PAST := 2.5
const TOUCHED := MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF | MeshKit.LAYER_FRONT | MeshKit.LAYER_LEAVES | MeshKit.LAYER_CHARACTER # what a finger can mean by its side
## Distance between footstep sounds, in metres.
const STRIDE := 0.85
const SnowPrints := preload("res://scripts/world/snow_prints.gd")

var model: CharacterModel
var camera: Camera3D
var floor_piano: FloorPiano
var _walk_target: Variant = null # Vector3 or null: the current waypoint
var _path: PackedVector3Array = [] # remaining waypoints after the current one
## What the child is on the way to. It stays lit until then.
var _pending_use: Interactable:
	set(value):
		if is_instance_valid(_pending_use) and _pending_use != value:
			_pending_use.answer(false)
		_pending_use = value
		if value:
			Interaction.clear_focus()
			value.answer(true)
var _under: Interactable # what the finger is on now, lit from the moment it lands
var _use_at := Vector3.ZERO # where that was when the child set out
var _chases := 0
var _pointer_held := false
var _press_at := Vector2.ZERO
var _steering := false
var on_parade := false
var finished_parade := false
var _stick := Vector2.ZERO
var _push := Vector2.ZERO # the finger or the keys, when they last chose a way
var _push_view := 0.0 # and how the view stood then
const NEW_PUSH := 0.6 # radians: a push that turns further chooses a new way
var _pad := preload("res://scripts/world/walking_pad.gd").new()
var _stuck_time := 0.0 # standing still although on the way
var _slow_time := 0.0 # since the last look at how far the child has come
var _slow_from := Vector3.ZERO
var _detours := 0 # ways found round something on this walk
var _walls: PackedVector3Array = [] # which way each wall, post or person the child touches is facing
var _passing: Array[Node] = [] # who stands in the way and is being walked round now
var _way := Vector3.ZERO # to which side
var _sidesteps := 0 # taken on this walk
var _spots: Array[TapLight] = [] # where the child is going; the newest first
var _stride := 0.0
var _prints := SnowPrints.new()
var _giving := 0.0
var _greeting := -1.0
var _settling: Tween
var _seat_offset := Vector3.ZERO
var _seat_turn := 0.0
var _surface := 0.0
var _ground := false
var _rest := 0.0


## Turn, back onto the seat, then lower onto it. Only the visible model
## moves, in local space, so the walking body stays on navigable ground.
func settle_at(seat: Vector3, facing_y: float, ground: bool) -> void:
	_end_rest()
	_greeting = -1.0
	_ground = ground
	_seat_offset = to_local(seat)
	_surface = 0.0 if ground else clampf(_seat_offset.y, 0.28, 0.54)
	_seat_offset.y -= _surface
	_seat_turn = wrapf(facing_y - global_rotation.y, -PI, PI)
	if Settings.get_value("reduced_motion"):
		_sit(1.0)
	else:
		_settling = create_tween()
		_settling.tween_method(_sit, 0.0, 1.0, 0.74)


func is_sitting() -> bool:
	return _rest > 0.0


func rise() -> void:
	if _settling:
		_settling.kill()
	if Settings.get_value("reduced_motion") or _rest < 0.05:
		_end_rest()
	else:
		_settling = create_tween()
		_settling.tween_method(_sit, _rest, 0.0, 0.58 * _rest)


func _sit(t: float) -> void:
	_rest = t
	model.rotation.y = _seat_turn * smoothstep(0.0, 0.55, t)
	model.position = _seat_offset * smoothstep(0.08, 0.87, t)
	model.seat_pose(_surface, _ground, smoothstep(0.28, 1.0, t))


func _end_rest() -> void:
	if _settling:
		_settling.kill()
		_settling = null
	if _rest > 0.0:
		_sit(0.0)


## What the arms do besides walking: a ball coming (PlaygroundBall). Asked
## after every step, and gone by itself when whoever set it lets go.
var in_hand := Callable()


func wave_back() -> void:
	if _greeting < 0.0 and _giving <= 0.0:
		_greeting = 0.0


func _ready() -> void:
	add_to_group("player")
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(_pad)
	_pad.hide()
	set_process_input(false)
	collision_layer = MeshKit.LAYER_PLAYER
	collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_CHARACTER | MeshKit.LAYER_INVISIBLE
	wall_min_slide_angle = 0.0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	# A little narrower than the navigation mesh's agent (0.25 m), so any gap
	# the path-finder lets the child through, the body really fits.
	capsule.radius = 0.22
	capsule.height = 1.1
	shape.shape = capsule
	shape.position.y = 0.56
	add_child(shape)
	model = CharacterModel.new().build(current_look())
	add_child(model)
	(model as CharacterModel).hold_flowers(Gifts.count())
	_make_spots()
	add_child(_prints)
	GameState.mode_changed.connect(func(_m: GameState.Mode) -> void:
		if on_parade and _m == GameState.Mode.MENU:
			_release_pointer()
			velocity = Vector3.ZERO
		elif not GameState.is_exploring():
			stop())


static func current_look() -> Dictionary:
	const Profile := preload("res://scripts/child_profile.gd")
	return Profile.look(Profile.read())


## Puts on the chosen clothes at once.
func refresh_look() -> void:
	var old := model
	model = CharacterModel.new().build(current_look())
	add_child(model)
	model.transform = old.transform
	old.queue_free()
	(model as CharacterModel).hold_flowers(Gifts.count())


func facing() -> Vector3:
	return -global_transform.basis.z


## A tap from close by may arrive while the child is facing away. Turn to
## their friend, offer the flowers, then leave them free to walk on.
func give_flowers_to(friend: CharacterModel) -> void:
	stop()
	var to := friend.global_position - global_position
	rotation.y = atan2(-to.x, -to.z)
	_giving = 1.0
	model.look_at_point(friend.global_position + Vector3.UP * friend.eye_height())
	model.set_expression("joy")
	friend.receive_from(model)


func _finish_giving() -> void:
	_giving = 0.0
	model.gesture(0.0)
	model.look_at_point(null)
	model.set_expression("smile")


## These are the village lanes, already checked for clearance. A new
## destination, steering or leaving the world hands control straight back.
func lead_parade(lanes: PackedVector3Array) -> void:
	stop()
	finished_parade = false
	on_parade = true
	_path = lanes
	_walk_target = _next_waypoint()


func stop(cancel_pointer := true) -> void:
	on_parade = false
	if GameState.is_exploring():
		_end_rest()
	if _giving > 0.0:
		_finish_giving()
	_walk_target = null
	_path.clear()
	_pending_use = null
	if cancel_pointer:
		_release_pointer()
	_no_spot()
	velocity = Vector3.ZERO


func approaching() -> bool:
	return is_instance_valid(_pending_use)


## Walks around obstacles using the world's navigation mesh when it's ready,
## otherwise straight toward the point. A light shows where the child is going,
## or as near as there is room to stand.
func walk_to(point: Vector3, use: Interactable = null) -> void:
	on_parade = false
	_path = _navigation_path(point, use == null)
	if _path.is_empty():
		_path = PackedVector3Array([point])
	var end := _path[_path.size() - 1]
	var length := _level(_path[0] - global_position).length() + _way_length(_path)
	_walk_target = _next_waypoint()
	_pending_use = use
	_stuck_time = 0.0
	_slow_time = 0.0
	_slow_from = global_position
	_detours = 0
	_chases = 0
	_passing.clear()
	_sidesteps = 0
	_no_spot()
	_spots.reverse()
	_spots[0].show_at(point if _level(end - point).length() < 0.6 else _foot_of(end + Vector3.UP * 0.5))
	if use:
		_use_at = use.global_position
		if use.get_parent() is Wanderer: # it looks up, and waits for the child
			(use.get_parent() as Wanderer).pause_for(length / SPEED + 1.5)


## Join a known lane at its first point using ordinary tap navigation.
## A new tap, steering or stopping cancels the remaining steps as usual.
func walk_along(lane: PackedVector3Array) -> void:
	if lane.is_empty():
		return
	walk_to(lane[0])
	_path.append_array(lane.slice(1))


## Two lights take turns: one melts away while the next comes up.
func _make_spots() -> void:
	for k in 2:
		_spots.append(TapLight.new())
		add_child(_spots[k])


func _no_spot() -> void:
	for spot in _spots:
		spot.melt()


func teleport(point: Vector3, facing_y: float) -> void:
	stop()
	_prints.clear_trail()
	global_position = point
	rotation.y = facing_y
	velocity = Vector3.ZERO
	_walls.clear()


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.is_exploring():
		return
	if event.is_action_pressed("interact"):
		Interaction.interact_focused()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# Only start on the world, never on a button. Wait for release so a
		# finger starting over a person can steer without starting a chat.
		_pointer_held = true
		_press_at = event.position
		_touch(_thing_at(_press_at))
		set_process_input(true)
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _pointer_held:
		return
	if event is InputEventMouseMotion:
		var shift: Vector2 = event.position - _press_at
		# A little finger wobble during the village tour is still a tap.
		if not _steering and shift.length() >= (64.0 if on_parade else 24.0):
			on_parade = false
			_steering = true
			_touch(null)
			_walk_target = null
			_path.clear()
			_pending_use = null
			_no_spot()
		if _steering:
			_stick = shift.limit_length(64.0) / 64.0
			_pad.steer(_press_at, _stick)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var tap: bool = not _steering and not event.canceled
		var meant: Interactable = _under if is_instance_valid(_under) else null
		_under = null # it stays lit if the child goes there now
		_release_pointer()
		if tap and GameState.is_exploring():
			_pointer_at(_press_at, meant)
		if is_instance_valid(meant) and meant != _pending_use:
			meant.answer(false)
		get_viewport().set_input_as_handled()


## Lights up what the finger lands on, before it is lifted again.
func _touch(target: Interactable) -> void:
	if is_instance_valid(_under) and _under != target and _under != _pending_use:
		_under.answer(false)
	_under = target
	if target:
		target.answer(true)


func _release_pointer() -> void:
	_touch(null)
	_stick = Vector2.ZERO
	_steering = false
	_pointer_held = false
	_pad.hide()
	set_process_input(false)


func _notification(what: int) -> void:
	if _pointer_held and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT]:
		_release_pointer()


## The thing a finger there means, null for the ground.
func _thing_at(screen_pos: Vector2) -> Interactable:
	if camera == null:
		return null
	var from := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var parade := get_tree().get_first_node_in_group("leading_parade")
	if parade:
		return parade.picture_at(from, direction)
	var ground := _ground_at(screen_pos)
	var target := Interaction.near_tap(camera, screen_pos, ground, global_position)
	return target if target else _spot_under(from, direction, ground)


func _ground_at(screen_pos: Vector2) -> Vector3:
	var from := camera.project_ray_origin(screen_pos)
	var ray := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(screen_pos) * 200.0, MeshKit.LAYER_GROUND)
	var hit: Vector3 = get_world_3d().direct_space_state.intersect_ray(ray).get("position", Vector3.INF)
	if global_position.y > .15 and absf(hit.y) < .001:
		return _check_road_surface(ray, hit)
	return hit


## On a hill a tap exactly on the seam between two triangles can miss
## both and hit the valley floor far below the road. Check a few mm to
## one side only on a hill-to-floor tap. Keep genuine downhill taps.
func _check_road_surface(ray: PhysicsRayQueryParameters3D, floor_hit: Vector3) -> Vector3:
	var shift := Vector3(.003, .002, .004)
	ray.from += shift
	ray.to += shift
	var surface: Vector3 = get_world_3d().direct_space_state.intersect_ray(ray).get("position", Vector3.INF)
	if surface.y > .01 and ray.from.distance_squared_to(surface) < ray.from.distance_squared_to(floor_hit):
		return surface
	return floor_hit


## A tap on a thing walks over and uses it. Any other tap walks there.
## `meant` is what lit up when the finger landed: it may have moved on since.
func _pointer_at(screen_pos: Vector2, meant: Interactable = null) -> void:
	if camera == null:
		return
	var from := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var parade := get_tree().get_first_node_in_group("leading_parade")
	if parade and (parade.touring or parade.tap_picture(from, direction)):
		return
	var target := meant if meant and Interaction.can_choose(meant) and meant.is_available() else _thing_at(screen_pos)
	if target:
		if _level(target.global_position - global_position).length() <= target.reach:
			stop()
			_turn_to(target)
			Interaction.interact(target)
		else:
			walk_to(target.approach_point(global_position), target)
		_pointer_held = false
		return
	var ground := _ground_at(screen_pos)
	var solid := Interaction.solid_beyond(camera, direction, global_position, TOUCHED)
	if not solid.is_empty() and from.distance_to(solid.position) < from.distance_to(ground):
		if _level(ground - solid.position).length() > (SEE_PAST if _low(solid) else 0.3):
			ground = _foot_of(solid.position)
	if ground != Vector3.INF:
		walk_to(ground)


## The ground round something to use, where the child would stand for it. A tap
## there means that thing too, except for a child who stands there already, and
## except for seats.
func _spot_under(from: Vector3, direction: Vector3, ground: Vector3) -> Interactable:
	var end := ground if ground != Vector3.INF else from + direction * 200.0
	var ray := PhysicsRayQueryParameters3D.create(from, end, MeshKit.LAYER_INTERACTABLE)
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	var skipped: Array[RID] = []
	while true:
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return null
		var target := hit.collider as Interactable
		if target and Interaction.can_choose(target) and not target.is_seat and target.is_available() and Interaction.in_view(camera, target, global_position):
			if target.is_door() or _level(target.global_position - global_position).length() > target.reach + 0.5:
				return target
		skipped.append(hit.rid)
		ray.exclude = skipped
	return null


## Not a wall, a tree or a person: no taller than a fence.
static func _low(hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject3D
	var holder := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as CollisionShape3D
	var box := holder.shape as BoxShape3D if holder else null
	return box != null and box.size.y * holder.global_basis.get_scale().y < 1.45


## A house, a tree or a friend, touched somewhere up its side: the ground
## before it. (The ground the finger points at lies behind it.)
func _foot_of(point: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(point, point + Vector3.DOWN * 30.0, MeshKit.LAYER_GROUND)
	return get_world_3d().direct_space_state.intersect_ray(ray).get("position", point)


func _turn_to(target: Node3D) -> void:
	var to := target.global_position - global_position
	if _level(to).length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)


## Where a push leads on the ground. Walking into the farm or down to the coast
## turns the view, and a finger that was simply held then meant the way back:
## out again, the view turned, in again, and so on. It goes on leading the same
## way until it points somewhere else.
func _pushed(input: Vector2) -> Vector3:
	if _push == Vector2.ZERO or absf(_push.angle_to(input)) > NEW_PUSH:
		_push = input
		var rig := camera.get_parent() as CameraRig if camera else null
		_push_view = deg_to_rad(rig.heading) if rig else (camera.global_rotation.y if camera else 0.0)
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, _push_view)


func _physics_process(delta: float) -> void:
	var desired := Vector3.ZERO
	if GameState.is_exploring():
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if _steering:
			input = _stick
		if input.length() <= 0.1:
			_push = Vector2.ZERO
		if input.length() > 0.1:
			on_parade = false
			_walk_target = null
			_pending_use = null
			_no_spot()
			desired = _pushed(input) * SPEED
		elif _pending_use and _pending_use.is_available() and global_position.distance_squared_to(_pending_use.global_position) <= _pending_use.reach * _pending_use.reach:
			# A table or chair can block the planned standing point. Use the
			# chosen object as soon as the child is within its normal reach.
			_arrive()
		elif _walk_target != null:
			var to: Vector3 = _walk_target - global_position
			to.y = 0.0
			if to.length() < ARRIVE_DISTANCE and not _path.is_empty():
				_walk_target = _next_waypoint()
			elif to.length() < ARRIVE_DISTANCE:
				_arrive()
			else:
				var slow := 1.0 if not _path.is_empty() else clampf(to.length() / 0.8, 0.35, 1.0)
				desired = to.normalized() * (2.45 if on_parade else SPEED) * slow
	var acceleration := ACCEL if on_parade or _walk_target != null else STEERING_ACCEL
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(desired, acceleration * delta)
	# Glide along what the child is touching. The engine alone stops them dead
	# when they head almost straight at a post, and now and then at a corner.
	var along := horizontal
	for wall in _walls:
		if along.dot(wall) < 0.0:
			along = along.slide(wall) + wall * 0.02 # a hair off it, or it still counts as a bump
	velocity = Vector3(along.x, velocity.y - 20.0 * delta, along.z)
	move_and_slide()
	var on_keys := floor_piano != null and floor_piano.step_at(global_position)
	_feel()
	if is_on_floor():
		velocity.y = 0.0
		_footsteps(get_real_velocity().length() * delta, on_keys)
	if horizontal.length() > 0.2:
		if _rest > 0.0:
			_end_rest()
		rotation.y = lerp_angle(rotation.y, atan2(-horizontal.x, -horizontal.z), minf(delta * 10.0, 1.0))
	if _giving > 0.0:
		_giving -= delta
		if _giving <= 0.0 or horizontal.length() > 0.2:
			_finish_giving()
		else:
			model.gesture(smoothstep(0.22, 0.7, _giving) * 0.6)
	_check_stuck(delta, desired)
	var speed := Vector2(velocity.x, velocity.z).length()
	var quiet := speed < .1 and desired.is_zero_approx() and _quiet_outdoors(on_keys)
	model.animate(delta, speed, Settings.get_value("reduced_motion"), quiet)
	if _greeting >= 0.0:
		_greeting += delta
		if _greeting > 2.07 or _giving > 0 or not GameState.is_exploring() or Settings.get_value("reduced_motion"):
			_greeting = -1.0
		elif _greeting > 0.44:
			preload("res://scripts/world/work_poses.gd").wave(model, _greeting - 0.44)
	if in_hand.is_valid():
		in_hand.call()
	if GameState.is_exploring() and not on_parade and not approaching():
		Interaction.update_focus(global_position, facing())
	elif Interaction.focused:
		Interaction.clear_focus()


## Leave the child's hands, attention and turn entirely to the activity.
func _quiet_outdoors(on_keys: bool) -> bool:
	if on_keys or not GameState.is_exploring() or _pointer_held or _walk_target != null or _pending_use:
		return false
	if on_parade or _rest > 0. or _greeting >= 0. or _giving > 0. or in_hand.is_valid():
		return false
	var world := get_parent() as World
	return world != null and world.mood == "outdoor" and not world.raining


## With `nearby`, a spot close to `point` is as good (see _this_side).
func _navigation_path(point: Vector3, nearby := false) -> PackedVector3Array:
	var world := get_parent() as World
	var map := world.walking_map(global_position) if world else get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()
	var path := NavigationServer3D.map_get_path(map, global_position, point, true)
	if nearby:
		path = _this_side(map, point, path)
	if path.size() > 0:
		path.remove_at(0) # our own position
		# Finish exactly at the requested point (e.g. in front of a shelf) when it is reachable.
		if path.size() > 0 and path[path.size() - 1].distance_to(point) < 0.6:
			path[path.size() - 1] = point
	return path


## A tap on a fence, a hedge or the water means "over there", not "right round
## to the far side of it". If the nearest standing room to such a tap is a long
## way off and other room close to it is not, that is where to go.
func _this_side(map: RID, point: Vector3, path: PackedVector3Array) -> PackedVector3Array:
	if path.size() < 2:
		return path
	var off := _level(path[path.size() - 1] - point).length()
	var least := _way_length(path)
	if off < 0.15 or least < _level(point - global_position).length() * 2.0 + 3.0:
		return path
	least /= 2.0
	for k in 12:
		var spot := NavigationServer3D.map_get_closest_point(map, point + Vector3(off + 1.5, 0, 0).rotated(Vector3.UP, TAU * k / 12))
		if _level(spot - point).length() > off + 2.5:
			continue
		var other := NavigationServer3D.map_get_path(map, global_position, spot, true)
		if other.size() > 1 and _way_length(other) < least:
			least = _way_length(other)
			path = other
	return path


func _way_length(path: PackedVector3Array) -> float:
	var length := 0.0
	for k in range(1, path.size()):
		length += _level(path[k] - path[k - 1]).length()
	return length


func _next_waypoint() -> Vector3:
	_passing.clear()
	var p := _path[0]
	_path.remove_at(0)
	return Vector3(p.x, global_position.y, p.z)


func _arrive() -> void:
	finished_parade = on_parade
	var use := _pending_use
	# It has gone on meanwhile (somebody on an errand, a hen after grain): follow.
	if use and _chases < 3 and use.is_available() and _level(use.global_position - _use_at).length() > 0.7 and _level(use.global_position - global_position).length() > use.reach:
		var again := _chases + 1
		walk_to(use.approach_point(global_position), use)
		_chases = again
		return
	# A new tap can begin just as the previous walk finishes.
	stop(false)
	if use and use.is_available():
		_turn_to(use)
		Interaction.interact(use)


## Notes what the body touches now.
func _feel() -> void:
	_walls.clear()
	for k in get_slide_collision_count():
		var hit := get_slide_collision(k)
		for i in hit.get_collision_count(): # the ground often comes first
			var n := hit.get_normal(i)
			if absf(n.y) > 0.7:
				continue
			_walls.append(_level(n).normalized())
			var body := hit.get_collider(i) as StaticBody3D
			if body and body.collision_layer & MeshKit.LAYER_CHARACTER and _walk_target != null and body not in _passing:
				_step_round(body)
	# Now and then the engine holds a body fast to the very ground it is on.
	if _walls.is_empty() and velocity.length() > 0.3 and get_real_velocity().length() < 0.1:
		global_position.y += 0.02


## People aren't on the navigation map, as they move about, so one may stand
## right on the way. Go past them on the side that is nearer and free, and on
## round the same side when somebody stands next to them.
func _step_round(body: StaticBody3D) -> void:
	var path := _path.duplicate()
	if _passing.is_empty():
		path.insert(0, _walk_target)
	var size := ((body.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
	var room := Vector2(size.x, size.z).length() / 2.0 + 0.3
	var there := _level(body.global_position - global_position)
	while path.size() > 1 and _level(path[0] - body.global_position).length() < room:
		path.remove_at(0) # a corner of the way that they are standing on
	var ahead := _level(path[0] - global_position)
	# Already past them, or the walk ends right where they are.
	if there.dot(ahead) <= 0.0 or (ahead - there).length() < room or _sidesteps >= 10:
		return
	var on := ahead.normalized()
	var side := on.cross(Vector3.UP)
	if there.dot(side) > 0.0 if _passing.is_empty() else side.dot(_way) < 0.0:
		side = -side
	for way: Vector3 in [side, -side] if _passing.is_empty() else [side]:
		var step := there + way * room + on * ARRIVE_DISTANCE
		var from := global_position + Vector3.UP * 0.4
		var ray := PhysicsRayQueryParameters3D.create(from, from + step + way * 0.2, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			_path = path
			_walk_target = global_position + step
			_passing.append(body)
			_way = way
			_sidesteps += 1
			return


func _level(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## Something the walking map doesn't show is in the way when the child stands
## still, or has hardly come on in a second and a half. Look for a way round
## it, and come to rest when there is none.
func _check_stuck(delta: float, desired: Vector3) -> void:
	if desired.length() < 0.1:
		_stuck_time = 0.0
		_slow_time = 0.0
		return
	_stuck_time = _stuck_time + delta if get_real_velocity().length() < SPEED * 0.15 else 0.0
	if _walk_target == null: # steering
		if _stuck_time > 0.8:
			_stuck_time = 0.0
			_step_free()
		return
	_slow_time += delta
	if _slow_time > 1.5:
		var on := _level(global_position - _slow_from).length()
		_slow_time = 0.0
		_slow_from = global_position
		if on < 0.5:
			_stuck_time = 1.0
	if _stuck_time < 0.4:
		return
	_stuck_time = 0.0
	if _pending_use and global_position.distance_to(_pending_use.global_position) <= _pending_use.reach + 0.6:
		_arrive()
		return
	_step_free()
	var path := _path.duplicate()
	path.insert(0, _walk_target)
	var way := WayRound.find(self, path, _pending_use) if _detours < 4 and not on_parade else PackedVector3Array()
	if way.is_empty():
		stop()
		return
	# There's no way on when it ends somewhere else. Then this was the last try.
	_detours = _detours + 1 if way[way.size() - 1].is_equal_approx(path[path.size() - 1]) else 4
	_path = way
	_walk_target = _next_waypoint()


## Out of something solid that has come up round the child (a snowman, a stall
## on a new morning). Leaves a child who only leans on a wall where they are.
func _step_free() -> void:
	var world := get_parent() as World
	if world:
		global_position = world.open_spot(global_position)


func save_state() -> Dictionary:
	return {"position": [global_position.x, global_position.y, global_position.z], "facing": rotation.y}


## Soft footsteps that match the ground: wooden floors at home, stone in the
## Chapel and the village square, grass everywhere else.
func _footsteps(moved: float, on_keys: bool) -> void:
	_stride += moved
	if _stride < STRIDE:
		return
	_stride = 0.0
	if not on_keys:
		AudioService.play("foot_" + surface())
	if on_keys or Settings.get_value("reduced_motion"):
		return
	var world := get_parent() as World
	if world and world.mood == "outdoor" and _prints.soft_ground(global_position):
		_prints.step(global_position, get_real_velocity(), get_floor_normal())


func surface() -> String:
	var world := get_parent() as World
	if world and world.mood == "home":
		return "wood"
	if (world and world.mood == "chapel") or Discovery.current == "village":
		return "stone"
	return "grass"


## Where the child is walking to (the final stop), or null when standing or
## steering with keys.
func walk_goal() -> Variant:
	if _walk_target == null:
		return null
	return _path[_path.size() - 1] if not _path.is_empty() else _walk_target
