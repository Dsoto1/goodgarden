extends Node3D
## A guest at the child's four seed beds. The two perches sit on Miriam's
## existing north fence, clear of both the bridge lane and the growing plants.

const PATCH := Vector3(SeedGarden.PATCH.x, 0, SeedGarden.PATCH.y)
const LOOKOUT := Vector3(1.22, 1.29, 1.9)
const TABLE := Vector3(-0.96, 1.29, 1.9)
const CROSSING := 1.48
const CUTTING := "kindness.cutting_day"
const CHILD_SEATS := [0.64, 1.16]

var world: World
var bird := Bluebird.new()
var family := Node3D.new()
var chicks: Array[Bluebird] = []
var _song := preload("res://scripts/activity/story_sounds.gd").new()
var _near := false
var _time := 0.0
var _travel := 0.0


func _ready() -> void:
	position = PATCH
	_perches()
	add_child(bird)
	add_child(_song)
	bird.scale = Vector3.ONE * 1.22
	family.name = "Fledglings"
	add_child(family)
	WorldState.fact_changed.connect(_on_fact)
	Days.day_started.connect(_family)
	_family(Days.current_day)
	Settings.changed.connect(_settings)
	_settings("reduced_motion")
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 30.0


func _settings(key: String) -> void:
	if key != "reduced_motion":
		return
	var still: bool = Settings.get_value(key)
	set_process(not still)
	if still:
		_travel = 1.0
		_time = 0.0
	_pose()


func _process(delta: float) -> void:
	if not GameState.is_exploring() or not is_processing():
		return
	var distance := world.player.global_position.distance_squared_to(global_position)
	if distance < 5.8 * 5.8 and not _near:
		_near = true
		_song.answer("birds_nest" if family.visible else "birds_peck")
		_song.volume_db = -10.0
	elif distance > 8.0 * 8.0:
		_near = false
	if distance > 16.0 * 16.0 and _travel == 0.0:
		return
	_time += delta
	_travel = move_toward(_travel, 1.0 if _near else 0.0, delta / CROSSING)
	_pose()


func _pose() -> void:
	var arc := 4.0 * _travel * (1.0 - _travel)
	var spread := smoothstep(0, 0.55, arc)
	bird.position = LOOKOUT.lerp(TABLE, smoothstep(0, 1, _travel)) + Vector3(0, 0.88, -0.26) * arc
	var facing := -PI if _near else 0.0
	bird.rotation.y = lerpf(-2.85, facing, spread)
	var nibble := maxf(0, sin(_time * 4.6)) * smoothstep(0.8, 1.0, _travel)
	bird.pose(_time, spread, nibble)
	if family.visible:
		_follow()


func _on_fact(key: String, _value: Variant) -> void:
	if key == CUTTING:
		_family(Days.current_day)


## The parent brings the young when Miriam's cutting has taken root.
## Rebuild on Continue as well as on a new morning.
func _family(day: int) -> void:
	if not is_inside_tree():
		return
	var shared := int(WorldState.get_fact(CUTTING, 0))
	family.visible = shared > 0 and day >= shared + 2
	if not family.visible:
		return
	if chicks.is_empty():
		_make_room()
	_follow()


func _make_room() -> void:
	var rail := Node3D.new()
	family.add_child(rail)
	for perch: Vector3 in [LOOKOUT, TABLE]:
		var edge := 0.13 if perch == LOOKOUT else 0.175
		MeshKit.box(rail, Vector3(1.37 - edge, 0.07, 0.29), perch + Vector3((1.37 + edge) / 2, -0.035, 0), "wood_light")
		MeshKit.box(rail, Vector3(0.11, 1.22, 0.11), perch + Vector3(1.16, -0.68, 0), "wood")
	# A little of the fruit between the two fledglings.
	for side in [-1, 1]:
		var fig := TABLE + Vector3(0.9, 0.056, 0.07 * side)
		MeshKit.sphere(rail, 0.065, fig, "cloth_purple")
		MeshKit.sphere(rail, 0.052, fig + Vector3.UP * 0.037, "cheek", Vector3(1, 0.61, 1))
	StaticBatch.bake_accessories(rail)
	for i in CHILD_SEATS.size():
		var chick := Bluebird.new(true)
		chick.scale = Vector3.ONE * (0.77 - i * 0.08)
		family.add_child(chick)
		chicks.append(chick)
	for part: MeshInstance3D in family.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 26.0


func _follow() -> void:
	for i in chicks.size():
		var chick := chicks[i]
		# Both flights follow the parent's progress, so turning back halfway
		# through a crossing never strands a little bird in the air.
		var u := smoothstep(0.17 + i * 0.24, 0.93 + i * 0.07, _travel)
		var arc := 4.0 * u * (1.0 - u)
		var spread := smoothstep(0, 0.64, arc)
		var phase := fposmod(_time + i * 1.6, 3.2)
		var hop := sin(PI * clampf((phase - 0.65) / 0.35, 0, 1)) * (1.0 - spread)
		var perch: Vector3 = LOOKOUT.lerp(TABLE, u) + Vector3.RIGHT * CHILD_SEATS[i]
		chick.position = perch + Vector3(0, arc * (0.68 - i * 0.13) + 0.09 * hop, 0.16 * arc)
		var inward := -0.42 if i == 0 else -2.72
		chick.rotation.y = lerpf(inward, -PI if _near else 0.0, spread)
		var peck := maxf(0, sin((phase - 1.1) * 4.0)) * smoothstep(0.9, 1.0, u)
		chick.pose(_time * 1.24 + i, spread + 0.36 * hop, peck)
		chick.head.rotation.z += hop * 0.41


