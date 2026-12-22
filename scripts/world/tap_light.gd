class_name TapLight
extends MeshInstance3D
## Where the child tapped to walk: a small pool of light on the ground, as soft
## as the guide bird's ribbon. It opens like a drop on water and melts away
## once the child is there or turns to something else.

const LIGHT := preload("res://shaders/tap_light.gdshader")
const ACROSS := 1.5 # metres, with the ring open
const LIFT := 0.03
const COME := 0.14 # seconds: at once, so that a tap has its answer
const OPEN := 0.65
const GO := 0.45

var strength := 0.0
var _wanted := 0.0
var _opened := 1.0
var _light := ShaderMaterial.new()


func _init() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * ACROSS
	mesh = flat
	_light.shader = LIGHT
	material_override = _light
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stays where it was put while the child walks.
	top_level = true
	visible = false
	add_to_group(DrawAhead.GROUP)
	set_process(false)


func show_at(point: Vector3) -> void:
	global_position = point + Vector3.UP * LIFT
	strength = 0.0
	_opened = 1.0 if Settings.get_value("reduced_motion") else 0.0
	_wanted = 1.0
	visible = true
	set_process(true)
	_draw_light()


func melt() -> void:
	_wanted = 0.0


func _process(delta: float) -> void:
	strength = move_toward(strength, _wanted, delta / (COME if _wanted > strength else GO))
	_opened = minf(1.0, _opened + delta / OPEN)
	_draw_light()
	if strength == 0.0 and _wanted == 0.0:
		visible = false
		set_process(false)


func _draw_light() -> void:
	_light.set_shader_parameter("strength", smoothstep(0.0, 1.0, strength))
	_light.set_shader_parameter("opened", 1.0 - pow(1.0 - _opened, 2.0))
