extends Node3D
## The blue and gold birds from the Mustard Seed find a place to rest
## between the chapel birdbath and the tree, clear of the fishing path.

const VISITS := "chapel.mustard_seed.visits"
const BY_BIRDBATH := Vector3(-5.65, 0, 4.97)

@onready var world := get_parent() as World
var spot: Interactable
var _near: Zone
var _heads: Array[Node3D] = []
var _time := 0.0
var _back: Button


func _ready() -> void:
	name = "MustardShrub"
	position = world.regions.chapel.position + BY_BIRDBATH
	set_process_unhandled_input(false)
	WorldState.fact_changed.connect(_on_fact)
	_on_fact(VISITS, WorldState.get_fact(VISITS))


func _on_fact(key: String, value: Variant) -> void:
	if key != VISITS:
		return
	visible = value != null and int(value) > 0
	if visible and not spot:
		_build()
	if spot:
		spot.enabled = visible
		spot.collision_layer = MeshKit.LAYER_INTERACTABLE if visible else 0
	_motion()


func _build() -> void:
	var plant := CraftedProps.mustard_plant(self, Vector3.ZERO, 9, 1.58)
	plant.rotation.y = 0
	# Two level perches, each sheltered by a spray of four-petalled flowers.
	for side: int in [-1, 1]:
		var height := 0.91 if side < 0 else 0.72
		var fork := Vector3(0.23 * side, height, 0.27)
		var end := Vector3(0.46 * side, height, 0.27)
		var elbow := Vector3(0.72 * side, height + 0.16, 0.18)
		var tip := Vector3(0.84 * side, height + 0.37, 0.11)
		var stem := Vector3(0, height - 0.32, 0)
		_stem(plant, stem, fork, 0.038)
		_stem(plant, fork, end, 0.032)
		_stem(plant, end, elbow, 0.024)
		_stem(plant, elbow, tip, 0.018)
		_spray(plant, tip, side)
		_bird(Vector3(0.34 * side, height + 0.017, 0.27), side < 0)
		_leaf(plant, elbow, Vector3(side * 0.23, 0.07, 0.1), true)
		_leaf(plant, end, Vector3(side * 0.34, -0.06, 0.04), false)
		_leaf(plant, fork, Vector3(side * 0.19, -0.18, 0.12), true)
		# Foliage behind the birds, and an arch of shade overhead.
		for i in 4:
			var at := Vector3(0, 0.08 + i * 0.24, 0)
			_leaf(plant, at, Vector3(side * (0.62 - i * 0.04), 0.19, 0.31 if i == 0 else -0.21), i % 2 == 0)
		var crown := Vector3(0.44 * side, height + 0.53, 0)
		_stem(plant, stem + Vector3.UP * 0.47, crown, 0.021)
		_leaf(plant, crown, Vector3(0.24 * side, 0.085, 0.17), true)
		_leaf(plant, crown, Vector3(-0.27 * side, 0.082, 0.14), false)
		_spray(plant, crown, -side)
	StaticBatch.bake_accessories(plant)
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 26.0
	spot = Interactable.create(self, Vector3(0, 0.53, 0.17), "Look in the mustard plant", _watch, 0.82, 1.54)
	spot.icon = "bird"
	spot.reach = 1.7
	_near = Zone.create(self, Vector3.UP, Vector3(22, 4, 22))
	_near.player_entered.connect(_motion)
	_near.player_exited.connect(_motion)
	Settings.changed.connect(func(key: String) -> void:
		if key == "reduced_motion":
			_motion())


func _motion() -> void:
	set_process(visible and _near.inside and not Settings.get_value("reduced_motion"))
	if not is_processing():
		_time = 0
		for head in _heads:
			head.rotation = Vector3.ZERO


func _process(delta: float) -> void:
	if not GameState.is_exploring() and not (_back and GameState.mode() == GameState.Mode.REFLECTION):
		return
	_time += delta
	# One cocks its head. A moment later, the other answers.
	for i in _heads.size():
		var t := fposmod(_time - i * 1.2, 6.7)
		var listen := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.9, 1.23, t))
		var turn := -0.95 if i == 0 else 1.18
		_heads[i].rotation = Vector3(0.16 * listen, turn * listen, 0.06 * sin(t * 3.75) - 0.15 * listen)


func _watch() -> void:
	if not GameState.is_exploring() or not visible:
		return
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.stop()
	world.player.model.hide()
	world.rig.focus_on(to_global(Vector3(0, 1.0, 0.15)), 1.98, 16, 7, to_global(Vector3(0, 1.0, 0.65)))
	_back = UiStyle.button(tr("Back"), false, "back")
	get_tree().call_group("main", "add_overlay", _back)
	_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_back.pressed.connect(_leave)
	_back.call_deferred("grab_focus")
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode() == GameState.Mode.REFLECTION and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		_leave()
		get_viewport().set_input_as_handled()


