class_name Wanderer
extends Node3D
## Gentle ambient movement for villagers and animals: walk to a nearby point,
## pause, repeat. Stays inside its home radius and never chases the player.

@export var speed := 0.8
@export var radius := 3.0
@export var pause_range := Vector2(1.5, 4.0)
## "walk" for people/animals, "hop" for birds, "flutter" for butterflies.
@export var gait := "walk"
## When set, the wanderer stops and faces the child while this dialogue runs.
var talk_dialogue_id := ""
var routine: Node
## Something else moves its limbs (lives/hen_life.gd), so it only goes about.
var posed := false

## Places nobody potters to and stands on, in world space: the parade's chalk
## pictures, so the child can always hop onto the next one (Playmates).
static var keep_clear: Array[Vector3] = []
const KEEP_CLEAR := 0.95 # metres
const FAR := 46.0 # metres from the camera

## A few walkers share a local origin with a round obstacle (the fountain).
var center_clearance := 0.0
var home: Vector3
var model: Node3D
var _target: Vector3
var _wait := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _face_player := 0.0 # seconds left to stand still, turned toward the child
var _noticed := false
var _next_look := 0.0
var _distant_elapsed := 0.0
var _visit_until := -1.0 # while visiting (hens at scattered grain), when to go home
var _hurry := 1.0 # times its usual pace, until it gets there
var _usual_home: Vector3
var _usual_radius := 0.0
## While set, trots along after this (the child), until `_follow_left` runs
## out or the child leaves the valley; then goes home.
var follow: Node3D = null
var _follow_left := 0.0
var _home_global := Vector3.ZERO


func setup(visual: Node3D, seed_value: int) -> Wanderer:
	model = visual
	add_child(visual)
	_rng.seed = seed_value
	return self


func _ready() -> void:
	home = position
	_target = position
	_wait = _rng.randf_range(0.0, pause_range.y)


## Moves to a new home (in world space) and potters about within `r` of it.
func relocate(world_pos: Vector3, r: float, facing_y := 0.0) -> void:
	global_position = world_pos
	home = position
	_target = position
	radius = r
	rotation.y = facing_y


## A newly named pet leaves the gate, even if it is in the middle of
## greeting the child. Retire the old visit so it cannot undo the move.
func go_home_to(spot: Vector3, r: float) -> void:
	_visit_until = -1.0
	_hurry = 1.0
	home = spot
	radius = r
	_target = home
	_wait = 0.0


## Stands still for `seconds`, turned toward the child (while being petted).
func pause_for(seconds: float) -> void:
	_face_player = seconds
	_wait = maxf(_wait, seconds)
	_target = position


## Comes to potter about near `world_pos` for `seconds`, then wanders home.
## `hurry` is how many times its usual pace it comes at (hens run for grain).
## Returns about how many seconds it takes to get there.
func visit(world_pos: Vector3, seconds: float, r := 0.6, hurry := 1.0) -> float:
	if _visit_until < 0.0:
		_usual_home = home
		_usual_radius = radius
	_visit_until = _t + seconds
	home = world_pos - global_position + position
	radius = r
	_target = home + Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r))
	_wait = _rng.randf_range(0.0, 0.6)
	_hurry = 1.0 if Settings.get_value("reduced_motion") else hurry
	return _wait + position.distance_to(_target) / (speed * _hurry)


## Trots along after `target` for `seconds` (a dog that comes for a walk).
func start_following(target: Node3D, seconds: float) -> void:
	if follow == null:
		_home_global = global_position
	follow = target
	_follow_left = seconds
	# Home again each morning. A method connection goes away with the wanderer.
	if not Days.day_started.is_connected(_home_for_the_day):
		Days.day_started.connect(_home_for_the_day)


func _home_for_the_day(_day: int) -> void:
	stop_following()


func stop_following() -> void:
	if follow == null:
		return
	follow = null
	global_position = _home_global
	_target = position
	_wait = _rng.randf_range(pause_range.x, pause_range.y)


func is_following() -> bool:
	return follow != null


func is_visiting() -> bool:
	return _visit_until >= 0.0


func _process(delta: float) -> void:
	_t += delta
	if routine and routine.step(delta):
		return
	var listening := not talk_dialogue_id.is_empty() and Dialogue.active_id == talk_dialogue_id
	# Far off, every fourth frame is enough for a stroll. Never delay an errand,
	# a conversation or the first frame back in view, and cap the interval even
	# when the tablet struggles.
	if not routine and not listening and _face_player <= 0.0 and not follow and not is_visiting() and _far_off():
		_distant_elapsed += delta
		if _distant_elapsed < 0.2 and (Engine.get_process_frames() + _rng.seed) % 4 != 0:
			return
		delta = _distant_elapsed
	_distant_elapsed = 0.0
	if gait == "flutter":
		_flutter(delta)
		return
	if _visit_until >= 0.0 and _t > _visit_until:
		_visit_until = -1.0
		home = _usual_home
		radius = _usual_radius
		_target = home
	if model is CharacterModel and not routine and not listening and _face_player <= 0.0 and _t >= _next_look:
		_next_look = _t + 0.25
		_notice_child(model)
	if _face_player > 0.0 or listening:
		_face_player = maxf(0.0, _face_player - delta)
		var player := _turn_to_player(delta)
		if model is CharacterModel:
			model.look_at_point(player.global_position + Vector3.UP * player.model.eye_height() if player else null)
		_settle(delta)
		return
	if follow != null:
		_follow(delta)
		return
	if model is CharacterModel:
		model.look_at_point(null)
	if _wait > 0.0:
		_wait -= delta
		_settle(delta)
		return
	var to := _target - position
	to.y = 0.0
	if to.length() < 0.1:
		_hurry = 1.0
		_wait = _rng.randf_range(pause_range.x, pause_range.y)
		_target = _somewhere()
		return
	if center_clearance > 0.0:
		to = _round_center(to)
	var pace := speed * _hurry
	position += to.limit_length(pace * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(delta * 5.0, 1.0))
	if model is CharacterModel:
		model.animate(delta, pace, Settings.get_value("reduced_motion"))
	elif model is FarmAnimal:
		(model as FarmAnimal).set_moving(true, pace)
	elif posed:
		pass
	elif gait == "hop":
		model.rotation.x = 0.0
		model.position.y = absf(sin(_t * 10.0)) * 0.06
	else:
		model.rotation.x = 0.0
		model.position.y = absf(sin(_t * 8.0 * _hurry)) * 0.02 * _hurry


