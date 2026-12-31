class_name CameraRig
extends Node3D
## Controlled, elevated three-quarter follow camera. The child never has to
## steer it: zones and modes reframe it gently (conversation, activity close-up,
## chapel, vistas). Reduced motion swaps glides for cuts.

## Over-the-shoulder three-quarter view that shows the horizon, as in the
## mockup's play screens, tilted down enough that the ground around the child
## (paths, people, the next thing to tap) is easy to see. Interiors push a
## higher framing (see Region zones).
const DEFAULT_FRAMING := {"pitch": 16.5, "distance": 8.35, "yaw": 0.0, "height": 1.85, "fov": 55.0}
## How far the view leans toward where the child is walking to.
const LOOK_AHEAD := 2.0

var parade_direction := Vector3.ZERO
var target: Node3D
var farm: Node3D
var camera: Camera3D
## What the see-through keeps in view (the child, or what is being framed).
var see_through_target := Vector3.ZERO
## Off while the map renders the valley from above.
static var see_through_on := true
## Which way the view looks once it has finished turning (degrees).
var heading := 0.0
var _zones: Array[Dictionary] = []
var _focus: Dictionary = {} # {"point": Vector3, "pitch", "distance", "yaw"}
var _look := Vector3.ZERO
var _params := DEFAULT_FRAMING.duplicate()
## How far along the arm the camera sits (1 = full length). It glides toward
## what the spring arm allows, gathering and losing speed smoothly: in
## briskly when a wall comes between, out more slowly, so clipping a corner
## is a small dip and not a jump there and back.
var _clear := 1.0
var _clear_speed := 0.0
const PULL_IN := 0.22 # seconds, roughly, to close in
const LET_OUT := 0.6 # seconds, roughly, to ease back out
## On a walk past a house the arm starts in this many seconds early, so the
## view doesn't sweep through the end of its roof.
const FORESIGHT := 0.5
## On the step of a door that stands behind its house, seen from the place's
## own side: a little closer and from a side with room (Visits.VIEWS). As the
## child walks away the view comes round, no further than they have walked.
const DOORSTEP := {"pitch": 20.0, "distance": 6.5, "height": 1.5}
const DOOR_NEAR := 2.0 # metres from the step: up to here the view stays put
const DOOR_FAR := 8.0 # and from here on it is the place's own
var _step := Vector3.INF
var _step_yaw := 0.0


func _ready() -> void:
	add_to_group("camera_rig")
	camera = Camera3D.new()
	camera.cull_mask &= ~Waysides.MAP_LAYER # the map's painted landmarks
	camera.fov = DEFAULT_FRAMING["fov"]
	# A near plane well away from the lens keeps depth precise far into the
	# scene. Tablets and browsers often have coarse depth buffers, and with a
	# near plane of 0.3 m, window glass, shutters and beams a few centimetres off
	# a wall flickered at village distances. The camera never frames anything
	# closer than about 3 m.
	camera.near = 0.8
	camera.far = 400.0
	add_child(camera)
	camera.make_current()


func push_zone(framing: Dictionary) -> void:
	_zones.append(framing)


func pop_zone(framing: Dictionary) -> void:
	_zones.erase(framing)


## In the cottage, the chapel or a room: seen steeply from above, walls lifted.
func indoors() -> bool:
	return not _zones.is_empty() and float(_zones.back().get("pitch", 0.0)) > 40.0


## A room, or a view that leans in over something small (wonders/lean.gd): soon
## drawn, which says nothing about how long the valley takes.
func soon_drawn() -> bool:
	return indoors() or not _zones.is_empty() and _zones.back().has("leans")


## Frames a point for conversation or activity. Cleared with release_focus().
func focus_on(point: Vector3, distance: float, pitch: float, yaw := 0.0, cutaway: Variant = null) -> void:
	_focus = {"point": point, "distance": distance, "pitch": pitch, "yaw": yaw}
	if cutaway is Vector3:
		_focus["cutaway"] = cutaway


func release_focus() -> void:
	_focus = {}


func snap() -> void:
	_update(1.0, true)


## The child has been put down somewhere new: look there at once. `from` is
## the side to look from (degrees) where a doorstep has one of its own.
func arrive(from: Variant = null) -> void:
	_step = target.global_position if from != null else Vector3.INF
	_step_yaw = from if from != null else 0.0
	snap()


func _on_the_step(goal: Dictionary, still: bool) -> void:
	var gone := Vector2(target.global_position.x - _step.x, target.global_position.z - _step.z).length()
	var back := smoothstep(DOOR_NEAR, DOOR_FAR, gone)
	if still:
		back = roundf(back) # one cut, half way
	if back >= 1.0:
		_step = Vector3.INF
		return
	for key: String in DOORSTEP:
		goal[key] = lerpf(DOORSTEP[key], goal[key], back)
	goal["yaw"] += wrapf(_step_yaw - goal["yaw"], -180.0, 180.0) * (1.0 - back)


func _process(delta: float) -> void:
	_update(delta, Settings.get_value("reduced_motion"))


