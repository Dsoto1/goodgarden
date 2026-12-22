class_name Player
extends CharacterBody3D
## The child's avatar. Moves with keys/stick relative to the camera, or walks
## to wherever the child taps/clicks. Tapping a thing walks over and uses it.
## No jumping, running or stamina: calm, forgiving movement.

const SPEED := 3.4
const ACCEL := 14.0
const STEERING_ACCEL := 24.0
const ARRIVE_DISTANCE := 0.25
## Distance between footstep sounds, in metres.
const STRIDE := 0.85
const SnowPrints := preload("res://scripts/world/snow_prints.gd")

var model: CharacterModel
var camera: Camera3D
var _walk_target: Variant = null # Vector3 or null: the current waypoint
var _path: PackedVector3Array = [] # remaining waypoints after the current one
var _pending_use: Interactable
var _pointer_held := false
var _press_at := Vector2.ZERO
var _steering := false
var on_parade := false
var finished_parade := false
var _stick := Vector2.ZERO
var _pad := preload("res://scripts/world/walking_pad.gd").new()
var _stuck_time := 0.0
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


## Walks around obstacles using the world's navigation mesh when it's ready,
## otherwise straight toward the point.
func walk_to(point: Vector3, use: Interactable = null) -> void:
	on_parade = false
	_path = _navigation_path(point)
	if _path.is_empty():
		_path = PackedVector3Array([point])
	_walk_target = _next_waypoint()
	_pending_use = use
	_stuck_time = 0.0
	_passing.clear()
	_sidesteps = 0
	_no_spot()
	if use == null:
		_spots.reverse()
		_spots[0].show_at(point)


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
		set_process_input(true)
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _pointer_held:
		return
	if event is InputEventMouseMotion:
		var shift: Vector2 = event.position - _press_at
		if not _steering and shift.length() >= 24.0:
			on_parade = false
			_steering = true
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
		_release_pointer()
		if tap and GameState.is_exploring():
			_pointer_at(_press_at, true)
		get_viewport().set_input_as_handled()


func _release_pointer() -> void:
	_stick = Vector2.ZERO
	_steering = false
	_pointer_held = false
	_pad.hide()
	set_process_input(false)


func _notification(what: int) -> void:
	if _pointer_held and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT]:
		_release_pointer()


## Taps on things walk over and use them; taps or drags on ground walk there.
func _pointer_at(screen_pos: Vector2, is_press: bool) -> void:
	if camera == null:
		return
	var from := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	if is_press:
		var parade := get_tree().get_first_node_in_group("leading_parade")
		if parade and parade.tap_picture(from, direction):
			return
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 200.0)
	# Dragging steers on the ground. A tap can also use an object, but an
	# unavailable one (a read letter, for example) must not swallow the tap.
	query.collide_with_areas = is_press
	query.collision_mask = MeshKit.LAYER_GROUND | MeshKit.LAYER_INTERACTABLE
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	var skipped: Array[RID] = []
	while not hit.is_empty() and hit.collider is Interactable and not hit.collider.is_available():
		skipped.append(hit.rid)
		query.exclude = skipped
		hit = space.intersect_ray(query)
	if hit.is_empty():
		return
	var target: Interactable = hit.collider as Interactable
	if target == null and is_press:
		target = Interaction.near_tap(camera, screen_pos, hit.position, global_position)
	if target:
		var dist := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		if dist <= target.reach:
			stop()
			Interaction.interact(target)
		else:
			walk_to(target.approach_point(global_position), target)
		_pointer_held = false
	else:
		walk_to(hit.position)


func _physics_process(delta: float) -> void:
	var desired := Vector3.ZERO
	if GameState.is_exploring():
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if _steering:
			input = _stick
		if input.length() > 0.1:
			on_parade = false
			_walk_target = null
			_pending_use = null
			_no_spot()
			var yaw := camera.global_rotation.y if camera else 0.0
			desired = Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw) * SPEED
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
	# Glide along what the child is touching. The engine alone stops her dead
	# when she heads almost straight at a post, and now and then at a corner.
	var along := horizontal
	for wall in _walls:
		if along.dot(wall) < 0.0:
			along = along.slide(wall) + wall * 0.02 # a hair off it, or it still counts as a bump
	velocity = Vector3(along.x, velocity.y - 20.0 * delta, along.z)
	move_and_slide()
	_feel()
	if is_on_floor():
		velocity.y = 0.0
		_footsteps(get_real_velocity().length() * delta)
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
	model.animate(delta, Vector3(velocity.x, 0, velocity.z).length(), Settings.get_value("reduced_motion"))
	if _greeting >= 0.0:
		_greeting += delta
		if _greeting > 2.07 or _giving > 0 or not GameState.is_exploring() or Settings.get_value("reduced_motion"):
			_greeting = -1.0
		elif _greeting > 0.44:
			preload("res://scripts/world/work_poses.gd").wave(model, _greeting - 0.44)
	if GameState.is_exploring() and not on_parade:
		Interaction.update_focus(global_position, facing())
	elif Interaction.focused:
		Interaction.clear_focus()