## A friend released on the far side of the square must walk back around
## the water. Keep the destination, steering along the nearer arc until
## the straight line to it is clear again. Only the three friends use it.
func _round_center(to: Vector3) -> Vector3:
	var here := Vector3(position.x, 0, position.z)
	var end := here + to
	var r2 := center_clearance * center_clearance
	if end.length_squared() < r2 or Geometry3D.get_closest_point_to_segment(Vector3.ZERO, here, end).length_squared() >= r2:
		return to
	var turn := .45 if here.cross(end).y >= 0.0 else -.45
	return here.normalized().rotated(Vector3.UP, turn) * (center_clearance + .3) - here


## Too far away to be drawn (people), or for their steps to be told apart.
func _far_off() -> bool:
	if model is CharacterModel:
		return model.beyond_draw_range()
	var camera := get_viewport().get_camera_3d()
	return camera != null and global_position.distance_squared_to(camera.global_position) > FAR * FAR


## The next spot to stroll to, never on a place that is kept clear.
func _somewhere() -> Vector3:
	var at := home
	for tries in 6:
		var ang := _rng.randf() * TAU
		at = home + Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(radius * 0.6 if radius < 0.3 else 0.3, radius)
		if keep_clear.is_empty():
			break
		var spot := global_position + (at - position) # regions are never turned
		if not keep_clear.any(func(p: Vector3) -> bool: return Vector2(p.x - spot.x, p.z - spot.z).length() < KEEP_CLEAR):
			break
	return at


## Keeps a step or two behind the child, hurrying to catch up, and goes home
## when the walk is over or the child has gone out of the valley.
func _follow(delta: float) -> void:
	_follow_left -= delta
	var at := follow.global_position if is_instance_valid(follow) else global_position
	var away := Vector2(at.x - global_position.x, at.z - global_position.z)
	if not is_instance_valid(follow) or _follow_left <= 0.0 or away.length() > 30.0 or not ValleyRegion.BOUNDS.has_point(Vector2(at.x, at.z)):
		stop_following()
		return
	if away.length() < 1.6:
		_settle(delta)
		return
	var pace := clampf(away.length() * 1.3, 1.2, 4.0)
	var step := away.normalized() * minf(pace * delta, away.length() - 1.5)
	global_position += Vector3(step.x, 0, step.y)
	global_position.y = maxf(Terrain.height(global_position.x, global_position.z), 0.0)
	rotation.y = lerp_angle(rotation.y, atan2(-away.x, -away.y), minf(delta * 8.0, 1.0))
	if model is FarmAnimal:
		(model as FarmAnimal).set_moving(true, pace)
	elif model is CharacterModel:
		model.animate(delta, pace, Settings.get_value("reduced_motion"))


## Distant neighbours don't have a DailyRound. Notice an arrival once,
## leaving seats, hiding places, parade steps and conversations alone.
func _notice_child(person: CharacterModel) -> void:
	if not person.personality or person._seat > 0 or not GameState.is_exploring() or not is_visible_in_tree():
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if not player:
		return
	var d := global_position.distance_squared_to(player.global_position)
	if d > 5.5 * 5.5:
		_noticed = false
	var reach := 3.3 if not talk_dialogue_id.is_empty() else 2.25
	if not _noticed and d < reach * reach and not Settings.get_value("reduced_motion"):
		_noticed = true
		pause_for(1.65)
		person.greet()


func _turn_to_player(delta: float) -> Player:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		var to_player := player.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to_player.x, -to_player.z), minf(delta * 6.0, 1.0))
	return player


## Standing still: people breathe, farm animals stop walking, and hens at
## scattered grain peck at the ground.
func _settle(delta: float) -> void:
	if model is CharacterModel:
		model.animate(delta, 0.0, Settings.get_value("reduced_motion"))
	elif model is FarmAnimal:
		(model as FarmAnimal).set_moving(false)
	elif not posed:
		model.position.y = 0.0
		var peck: bool = is_visiting() and not Settings.get_value("reduced_motion")
		model.rotation.x = -maxf(sin(_t * 7.0 + _rng.seed % 5), 0.0) * 0.5 if peck else 0.0


func _flutter(delta: float) -> void:
	if Days.raining() or Days.snow() > 0.0 or Days.season() == "Winter":
		hide()
		return
	show()
	if Settings.get_value("reduced_motion"):
		return
	position = home + Vector3(sin(_t * 0.7 + home.x) * radius, 0.6 + sin(_t * 1.3) * 0.25, cos(_t * 0.5 + home.z) * radius)
	rotation.y += delta * 0.6
	var flap := 0.43 + sin(_t * 15.0 + home.x) * 0.66
	for i in 2:
		var wing := model.get_node_or_null("Wing%d" % i) as Node3D
		if wing:
			wing.rotation.z = flap * (-1.0 if i == 0 else 1.0)
