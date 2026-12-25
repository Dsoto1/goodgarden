extends Node3D
## Small things to come upon in the Garden of the Resurrection: a butterfly on a
## lily, an olive bough that dips when it is touched, a leaf turning in the
## sunlight, a little bird on a far stone. Nothing here is asked for, counted,
## saved or announced, and none of it ever stops the child from walking.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Olive := preload("res://scripts/world/resurrection/olive_tree.gd")
const Wings := preload("res://scripts/world/bloom_wings.gd")

## Lilies the butterfly knows (garden_plants.gd grows them there).
const PERCHES: Array[Vector3] = [Vector3(-1.05, 0.68, 0.32), Vector3(3.85, 0.68, -1.55), Vector3(-4.5, 0.68, 5.65), Vector3(-2.6, 0.68, -7.05)]
const SHY := 1.35 # as near as a child may come before it goes to the next one
const FLIGHT := 3.2

## Where the bird sits, and where it flies when somebody comes close.
const STONES: Array[Vector3] = [Vector3(-12.5, 0.86, 0.4), Vector3(9.35, 0.76, -3.6)]
const WARY := 3.4

const BOUGH_AT := Vector3(-6.05, 2.02, -2.95)
const LEAF_FALL := 5.0

var still := false # Less motion

var butterfly: Node3D
var bird: Node3D
var bough: Node3D
var touch: Interactable
var perch := 0
var stone := 0
var _child: Node3D
var _air := INF # seconds into a flight, INF at rest
var _way := [Vector3.ZERO, Vector3.ZERO]
var _wings_open := 0.0
var _hop := INF
var _hop_way := [Vector3.ZERO, Vector3.ZERO]
var _look := 0.0
var _clock := 0.0
var _dip := Vector2.ZERO # how far the bough is bent, and how fast it moves
var _leaf: MeshInstance3D
var _fall := INF
var _fall_from := Vector3.ZERO


func build(cut: Callable) -> void:
	name = "QuietWonders"
	butterfly = Wings.make()
	butterfly.scale = Vector3.ONE * 0.92
	add_child(butterfly)
	bird = Node3D.new()
	bird.name = "LittleBird"
	Rock.show(bird, cut.call("little_bird", _finch), "Body")
	add_child(bird)
	bough = Node3D.new()
	bough.name = "Bough"
	bough.position = BOUGH_AT
	Rock.show(bough, cut.call("bough", Olive.bough), "Leaves")
	add_child(bough)
	_leaf = Rock.show(self, cut.call("leaf", preload("res://scripts/world/resurrection/garden_plants.gd").fallen_leaf), "TurningLeaf", false)
	_leaf.material_override = Rock.leaves("low", {})
	_leaf.scale = Vector3.ONE * 1.5
	_leaf.hide()
	touch = Quiet.new()
	touch.prompt = "Touch the olive leaves"
	touch.icon = "leaf"
	touch.action = stir
	touch.position = Vector3(BOUGH_AT.x + 0.3, 0, BOUGH_AT.z + 0.75)
	add_child(touch)
	touch.set_shape(0.5, 1.7)
	touch.tap_box(BOUGH_AT + Vector3(0.25, -0.3, 0.3), Vector3(1.3, 0.9, 1.1))
	touch.reach = 1.5
	rest()


func watch(child: Node3D) -> void:
	_child = child


## The bough gives under a small hand and springs back, and lets one leaf go.
func stir() -> void:
	AudioService.play("page")
	if still:
		return
	_dip.y -= 1.5
	if is_inf(_fall):
		_fall = 0.0
		_fall_from = BOUGH_AT + Vector3(0.45, -0.45, 0.5)


## Everything back in its place, at once.
func rest() -> void:
	_air = INF
	_hop = INF
	_fall = INF
	_dip = Vector2.ZERO
	_leaf.hide()
	bough.rotation = Vector3.ZERO
	butterfly.position = PERCHES[perch]
	butterfly.rotation = Vector3(0.25, 0.6 + perch, 0)
	bird.position = STONES[stone]
	bird.rotation = Vector3(0, [-0.9, 2.2][stone], 0)
	_fold(0.75)


func _process(delta: float) -> void:
	if still or delta > 1.0:
		return
	_clock += delta
	_flutter(delta)
	_perching(delta)
	# A spring for the bough; it is quite still again after a few seconds.
	if _dip != Vector2.ZERO:
		var left := minf(delta, 0.1)
		while left > 0.0:
			var dt := minf(left, 1.0 / 60.0)
			left -= dt
			_dip.y += (-38.0 * _dip.x - 3.2 * _dip.y) * dt
			_dip.x += _dip.y * dt
		if absf(_dip.x) < 0.002 and absf(_dip.y) < 0.01:
			_dip = Vector2.ZERO
		bough.rotation = Vector3(-_dip.x * 0.8, 0, _dip.x * 0.55)
	if not is_inf(_fall):
		_fall += delta
		var u := _fall / LEAF_FALL
		var at := _fall_from + Vector3(0.5 * u + 0.22 * sin(_fall * 2.3) * (1.0 - u * 0.5), 0, 0.6 * u + 0.12 * cos(_fall * 1.7))
		at.y = lerpf(_fall_from.y, Land.floor_at(at.x, at.z) + 0.02, u)
		_leaf.position = at
		_leaf.rotation = Vector3(0.7 * cos(_fall * 2.3) * (1.0 - u), _fall * 1.1, 0.9 * sin(_fall * 2.3) * (1.0 - u))
		_leaf.show()
		if u >= 1.0:
			_fall = INF


