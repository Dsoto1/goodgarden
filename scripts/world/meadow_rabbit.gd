extends Node3D
## A little white-blazed cottontail. Local +Z is the nose. Bake the fur,
## markings and toes together on each joint before attaching the next one.

var _lift := Node3D.new()
var _haunches := Node3D.new()
var _chest := Node3D.new()
var _paws := Node3D.new()
var _head := Node3D.new()
var _eyes := Node3D.new()
var _nose := Node3D.new()
var _ears: Array[Node3D] = []
var _shade := MeshInstance3D.new()


func _ready() -> void:
	_shadow()
	add_child(_lift)
	_lift.add_child(_haunches)
	_haunches.position = Vector3(0, 0.18, -0.11)
	_fur(_haunches, Vector3.ZERO, Vector3(0.197, 0.18, 0.202))
	_fur(_haunches, Vector3(0, 0.005, -0.21), Vector3(0.098, 0.097, 0.091), "white")
	for s in [-1.0, 1.0]:
		_fur(_haunches, Vector3(0.137 * s, -0.013, 0), Vector3(0.095, 0.146, 0.145))
		_fur(_haunches, Vector3(0.148 * s, -0.128, 0.055), Vector3(0.073, 0.053, 0.124), "dough")
	StaticBatch.bake_accessories(_haunches)

	_lift.add_child(_chest)
	_chest.position = Vector3(0, 0.19, -0.10)
	_fur(_chest, Vector3(0, 0.045, 0.116), Vector3(0.18, 0.167, 0.223))
	_fur(_chest, Vector3(0, 0.01, 0.177), Vector3(0.149, 0.137, 0.164), "dough")
	StaticBatch.bake_accessories(_chest)
	_chest.add_child(_paws)
	_paws.position = Vector3(0, 0.012, 0.226)
	for s in [-1.0, 1.0]:
		_fur(_paws, Vector3(0.089 * s, -0.069, 0.015), Vector3(0.064, 0.121, 0.061))
		_fur(_paws, Vector3(0.089 * s, -0.151, 0.053), Vector3(0.063, 0.051, 0.081), "dough")
	StaticBatch.bake_accessories(_paws)
	_chest.add_child(_head)
	_face()
	Style.no_snow(_lift, true)
	pose(0, 0, 0, 0, true)


func _face() -> void:
	_fur(_head, Vector3.ZERO, Vector3(0.208, 0.183, 0.18))
	_fur(_head, Vector3(0, 0.038, 0.096), Vector3(0.045, 0.128, 0.089), "dough")
	for s in [-1.0, 1.0]:
		_fur(_head, Vector3(0.041 * s, 0.161, 0.029), Vector3(0.037, 0.064, 0.045)).rotation.z = -s * 0.55
		_fur(_head, Vector3(0.118 * s, -0.046, 0.056), Vector3(0.093, 0.094, 0.1))
		_fur(_head, Vector3(0.057 * s, -0.066, 0.136), Vector3(0.084, 0.071, 0.067), "dough")
		_fur(_head, Vector3(0.143 * s, -0.048, 0.145), Vector3(0.032, 0.017, 0.009), "cheek").rotation.y = 0.3 * s
		for i in 2:
			_fur(_head, Vector3(0.157 * s, -0.069 - i * 0.022, 0.16), Vector3(0.070, 0.003, 0.003), "cloth_brown").rotation.z = (0.1 - i * 0.26) * s
		_fur(_eyes, Vector3(0.125 * s, 0, 0.137), Vector3(0.035, 0.044, 0.025), "hair_black").rotation.y = 0.61 * s
		_fur(_eyes, Vector3(0.133 * s - 0.005, 0.014, 0.161), Vector3.ONE * 0.011, "white")
	StaticBatch.bake_accessories(_head)
	_head.add_child(_eyes)
	_eyes.position.y = 0.018
	StaticBatch.bake_accessories(_eyes)
	_head.add_child(_nose)
	_fur(_nose, Vector3(0, -0.001, 0.204), Vector3(0.03, 0.019, 0.016), "lips")
	_fur(_nose, Vector3(-0.005, 0.008, 0.216), Vector3(0.012, 0.006, 0.005), "cheek")
	StaticBatch.bake_accessories(_nose)
	for s in [-1.0, 1.0]:
		var ear := Node3D.new()
		_head.add_child(ear)
		_ears.append(ear)
		ear.position = Vector3(0.084 * s, 0.113, -0.05)
		_fur(ear, Vector3(0, 0.143, 0), Vector3(0.072, 0.191, 0.048))
		_fur(ear, Vector3(0, 0.152, 0.026), Vector3(0.046, 0.141, 0.03), "cheek")
		StaticBatch.bake_accessories(ear)


func _fur(parent: Node3D, at: Vector3, size: Vector3, color := "bread") -> MeshInstance3D:
	return MeshKit.sphere(parent, 1, at, color, size, 12, 7)


func _shadow() -> void:
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(0.12, 0.10, 0.06, 0.44), Color(0.12, 0.10, 0.06, 0)])
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = fade
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.73, 0.93)
	_shade.mesh = plane
	_shade.material_override = mat
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.position.y = 0.014
	add_child(_shade)


func pose(time: float, hop: float, rear: float, hide: float, still: bool) -> void:
	var arc := 4.0 * hop * (1.0 - hop)
	var twitch := pow(maxf(0.0, cos(time * 2.27)), 9.0) * sin(14.0 * time)
	var graze := smoothstep(0.15, 0.8, sin(time * 1.7 - 1.4)) * (1.0 - rear) * (1.0 - hide) * (1.0 - arc)
	if still:
		arc = 0.0
		graze = 0.0
		twitch = 0.0
	_lift.position.y = 0.16 * arc
	_shade.scale = Vector3.ONE * (1.0 - 0.22 * arc)
	_haunches.rotation.x = 0.62 * arc
	_chest.rotation.x = -0.92 * rear - 0.34 * sin(TAU * hop) + 0.19 * graze
	_paws.rotation.x = -0.56 * rear - 0.77 * arc
	_paws.position.y = 0.012 + 0.046 * graze
	_head.position = Vector3(0, 0.19 - 0.14 * hide - 0.065 * graze, 0.282)
	_head.rotation.x = -_chest.rotation.x - 0.14 - 0.23 * rear + 0.75 * graze
	_head.rotation.z = 0.17 * rear
	_nose.position.y = -0.043 + 0.006 * twitch
	_eyes.scale.y = 1.0 if still else 1.0 - 0.95 * pow(maxf(0.0, sin(time * 1.86)), 240.0)
	for i in 2:
		var sway := twitch if i == 0 else -0.4 * twitch
		_ears[i].rotation = Vector3(-0.23 - 0.19 * i - 0.7 * arc - 0.53 * hide + 0.26 * rear + sway * 0.33, 0, (1 - 2 * i) * (0.27 + 0.11 * i - rear * 0.16))
