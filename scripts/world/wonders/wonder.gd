extends Node3D
## What the small discoveries of the seasons have in common (docs/review/
## VALLEY_WONDERS.md). Each is at home in one season. It works only while
## somebody plays with it and can see it, in the same small steps on a slow
## tablet and a fast one, and can be put to rest at any moment. It keeps no
## count, and no place in the garden's memory.

const Plaything := preload("res://scripts/world/wonders/plaything.gd")
const Lean := preload("res://scripts/world/wonders/lean.gd")
const STEP := 1.0 / 60.0
const SIGHT := 30.0 # metres; farther off nobody sees it move

var season := "Spring"
var use: Plaything
var lean := Lean.new()
var middle := Vector3.ZERO # where one looks at it, and half its width: to
var across := 1.5 # tell whether it is in the picture
var still := false # Less motion

var _turn := 0 # the latest thing asked for with `later`


## At the end of _ready, with everything built and `use` in place.
func begin() -> void:
	add_child(lean)
	use.at_play = lean.is_over
	Days.day_started.connect(morning.unbind(1))
	Settings.changed.connect(_setting)
	still = Settings.get_value("reduced_motion")
	morning()


func at_home() -> bool:
	return Days.season() == season and Days.snow() <= 0.0


func morning() -> void:
	settle()
	visible = at_home()
	use.enabled = visible
	# In free time whatever is near the child stirs now and then (free_time.gd).
	if visible:
		add_to_group(&"wonders")
	elif is_in_group(&"wonders"):
		remove_from_group(&"wonders")


## A small movement of its own, as if nobody had asked: when the child comes
## near, and now and then in free time.
func stir() -> void:
	pass


func _setting(key: String) -> void:
	if key == "reduced_motion":
		still = Settings.get_value(key)
		settle()
	elif key == Christmas.KEY:
		morning()


func _process(delta: float) -> void:
	if delta > 3.0 or not seen(): # the tablet was put away, or the child has gone
		settle()
		return
	while delta > 0.0:
		step(minf(delta, STEP))
		delta -= STEP
	pose()
	if asleep():
		set_process(false)


## A sixtieth of a second goes by.
func step(_dt: float) -> void:
	pass


## Puts what is seen where it is now.
func pose() -> void:
	pass


## Nothing moves any more, so it need not be asked again.
func asleep() -> bool:
	return true


## Everything as it was: the child has gone, or a new day begins.
func settle() -> void:
	set_process(false)
	_turn += 1
	lean.let_go()


## Does something in a while, unless something else came of it first.
func later(seconds: float, what: Callable) -> void:
	_turn += 1
	var mine := _turn
	await get_tree().create_timer(seconds, false).timeout
	if mine == _turn:
		what.call()


func child() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


## The child turns to look at it.
func notice(at: Vector3, seconds := 1.8) -> void:
	var who := child()
	if who:
		who.model.glance_at(at, seconds)


func seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree() or camera.global_position.distance_squared_to(to_global(middle)) > SIGHT * SIGHT:
		return false
	for side: Vector3 in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		if camera.is_position_in_frustum(to_global(middle + side * across)):
			return true
	return false