## Spring arm: if a wall or a roof's back edge stands between the child and
## the camera, move in.
## Tree trunks and posts are thinner than the child: the view looks past
## them. Pulling in for one would jolt the camera into the leaves for the
## moment it takes to walk by, and those leaf-filled frames are the slowest
## of the walk on a tablet.
func _clearance(from: Vector3, offset: Vector3) -> float:
	if not is_inside_tree() or not _focus.is_empty():
		return 1.0
	var query := PhysicsRayQueryParameters3D.create(from, from + offset, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF)
	var space := get_world_3d().direct_space_state
	for attempt in 4:
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return 1.0
		if not _thin(hit):
			return clampf((from.distance_to(hit.position) - 0.4) / offset.length(), 0.25, 1.0)
		var skip := query.exclude
		skip.append(hit.rid)
		query.exclude = skip
	return 1.0


## From the look point to the camera, at full length.
func _arm() -> Vector3:
	var pitch: float = deg_to_rad(_params["pitch"])
	var arm := Vector3(0, sin(pitch), cos(pitch)) * float(_params["distance"])
	return arm.rotated(Vector3.UP, deg_to_rad(_params["yaw"]))


## How far the view will have moved on in FORESIGHT seconds: never past where
## the child is going, and nothing at rest, indoors or in a set framing.
func _walk_ahead() -> Vector3:
	var player := target as Player
	if player == null or player.on_parade or not _zones.is_empty() or not _focus.is_empty():
		return Vector3.ZERO
	var step := Vector3(player.velocity.x, 0, player.velocity.z) * FORESIGHT
	var dest: Variant = player.walk_goal()
	if dest != null:
		var left := Vector2(dest.x - player.global_position.x, dest.z - player.global_position.z).length()
		step = step.limit_length(maxf(0.0, left - LOOK_AHEAD))
	return step


## A box collider no wider than THIN_METRES across the ground.
const THIN_METRES := 0.8
static func _thin(hit: Dictionary) -> bool:
	var body := hit.get("collider") as CollisionObject3D
	if body == null:
		return false
	var holder := body.shape_owner_get_owner(body.shape_find_owner(int(hit.get("shape", 0)))) as CollisionShape3D
	if holder == null or not holder.shape is BoxShape3D:
		return false
	var size: Vector3 = (holder.shape as BoxShape3D).size * holder.global_basis.get_scale()
	return maxf(size.x, size.z) <= THIN_METRES


## Follow the bends at walking speed instead of reversing the view on the
## farmhouse threshold. The framing is the same coming back, with room at
## the bottom for a second tap. Stopping or doubling back never spins it.
func _farm_view(goal: Dictionary, p: Vector3) -> void:
	if p.z < 3.5 or p.z > 73.0 or p.x < -30.0 or p.x > 14.0 or not farm or not farm.visible:
		return
	# Outside the valley this strip is bounded by the two verges. Taper
	# across the yard at both ends, clear of the indoor and door views.
	var lane := 1.0
	if p.z < 14.0:
		lane = smoothstep(3.5, 8.0, p.z) * (1.0 - smoothstep(3.0, 7.0, absf(p.x - 4.6)))
	elif p.z >= 64.0:
		lane = (1.0 - smoothstep(66.0, 73.0, p.z)) * (1.0 - smoothstep(3.5, 8.0, absf(p.x + 20.0)))
	if lane <= 0.0:
		return
	# The first bend frames the mill. Come parallel with the barn before
	# the farm's own south-facing camera zone takes over.
	goal.yaw = 136.0 * smoothstep(10.0, 34.0, p.z) + 44.0 * smoothstep(39.0, 60.0, p.z)
	var horizon := smoothstep(19.0, 30.0, p.z)
	var mill := smoothstep(22., 30., p.z) * (1. - smoothstep(38., 51., p.z))
	goal.pitch = lerpf(goal.pitch, lerpf(31.0, 22.0, horizon) - 15.7 * mill, lane)
	goal.distance = lerpf(goal.distance, 9.35, lane)
	goal.height = lerpf(goal.height, .65 + .72 * mill, lane)
	goal.fov = lerpf(goal.fov, 60.0 + mill * 3.0, lane)