func _navigation_path(point: Vector3) -> PackedVector3Array:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()
	# A gate may sit on a slope outside the baked road link. A short
	# retreat down the verge must never start with a walk into the fence.
	var wish := point - global_position
	wish.y = 0
	if wish.length_squared() < 36.0:
		for gate: StaticBody3D in get_tree().get_nodes_in_group("road_gates"):
			if gate.collision_layer == 0 or gate.global_position.distance_squared_to(global_position) > 15.0:
				continue
			var outward: Vector3 = gate.get_meta("outward")
			if wish.dot(outward) < -0.15 and (global_position - gate.global_position).dot(outward) <= 0:
				var start := global_position + Vector3.UP * 0.5
				var ray := PhysicsRayQueryParameters3D.create(start, start + wish, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE)
				if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					return PackedVector3Array([point])
				# At the end of a rail a tap can land beyond the verge.
				# Step back into the lane instead of following the fence.
				var lane := gate.global_position - outward * 2.5
				lane.y = global_position.y
				ray.to = lane + Vector3.UP * 0.5
				if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					return PackedVector3Array([lane])
	var path := NavigationServer3D.map_get_path(map, global_position, point, true)
	if path.size() > 0:
		path.remove_at(0) # our own position
		_trim_road_detour(path, point)
		# Finish exactly at the requested point (e.g. in front of a shelf) when it is reachable.
		if path.size() > 0 and path[path.size() - 1].distance_to(point) < 0.6:
			path[path.size() - 1] = point
	return path


## At the seam between the road and valley meshes the path can double
## back to enter a link beyond a closed gate. Join the crossing in place,
## only when the walking capsule has a clear route on this stretch of road.
func _trim_road_detour(path: PackedVector3Array, point: Vector3) -> void:
	if path.size() < 2:
		return
	var back := path[0] - global_position
	var wish := point - global_position
	back.y = 0.0
	wish.y = 0.0
	if back.dot(wish) >= 0.0:
		return
	for node in get_tree().get_nodes_in_group("road_crossings"):
		var link := node as NavigationLink3D
		var a := link.get_global_start_position()
		var b := link.get_global_end_position()
		var near := Geometry3D.get_closest_point_to_segment(global_position, a, b)
		if near.distance_to(global_position) > Roads.VERGE:
			continue
		if wish.length() <= a.distance_to(b) and not test_move(global_transform, wish):
			path.clear()
			path.append(point)
			return
		# A distant destination still needs the rest of its route.
		var exit_point := a if wish.dot(a - b) > 0 else b
		for i in mini(path.size(), 5):
			var across := path[i] - global_position
			across.y = 0.0
			if path[i].distance_to(exit_point) < 0.9 and across.dot(wish) > 0 and not test_move(global_transform, across):
				for j in i:
					path.remove_at(0)
				return


func _next_waypoint() -> Vector3:
	_passing.clear()
	var p := _path[0]
	_path.remove_at(0)
	return Vector3(p.x, global_position.y, p.z)


func _arrive() -> void:
	finished_parade = on_parade
	var use := _pending_use
	# A new tap can begin just as the previous walk finishes.
	stop(false)
	if use and use.is_available():
		var to := use.global_position - global_position
		rotation.y = atan2(-to.x, -to.z)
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


## Tap-to-walk into a wall should not leave the avatar pushing forever.
func _check_stuck(delta: float, desired: Vector3) -> void:
	if _walk_target == null or desired.length() < 0.1:
		_stuck_time = 0.0
		return
	if get_real_velocity().length() < SPEED * 0.15:
		_stuck_time += delta
		if _stuck_time > 0.6:
			if _pending_use and global_position.distance_to(_pending_use.global_position) <= _pending_use.reach + 0.6:
				_arrive()
			else:
				stop()
	else:
		_stuck_time = 0.0


func save_state() -> Dictionary:
	return {"position": [global_position.x, global_position.y, global_position.z], "facing": rotation.y}


## Soft footsteps that match the ground: wooden floors at home, stone in the
## Chapel and the village square, grass everywhere else.
func _footsteps(moved: float) -> void:
	_stride += moved
	if _stride < STRIDE:
		return
	_stride = 0.0
	AudioService.play("foot_" + surface())
	if Days.snow() < 0.5 or Settings.get_value("reduced_motion"):
		return
	var world := get_parent() as World
	if world and world.mood == "outdoor":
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
