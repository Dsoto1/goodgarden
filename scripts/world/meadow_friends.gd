extends Node3D
## The cottontail by the cottage. No use prompt or timer on screen: a child
## who stops to watch gets a visit, and a familiar face is trusted sooner.

const CLOVER := Vector3(-1.42, 0, 6.85)
const BUSH := Vector3(0.60, 0, 7.95)
const SHELTER := BUSH + Vector3(-0.28, 0, -0.13)
const MEMORY := "meadow_rabbit"

var _world: World
var _rabbit := preload("res://scripts/world/meadow_rabbit.gd").new()
var _fair_weather := false
var _familiar := false
var _hinted := false
var _time := 0.0
var _quiet := 0.0
var _last_child := Vector3.ZERO
var _hiding := false
var _rear := 0.0
var _crouch := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := 0.0
var _pause := 0.0


func _ready() -> void:
	name = "MeadowFriends"
	_world = get_parent()
	_thicket()
	add_child(_rabbit)
	Days.day_started.connect(_morning)
	_morning(Days.current_day)


func _morning(_day: int) -> void:
	_fair_weather = not Days.raining() and not Days.winter_snowfall()
	_familiar = Journal.has_entry("found", MEMORY)
	_reset()


func _reset() -> void:
	_rabbit.hide()
	_rabbit.position = CLOVER
	_rabbit.rotation.y = 0.65
	_quiet = 0.0
	_hop = 0.0
	_pause = 0.0
	_rear = 0.0
	_crouch = 0.0
	_hiding = false


func _process(delta: float) -> void:
	if not GameState.is_exploring() or not _fair_weather:
		return
	var player := _world.player
	var child := player.global_position * Vector3(1, 0, 1)
	var distance := child.distance_to(CLOVER)
	if distance > 16.0 or _world.evening > 0.78:
		if _rabbit.visible:
			_reset()
		return
	_rabbit.show()
	var still := bool(Settings.get_value("reduced_motion"))
	var moving := player.walk_goal() != null or child.distance_to(_last_child) > delta * 0.12
	_last_child = child
	_time += delta
	# The footpath, the writing bench and the doorstep are outside the patch.
	var near := (_world.mood == "outdoor" and child.z > 6.15 and child.x > -2.35 and child.x < 1.2
			and (distance < 2.0 or child.distance_to(BUSH) < 1.65))
	_quiet = _quiet + delta if near and not moving else 0.0
	if not near:
		_hiding = false
	elif moving and child.distance_to(_rabbit.position) < (1.05 if _familiar else 1.68):
		_hiding = true
	if _hiding and not _hinted and not _familiar and _quiet > 0.35:
		_hinted = true
		get_tree().call_group("main", "show_caption", tr("A rabbit! What if we stand still?"), 3.0)

	var visit := _quiet > (1.35 if _familiar else 2.55)
	var goal := CLOVER
	if visit:
		# Approach from the nearer side, clear of the shoes and in camera view.
		var side := signf(_rabbit.position.x - child.x)
		if absf(_rabbit.position.x - child.x) < 0.1:
			side = -1.0 if child.x > -0.5 else 1.0
		goal = child + Vector3(side * 0.69, 0, -0.14)
		if goal.distance_to(BUSH) < 0.97:
			goal.x = child.x + (0.69 if child.x > BUSH.x else -0.69)
	elif _hiding and child.distance_to(SHELTER) > 0.8:
		goal = SHELTER
	var settled := _travel(goal, child, delta, still, _hiding and not visit)
	var watch := settled and near and _quiet > 0.75
	var crouch := settled and _hiding and not visit and not watch
	_rear = move_toward(_rear, 1.0 if watch else 0.0, delta * 3.2)
	_crouch = move_toward(_crouch, 1.0 if crouch else 0.0, delta * 4.0)
	if settled:
		var facing := _rabbit.position.direction_to(child)
		var yaw := atan2(facing.x, facing.z) if near else 0.65
		_rabbit.rotation.y = rotate_toward(_rabbit.rotation.y, yaw, delta * 6.0)
	_rabbit.pose(_time, _hop, _rear, _crouch, still)
	# Once she knows the rabbit, a quiet visit may offer a bunny of her own.
	if visit and settled and _rear > 0.8 and _familiar:
		PetInvite.offer("bunny", _rabbit, 0.4)
	if visit and settled and _rear > 0.8 and not _familiar:
		_familiar = true
		Journal.add("found", tr("I stood very still. A little rabbit hopped over to sniff my shoes!"), MEMORY)
		SaveService.autosave()
		AudioService.play("pet")
		get_tree().call_group("main", "show_caption", tr("A twitchy nose right by your toes!"), 4.0)


