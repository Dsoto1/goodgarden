class_name Rehearsal
extends SubViewport
## A browser builds the program for a material the first time it is drawn in a
## given light, and everything waits for it. Some hundred and twenty of them
## fall due when a garden opens. So once the title has nothing better to do
## (HeadStart), a speck of each material is drawn on this small stage out of
## sight: with the sun's shadows and without, and by a lamp where the garden
## has one near.
##
## The list of materials is baked from the garden itself by
## tools/bake_rehearsal.tscn. One that is missing from it is only made later,
## as DrawAhead always did.

const SHEET := "res://assets/rehearsal.tres"
const LAMP := Vector3(0, 0, 50)

static var _drawn: Array[Material] = [] # kept, so that their programs are

var _sun := DirectionalLight3D.new()


func _init() -> void:
	name = "Rehearsal"
	size = Vector2i(32, 32)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


## `busy` says when the title has a finger on it, and the stage waits.
func run(busy: Callable) -> void:
	var sheet: Resource = load(SHEET) if _drawn.is_empty() else null
	if sheet == null:
		return
	var looks: Dictionary = sheet.get_meta("looks")
	_light(looks.sky)
	add_child(MapPanel.sample())
	add_child((load(PrimitiveRegistry.PRIMITIVES.look_closely) as GDScript).sample())
	for at: Vector3 in [Vector3.ZERO, LAMP]:
		var eye := Camera3D.new()
		eye.position = at + Vector3(0, 0, 3)
		add_child(eye)
		eye.make_current()
		var waiting := []
		for how: String in ["one", "many"]:
			for material: Material in looks[how + (" by a lamp" if at == LAMP else "")]:
				waiting.append([material, how == "many"])
		while not waiting.is_empty():
			while busy.call():
				await get_tree().process_frame
			var pair := []
			for look: Array in waiting.slice(0, 2):
				_drawn.append(look[0])
				pair.append(_speck(look[0], look[1]))
				pair[-1].position = at
				add_child(pair[-1])
			waiting = waiting.slice(2)
			for shadows: bool in [false, true]:
				_sun.shadow_enabled = shadows
				await get_tree().process_frame
			for speck: Node in pair:
				speck.queue_free()
		eye.queue_free()


## The same kinds of light as World's; their colours don't matter here.
func _light(sky_material: Material) -> void:
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_SKY
	air.environment.sky = Sky.new()
	air.environment.sky.sky_material = sky_material
	air.environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	air.environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.fog_enabled = true
	air.environment.adjustment_enabled = true
	add_child(air)
	var high := Quality.tier() == "high"
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if high else DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_blend_splits = high
	_sun.directional_shadow_max_distance = 16.0
	add_child(_sun)
	var lamp := OmniLight3D.new()
	lamp.position = LAMP + Vector3(0, 0.5, 0)
	lamp.omni_range = 2.0
	add_child(lamp)


static func _speck(material: Material, many: bool) -> GeometryInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.1, 0.1)
	var speck: GeometryInstance3D
	if many:
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_colors = true
		crowd.use_custom_data = true
		crowd.mesh = mesh
		crowd.instance_count = 1
		crowd.set_instance_transform(0, Transform3D.IDENTITY)
		speck = MultiMeshInstance3D.new()
		speck.multimesh = crowd
	else:
		speck = MeshInstance3D.new()
		speck.mesh = mesh
	speck.material_override = material
	return speck
