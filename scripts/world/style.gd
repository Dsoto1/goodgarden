class_name Style
extends RefCounted
## One look for the whole world. Every surface, procedural or imported, is
## drawn with the storybook shaders in res://shaders/, so KayKit buildings,
## Quaternius foliage and hand-built pieces share the same light, shade and
## colour grading. Materials are converted once and cached, so instances keep
## sharing them (draw-call friendly).

const SHADERS := {
	"solid": "res://shaders/storybook.gdshader",
	"cloth": "res://shaders/seated_cloth.gdshader",
	"face": "res://shaders/character_face.gdshader",
	"foliage": "res://shaders/storybook_foliage.gdshader",
	"ground": "res://shaders/ground.gdshader",
	"water": "res://shaders/water.gdshader",
	"falls": "res://shaders/falls.gdshader",
}

static var _shaders := {}
static var _converted := {}


static func shader(kind: String) -> Shader:
	if not _shaders.has(kind):
		var surface := load(SHADERS[kind]) as Shader
		if kind in ["solid", "ground", "cloth", "face", "foliage"]:
			# Load on first use. On a fresh checkout Godot parses this script
			# before it imports the PNG referenced by the shader.
			surface.set_default_texture_parameter(&"pigment", load("res://assets/pigment.png") as Texture2D)
		_shaders[kind] = surface
	return _shaders[kind]


## A flat-coloured storybook material for procedural geometry.
static func flat(color: Color, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("foliage" if params.get("foliage", false) else "solid")
	m.set_shader_parameter("albedo_color", color)
	for key: String in params:
		if key != "foliage":
			m.set_shader_parameter(key, params[key])
	return m


static func material(kind: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(kind)
	for key: String in params:
		m.set_shader_parameter(key, params[key])
	return m


## Converts an imported glTF material. `grade` holds saturation/tint/wrap for
## the source pack or prop; `sway` animates alpha-cut foliage in the wind.
static func convert_material(source: Material, grade: Dictionary, sway: float, cache_key: String) -> Material:
	var src := source as BaseMaterial3D
	if src == null:
		return source
	var key := "%s:%d" % [cache_key, src.get_instance_id()]
	if _converted.has(key):
		return _converted[key]
	var cutout := src.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
	var two_sided := src.cull_mode == BaseMaterial3D.CULL_DISABLED
	var m := ShaderMaterial.new()
	m.shader = shader("foliage" if cutout or two_sided or sway > 0.0 else "solid")
	m.set_shader_parameter("albedo_color", src.albedo_color)
	if src.albedo_texture:
		m.set_shader_parameter("albedo_texture", src.albedo_texture)
		m.set_shader_parameter("use_texture", true)
	# Some packs store shader masks (not colour) in vertex colours; grades opt out.
	m.set_shader_parameter("use_vertex_color", src.vertex_color_use_as_albedo and not grade.get("ignore_vertex_color", false))
	if src.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		m.set_shader_parameter("alpha_cut", src.alpha_scissor_threshold)
	if not cutout:
		m.set_shader_parameter("alpha_cut", 0.0)
	m.set_shader_parameter("sway", sway)
	if src.emission_enabled:
		m.set_shader_parameter("emission_color", src.emission * src.emission_energy_multiplier)
	for param: String in ["saturation", "wrap", "rim_strength", "root_shade"]:
		if grade.has(param):
			m.set_shader_parameter(param, float(grade[param]))
	if grade.has("up_normals"):
		m.set_shader_parameter("up_normals", bool(grade["up_normals"]))
	if grade.has("tint"):
		var t: Array = grade["tint"]
		m.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]))
	_converted[key] = m
	return m


## Applies `convert_material` to every surface under `root`.
static func apply(root: Node, grade: Dictionary, sway: float, cache_key: String) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var source := mi.get_active_material(i)
			if source:
				var m := convert_material(source, grade, sway, cache_key)
				if cache_key in Region.TREES: # it steps out of the play camera's way
					var size := mi.mesh.get_aabb().size
					(m as ShaderMaterial).set_shader_parameter("crown_reach", 0.44 * maxf(size.x, size.z))
				mi.set_surface_override_material(i, m)


## Keeps snow off a model in the winter weeks (people and animals): its
## storybook materials are swapped for copies with snow_cover 0, shared
## between models. A `small` animal can't hide the child from the camera, so
## it is never cut away either, even standing right in front of them.
static func no_snow(root: Node, small := false) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.material_override:
			mi.material_override = _snow_free(mi.material_override, small)
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m and not mi.material_override:
				mi.set_surface_override_material(i, _snow_free(m, small))


static var _snow_free_cache := {}


static func _snow_free(m: Material, small: bool) -> Material:
	var sm := m as ShaderMaterial
	if sm == null:
		return m
	var key := [sm.get_instance_id(), small]
	if not _snow_free_cache.has(key):
		var copy := sm.duplicate() as ShaderMaterial
		copy.set_shader_parameter("snow_cover", 0.0)
		if small:
			copy.set_shader_parameter("stays_whole", true)
		_snow_free_cache[key] = copy
	return _snow_free_cache[key]


## Whether the camera leaves this mesh whole (see no_snow).
static func stays_whole(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as ShaderMaterial
	if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
		m = mi.get_active_material(0) as ShaderMaterial
	return m != null and m.get_shader_parameter("stays_whole") == true


## Wind follows the "Less motion" setting.
static func apply_settings() -> void:
	RenderingServer.global_shader_parameter_set("gg_wind", 0.0 if Settings.get_value("reduced_motion") else 1.0)
