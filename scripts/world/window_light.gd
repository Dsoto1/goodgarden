extends Node3D
## Sun through the cottage curtains, lamplight spilling into the village.
## All the panes on one street share a single draw, including their pools
## of light. No new lamps, shadows or per-frame updates.

var _sun: Shader = load("res://shaders/sunbeam.gdshader")
var _glow: Shader = load("res://shaders/window_bloom.gdshader")
const LaneLanterns := preload("res://scripts/world/lane_lanterns.gd")
const FACADES := &"window_light_sources"

var _room := Node3D.new()
var _street := Node3D.new()
var _dust: MultiMeshInstance3D
var _grove: MultiMeshInstance3D


## In the evening the windows light up one by one: each has its turn, 1 to
## TURNS, mixed so that neighbours never go together. (0: the cottage, first.)
const TURNS := 8
static var _panes := 0


## The village is about to be built: always the same turns.
static func start() -> void:
	_panes = 0


## Record the real glazing before the village is batched. Local +Z faces
## out. A lantern is a point rather than a rectangle of glass. Returns the
## palette name of the pane, which carries its turn.
static func mark(parent: Node3D, center: Vector3, size := Vector2.ZERO) -> String:
	if not parent.has_meta(FACADES):
		parent.add_to_group(FACADES)
		parent.set_meta(FACADES, [])
	var turn := 0
	if size != Vector2.ZERO:
		turn = (_panes * 5) % TURNS + 1
		_panes += 1
	parent.get_meta(FACADES).append([center, size, turn])
	return "glass@%d" % turn


## Lanterns come on along the way from the cottage, as in evening_lamps.gdshaderinc.
static func way_from_home(at: Vector3) -> float:
	return clampf(Vector2(at.x - 5.0, at.z - 1.0).length() / 52.0, 0.0, 1.0) * 0.8


func _ready() -> void:
	name = "WindowLight"
	_room.name = "CottageSun"
	_street.name = "Outside"
	add_child(_room)
	add_child(_street)
	var world := get_parent() as World
	var home := world.regions.get("home") as Node3D
	if home:
		_room.global_position = home.global_position
		_cottage()
		_porch(home)
	var village := world.regions.get("village") as Node3D
	if village:
		_square(village)
	if world.regions.has("valley"):
		_oaks()
	on_mood_entered(world.mood)
	Settings.changed.connect(_on_settings)
	_on_settings("scenery_quality")


func on_mood_entered(mood: String) -> void:
	_room.visible = mood == "home"
	_street.visible = mood == "outdoor"


func _on_settings(key: String) -> void:
	if _grove and key == "scenery_quality":
		_grove.visible = Quality.tier() != "low"
	if _dust and key in ["scenery_quality", "reduced_motion"]:
		var count := int({"low": 0, "medium": 21, "high": 36}[Quality.tier()])
		_dust.visible = count > 0 and not Settings.get_value("reduced_motion")
		_dust.multimesh.visible_instance_count = count


## Each entry pairs a unit quad's transform with its shader controls.
## Red selects the effect (beam, pane, or particle), green its strength.
## The spare channels carry a stable phase and speed for each mote, or a
## window's turn in the evening.
static func _batch(parent: Node3D, shader: Shader, parts: Array, center := Vector3.ZERO) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 46.0
	node.position = center
	node.extra_cull_margin = 0.8
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = parts.size()
	for i in parts.size():
		mm.set_instance_transform(i, parts[i][0])
		mm.set_instance_custom_data(i, parts[i][1])
	node.multimesh = mm
	node.add_to_group(DrawAhead.GROUP)
	parent.add_child(node)
	return node


## A narrow sheet of dust-lit air through each row of the six-pane sash.
## Carry the same slant through to a soft print of the panes on the floor.
func _cottage() -> void:
	var shafts := []
	var motes := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1561
	var windows := [
		[Vector3(-3.72, 1.55, -1), Vector3.BACK, Vector3(1.59, -1, 0.27)],
		[Vector3(1.25, 1.55, -2.72), Vector3.RIGHT, Vector3(0.59, -1, 1.95)],
	]
	for window: Array in windows:
		var pane: Vector3 = window[0]
		var span: Vector3 = window[1] * 1.23
		var slope: Vector3 = window[2]
		var across := Vector3(slope.x, 0, slope.z)
		var foot := pane + slope * (pane.y - 0.136)
		var floor_basis := Basis(span * 1.21, across * 1.18, Vector3.UP)
		shafts.append([Transform3D(floor_basis, foot), Color(0.5, 0.236, 0)])
		for row: int in [-1, 0, 1]:
			var start := pane + Vector3.UP * row * 0.336
			var ray := slope * (start.y - 0.14)
			var basis := Basis(span * 1.14, -ray, ray.cross(span).normalized())
			shafts.append([Transform3D(basis, start + ray / 2), Color(0, 0.128, 0)])
	# The shorter print where the supper table catches the light.
	var top := Basis(Vector3.RIGHT * 1.14, Vector3(0.31, 0, 1.05), Vector3.UP)
	shafts.append([Transform3D(top, Vector3(1.64, 0.871, -1.37)), Color(0.5, 0.16, 0)])
	for i in 36:
		var window: Array = windows[i % windows.size()]
		var pos: Vector3 = window[0] + window[1] * rng.randf_range(-0.52, 0.52)
		pos += window[2] * rng.randf_range(0.06, 1.22)
		pos.y += rng.randf_range(-0.22, 0.22)
		motes.append([Transform3D(Basis.IDENTITY, pos), Color(1, rng.randf(), rng.randf(), rng.randf())])
	_batch(_room, _sun, shafts)
	_dust = _batch(_room, _sun, motes)


