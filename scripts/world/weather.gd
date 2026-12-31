class_name Weather
extends Node3D
## Rainy days (Days.raining): rain falls round the child out of doors, the sky
## greys over and the sun softens. Puddles lie on the valley's paths that day
## and the morning after, and each can be splashed in. The morning after rain
## a rainbow stands over the valley.

## Where puddles gather (world x/z, on the valley's and village's paths).
const PUDDLES := [
	Vector2(-4.18, 5.61), Vector2(9.65, 6.15), Vector2(-6.5, -7.7), Vector2(3.5, -19.5), Vector2(8.0, -24.0),
	Vector2(1.0, -31.0), Vector2(-14.0, -24.5), Vector2(12.0, -2.5),
]

const RoofRain := preload("res://scripts/world/roof_rain.gd")

var _rain: CPUParticles3D
var _eaves: RoofRain
var _outside := false
var _puddles: Array[Node3D] = []
var _ripples := {} # puddle -> the wake of the child's most recent splash
var _rainbow: MeshInstance3D
var _splash_count := 0


func build(player: Node3D) -> void:
	_build_rain(player)
	_eaves = RoofRain.new()
	add_child(_eaves)
	if get_parent():
		_eaves.build(get_parent())
	for k in PUDDLES.size():
		_puddle(k)
	_build_rainbow()


## How golden the evening light is (set by World.set_evening).
var evening := 0.0
## And how far the night has come after it (World.set_night).
var night := 0.0


## Rain on, the sky greyed, puddles and rainbow shown as the day says.
## `outdoors`: whether the child is out of doors (no rain falls indoors).
func apply(outdoors: bool, sky: ShaderMaterial) -> void:
	_outside = outdoors
	_refresh_rain()
	var wet := Days.raining() or Days.after_rain()
	for p in _puddles:
		p.visible = wet
	_rainbow.visible = Days.after_rain()
	paint_sky(sky)


func _refresh_rain() -> void:
	var falling: bool = _outside and Days.raining() and not Settings.get_value("reduced_motion")
	_rain.emitting = falling
	_rain.visible = falling
	_eaves.refresh(falling, _outside and Days.after_rain() and not Days.raining() and not Settings.get_value("reduced_motion"))


func paint_sky(sky: ShaderMaterial) -> void:
	var rain := Days.raining()
	sky.set_shader_parameter("wind_speed", Vector2.ZERO if Settings.get_value("reduced_motion") else Vector2(0.035, 0.015))
	# Evening (once the day's work is done) warms the sky's edge and clouds.
	var e := evening * (0.5 if rain else 1.0)
	sky.set_shader_parameter("evening_stars", smoothstep(0.6, 0.99, e))
	var sky_col := (Color("879cb0") if rain else Color("488fca")).lerp(Color("585598"), e)
	var horizon := (Color("dfe2e2") if rain else Color("fee9bd")).lerp(Color("ffa177"), e)
	sky.set_shader_parameter("sky_day", sky_col)
	sky.set_shader_parameter("sky_sunset", sky_col)
	sky.set_shader_parameter("horizon_day", horizon)
	sky.set_shader_parameter("horizon_sunset", horizon)
	sky.set_shader_parameter("cloud_color", (Color("c3c9cf") if rain else Color(1.0, 0.98, 0.94)).lerp(Color("ffd2b8"), e))
	if night > 0.0:
		var n := smoothstep(0.0, 0.85, night)
		var dark := Color("2b3a86") if not rain else Color("39436f")
		for name: String in ["sky_day", "sky_sunset"]:
			sky.set_shader_parameter(name, sky_col.lerp(dark, n))
		for name: String in ["horizon_day", "horizon_sunset"]:
			sky.set_shader_parameter(name, horizon.lerp(Color("6f7fc4"), n))
		sky.set_shader_parameter("cloud_color", Color("ffd2b8").lerp(Color("5c69aa"), n))
	sky.set_shader_parameter("cloud_density", 1.7 if rain else 0.55)
	# The sun in the picture is the moon once the light has changed over.
	var by_moon := night > 0.45
	sky.set_shader_parameter("sun_strength", (0.6 if rain else 3.0) * (1.0 - smoothstep(0.0, 0.45, night)) if not by_moon else (0.3 if rain else 1.5) * smoothstep(0.45, 0.8, night))
	sky.set_shader_parameter("sun_color", Color("dfe8ff") if by_moon else Color(1, 0.93, 0.6))


## How bright the sun is out of doors today (softer on a rainy day).
static func sun_factor() -> float:
	return 0.42 if Days.raining() else 1.0


func _build_rain(player: Node3D) -> void:
	_rain = CPUParticles3D.new()
	_rain.name = "Rain"
	_rain.emitting = false
	_rain.amount = int(700 * clampf(Quality.value("forest_density"), 0.4, 1.0))
	_rain.lifetime = 1.1
	_rain.preprocess = 1.1
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(13, 0.5, 13)
	_rain.direction = Vector3(0.08, -1, 0.04)
	_rain.spread = 3.0
	_rain.gravity = Vector3(0, -9.8, 0)
	_rain.initial_velocity_min = 7.0
	_rain.initial_velocity_max = 9.0
	var drop := QuadMesh.new()
	drop.size = Vector2(0.028, 0.45)
	# Soft tails keep the rain from reading as rigid white bars.
	var tail := GradientTexture2D.new()
	tail.width = 4
	tail.height = 32
	tail.fill_to = Vector2.DOWN
	tail.gradient = Gradient.new()
	tail.gradient.offsets = PackedFloat32Array([0.0, 0.77, 1.0])
	tail.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tail
	m.albedo_color = Color(0.83, 0.91, 1.0, 0.79)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = m
	_rain.mesh = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.position = Vector3(0, 8, 0)
	_rain.add_to_group(DrawAhead.GROUP)
	player.add_child(_rain)
	Settings.changed.connect(_update_drops)


