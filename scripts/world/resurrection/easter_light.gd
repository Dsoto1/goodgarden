extends Node3D
## The light over the Garden of the Resurrection, in the moods of the Easter
## story. The garden brings its own sky and its own sun, worn only by the camera
## while the child is there: the valley's sky, weather, evening and day are never
## touched, and are found exactly as they were left.
##
##   show_state("before_dawn")              at once
##   show_state("resurrection_morning", 20) as a slow sunrise
##
## A state is only a row of numbers, so the story's director can change one here
## without touching anything else. Less motion turns a slow change into a cut.

signal state_changed(id: String) ## the light has arrived

const ORDER := ["quiet_friday", "saturday_waiting", "before_dawn", "resurrection_morning", "open_garden"]

## `open` is where the stone stands when this state is shown by itself. The
## colours are the storybook's own; nothing here ever goes darker than dusk.
const STATES := {
	"quiet_friday": {
		"title": "Quiet Friday", "open": false,
		"sky": Color("8f9cb4"), "horizon": Color("d6cec6"), "below": Color("8f977f"), "cloud": Color("d9d6d6"), "clouds": 0.95, "disc": 0.0,
		"sun": Color("efdccb"), "sun_power": 0.36, "sun_high": -46.0, "sun_way": 24.0,
		"fill": Color("c9cde0"), "fill_power": 0.34, "haze": Color("b9bdca"), "haze_thick": 0.0056, "colour": 0.80, "contrast": 1.02,
		"breeze": 0.0, "lamp": 0.7,
	},
	"saturday_waiting": {
		"title": "Saturday Waiting", "open": false,
		"sky": Color("86a7cf"), "horizon": Color("ecdfcd"), "below": Color("8a9c72"), "cloud": Color("f3ece4"), "clouds": 0.75, "disc": 0.6,
		"sun": Color("fbe8d0"), "sun_power": 0.58, "sun_high": -52.0, "sun_way": 8.0,
		"fill": Color("cfd9ee"), "fill_power": 0.31, "haze": Color("bccbdc"), "haze_thick": 0.0055, "colour": 0.96, "contrast": 1.05,
		"breeze": 0.55, "lamp": 0.8,
	},
	"before_dawn": {
		"title": "Before Dawn", "open": false,
		"sky": Color("454d97"), "horizon": Color("c0a6d2"), "below": Color("565e88"), "cloud": Color("9c8cc6"), "clouds": 0.55, "disc": 0.0,
		"sun": Color("bcc2ff"), "sun_power": 0.37, "sun_high": -30.0, "sun_way": 48.0,
		"fill": Color("8f9bee"), "fill_power": 0.29, "haze": Color("7d82bd"), "haze_thick": 0.0056, "colour": 1.05, "contrast": 1.05,
		"breeze": 0.35, "lamp": 0.9,
	},
	"resurrection_morning": {
		"title": "Resurrection Morning", "open": false,
		"sky": Color("6ea6e0"), "horizon": Color("ffdfb8"), "below": Color("a2a56c"), "cloud": Color("fff0d8"), "clouds": 0.5, "disc": 3.4,
		"sun": Color("ffdba8"), "sun_power": 0.88, "sun_high": -23.0, "sun_way": 34.0,
		"fill": Color("c6d2ff"), "fill_power": 0.30, "haze": Color("f0dccb"), "haze_thick": 0.0046, "colour": 1.06, "contrast": 1.08,
		"breeze": 0.8, "lamp": 1.5,
	},
	"open_garden": {
		"title": "The Open Garden", "open": true,
		"sky": Color("4d8ed8"), "horizon": Color("ece6d6"), "below": Color("7f9f68"), "cloud": Color(1.0, 0.98, 0.94), "clouds": 0.55, "disc": 3.0,
		"sun": Color("ffe7c6"), "sun_power": 0.78, "sun_high": -37.0, "sun_way": 38.0,
		"fill": Color("c9ddfc"), "fill_power": 0.28, "haze": Color("b4cde2"), "haze_thick": 0.0042, "colour": 1.08, "contrast": 1.07,
		"breeze": 1.0, "lamp": 1.25,
	},
	# The steps between, for the Easter story (easter_story.gd).
	"friday_noon": {
		"title": "Friday, Midday", "open": false,
		"sky": Color("93a9c6"), "horizon": Color("e3ddd2"), "below": Color("8c9a78"), "cloud": Color("e6e2dd"), "clouds": 0.9, "disc": 0.0,
		"sun": Color("f6e8d6"), "sun_power": 0.55, "sun_high": -52.0, "sun_way": 24.0,
		"fill": Color("cdd6e6"), "fill_power": 0.34, "haze": Color("c0c8d2"), "haze_thick": 0.005, "colour": 0.88, "contrast": 1.03,
		"breeze": 0.3, "lamp": 0.7,
	},
	"friday_hush": {
		"title": "Friday, The Hush", "open": false,
		"sky": Color("6a7391"), "horizon": Color("b7a9ab"), "below": Color("6f7469"), "cloud": Color("a9a4b0"), "clouds": 1.0, "disc": 0.0,
		"sun": Color("dcccd0"), "sun_power": 0.27, "sun_high": -40.0, "sun_way": -40.0,
		"fill": Color("aeb4d2"), "fill_power": 0.33, "haze": Color("9a9db4"), "haze_thick": 0.0062, "colour": 0.72, "contrast": 1.0,
		"breeze": 0.0, "lamp": 0.7,
	},
	"friday_evening": {
		"title": "Friday Evening", "open": false,
		"sky": Color("8791b8"), "horizon": Color("f1cfa6"), "below": Color("8b8668"), "cloud": Color("e6c9b8"), "clouds": 0.7, "disc": 0.8,
		"sun": Color("f4c492"), "sun_power": 0.6, "sun_high": -17.0, "sun_way": -64.0,
		"fill": Color("b9bfe0"), "fill_power": 0.31, "haze": Color("d3bfb4"), "haze_thick": 0.0058, "colour": 0.92, "contrast": 1.04,
		"breeze": 0.2, "lamp": 1.3,
	},
	"friday_dusk": {
		"title": "Friday, Dusk", "open": false,
		"sky": Color("5a6196"), "horizon": Color("caa9b4"), "below": Color("64677f"), "cloud": Color("a99bbd"), "clouds": 0.7, "disc": 0.0,
		"sun": Color("c3bfe8"), "sun_power": 0.32, "sun_high": -34.0, "sun_way": -40.0,
		"fill": Color("98a0dc"), "fill_power": 0.31, "haze": Color("8c8db6"), "haze_thick": 0.006, "colour": 0.92, "contrast": 1.03,
		"breeze": 0.0, "lamp": 1.2,
	},
	"silver_morning": {
		"title": "Saturday, Silver Morning", "open": false,
		"sky": Color("a3b8d2"), "horizon": Color("eef0ee"), "below": Color("93a08c"), "cloud": Color("f4f5f4"), "clouds": 0.85, "disc": 0.9,
		"sun": Color("eef1f2"), "sun_power": 0.54, "sun_high": -26.0, "sun_way": 52.0,
		"fill": Color("cbd8ee"), "fill_power": 0.35, "haze": Color("cfdae4"), "haze_thick": 0.0068, "colour": 0.8, "contrast": 1.04,
		"breeze": 0.15, "lamp": 0.8,
	},
	"saturday_evening": {
		"title": "Saturday Evening", "open": false,
		"sky": Color("7387bb"), "horizon": Color("f3cdb4"), "below": Color("7f8570"), "cloud": Color("efcdc6"), "clouds": 0.6, "disc": 0.7,
		"sun": Color("f7cba2"), "sun_power": 0.54, "sun_high": -18.0, "sun_way": -58.0,
		"fill": Color("b4bfe6"), "fill_power": 0.31, "haze": Color("c9bcc6"), "haze_thick": 0.0056, "colour": 0.98, "contrast": 1.05,
		"breeze": 0.2, "lamp": 1.1,
	},
	"first_birds": {
		"title": "The First Birds", "open": false,
		"sky": Color("5a66ae"), "horizon": Color("dcb6c4"), "below": Color("6a6f8c"), "cloud": Color("c2a6cc"), "clouds": 0.5, "disc": 0.0,
		"sun": Color("d2c8f4"), "sun_power": 0.42, "sun_high": -26.0, "sun_way": 46.0,
		"fill": Color("9ca8ee"), "fill_power": 0.31, "haze": Color("9a97c4"), "haze_thick": 0.0055, "colour": 1.03, "contrast": 1.05,
		"breeze": 0.4, "lamp": 1.0,
	},
	"first_light": {
		"title": "The First Sunlight", "open": true,
		"sky": Color("7690d2"), "horizon": Color("ffcfa8"), "below": Color("968c7a"), "cloud": Color("ffd9c4"), "clouds": 0.45, "disc": 2.6,
		"sun": Color("ffc88c"), "sun_power": 1.0, "sun_high": -9.0, "sun_way": 2.0,
		"fill": Color("b4bff2"), "fill_power": 0.27, "haze": Color("e8c4b8"), "haze_thick": 0.005, "colour": 1.04, "contrast": 1.07,
		"breeze": 0.45, "lamp": 0.35,
	},
	"golden_morning": {
		"title": "The Sun Is Up", "open": true,
		"sky": Color("68a2e2"), "horizon": Color("ffdca6"), "below": Color("a6a368"), "cloud": Color("fff0d2"), "clouds": 0.5, "disc": 3.4,
		"sun": Color("ffd594"), "sun_power": 0.96, "sun_high": -21.0, "sun_way": 34.0,
		"fill": Color("c8d2fc"), "fill_power": 0.29, "haze": Color("f2dcc2"), "haze_thick": 0.0044, "colour": 1.1, "contrast": 1.08,
		"breeze": 0.9, "lamp": 1.4,
	},
}

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")

