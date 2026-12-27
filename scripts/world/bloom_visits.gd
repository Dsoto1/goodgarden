extends Node3D
## One visitor per flower bed, no physics bodies or per-flower processing.
## Each grower supplies local nectar points when its blossoms change.

enum Destination { FLOWER, BOUQUET, SKY }
const FLIGHT := 2.2
const REST := 4.1
const SLEEPY := 0.3 # how golden the evening is when it stays on its own flower

## The one it always comes back to: the flower the child planted first.
var loved := 0
var perches: Array[Vector3] = []
var butterfly := preload("res://scripts/world/bloom_wings.gd").make()
var landed := false
var _world: World
var _check := Timer.new()
var _index := 0
var _round := 0
var _start := Vector3.ZERO
var _time := 0.0
var _side := 1.0
var _bunch: Node3D
var _destination := Destination.FLOWER
var _still := false
@onready var _left := butterfly.get_node("Left") as MeshInstance3D
@onready var _right := butterfly.get_node("Right") as MeshInstance3D


func _init() -> void:
	name = "BloomVisits"
	add_child(butterfly)
	add_child(_check)
	_check.wait_time = 0.32
	_check.timeout.connect(_nearby)


func _ready() -> void:
	_world = get_tree().get_first_node_in_group("world") as World
	hide()
	set_process(false)
	Days.day_started.connect(_refresh.unbind(1))
	Settings.changed.connect(_setting)
	_refresh()


func _setting(key: String) -> void:
	if key in ["reduced_motion", "scenery_quality"]:
		_refresh()


func visit(points: Array[Vector3], replant := false) -> void:
	if perches == points and not replant:
		return
	perches = points
	loved = clampi(loved, 0, maxi(0, points.size() - 1))
	_index = loved
	# Follow the bunch through the harvest even after its plot is empty.
	if is_instance_valid(_bunch):
		return
	if visible and not _still and not points.is_empty():
		_destination = Destination.FLOWER
		_begin(butterfly.position)
	else:
		_refresh()


func _refresh() -> void:
	_check.stop()
	hide()
	set_process(false)
	_still = Settings.get_value("reduced_motion")
	_bunch = null
	_destination = Destination.FLOWER
	_index = loved # that is where it is in the morning
	if perches.is_empty() or Days.raining() or Days.snow() > 0 or Days.season() == "Winter":
		return
	_check.start()
	_nearby()


func _nearby() -> void:
	if not _world or not _world.player:
		return
	var spot := perches[_index] if not perches.is_empty() else butterfly.position
	var radius := 9.0 if Quality.tier() == "low" else 13.0
	var near := _world.player.global_position.distance_squared_to(to_global(spot)) < radius * radius
	if not near or _world.evening > 0.76 or _world.mood != "outdoor":
		hide()
		set_process(false)
		_bunch = null
		_destination = Destination.FLOWER
		if perches.is_empty():
			_check.stop()
	elif not visible and not perches.is_empty():
		show()
		_begin(perches[_index] + Vector3(-0.9, 0.75, 0.27))
		if _still:
			_time = FLIGHT
		_pose(perches[_index])
		set_process(not _still)


func _begin(from: Vector3) -> void:
	butterfly.scale = Vector3.ONE
	_start = from
	_time = 0.0
	_side = -_side
	landed = false


## Picking a flower lets the visitor follow it onto the child's bouquet.
## Use the actual hand attachment so the feet follow the child's breathing.
func follow_bunch() -> void:
	if _still or not visible or not GameState.is_exploring():
		return
	_bunch = _world.player.model.find_child("Flowers", true, false) as Node3D
	if _bunch:
		_destination = Destination.BOUQUET
		_begin(butterfly.position)


## The pinwheel's breeze reaches the beds. A visitor sitting on a flower goes
## up with it and comes down on the next one, or on the same if it is alone.
## One in the air or on the child's bouquet flies on as before.
func lift() -> void:
	if visible and landed and not _still and _destination == Destination.FLOWER and not perches.is_empty():
		_next()


func _next() -> void:
	_bunch = null
	_destination = Destination.SKY if perches.is_empty() else Destination.FLOWER
	if _destination == Destination.FLOWER:
		_index = _after(_index)
	_begin(butterfly.position)


## Back to its own flower after every other one it has looked into.
func _after(i: int) -> int:
	if perches.size() < 3:
		return (i + 1) % perches.size()
	if i != loved:
		return loved
	_round += 1
	return (loved + 1 + _round % (perches.size() - 1)) % perches.size()


## Wings folded, in the last of the sun.
func is_asleep() -> bool:
	return landed and _destination == Destination.FLOWER and _index == loved and _world != null and _world.evening > SLEEPY


func _process(delta: float) -> void:
	if not GameState.is_exploring() and GameState.mode() != GameState.Mode.REFLECTION:
		return
	if _destination == Destination.SKY and _time >= FLIGHT:
		_refresh()
		return
	if _destination == Destination.BOUQUET:
		var motion := _world.player.velocity
		if not is_instance_valid(_bunch) or Vector2(motion.x, motion.z).length_squared() > 0.25:
			_next()
	if _time > FLIGHT + REST and not is_asleep():
		_next()
	var target: Vector3
	if _destination == Destination.SKY:
		target = _start + Vector3(_side, 1.36, -0.85)
	elif _destination == Destination.BOUQUET:
		target = to_local(_bunch.to_global(Vector3(0, 0.23, -0.055)))
		if _time < FLIGHT and _time + delta >= FLIGHT:
			_world.player.model.glance_at(to_global(target), 2.7)
	else:
		target = perches[_index]
	_time += delta
	_pose(target)


func _pose(target: Vector3) -> void:
	var t := clampf(_time / FLIGHT, 0, 1)
	var flap := 0.45 + 0.19 * sin(2.28 * _time)
	# At rest only the wings move. A bouquet also follows the child's hand.
	if not landed:
		var arc := sin(t * PI)
		var drift := Vector3(_side * 0.43, 0.64 + 0.08 * sin(13.0 * t), 0.31 * cos(4.0 * t))
		landed = t >= 1.0 and _destination != Destination.SKY
		butterfly.position = target if landed else _start.lerp(target, smoothstep(0.0, 1.0, t)) + drift * arc
		var speed := t if _destination == Destination.SKY else arc
		butterfly.rotation = Vector3(0.66 - 0.55 * speed, _side * (0.38 + 0.91 * speed), 0.32 * _side * speed)
		flap = lerpf(flap, 0.60 + 0.59 * sin(_time * 27.0), smoothstep(0.0, 0.48, speed))
		if _destination == Destination.SKY:
			butterfly.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.3, 1.0, t))
	elif _destination == Destination.BOUQUET:
		butterfly.position = target
	elif is_asleep():
		flap = 1.38 + 0.03 * sin(1.1 * _time)
	_left.rotation.z = -flap
	_right.rotation.z = flap
