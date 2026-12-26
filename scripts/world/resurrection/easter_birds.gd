extends Node3D
## Small birds that wake before the sun in the Easter story: one, then a few
## more, each from the olive trees to a place on the rock. Later they come down
## to the ground and stay for the morning.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Wonders := preload("res://scripts/world/resurrection/quiet_wonders.gd")

## From where, and to where.
const FLIGHTS := [
	[Vector3(-7.6, 3.1, -3.0), Vector3(-2.75, 2.78, -8.75)], [Vector3(7.2, 2.7, -3.2), Vector3(4.6, 2.75, -8.9)],
	[Vector3(-8.8, 3.3, -3.9), Vector3(-3.3, 0.62, -7.6)], [Vector3(7.9, 2.6, -4.0), Vector3(5.45, 0.70, -7.65)],
	[Vector3(7.0, 2.8, -2.6), Vector3(10.0, 0.52, 0.9)],
]
const LONG := 3.0 # seconds in the air

var still := false
var _birds: Array[Node3D] = []
var _air: Array[float] = []
var _clock := 0.0


func build(cut: Callable) -> void:
	name = "EasterBirds"
	for i in FLIGHTS.size():
		var bird := Node3D.new()
		Rock.show(bird, cut.call("little_bird", Wonders._finch), "Body", false)
		bird.scale = Vector3.ONE * 1.3
		add_child(bird)
		_birds.append(bird)
		_air.append(-1.0)
	sleep()


## In the trees, out of sight among the leaves.
func sleep() -> void:
	for i in _birds.size():
		_air[i] = -1.0
		_birds[i].hide()


func wake(i: int) -> void:
	_birds[i].show()
	_air[i] = LONG if still else 0.0
	_pose(i)


## All of them where they land.
func all_awake() -> void:
	for i in _birds.size():
		_birds[i].show()
		_air[i] = LONG
		_pose(i)


func step(delta: float) -> void:
	if still:
		return
	_clock += delta
	for i in _birds.size():
		if _air[i] < 0.0:
			continue
		_air[i] += delta
		_pose(i)


func _pose(i: int) -> void:
	var from: Vector3 = FLIGHTS[i][0]
	var to: Vector3 = FLIGHTS[i][1]
	var t := clampf(_air[i] / LONG, 0.0, 1.0)
	var bird := _birds[i]
	var lift := sin(PI * t)
	bird.position = from.lerp(to, t * t * (3.0 - 2.0 * t)) + Vector3.UP * lift * (0.7 + 0.12 * absf(sin(_air[i] * 11.0)))
	if t < 1.0:
		bird.rotation = Vector3(0, atan2(from.x - to.x, from.z - to.z), 0.12 * sin(_air[i] * 11.0) * lift)
	else:
		# Looking about, now and then.
		var look := Rock.chance(floori(_clock / 2.3 + i * 0.37), i) if not still else 0.5
		bird.rotation = Vector3(0, lerp_angle(bird.rotation.y, PI + (look - 0.5) * 2.4 + i, 0.12), 0)
