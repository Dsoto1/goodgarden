extends MultiMeshInstance3D
## A short trail of alternating boot prints. Each footfall softens the oldest
## prints a little. Standing still costs no updates and leaves the trail intact.

const COUNT := 16
enum Shape { BOOT, PAW, HOOF, HORSE }
var shape := Shape.BOOT
var _next := 0


func _ready() -> void:
	name = "SnowPrints"
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sole := PlaneMesh.new()
	sole.size = Vector2(0.24, 0.38)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/snow_print.gdshader")
	sole.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sole
	multimesh.instance_count = COUNT
	add_to_group(DrawAhead.GROUP)
	clear_trail()
	Days.day_started.connect(func(_day: int) -> void: clear_trail())
	Settings.changed.connect(func(key: String) -> void:
		if key == "reduced_motion":
			clear_trail())


func clear_trail() -> void:
	multimesh.visible_instance_count = 0
	_next = 0


## Use the same sixteen impressions and the same multiply pass on wet
## ground and sand. Match the two shores in ground.gdshader. No idle work.
static func soft_ground(at: Vector3) -> bool:
	if Days.snow() >= 0.5:
		return true
	if at.y < 1.48 and (at.x >= 165.0 or Vector2(at.x, at.z).distance_squared_to(Vector2(82, 46)) < 441.0):
		return true
	return Days.raining() or Days.after_rain()


func step(at: Vector3, motion: Vector3, normal: Vector3) -> void:
	# The separate indoor rooms are off-map. Leave the river decks, ford,
	# steep slopes and raised surfaces (such as jetties) unmarked as well.
	if at.x > 900.0 or normal.y < 0.95 or Terrain.river_bank_distance(at.x, at.z) < 1.6:
		return
	var forward := motion.slide(normal)
	if forward.length_squared() < 0.001 or absf(at.y - Terrain.height(at.x, at.z)) > 0.12:
		return
	var side := -1.0 if _next % 2 == 0 else 1.0
	var axes := Basis.looking_at(forward, normal)
	# Sit on the snow but below the raised soil and cobbles. A trail
	# crossing a swept path then stops and resumes exactly at its edges.
	var center := at + axes.x * side * (0.092 if shape == Shape.BOOT else 0.071) + normal * 0.024
	var boot := Transform3D(axes.rotated(normal, -side * 0.09), center)
	if shape != Shape.BOOT:
		boot.basis = boot.basis.scaled(Vector3.ONE * 0.82)
	multimesh.set_instance_transform(_next, boot)
	var count := mini(COUNT, multimesh.visible_instance_count + 1)
	for age in count:
		var weight := 1.0 - smoothstep(4.0, float(COUNT), age)
		multimesh.set_instance_custom_data((_next - age + COUNT) % COUNT, Color(weight, side * 0.5 + 0.5, shape / 3.0, 1))
		side = -side
	multimesh.visible_instance_count = count
	_next = (_next + 1) % COUNT
