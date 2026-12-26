extends "res://scripts/world/lives/life.gd"
## The morning after rain a small bird comes down to a puddle, dips its head,
## throws water over its back with its wings and shakes itself dry on the
## edge. Somebody too near, and it is off, and back when all is quiet.

const Joints := preload("res://scripts/world/lives/joints.gd")
const FLIGHT := 1.5
const SHY := 1.9 # metres

var puddle: Node3D
var rings: Node3D # WaterRings on the puddle
var spot := Vector3.ZERO # in the puddle, in the world
var joints: Joints
var baths := 2

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _then := ""
var _home := Vector3.ZERO
var _splash := 0.0


func take_up() -> void:
	joints = Joints.new(who.model, "bird")
	who.posed = true
	who.model.position.y = 0.0
	who.model.rotation = Vector3.ZERO
	_home = who.position


func put_down() -> void:
	who.posed = false
	who.model.position.y = 0.0
	who.model.rotation = Vector3.ZERO
	if not doing.is_empty() or who.position.distance_to(_home) > who.radius + 2.0:
		who.position = _home
	who._target = who.position
	joints.let_go()


func fly(to: Vector3, then: String) -> void:
	_from = who.global_position
	_to = to
	_then = then
	start("fly", FLIGHT)


func live(delta: float) -> bool:
	if doing.is_empty():
		fly(spot, "dip")
	left -= delta
	if doing != "fly" and doing != "home" and away() < SHY:
		_leave()
	match doing:
		"fly", "home":
			var k := clampf(1.0 - left / FLIGHT, 0.0, 1.0)
			who.global_position = _from.lerp(_to, smoothstep(0.0, 1.0, k)) + Vector3.UP * 0.9 * sin(k * PI)
			face(_to - _from, delta, 9.0)
			if left <= 0.0:
				who.global_position = _to
				if doing == "home":
					doing = ""
					finish()
					return true
				start(_then, 2.4)
		"dip":
			if left <= 0.0:
				start("splash", 1.9)
		"splash":
			_splash -= delta
			if _splash <= 0.0 and rings and not still:
				_splash = 0.24
				var at := rings.to_local(who.global_position)
				rings.ring(at, 0.55, 0.9, 1.1)
				rings.splash(at + Vector3(luck.randf_range(-0.07, 0.07), 0, luck.randf_range(-0.07, 0.07)), 4, 0.75)
			if left <= 0.0:
				baths -= 1
				if baths > 0:
					start("dip", 2.0)
				else:
					# Out onto the edge, where it is dry.
					var side := (who.global_position - puddle.global_position) * Vector3(1, 0, 1)
					fly(puddle.global_position + (side.normalized() if side.length() > 0.05 else Vector3.RIGHT) * 1.15, "shake")
					left = FLIGHT * 0.5
		"shake":
			if left <= 0.0:
				_leave()
	if seen and is_instance_valid(joints.bones):
		_pose()
	return true


func _leave() -> void:
	var ground := (who.get_parent() as Node3D).to_global(_home)
	fly(ground, "")
	doing = "home"


func _pose() -> void:
	var flap := 0.0
	var dip := 0.0
	var roll := 0.0
	var fluff := 0.0
	match doing:
		"fly", "home":
			flap = 1.15 + 0.75 * sin(t * 42.0)
		"dip":
			dip = maxf(0.0, sin((2.4 - left) * 5.0))
		"splash":
			dip = 0.35
			flap = 0.75 + 0.65 * sin(t * 36.0)
			roll = 0.16 * sin(t * 23.0)
			fluff = 0.12
		"shake":
			var hard := sin(clampf((2.4 - left) / 1.4, 0.0, 1.0) * PI)
			roll = 0.34 * sin(t * 47.0) * hard
			fluff = 0.22 * hard
			flap = 0.3 * hard
	who.model.position.y = -0.012 if doing in ["dip", "splash"] else 0.0
	who.model.rotation = Vector3(-0.42 * dip, 0, roll)
	joints.put(&"body", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * (1.0 + fluff))
	joints.put(&"head", Vector3(-0.8 * dip, 0.5 * sin(t * 2.1) * (1.0 - dip) if doing == "dip" else 0.0, 0), Vector3(0, -0.03 * dip, -0.012 * dip))
	joints.put(&"wing_l", Vector3(0, 0, -flap), Vector3(-0.02 * minf(flap, 1.0), 0, 0), Vector3(1.0, 1.0 + 0.3 * minf(flap, 1.0), 1.0))
	joints.put(&"wing_r", Vector3(0, 0, flap), Vector3(0.02 * minf(flap, 1.0), 0, 0), Vector3(1.0, 1.0 + 0.3 * minf(flap, 1.0), 1.0))