func _leave() -> void:
	set_process_unhandled_input(false)
	_back.queue_free()
	_back = null
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)


static func _stem(root: Node3D, start: Vector3, end: Vector3, radius: float) -> void:
	var span := end - start
	var stem := MeshKit.cylinder(root, radius * 0.77, radius, span.length() + 0.02, (start + end) / 2, "leaf", 6)
	stem.quaternion = Quaternion(Vector3.UP, span.normalized())


static func _leaf(root: Node3D, start: Vector3, span: Vector3, light: bool) -> void:
	var blade := MeshKit.sphere(root, 0.1, start + span * 0.5, "leaf" if light else "pine", Vector3(span.length() * 5.3, 0.34, span.length() * 2.4))
	blade.quaternion = Quaternion(Vector3.RIGHT, span.normalized())
	_stem(root, start + Vector3.UP * 0.02, start + span * 0.89 + Vector3.UP * 0.03, 0.009)


static func _spray(root: Node3D, tip: Vector3, side: int) -> void:
	for i in 6:
		var a := i * 2.4
		var offset := Vector3(cos(a) * side, 0.3 - 0.2 * i, sin(a)) * 0.11
		var at := tip + offset + Vector3.UP * 0.13
		_stem(root, tip, at, 0.009)
		MeshKit.sphere(root, 0.026, at, "bread", Vector3.ONE, 6, 3)
		for k in 4:
			var angle := a + k * PI / 2
			var petal := Vector3(cos(angle), sin(angle), -0.6 * sin(angle))
			MeshKit.sphere(root, 0.031, at + petal * 0.035, "flower_yellow", Vector3(1, 1, 0.65), 6, 3)


func _bird(at: Vector3, blue: bool) -> void:
	var bird := Node3D.new()
	add_child(bird)
	bird.name = "Blue" if blue else "Gold"
	bird.position = at
	bird.rotation.y = -0.2 if blue else -PI + 0.28
	var plume := "cloth_blue" if blue else "cloth_gold"
	var wing := "felt_blue" if blue else "hair_red"
	MeshKit.sphere(bird, 0.128, Vector3(0, 0.155, 0), plume, Vector3(1.17, 0.94, 0.87), 14, 8)
	MeshKit.sphere(bird, 0.104, Vector3(0.057, 0.132, 0), "cloth_cream", Vector3(1, 0.86, 0.96), 12, 7)
	for s: int in [-1, 1]:
		MeshKit.cylinder(bird, 0.009, 0.009, 0.066, Vector3(0, 0.03, 0.024 * s), "bread", 5)
		MeshKit.sphere(bird, 0.041, Vector3(0.014, 0, 0.024 * s), "bread", Vector3(1, 0.25, 0.35))
		MeshKit.sphere(bird, 0.107, Vector3(-0.17, 0.18, 0.024 * s), wing, Vector3(1, 0.14, 0.28)).rotation.z = -0.36
		MeshKit.sphere(bird, 0.104, Vector3(-0.046, 0.16, 0.093 * s), wing, Vector3(1.1, 0.57, 0.31), 12, 7).rotation.z = -0.2
		MeshKit.sphere(bird, 0.055, Vector3(-0.055, 0.168, 0.124 * s), "cloth_cream", Vector3(1, 0.17, 0.12)).rotation.z = -0.22
	StaticBatch.bake_accessories(bird)
	var head := Node3D.new()
	bird.add_child(head)
	_heads.append(head)
	head.position = Vector3(0.071, 0.251, 0)
	MeshKit.sphere(head, 0.113, Vector3.ZERO, plume, Vector3.ONE, 14, 9)
	MeshKit.cone(head, 0.031, 0.081, Vector3(0.133, -0.018, 0), "bread").rotation.z = -1.66
	for s: int in [-1, 1]:
		MeshKit.sphere(head, 0.039, Vector3(0.021, -0.03, 0.099 * s), "cloth_cream", Vector3(1, 0.6, 0.32))
		var normal := Vector3(0.65, 0.19, 0.89 * s).normalized()
		var eye := MeshKit.sphere(head, 0.026, normal * 0.109, "hair_black", Vector3(1, 1, 0.5), 12, 6)
		eye.quaternion = Quaternion(Vector3.BACK, normal)
		MeshKit.sphere(head, 0.007, normal * 0.12 + Vector3(0.003, 0.007, 0), "white")
	StaticBatch.bake_accessories(head)