## Finish each arc before choosing the next landing. Reduced motion keeps
## the same encounter with a steady ground-level approach and no bounce.
func _travel(goal: Vector3, child: Vector3, delta: float, still: bool, hurry: bool) -> bool:
	if still:
		_hop = 0.0
		_pause = 0.0
	if _hop == 0.0:
		if _rabbit.position.distance_to(goal) < 0.025:
			return true
		_pause -= delta
		if _pause > 0.0:
			return false
		_from = _rabbit.position
		# Skirt the child's boots if the route passes through them.
		var closest := Geometry3D.get_closest_point_to_segment(child, _from, goal)
		if closest.distance_to(child) < 0.43 and goal.distance_to(child) > 0.5:
			var around := _from.direction_to(goal).cross(Vector3.UP)
			if around.dot(_from - child) < 0.0:
				around = -around
			goal = child + around * 0.69
		_to = _from.move_toward(goal, 0.74 if hurry else 0.51)
	var dir := _from.direction_to(_to)
	_rabbit.rotation.y = rotate_toward(_rabbit.rotation.y, atan2(dir.x, dir.z), delta * 12.0)
	if still:
		_rabbit.position = _from.move_toward(goal, delta * 1.65)
	else:
		_hop = minf(1.0, _hop + delta / (0.23 if hurry else 0.33))
		_rabbit.position = _from.lerp(_to, _hop)
		if _hop == 1.0:
			_hop = 0.0
			_pause = 0.035 if hurry else 0.13
	return false


func _thicket() -> void:
	var bush := Node3D.new()
	add_child(bush)
	for i in 7:
		var offset := Vector3(cos(i * 2.4) * 0.32, 0.18, sin(i * 2.4) * 0.20)
		if i == 0:
			offset = Vector3(0.06, 0.36, 0.02)
		MeshKit.sphere(bush, 0.29, BUSH + offset, "leaf" if i % 2 == 0 else "pine", Vector3(1, 0.96, 0.95))
		for j in 4:
			var tip := BUSH + offset + Vector3(0.16 * cos(j * 1.6), 0.226, 0.16 * sin(j * 1.6))
			MeshKit.sphere(bush, 1, tip, "leaf_light", Vector3(0.054, 0.09, 0.045)).rotation.z = cos(j * 1.6) * -0.92
			if j == 1:
				MeshKit.sphere(bush, 0.043, tip + Vector3(0.06, 0.012, 0.039), "flower_pink")
	for i in 8:
		var sprig := CLOVER + Vector3(cos(i * 2.4) * (0.45 + i * 0.039), 0.068, sin(i * 2.4) * (0.51 - i * 0.028))
		for j in 3:
			var leaf := Vector3(0.037, 0, 0).rotated(Vector3.UP, j * TAU / 3)
			MeshKit.sphere(bush, 1, sprig + leaf, "sprout", Vector3(0.051, 0.036, 0.051))
		MeshKit.cylinder(bush, 0.009, 0.012, 0.16, sprig, "leaf")
		MeshKit.sphere(bush, 1, sprig + Vector3(0, 0.098, 0), "flower_white" if i % 2 == 0 else "flower_pink", Vector3(0.041, 0.046, 0.041))
	StaticBatch.bake_accessories(bush, true)
