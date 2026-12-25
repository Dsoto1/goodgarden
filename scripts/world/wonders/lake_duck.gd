extends Node3D
## A duck on the lake, joined from a few round parts into one mesh. The drake
## that goes visiting has his head as a second one, so that he can look about,
## and is steered here: he paddles off gently, turns in a curve, and now and
## then stands on his head to see what lies below. The water is at his feet's
## height, y 0, and he faces -Z like every animal.

const NECK := Vector3(0, 0.10, -0.165)
const TURN := 2.4 # radians a second at most
const PUSH := 1.5 # metres a second, each second
const LARGE := 1.3 # so that one knows him from the shore

var heading := 0.0
var speed := 0.0
var under := 0.0 # 0 afloat, 1 tail up
var looks := 0.0 # his head against his body, to the left
var nods := 0.0 # and down

var _clock := 0.0
var _head: MeshInstance3D
var _body: MeshInstance3D

static var _shapes := {}


## One that stays where it is, for the scenery.
static func resting(hen := true) -> Node3D:
	var root := Node3D.new()
	root.add_child(_part("whole", hen))
	root.scale = Vector3.ONE * LARGE
	return root


func _init() -> void:
	name = "Drake"
	_body = _part("body", false)
	add_child(_body)
	_head = _part("head", false)
	_head.position = NECK
	add_child(_head)


static func _part(which: String, hen: bool) -> MeshInstance3D:
	var key := which + ("_hen" if hen else "")
	if not _shapes.has(key):
		var root := Node3D.new()
		if which != "head":
			_paint_body(root, hen)
		if which != "body":
			var top := Node3D.new()
			top.position = NECK if which == "whole" else Vector3.ZERO
			root.add_child(top)
			_paint_head(top, hen)
		StaticBatch.bake_accessories(root)
		_shapes[key] = (root.get_child(0) as MeshInstance3D).mesh
		root.free()
	var part := MeshInstance3D.new()
	part.name = which.capitalize()
	part.mesh = _shapes[key]
	part.material_override = StaticBatch.baked_material()
	(part.material_override as ShaderMaterial).set_shader_parameter("stays_whole", true)
	return part


static func _ball(parent: Node3D, at: Vector3, half: Vector3, paint: String, sides := 12, tilt := Vector3.ZERO) -> void:
	var piece := MeshKit.sphere(parent, 1.0, at, "dark", half, sides, sides / 2)
	piece.material_override = Style.flat(Color(paint))
	piece.rotation = tilt


static func _paint_body(root: Node3D, hen: bool) -> void:
	var hull := "c69a68" if hen else "e6ddcd"
	var wing := "9c7146" if hen else "b7a58c"
	_ball(root, Vector3(0, 0.05, 0.015), Vector3(0.140, 0.105, 0.225), hull, 14)
	_ball(root, Vector3(0, 0.075, -0.125), Vector3(0.112, 0.105, 0.115), "b5834f" if hen else "9a5b3a", 12)
	_ball(root, Vector3(0, 0.090, 0.165), Vector3(0.092, 0.066, 0.115), hull, 12)
	_ball(root, Vector3(0, 0.128, 0.265), Vector3(0.050, 0.022, 0.085), "e9d3ae" if hen else "fffdf5", 10, Vector3(-0.42, 0, 0))
	for side: float in [-1.0, 1.0]:
		_ball(root, Vector3(side * 0.108, 0.105, 0.055), Vector3(0.050, 0.068, 0.168), wing, 12, Vector3(0.16, side * 0.10, 0))
		_ball(root, Vector3(side * 0.146, 0.098, 0.095), Vector3(0.014, 0.024, 0.056), "4c83e0", 8, Vector3(0.16, side * 0.10, 0))
	if not hen: # the drake's curl
		_ball(root, Vector3(0, 0.160, 0.232), Vector3(0.017, 0.030, 0.020), "2c3440", 8, Vector3(-0.5, 0, 0))


static func _paint_head(top: Node3D, hen: bool) -> void:
	var feather := "b98a58" if hen else "2f9a63"
	_ball(top, Vector3(0, 0.055, -0.005), Vector3(0.054, 0.085, 0.056), feather, 10, Vector3(0.14, 0, 0))
	if not hen:
		_ball(top, Vector3(0, 0.046, -0.004), Vector3(0.064, 0.016, 0.066), "fffdf5", 12, Vector3(0.14, 0, 0))
	_ball(top, Vector3(0, 0.165, -0.030), Vector3(0.080, 0.077, 0.088), feather, 14)
	_ball(top, Vector3(0, 0.146, -0.135), Vector3(0.036, 0.014, 0.060), "f7b733", 10, Vector3(-0.06, 0, 0))
	_ball(top, Vector3(0, 0.160, -0.108), Vector3(0.026, 0.020, 0.036), "f7b733", 8, Vector3(0.30, 0, 0))
	for side: float in [-1.0, 1.0]:
		_ball(top, Vector3(side * 0.064, 0.182, -0.070), Vector3(0.0125, 0.0165, 0.0145), "1d1a22", 8)
		_ball(top, Vector3(side * 0.072, 0.188, -0.077), Vector3(0.0048, 0.0052, 0.0048), "ffffff", 6)


# --- Swimming -------------------------------------------------------------------

## Paddles toward `to` (in the parent's space) for `dt` seconds. True when he
## is there. He slows down for a sharp turn, and before he arrives.
func paddle(to: Vector3, fast: float, dt: float) -> bool:
	_clock += dt
	var way := Vector2(to.x - position.x, to.z - position.z)
	var left := way.length()
	if left < 0.08:
		speed = move_toward(speed, 0.0, PUSH * 2.0 * dt)
		return true
	var off := wrapf(atan2(-way.x, -way.y) - heading, -PI, PI)
	heading += clampf(off * 2.6, -TURN, TURN) * dt
	var wish := fast * clampf(cos(off), 0.12, 1.0) * clampf(left / 0.7, 0.16, 1.0)
	speed = move_toward(speed, wish, PUSH * dt)
	position += Vector3(-sin(heading), 0, -cos(heading)) * minf(speed * dt, left)
	return false


## Stays where he is, and turns toward `at`.
func turn_to(at: Vector3, dt: float) -> void:
	_clock += dt
	speed = move_toward(speed, 0.0, PUSH * 1.4 * dt)
	position += Vector3(-sin(heading), 0, -cos(heading)) * speed * dt
	heading += clampf(_off(at) * 1.8, -1.3, 1.3) * dt


func _off(at: Vector3) -> float:
	return wrapf(atan2(position.x - at.x, position.z - at.z) - heading, -PI, PI)


## His head turns to `at` first, as far as his neck allows.
func look(at: Variant, dt: float) -> void:
	var to := 0.0 if at == null else clampf(_off(at), -1.15, 1.15)
	looks += (to - looks) * (1.0 - exp(-7.0 * dt))


func pose() -> void:
	var tip := smoothstep(0.0, 1.0, under)
	var steer := Basis(Vector3.UP, heading + 0.045 * sin(_clock * 8.5) * clampf(speed, 0.0, 1.0))
	var roll := 0.05 * sin(_clock * 8.5 + 0.6) * clampf(speed, 0.0, 1.0) + 0.16 * sin(_clock * 13.0) * tip
	basis = steer * Basis(Vector3.RIGHT, -1.42 * tip) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3.ONE * LARGE)
	position.y = 0.010 * sin(_clock * 2.3) - 0.035 * tip
	_head.basis = Basis(Vector3.UP, looks) * Basis(Vector3.RIGHT, -nods)