func _update(delta: float, instant: bool) -> void:
	var goal := DEFAULT_FRAMING.duplicate()
	for z in _zones:
		goal.merge(z, true)
	if target is Player and not target.on_parade and _focus.is_empty() and not _step.is_finite():
		if _zones.is_empty() or _zones.back() == {"yaw": 180.0}:
			_farm_view(goal, target.global_position)
	if _step.is_finite() and target:
		_on_the_step(goal, instant)
	var look_goal := target.global_position + Vector3(0, goal["height"], 0) if target else Vector3.ZERO
	# A framing may look past the child, at what they set going (a skipping stone).
	look_goal += goal.get("beyond", Vector3.ZERO)
	# Walking somewhere: lean the view a little toward the destination, so the
	# child sees where they're going, not just themselves.
	if target is Player and target.on_parade:
		# Keep the friends in frame around bends and over the shop roofs.
		goal.merge({"pitch": 46.0, "distance": 13.0, "height": 1.0}, true)
		look_goal.y = target.global_position.y + 1.0
		if not parade_direction.is_zero_approx():
			# A fixed three-quarter view along each road keeps the tail in
			# shot without swinging around at every bend.
			goal.yaw = rad_to_deg(atan2(-parade_direction.x, -parade_direction.z)) + 54.0
			goal.distance = 14.0
			goal.pitch = 36.0
			look_goal -= parade_direction * 2.35
	elif target is Player and _focus.is_empty():
		var dest: Variant = (target as Player).walk_goal()
		if dest != null:
			var ahead: Vector3 = dest - target.global_position
			ahead.y = 0.0
			ahead = ahead.limit_length(LOOK_AHEAD)
			# Close behind a house, lean less: the child stays in the picture.
			look_goal += ahead * _clearance(look_goal + ahead, _arm())
	# A small cutaway can frame both the work table and the exit.
	if goal.has("room_center"):
		look_goal = goal.room_center.lerp(look_goal, 0.14)
	if not _focus.is_empty():
		goal.merge(_focus, true)
		look_goal = _focus["point"]
	var k := 1.0 if instant else 1.0 - exp(-delta * 4.0)
	for key: String in ["pitch", "distance", "fov"]:
		_params[key] = lerpf(_params[key], goal[key], k)
	# The short way round, never the long one.
	heading = goal["yaw"]
	var turn: float = _params["yaw"] - heading
	if absf(turn) > 180.5:
		turn = wrapf(turn, -180.0, 180.0)
	_params["yaw"] = heading + turn * (1.0 - k)
	_look = _look.lerp(look_goal, 1.0 if instant else 1.0 - exp(-delta * 6.0))
	var offset := _arm()
	var room := _clearance(_look, offset)
	var ahead_of_look := Vector3.ZERO if instant else _walk_ahead()
	if not ahead_of_look.is_zero_approx():
		room = minf(room, _clearance(_look + ahead_of_look, offset))
	if instant:
		_clear = room
		_clear_speed = 0.0
	else:
		# A critically damped spring (the usual "smooth damp").
		var omega := 2.0 / (PULL_IN if room < _clear else LET_OUT)
		var x := omega * delta
		var decay := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
		var gap := _clear - room
		var push := (_clear_speed + omega * gap) * delta
		_clear_speed = (_clear_speed - omega * push) * decay
		_clear = clampf(room + (gap + push) * decay, 0.25, 1.0)
	var clearance := _clear
	var at := _look + offset * clearance
	# Out in the hills, keep the camera above the slope behind the child.
	if Terrain.outside(at.x, at.z) > 0.0:
		at.y = maxf(at.y, Terrain.height(at.x, at.z) + 1.5)
	camera.global_position = at
	camera.fov = _params["fov"]
	# When a building shortens the spring arm, keep enough of the floor
	# below the child's feet for a return tap. Leave seated vistas alone.
	var aim := _look
	if clearance < 1.0 and target is Player and _focus.is_empty():
		var reach := Vector2(at.x - _look.x, at.z - _look.z).length()
		aim.y = minf(aim.y, target.global_position.y + maxf(0.65, reach * 0.23))
	camera.look_at(aim, Vector3.UP)
	_update_cutaway(at)


func _update_cutaway(at: Vector3) -> void:
	# Sitting moves the model off the walking capsule. Its contact shadow
	# and the grass it touches should travel with it.
	var player := target as Player
	var feet := target.global_position if target else Vector3.ZERO
	if player:
		feet = player.model.global_position
	var shoulders := feet + Vector3.UP * 0.85
	# The camera can look over the child's head and ahead along a path, but
	# the hole through a wall should stay centred on their shoulders.
	if _focus.has("cutaway"):
		see_through_target = _focus["cutaway"]
	elif target and _focus.is_empty():
		see_through_target = shoulders
	else:
		# The focal point can be inside a table or activity. Stop the cut
		# on its near side, even for close shots with little depth to spare.
		see_through_target = _look.move_toward(at, 0.6)
	if player and player.model.visible:
		# The child can cross the sightline while settling onto a seat.
		var nearest := shoulders if _focus.is_empty() else Geometry3D.get_closest_point_to_segment(shoulders, at, see_through_target)
		if nearest.distance_squared_to(shoulders) < 1.4 * 1.4:
			# The shader leaves the last 10% clear. When a wall pushes the
			# camera close overhead, leave enough room for their whole head.
			var extra := maxf(0.0, 0.65 - 0.1 * at.distance_to(nearest))
			see_through_target = nearest.move_toward(at, extra)
	RenderingServer.global_shader_parameter_set(&"gg_view_from", camera.global_position)
	RenderingServer.global_shader_parameter_set(&"gg_view_to", see_through_target)
	if target:
		RenderingServer.global_shader_parameter_set(&"gg_child", feet)


## Turns the see-through cutaway on or off (off for the map's view from above).
static func set_see_through(on: bool) -> void:
	see_through_on = on
	RenderingServer.global_shader_parameter_set(&"gg_see_through", 1.0 if on else 0.0)