## Stopping emission alone leaves drops in flight for another second.
func _update_drops(key: String) -> void:
	if key == "scenery_quality":
		_rain.amount = int(700 * clampf(Quality.value("forest_density"), 0.4, 1.0))
	elif key != "reduced_motion":
		return
	_refresh_rain()
	if Settings.get_value("reduced_motion"):
		for p: Node3D in _ripples:
			_ripples[p].kill()
			p.get_node("Reflection").material_override.set_shader_parameter("splash", 1.0)
		_ripples.clear()
		for puddle in _puddles:
			for child in puddle.get_children():
				if child is CPUParticles3D:
					child.emitting = false
					child.hide()


func _puddle(k: int) -> void:
	var at: Vector2 = PUDDLES[k]
	var root := Node3D.new()
	root.name = "Puddle%d" % k
	root.position = Vector3(at.x, Terrain.height(at.x, at.y) + 0.03, at.y)
	add_child(root)
	# The plaza and cobbles lie up to 0.055 m above ground. Keep the
	# reflection above them without moving the interaction point.
	var water := MeshInstance3D.new()
	water.name = "Reflection"
	var patch := PlaneMesh.new()
	patch.size = Vector2(2.04, 1.44)
	water.mesh = patch
	water.position.y = 0.035
	water.rotation.y = k * 0.83
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/puddle.gdshader")
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	if k == 0:
		water.add_to_group(DrawAhead.GROUP)
	var it := Interactable.create(root, Vector3.ZERO, "Splash in the puddle", Callable(), 0.7, 0.6)
	it.round_thing(Vector3(0, 0.06, 0), Vector2(1.6, 0.12))
	it.reach = 1.4
	it.action = func() -> void:
		_splash(root)
	_puddles.append(root)


## A splash: drops fly up and fall, and the child giggles at it.
func _splash(root: Node3D) -> void:
	AudioService.play("step")
	_splash_count += 1
	var lines := ["Splash!", "SPLOSH! Your boots are soaked!", "Splish, splash! What fun!", "A big splash! The drops sparkle."]
	get_tree().call_group("main", "show_caption", tr(lines[_splash_count % lines.size()]), 2.2)
	WorldState.set_fact("rain.splashed_day", Days.current_day)
	if Settings.get_value("reduced_motion"):
		return
	# The wake starts at the same instant as the spray. Repeated splashes
	# restart the rings without layering tweens on the same material.
	var surface := root.get_node("Reflection") as MeshInstance3D
	var mat := surface.material_override as ShaderMaterial
	if _ripples.has(root):
		_ripples[root].kill()
	var wake := root.create_tween()
	_ripples[root] = wake
	mat.set_shader_parameter("splash", 0.0)
	wake.tween_property(mat, "shader_parameter/splash", 1.0, 1.0)
	wake.finished.connect(func() -> void: _ripples.erase(root))
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.amount = 26
	burst.lifetime = 0.7
	burst.explosiveness = 1.0
	burst.direction = Vector3.UP
	burst.spread = 55.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 3.4
	burst.gravity = Vector3(0, -9.8, 0)
	burst.scale_amount_min = 0.55
	burst.scale_amount_max = 1.35
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop := SphereMesh.new()
	drop.radius = 0.035
	drop.height = 0.09
	drop.radial_segments = 8
	drop.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.86, 0.98)
	drop.material = m
	burst.mesh = drop
	burst.position = Vector3(0, 0.05, 0)
	root.add_child(burst)
	burst.emitting = true
	get_tree().create_timer(1.2).timeout.connect(burst.queue_free)


## A rainbow, standing over the valley to the north the morning after rain.
func _build_rainbow() -> void:
	var colors := [Color("e0584f"), Color("f09a3e"), Color("f2d24b"), Color("6cbf5a"), Color("4f8fd8"), Color("8a63c9")]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band := 2.6
	var inner := 44.0
	var steps := 48
	for b in colors.size():
		var r0 := inner + (colors.size() - 1 - b) * band
		var r1 := r0 + band
		for s in steps:
			var a0 := PI * float(s) / steps
			var a1 := PI * float(s + 1) / steps
			var p := [Vector3(cos(a0) * r0, sin(a0) * r0, 0), Vector3(cos(a0) * r1, sin(a0) * r1, 0),
				Vector3(cos(a1) * r0, sin(a1) * r0, 0), Vector3(cos(a1) * r1, sin(a1) * r1, 0)]
			for v: Vector3 in [p[0], p[1], p[2], p[1], p[3], p[2]]:
				st.set_color(colors[b])
				st.add_vertex(v)
	_rainbow = MeshInstance3D.new()
	_rainbow.name = "Rainbow"
	_rainbow.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_rainbow.material_override = m
	_rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rainbow.position = Vector3(18, -14, -112)
	_rainbow.add_to_group(DrawAhead.GROUP)
	add_child(_rainbow)