var state := "open_garden"
var still := false # Less motion
var environment: Environment
var sun := DirectionalLight3D.new()
## The warm light in the chamber. It casts no shadow, and is off while the
## stone is closed.
var lamp := OmniLight3D.new()

var _now := {}
var _from := {}
var _to := {}
var _clock := 0.0
var _seconds := 0.0
var _world: World
var _uncovered := 0.0
var _breezes := {} # material -> its own sway


## `world` lends its painted clouds and its shadow settings (null in the studio).
func build(world: World) -> void:
	name = "EasterLight"
	_world = world
	environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = _sky(world)
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.adjustment_enabled = true
	environment.fog_enabled = true
	environment.fog_aerial_perspective = 0.18
	environment.fog_sky_affect = 0.08
	sun.name = "GardenSun"
	sun.shadow_enabled = true
	add_child(sun)
	lamp.name = "ChamberLight"
	lamp.position = Vector3(-0.1, 1.35, -11.0)
	lamp.light_color = Color("ffd79c")
	lamp.omni_range = 4.2
	lamp.omni_attenuation = 0.8
	lamp.visible = false
	add_child(lamp)
	for kind: String in ["olive", "cypress", "lily", "low"]:
		var m: ShaderMaterial = Rock._mats.get(kind)
		if m:
			_breezes[m] = float(m.get_shader_parameter("sway"))
	set_process(false)
	_now = STATES[state].duplicate()
	_wear(_now)