func _perches() -> void:
	var rail := Node3D.new()
	add_child(rail)
	for at: Vector3 in [LOOKOUT, TABLE]:
		var height := at.y - 0.07
		MeshKit.box(rail, Vector3(0.14, height, 0.14), Vector3(at.x, height * 0.5, at.z), "wood")
	MeshKit.box(rail, Vector3(0.26, 0.07, 0.26), LOOKOUT + Vector3.DOWN * 0.035, "wood_light")
	var tray := TABLE + Vector3(-0.39, 0, 0.09)
	MeshKit.box(rail, Vector3(0.81, 0.07, 0.45), TABLE + Vector3(-0.23, -0.035, 0.04), "wood_light")
	MeshKit.box(rail, Vector3(0.08, 0.5, 0.08), TABLE + Vector3(-0.18, -0.23, 0), "wood").rotation.z = 0.8
	MeshKit.cylinder(rail, 0.2, 0.164, 0.055, tray + Vector3.UP * 0.028, "enamel", 12)
	MeshKit.cylinder(rail, 0.202, 0.202, 0.014, tray + Vector3.UP * 0.06, "glass_gold", 12)
	for i in 3:
		var fig := tray + Vector3(cos(i * TAU / 3), 0, sin(i * TAU / 3)) * 0.094 + Vector3.UP * 0.112
		MeshKit.sphere(rail, 0.075, fig, "cloth_purple", Vector3(1, 1.14, 1))
		MeshKit.sphere(rail, 0.049, fig + Vector3(0.024, 0.079, 0), "leaf_light", Vector3(1, 0.45, 0.6)).rotation.z = 0.32
	StaticBatch.bake_accessories(rail)


## The same white cheeks, gold bib and two blue crown feathers identify
## this bird at both tables. Each wing folds back along the tail at rest.
class Bluebird extends Node3D:
	var head := Node3D.new()
	var wings: Array[Node3D] = []

	func _init(young := false) -> void:
		name = "Bluebird"
		MeshKit.sphere(self, 0.148, Vector3(0, 0.18, 0), "iris_blue", Vector3(1.18, 0.94, 0.91), 12, 7)
		MeshKit.sphere(self, 0.132, Vector3(0.038, 0.151, 0), "cloth_cream", Vector3(1.04, 0.87, 0.97), 12, 7)
		MeshKit.sphere(self, 0.11, Vector3(0.099, 0.205, 0), "bread", Vector3(0.82, 0.86, 1.04))
		for s in [-1, 1]:
			var tail := Vector3(0.56 if young else 1.0, 0.16, 0.27)
			MeshKit.sphere(self, 0.131, Vector3(-0.207, 0.194, s * 0.031), "felt_blue", tail).rotation = Vector3(0, s * 0.2, -0.23)
			MeshKit.cylinder(self, 0.013, 0.013, 0.096, Vector3(0, 0.052, s * 0.046), "bread", 6)
			MeshKit.sphere(self, 0.045, Vector3(0.017, 0.012, s * 0.046), "gold", Vector3(1, 0.28, 0.44))
		StaticBatch.bake_accessories(self)
		add_child(head)
		head.position = Vector3(0.062, 0.25, 0)
		if young:
			head.scale = Vector3.ONE * 1.21
		MeshKit.sphere(head, 0.13, Vector3(0.026, 0.057, 0), "iris_blue", Vector3(1, 0.95, 0.96), 14, 8)
		MeshKit.cone(head, 0.038, 0.098, Vector3(0.176, 0.032, 0), "gold").rotation.z = -1.76
		for s in [-1, 1]:
			MeshKit.sphere(head, 0.055, Vector3(0.052, 0.023, s * 0.109), "cheek" if young else "cloth_cream", Vector3(1.02, 0.48, 0.32))
			MeshKit.sphere(head, 0.028, Vector3(0.099, 0.078, s * 0.094), "hair_black", Vector3.ONE, 10, 6)
			MeshKit.sphere(head, 0.009, Vector3(0.112, 0.089, s * 0.114), "white")
			MeshKit.sphere(head, 0.064, Vector3(-0.024, 0.17, s * 0.024), "cloth_blue", Vector3(1, 0.37, 0.32)).rotation.z = -0.51 + s * 0.22
			var wing := Node3D.new()
			wing.position = Vector3(0.047, 0.205, s * 0.105)
			add_child(wing)
			wings.append(wing)
			for i in 3:
				var start := Vector3(-0.159 + i * 0.018, 0.027 - i * 0.027, s * 0.01)
				MeshKit.sphere(wing, 0.113, start, "felt_blue", Vector3(1, 0.22, 0.18)).rotation.z = i * 0.14
			MeshKit.sphere(wing, 0.102, Vector3(-0.074, 0, 0), "cloth_blue", Vector3(1.12, 0.7, 0.41))
			MeshKit.sphere(wing, 0.054, Vector3(-0.081, 0.003, s * 0.038), "flower_blue", Vector3(1, 0.21, 0.15)).rotation.z = 0.24
			StaticBatch.bake_accessories(wing)
		StaticBatch.bake_accessories(head)

	func pose(t: float, flight: float, peck: float) -> void:
		rotation.z = -0.34 * peck + 0.09 * flight
		head.rotation.z = -0.51 * peck + 0.065 * sin(2.8 * t)
		head.rotation.y = 0.35 * sin(2.12 * t) * (1.0 - peck)
		for i in wings.size():
			var side := 1.0 if i == 1 else -1.0
			var flap := flight * (0.33 + 0.95 * sin(t * 27.0))
			wings[i].basis = Basis(Vector3.RIGHT, -side * flap) * Basis(Vector3.UP, side * 1.45 * flight)