func _near(at: Vector3, room: float) -> bool:
	if not is_instance_valid(_child):
		return false
	var here := to_local(_child.global_position)
	return Vector2(here.x - at.x, here.z - at.z).length_squared() < room * room


func _flutter(delta: float) -> void:
	if is_inf(_air):
		_fold(0.62 + 0.28 * sin(_clock * 1.3)) # fanning slowly in the sun
		if _near(PERCHES[perch], SHY):
			_way = [PERCHES[perch], PERCHES[(perch + 1) % PERCHES.size()]]
			perch = (perch + 1) % PERCHES.size()
			_air = 0.0
		return
	_air += delta
	var long: float = FLIGHT + _way[0].distance_to(_way[1]) * 0.35
	var t := clampf(_air / long, 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	var before := butterfly.position
	var lift := sin(PI * t)
	butterfly.position = _way[0].lerp(_way[1], eased) + Vector3(0.5 * sin(_air * 2.1) * lift, (1.1 + 0.18 * sin(_air * 7.0)) * lift, 0.5 * cos(_air * 1.7) * lift)
	var step := butterfly.position - before
	if Vector2(step.x, step.z).length() > 0.002:
		butterfly.rotation = Vector3(0.1, lerp_angle(butterfly.rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-delta * 6.0)), 0)
	_fold(0.15 + 0.95 * absf(sin(_air * 15.0)))
	if t >= 1.0:
		_air = INF


## 0 flat, 1 wings together overhead.
func _fold(up: float) -> void:
	butterfly.get_node("Left").rotation.z = -up * 1.25
	butterfly.get_node("Right").rotation.z = up * 1.25


func _perching(delta: float) -> void:
	if is_inf(_hop):
		_look -= delta
		if _look <= 0.0:
			_look = 1.6 + 2.8 * Rock.chance(floori(_clock * 10.0))
			bird.rotation.y += (Rock.chance(floori(_clock * 7.0), 2) - 0.5) * 1.1
		if _near(STONES[stone], WARY):
			_hop_way = [STONES[stone], STONES[1 - stone]]
			stone = 1 - stone
			_hop = 0.0
		return
	_hop += delta
	var t := clampf(_hop / 4.2, 0.0, 1.0)
	var a: Vector3 = _hop_way[0]
	var b: Vector3 = _hop_way[1]
	bird.position = a.lerp(b, t * t * (3.0 - 2.0 * t)) + Vector3.UP * (3.2 * sin(PI * t) + 0.16 * absf(sin(_hop * 11.0)) * sin(PI * t))
	bird.rotation = Vector3(0, atan2(a.x - b.x, a.z - b.z), 0.12 * sin(_hop * 11.0) * sin(PI * t))
	if t >= 1.0:
		_hop = INF


## A small brown finch, looking along -z.
static func _finch() -> ArrayMesh:
	var work := Rock.new(true)
	const SHAPE := [[0.17, 0.052, 0.006], [0.10, 0.058, 0.012], [0.05, 0.062, 0.034], [0.0, 0.066, 0.050], [-0.045, 0.078, 0.047], [-0.07, 0.102, 0.034], [-0.09, 0.118, 0.034], [-0.115, 0.118, 0.022], [-0.125, 0.114, 0.010], [-0.15, 0.108, 0.0]]
	work.tube(SHAPE.size(), 9, func(k: int, a: float) -> Vector3:
		return Vector3(cos(a) * float(SHAPE[k][2]) * (1.6 if k < 2 else 1.0), float(SHAPE[k][1]) + sin(a) * float(SHAPE[k][2]) * (0.4 if k < 2 else 1.0), SHAPE[k][0]),
	func(p: Vector3, k: int, _i: int) -> Color:
		if k >= 8:
			return Color("d8a75c")
		var belly := smoothstep(0.075, 0.05, p.y) if k < 5 else 0.0
		return Color("a98866").lerp(Color("8a6b50"), 0.6 if k < 3 else 0.0).lerp(Color("f1e4cc"), belly))
	for s: float in [-1.0, 1.0]:
		work.pebble(Vector3(0.028 * s, 0.128, -0.100), Vector3.ONE * 0.0065, 0.0, 3, Color("3a2f28"))
		work.pebble(Vector3(0.047 * s, 0.072, 0.03), Vector3(0.012, 0.026, 0.062), 0.0, 5, Color("7d6049"))
		work.quad(Vector3(0.018 * s, 0.03, -0.004), Vector3(0.018 * s, 0.03, 0.004), Vector3(0.018 * s, 0.0, 0.004), Vector3(0.018 * s, 0.0, -0.004), Color("b98d5a"), Color("b98d5a"), Color("b98d5a"), Color("b98d5a"))
	return work.mesh()


## Nothing glows and no picture floats over it: a bough is only a bough, until
## somebody tries.
class Quiet extends Interactable:
	func set_nearby(_on: bool) -> void:
		pass

	func set_highlighted(_on: bool) -> void:
		pass

	func has_marker() -> bool:
		return false

	func done_today() -> bool:
		return false
