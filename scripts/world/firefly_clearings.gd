extends MultiMeshInstance3D
## Pause in the clover, at the seed beds or in the prayer garden at dusk.
## Three little pictures, made by the same lights that dance over the grass.
## One batch with no lamps, shadows, hit boxes or individual insect nodes.

const CENTRES := [Vector3(-1.00, 1.53, 6.48), Vector3(SeedGarden.PATCH.x, 2.19, SeedGarden.PATCH.y), Vector3(-16.46, 1.73, -23.90)]
const MEMORIES := ["fireflies.heart", "fireflies.flower", "fireflies.cross"]
const NOTES := [
	"I stood still in the clover. The fireflies made a heart!",
	"A flower made of little lights grew above my seed beds.",
	"The fireflies made a cross of light!",
]
const DOTS := 30
const DUSK := 0.46
const REACH := 3.05

var at_bench := false
var _ink := ShaderMaterial.new()
var _still := false
var _watching := -1
var _quiet := 0.0
var _spot := Vector2.ZERO
var _shapes := Vector3.ZERO
var _remembered := false


func _ready() -> void:
	name = "Fireflies"
	add_to_group(DrawAhead.GROUP)
	hide()
	set_process(false)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.0
	_ink.shader = load("res://shaders/firefly_clearings.gdshader")
	material_override = _ink
	var wing := QuadMesh.new()
	wing.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = wing
	multimesh.instance_count = DOTS * CENTRES.size()
	for site in CENTRES.size():
		for i in DOTS:
			var index := site * DOTS + i
			var target := _point(site, i)
			# All components in 0..1, including on Compatibility's packed buffer.
			multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, CENTRES[site]))
			multimesh.set_instance_custom_data(index, Color(0.5 + target.x * 0.4, 0.5 + target.y * 0.4, site * 0.5, float(i) / DOTS))


static func _point(site: int, i: int) -> Vector2:
	var angle := i * TAU / DOTS
	match site:
		0:
			# Spread the lights evenly along both cheeks of the heart.
			angle += 0.17 * sin(2.0 * angle)
			var s := sin(angle)
			var y := 13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)
			return Vector2(s * s * s, (y + 2.5) / 16.0)
		1:
			if i >= 25:
				return Vector2.UP.rotated(i * TAU / 5.0) * 0.16
			# Five lights per petal, with a separate golden centre.
			var petal := [Vector2(0, 1.12), Vector2(0.26, 0.91), Vector2(0.20, 0.55), Vector2(-0.20, 0.55), Vector2(-0.26, 0.91)]
			return petal[i % 5].rotated(floorf(i / 5.0) * TAU / 5.0)
		_:
			# The crossbar shares light number six with the upright.
			# The long stem reaches down toward the prayer bench.
			if i < 18:
				return Vector2(0, 1.105 - i * 0.13)
			var x := i - 24 if i < 24 else i - 23
			return Vector2(x * 0.13, 0.455)


func refresh(outdoors: bool, evening: float) -> void:
	var awake := outdoors and evening >= DUSK and not Days.raining() and Days.winter_snow() == 0.0 and Days.season() != "Winter"
	set_process(awake)
	_still = Settings.get_value("reduced_motion")
	_ink.set_shader_parameter("still", _still)
	if not awake:
		hide()
		_watch(-1)
		_shapes = Vector3.ZERO
		_ink.set_shader_parameter("gather", _shapes)


func _watch(site: int) -> void:
	_watching = site
	_quiet = 0.0
	_remembered = site >= 0 and Journal.has_entry("found", MEMORIES[site])


func _process(delta: float) -> void:
	var watching_from_bench := at_bench and GameState.mode() == GameState.Mode.REFLECTION
	if (not GameState.is_exploring() and not watching_from_bench) or get_viewport().disable_3d:
		return
	var world := get_parent() as World
	var at := world.player.global_position
	var p := Vector2(at.x, at.z)
	var site := -1
	# The clover and the flower beds share a path. Let the nearest
	# clearing tell its own story wherever their listening circles meet.
	var nearest := REACH * REACH
	var nearby := false
	for i in CENTRES.size():
		var distance := p.distance_squared_to(Vector2(CENTRES[i].x, CENTRES[i].z))
		if distance < 16.0 * 16.0:
			nearby = true
		if distance <= nearest:
			nearest = distance
			site = i
	visible = nearby
	if site != _watching:
		_spot = p
		_watch(site)
	elif site >= 0 and (p.distance_squared_to(_spot) > 0.025 or world.player.walk_goal() != null):
		_spot = p
		_quiet = 0.0
	if not nearby and _shapes == Vector3.ZERO:
		return
	_quiet += delta
	var before := _shapes
	for i in CENTRES.size():
		var gather := i == site and _quiet >= (0.55 if _remembered else 0.95)
		var target := 1.0 if gather else 0.0
		_shapes[i] = target if _still else move_toward(_shapes[i], target, delta * (0.62 if gather else 1.15))
	if before != _shapes:
		_ink.set_shader_parameter("gather", _shapes)
	# Quiet time is private. No entries or sounds while seated.
	if watching_from_bench:
		# Keep the rest of this visit quiet when the child stands up, too.
		_remembered = true
		return
	if site >= 0 and _shapes[site] >= 1.0 and not _remembered and world.evening >= 0.73:
		_remembered = true
		Journal.add("found", tr(NOTES[site]), MEMORIES[site])
		AudioService.play("pet")