## Shafts between the great oak and the trees on either side of the grove.
## One small patch for the whole clearing. The light falls east and north,
## in line with the morning shadows, and thins to nothing near the camera.
func _oaks() -> void:
	var shafts := []
	var slope := Vector3(0.77, -1, -0.85)
	for start: Vector3 in [Vector3(-6.3, 5.3, 1.7), Vector3(-2.6, 5.45, -2.7), Vector3(3.4, 4.3, -2.05)]:
		for offset: float in [-0.68, 0.0, 0.48]:
			var ray := slope * start.y
			var width := 1.8 if offset == 0.0 else 0.4
			var top := start + Vector3(offset, 0, offset * 0.4)
			var basis := Basis(Vector3.RIGHT * width, -ray, Vector3.BACK)
			shafts.append([Transform3D(basis, top + ray / 2), Color(0.25, 0.197, 0)])
			var patch := Basis(Vector3.RIGHT * width, Vector3(0.94, 0, -1.12), Vector3.UP)
			shafts.append([Transform3D(patch, top + ray + Vector3.UP * 0.032), Color(0.65, 0.105, 0)])
	_grove = _batch(_street, _sun, shafts, ValleyRegion.GROVE)


func _porch(home: Node3D) -> void:
	var parts := []
	for x: float in [-2.35, 2.35]:
		_glass(parts, Transform3D.IDENTITY, Vector3(x, 1.54, 3.12), Vector2(1.23, 1.01))
	_glass(parts, Transform3D.IDENTITY, Vector3(0, 3.17, 4.0), Vector2(0.64, 0.64))
	_glass(parts, Transform3D.IDENTITY, Vector3(1.18, 1.76, 3.36), Vector2.ZERO)
	# The lanterns along the lane, seen from the valley.
	var here := home.global_position
	for each: Array in LaneLanterns.lights():
		var flame: Vector3 = each[0] - here
		var turn := way_from_home(each[0])
		parts.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.8), flame), Color(1, 3.2, turn)])
		if each[1] != Vector3.INF:
			var pool := Basis(Vector3.RIGHT * 2.7, Vector3.FORWARD * 2.7, Vector3.UP)
			parts.append([Transform3D(pool, each[1] - here + Vector3.UP * 0.06), Color(0.6, 1.5, turn)])
	_batch(_street, _glow, parts, _street.to_local(home.global_position))


func _square(village: Node3D) -> void:
	var parts := []
	var local := village.global_transform.affine_inverse()
	for wall: Node3D in get_tree().get_nodes_in_group(FACADES):
		if wall == village or village.is_ancestor_of(wall):
			var frame := local * wall.global_transform
			for source: Array in wall.get_meta(FACADES):
				var turn: float = float(source[2]) / TURNS
				if source[1] == Vector2.ZERO:
					turn = way_from_home(wall.global_transform * (source[0] as Vector3))
				_glass(parts, frame, source[0], source[1], turn)
	if not parts.is_empty():
		_batch(_street, _glow, parts, _street.to_local(village.global_position))


static func _glass(parts: Array, wall: Transform3D, center: Vector3, size: Vector2, turn := 0.0) -> void:
	if size == Vector2.ZERO:
		parts.append([Transform3D(Basis.IDENTITY, wall * center), Color(1, 1, turn)])
		return
	var glass := Basis.from_scale(Vector3(size.x + 1.62, size.y + 1.62, 1))
	var point := wall * (center + Vector3.BACK * 0.155)
	parts.append([Transform3D(wall.basis * glass, point), Color(0, 1, turn)])
	if center.y < 2.0:
		var foot := wall * (center + Vector3.BACK * 1.2)
		foot.y = 0.052
		var pool := Basis(Vector3.RIGHT * (size.x + 0.74), Vector3.FORWARD * 2.2, Vector3.UP)
		parts.append([Transform3D(wall.basis * pool, foot), Color(0.5, 1, turn)])
