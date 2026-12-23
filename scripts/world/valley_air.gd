extends MultiMeshInstance3D
## A few eddies under the trees, over the garden and by the water.
## One draw for the valley. The shader moves each petal independently,
## without creating particle systems for every tree.

const MEADOWS := [
	Vector3(-6, 0, 4.5), Vector3(-14, 0, 3), Vector3(-25, 0, 7),
	Vector3(7, 0, 5), Vector3(15, 0, 6), Vector3(20, 0, 0),
	Vector3(0, 0, -9), Vector3(11, 0, -10), Vector3(-14, 0, -10),
	Vector3(-22, 0, -22), Vector3(-23, 0, -39), Vector3(-6, 0, -25),
	Vector3(10, 0, -21), Vector3(3, 0, -32), Vector3(21, 0, -31),
	Vector3(4, 0, -44), Vector3(-22, 0, -41), Vector3(9, 0, -16),
	Vector3(5, .6, -50), Vector3(10, .8, -52), Vector3(8, .3, -59),
]


func _ready() -> void:
	name = "ValleyAir"
	add_to_group(DrawAhead.GROUP)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 6.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/valley_air.gdshader")
	material_override = mat
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = MEADOWS.size() * 24
	var random := RandomNumberGenerator.new()
	random.seed = 4267
	for i in multimesh.instance_count:
		var at: Vector3 = MEADOWS[i % MEADOWS.size()]
		at += Vector3(random.randf_range(-4, 4), 0.0, random.randf_range(-4, 4))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		multimesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), random.randf()))


func refresh(outdoors: bool) -> void:
	visible = outdoors and not Settings.get_value("reduced_motion") and not Days.raining() \
		and Days.snow() == 0.0 and Days.season() != "Winter"
	multimesh.visible_instance_count = MEADOWS.size() * int({"high": 24, "medium": 13, "low": 6}[Quality.tier()])
	material_override.set_shader_parameter("summer", Days.season() == "Summer")
