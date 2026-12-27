extends RefCounted
## Small pools of lamplight appear as the sun goes down. Billboards and
## shared materials keep the effect inexpensive on the Compatibility renderer.

static var _lights := {}
static var _puff: StandardMaterial3D


static func lamp(parent: Node3D, at: Vector3, radius := 0.55, ground_y := 0.035) -> void:
	_glow(parent, at, radius, false)
	if ground_y > -100.0:
		_glow(parent, Vector3(at.x, ground_y, at.z), radius * 2.65, true)


## The light a lamp throws on the ground, for a flat square mesh.
static func pool() -> ShaderMaterial:
	return _light(true)


static func _light(ground: bool) -> ShaderMaterial:
	if not _lights.has(ground):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/lantern.gdshader")
		mat.set_shader_parameter("ground", ground)
		_lights[ground] = mat
	return _lights[ground]


static func _glow(parent: Node3D, at: Vector3, radius: float, ground: bool) -> void:
	var light := MeshInstance3D.new()
	light.name = "LightPool" if ground else "LanternGlow"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	light.mesh = quad
	light.material_override = _light(ground)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.visibility_range_end = 32.0 if ground else 54.0
	light.extra_cull_margin = radius
	if ground:
		light.rotation.x = -PI / 2.0
	light.position = at
	parent.add_child(light)


static func smoke(parent: Node3D, at: Vector3) -> void:
	if _puff == null:
		var texture := GradientTexture2D.new()
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.gradient = Gradient.new()
		texture.gradient.colors = PackedColorArray([Color("ffeddbab"), Color("eddac200")])
		_puff = StandardMaterial3D.new()
		_puff.albedo_texture = texture
		_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_puff.vertex_color_use_as_albedo = true
		_puff.billboard_keep_scale = true
	var plume := CPUParticles3D.new()
	plume.name = "ChimneySmoke"
	plume.position = at
	plume.amount = 15 if Quality.tier() != "low" else 7
	plume.lifetime = 4.6
	plume.preprocess = 4.6
	plume.direction = Vector3(0.17, 1.0, 0.03)
	plume.spread = 9
	plume.initial_velocity_min = 0.66
	plume.initial_velocity_max = 0.8
	plume.gravity = Vector3(0.17, 0.0, 0.03)
	plume.scale_amount_curve = Curve.new()
	plume.scale_amount_curve.add_point(Vector2(0.0, 0.18))
	plume.scale_amount_curve.add_point(Vector2(1.0, 1.0))
	plume.color_ramp = Gradient.new()
	plume.color_ramp.colors = PackedColorArray([Color(1,1,1,0.48), Color(1,1,1,0)])
	var puff := QuadMesh.new()
	puff.material = _puff
	puff.size = Vector2.ONE * 2.4
	plume.mesh = puff
	plume.visibility_range_end = 60.0
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.add_to_group(DrawAhead.GROUP)
	parent.add_child(plume)
	var sync := func(key: String) -> void: _set_motion(key, plume)
	sync.call("reduced_motion")
	Settings.changed.connect(sync)
	plume.tree_exiting.connect(Settings.changed.disconnect.bind(sync), CONNECT_ONE_SHOT)


static func _set_motion(key: String, plume: CPUParticles3D) -> void:
	if key == "reduced_motion":
		plume.visible = not Settings.get_value("reduced_motion")
		plume.emitting = plume.visible
