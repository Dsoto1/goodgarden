class_name FairyLights
extends MultiMeshInstance3D
## Strings of little lights. Hang as many as a place needs, then `light()`
## draws them all together (shaders/fairy_lights.gdshader).

const WARM: Array[Color] = [Color("ffcf70")]
const MERRY: Array[Color] = [Color("ff5046"), Color("ffc845"), Color("58c96c"), Color("4fa8ff")]
## How wide one light's glow is, in metres.
const GLOW := 0.46

static var _quad: QuadMesh

var _bulbs := [] # [where, colour, size, place along its string, only a glow]


func bulb(at: Vector3, colour: Color, size := 1.0, place := 0) -> void:
	_bulbs.append([at, colour, size, place, 0.0])


## A soft light with no bulb in it, round a star or a candle flame.
func glow(at: Vector3, colour: Color, size: float) -> void:
	_bulbs.append([at, colour, size, 0, 1.0])


## Lights every `gap` metres along `points`, taking turns through `colours`.
func along(points: PackedVector3Array, gap := 0.34, colours := MERRY, size := 1.0) -> void:
	var k := 0
	for p: Array in Trimmings.walk(points, gap):
		bulb(p[0], colours[k % colours.size()], size, k)
		k += 1


## Little drops of light below an edge, short and long by turns.
func icicles(points: PackedVector3Array, gap := 0.36, colours := WARM, size := 0.8) -> void:
	const LONG := [1, 2, 1, 3]
	var k := 0
	for p: Array in Trimmings.walk(points, gap):
		for j: int in LONG[k % LONG.size()]:
			bulb((p[0] as Vector3) + Vector3.DOWN * (0.04 + 0.17 * j), colours[k % colours.size()], size * (1.0 - 0.13 * j), k + j)
		k += 1


func count() -> int:
	return _bulbs.size()


## Draws them. Call once, when every string is up.
func light() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.use_custom_data = true
	all.mesh = _quad
	all.instance_count = _bulbs.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	for i in _bulbs.size():
		var b: Array = _bulbs[i]
		all.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * GLOW * float(b[2])), b[0]))
		all.set_instance_color(i, b[1])
		all.set_instance_custom_data(i, Color(rng.randf(), float(b[3]), float(b[4]), 0))
	multimesh = all
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fairy_lights.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0


## Sends the lights running along their strings for a while.
func dance(seconds := 3.2) -> void:
	var m := material_override as ShaderMaterial
	var t := create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("dance", v), 0.0, 1.0, 0.25)
	t.tween_interval(seconds)
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("dance", v), 1.0, 0.0, 0.9)
