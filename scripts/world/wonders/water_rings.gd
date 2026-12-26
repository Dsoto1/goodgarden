extends Node3D
## What a finger, a fish or a flat stone leaves on still water: rings that
## widen and fade, and a few drops. Two small crowds, one drawing each, made
## once. The oldest gives way to the newest, so no amount of splashing makes
## more of them, and at rest they are hidden and do no work.
##
## The node lies on the water. Everything here is in its own space.

const DROPS := 14
const FALL := 5.4 # metres a second, each second: a small drop hangs a little

var _count := 10 # rings at once, at most
var _large := 1.0 # drops on open water, which one sees from farther off
var _rings := MultiMeshInstance3D.new()
var _drops := MultiMeshInstance3D.new()
var _look := ShaderMaterial.new()
var _age := PackedFloat32Array() # seconds, INF when it is gone
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _strong := PackedFloat32Array()
var _at := PackedVector3Array()
var _next := 0
var _drop_at := PackedVector3Array()
var _drop_going := PackedVector3Array()
var _drop_next := 0
var _wet := 0 # drops in the air


func _init(count := 10, large := 1.0) -> void:
	name = "WaterRings"
	_count = count
	_large = large
	_age.resize(count)
	_life.resize(count)
	_size.resize(count)
	_strong.resize(count)
	_at.resize(count)
	_age.fill(INF)
	_drop_at.resize(DROPS)
	_drop_at.fill(Vector3.INF)
	_drop_going.resize(DROPS)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_look.shader = preload("res://shaders/water_ring.gdshader")
	_crowd(_rings, flat, _look)
	_rings.multimesh.use_custom_data = true
	_rings.multimesh.instance_count = count
	var bead := SphereMesh.new()
	bead.radius = 1.0
	bead.height = 2.0
	bead.radial_segments = 6
	bead.rings = 3
	_crowd(_drops, bead, Style.flat(Color("d8f4ff"), {"snow_cover": 0.0, "stays_whole": true, "wrap": 0.6}))
	_drops.multimesh.instance_count = DROPS
	set_process(false)


func _crowd(host: MultiMeshInstance3D, mesh: Mesh, look: Material) -> void:
	host.multimesh = MultiMesh.new()
	host.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	host.multimesh.mesh = mesh
	host.material_override = look
	host.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.custom_aabb = AABB(Vector3(-2, -.1, -2), Vector3(4, 1.6, 4))
	host.visible = false
	host.add_to_group(DrawAhead.GROUP)
	add_child(host)


func _ready() -> void:
	_look.set_shader_parameter("middle", Vector2(global_position.x, global_position.z))
	_look.set_shader_parameter("still", Settings.get_value("reduced_motion"))
	Settings.changed.connect(_on_setting)


func _on_setting(key: String) -> void:
	if key == "reduced_motion":
		_look.set_shader_parameter("still", Settings.get_value(key))


## Water with stone, wood or a beach round it: no ring reaches out over the
## rim. `around` is the middle of it in the world (x, z), if not this node.
func keep_within(outer: float, inner := 0.0, around := Vector2.INF) -> void:
	_look.set_shader_parameter("rim", Vector2(inner, outer))
	if around != Vector2.INF:
		_look.set_shader_parameter("middle", around)


## How far from the node rings may be made, for open water.
func reaches(metres: float) -> void:
	for host in [_rings, _drops]:
		host.custom_aabb = AABB(Vector3(-metres, -.1, -metres), Vector3(metres * 2.0, 1.6, metres * 2.0))


## A ring at `at` that grows to `size` metres across.
func ring(at: Vector3, size := .9, strong := 1.0, life := 1.5) -> void:
	var i := _next
	_next = (_next + 1) % _count
	_age[i] = 0.0
	_life[i] = life
	_size[i] = size
	_strong[i] = strong
	_at[i] = Vector3(at.x, 0, at.z)
	_rings.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, 1, size)), _at[i]))
	_rings.multimesh.set_instance_custom_data(i, Color(0, strong, 0, 0))
	_rings.visible = true
	set_process(true)


## A few drops thrown up at `at`, `way` metres a second along the water.
func splash(at: Vector3, count := 4, high := 1.0, way := Vector3.ZERO) -> void:
	if Settings.get_value("reduced_motion"):
		return
	for k in mini(count, DROPS):
		var i := _drop_next
		_drop_next = (_drop_next + 1) % DROPS
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * (k + randf() * .7) / count)
		_drop_at[i] = Vector3(at.x, .01, at.z) + out * .03 * _large
		_drop_going[i] = out * randf_range(.18, .42) * sqrt(_large) + way * randf_range(.3, .7) + Vector3.UP * randf_range(1.0, 1.7) * high
	_wet = DROPS
	_drops.visible = true
	set_process(true)


func is_still() -> bool:
	return not is_processing()


func clear() -> void:
	_age.fill(INF)
	_drop_at.fill(Vector3.INF)
	_rest()


func _rest() -> void:
	_rings.visible = false
	_drops.visible = false
	set_process(false)


func _process(delta: float) -> void:
	if delta > 3.0: # the tablet was put away
		clear()
		return
	var rings := _spread(delta)
	var drops := _fly(delta) if _drops.visible else false
	_rings.visible = rings
	_drops.visible = drops
	if not rings and not drops:
		_rest()


func _spread(delta: float) -> bool:
	var any := false
	for i in _count:
		var u := 1.0
		if not is_inf(_age[i]):
			_age[i] += delta
			u = _age[i] / _life[i]
			if u >= 1.0:
				_age[i] = INF
				_rings.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), _at[i]))
			else:
				any = true
				_rings.multimesh.set_instance_custom_data(i, Color(u, _strong[i], 0, 0))
	return any


func _fly(delta: float) -> bool:
	var any := false
	for i in DROPS:
		if not _drop_at[i].is_finite():
			_drops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		_drop_going[i].y -= FALL * delta
		_drop_at[i] += _drop_going[i] * delta
		if _drop_at[i].y < 0.0:
			_drop_at[i] = Vector3.INF
			_drops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		any = true
		var long := clampf(absf(_drop_going[i].y) * .5, 1.0, 1.7)
		_drops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(.013, .013 * long, .013) * _large), _drop_at[i]))
	return any