func show_state(id: String, seconds := 0.0) -> void:
	if not STATES.has(id):
		push_warning("Easter light: no state called %s" % id)
		return
	state = id
	_to = STATES[id]
	if seconds <= 0.0 or still:
		set_process(false)
		_now = _to.duplicate()
		_wear(_now)
		state_changed.emit(id)
		return
	_from = _now.duplicate()
	_clock = 0.0
	_seconds = seconds
	set_process(true)


func is_changing() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	_clock += delta
	var t := clampf(_clock / _seconds, 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	for key: String in _to:
		var a: Variant = _from[key]
		if a is Color:
			_now[key] = a.lerp(_to[key], eased)
		elif a is float:
			_now[key] = lerpf(a, _to[key], eased)
	_wear(_now)
	if t >= 1.0:
		set_process(false)
		state_changed.emit(state)


## The stone lets in this much of the morning (0 to 1).
func uncover(share: float) -> void:
	_uncovered = share
	lamp.visible = share > 0.01
	lamp.light_energy = float(_now.get("lamp", 1.0)) * (0.15 + 0.85 * smoothstep(0.0, 1.0, share))


## Follows the player's own picture quality, as the valley's sun does.
func match_quality() -> void:
	if _world:
		var theirs := _world.sun
		for property: StringName in [&"shadow_enabled", &"directional_shadow_max_distance", &"directional_shadow_mode", &"directional_shadow_split_1", &"directional_shadow_blend_splits", &"shadow_bias", &"shadow_normal_bias", &"shadow_blur"]:
			sun.set(property, theirs.get(property))
	else:
		sun.directional_shadow_max_distance = 40.0
	_wear(_now)


func _wear(s: Dictionary) -> void:
	var sky := environment.sky.sky_material as ShaderMaterial
	for pair: Array in [["sky_day", "sky"], ["sky_sunset", "sky"], ["horizon_day", "horizon"], ["horizon_sunset", "horizon"], ["ground_color", "below"], ["cloud_color", "cloud"], ["cloud_density", "clouds"], ["sun_strength", "disc"], ["sun_color", "sun"]]:
		sky.set_shader_parameter(pair[0], s[pair[1]])
	environment.adjustment_saturation = s.colour
	environment.adjustment_contrast = s.contrast
	environment.fog_light_color = s.haze
	environment.fog_density = s.haze_thick
	var direct: float = s.sun_power
	var bounce: float = s.fill_power
	var warm: Color = s.sun
	var fill: Color = s.fill
	if not sun.shadow_enabled:
		# The same picture without the shadow pass, worked out as the valley does.
		var same := World._without_shadow_pass(warm.srgb_to_linear() * direct, fill.srgb_to_linear() * bounce)
		direct = maxf(0.001, maxf(same[0].r, maxf(same[0].g, same[0].b)))
		bounce = maxf(0.001, maxf(same[1].r, maxf(same[1].g, same[1].b)))
		warm = (same[0] / direct).linear_to_srgb()
		fill = (same[1] / bounce).linear_to_srgb()
	environment.ambient_light_color = fill
	environment.ambient_light_energy = bounce
	sun.light_color = warm
	sun.light_energy = direct
	sun.rotation_degrees = Vector3(s.sun_high, s.sun_way, 0)
	for m: ShaderMaterial in _breezes:
		m.set_shader_parameter("sway", _breezes[m] * float(s.breeze))
	uncover(_uncovered)


## The valley's painted sky, in a coat of its own. The cloud pictures are
## shared, not made again.
func _sky(world: World) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/third_party/binbun/skies/sky.gdshader")
	var theirs: ShaderMaterial = null
	if world:
		theirs = world.environment.sky.sky_material as ShaderMaterial
	for key: String in ["cloud_tex_01", "cloud_tex_02", "night_noise_01", "night_noise_02"]:
		if theirs:
			m.set_shader_parameter(key, theirs.get_shader_parameter(key))
	for pair: Array in [["horizon_exponent", 7.0], ["use_directional_light", true], ["cloud_tiling", Vector2(0.35, 0.35)], ["cloud_depth", 0.0], ["cloud_shape_exponent", 0.2], ["cloud_occlude_exponent", 1.6], ["sun_scale", 0.04]]:
		m.set_shader_parameter(pair[0], pair[1])
	set_drift(m)
	return m


func set_drift(m: ShaderMaterial = null) -> void:
	if m == null:
		m = environment.sky.sky_material as ShaderMaterial
	m.set_shader_parameter("wind_speed", Vector2.ZERO if still else Vector2(0.04, 0.03))
