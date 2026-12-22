extends "res://scripts/world/story_discovery.gd"
## The blue and gold birds from the Mustard Seed find a place to rest
## between the chapel birdbath and the tree, clear of the fishing path.

const VISITS := "chapel.mustard_seed.visits"
const BY_BIRDBATH := Vector3(-5.65, 0, 4.97)

const SONGS := ["birds_nest", "shepherd_dawn"]

var _birds: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _bills: Array[Node3D] = []
var _notes: Array[Node3D] = []


func _ready() -> void:
	name = "MustardShrub"
	world = get_parent() as World
	story = "mustard_seed"
	position = world.regions.chapel.position + BY_BIRDBATH
	_view = {
		"prompt": "Listen to the birds", "icon": "bird", "action": "Let a bird sing",
		"focus": Vector3(0, 1.0, 0.15), "camera": Vector3(1.98, 16, 7),
		"cutaway": Vector3(0, 1.0, 0.65), "touch": Vector3(0, 0.53, 0.17),
		"radius": 0.82, "reach": 1.7,
	}
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	WorldState.fact_changed.connect(_on_fact)
	_on_fact(VISITS, WorldState.get_fact(VISITS))


func _on_fact(key: String, value: Variant) -> void:
	if key != VISITS:
		return
	visible = value != null and int(value) > 0
	if visible and not spot:
		_install()
	if spot:
		if not visible:
			_leave()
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
	StaticBatch.bake_accessories(plant, true)
	for i in 3:
		_notes.append(_note())


func _targets() -> Array[Vector3]:
	var targets: Array[Vector3] = []
	for bird in _birds:
		targets.append(bird.position + Vector3.UP * 0.185)
	return targets


func _choice() -> int:
	return 1 if played == 0 else 0


func _play(index: int) -> void:
	_echo(SONGS[index])


func _greet() -> void:
	_echo(SONGS[0])


func _animate(t: float, watching: bool) -> void:
	for note in _notes:
		note.hide()
	for i in _heads.size():
		# The pair listen by turns, just as they do when the child walks by.
		var phase := fposmod(t - i * 1.2, 6.7)
		var listen := smoothstep(0.0, 0.24, phase) * (1.0 - smoothstep(0.9, 1.23, phase))
		var turn := -0.95 if i == 0 else 1.18
		_heads[i].rotation = Vector3(0.16 * listen, turn * listen, 0.06 * sin(phase * 3.75) - 0.15 * listen)
		_wings[i].rotation.z = 0
		_bills[i].rotation.z = 0
	if not greeting and (not watching or played < 0):
		return
	# Read the times directly from the song. The chosen bird whistles
	# twice, then its companion answers the third note.
	var first := 0 if greeting else played
	var song: Array = StorySounds.CUES[SONGS[first]]
	for n in _notes.size():
		var singer := first if n < 2 else 1 - first
		var age := (greeting_age if greeting else play_age) - float(song[n][0])
		var length := float(song[n][2])
		var call := smoothstep(-0.04, 0.07, age) * (1.0 - smoothstep(length - 0.08, length + 0.12, age))
		if reduced:
			# A still portrait, with a new wing pose and notes on each touch.
			call = (0.78 if play_count % 2 else 1.0) if n == 0 else 0.0
		if call > 0.0:
			var head := _heads[singer]
			head.rotation = head.rotation.lerp(Vector3(0, 0, 0.51), call)
			_wings[singer].rotation.z = -1.12 * call
			_bills[singer].rotation.z = -0.61 * call
		var glide := clampf(age / 1.03, 0, 1)
		if reduced:
			glide = (0.69 if n == 0 else 0.3) + (play_count % 2) * 0.14
		if glide > 0 and glide < 1:
			var note := _notes[n]
			var side := 1 if singer == 0 else -1
			var size := smoothstep(0, 0.12, glide) * (1 - smoothstep(0.74, 1, glide))
			note.show()
			note.position = _birds[singer].position + Vector3(side * (0.29 + 0.27 * glide), 0.36 + 0.33 * glide, 0.13)
			note.rotation.z = side * (0.19 - 0.53 * glide)
			note.scale = Vector3.ONE * size


func _note() -> Node3D:
	var note := Node3D.new()
	add_child(note)
	MeshKit.sphere(note, 0.038, Vector3.ZERO, "felt_blue", Vector3(1, 0.75, 0.47)).rotation.z = 0.32
	MeshKit.sphere(note, 0.028, Vector3(0, 0.002, 0.011), "glass_gold", Vector3(1, 0.72, 0.42)).rotation.z = 0.32
	MeshKit.cylinder(note, 0.01, 0.01, 0.11, Vector3(0.026, 0.056, 0), "felt_blue")
	MeshKit.sphere(note, 0.035, Vector3(0.048, 0.091, 0), "felt_blue", Vector3(1, 0.41, 0.38)).rotation.z = -0.65
	StaticBatch.bake_accessories(note)
	return note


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
	StaticBatch.bake_accessories(bird)
	_birds.append(bird)
	var wings := Node3D.new()
	bird.add_child(wings)
	_wings.append(wings)
	wings.position = Vector3(0.021, 0.177, 0)
	for s: int in [-1, 1]:
		MeshKit.sphere(wings, 0.104, Vector3(-0.067, -0.017, 0.093 * s), wing, Vector3(1.1, 0.57, 0.31), 12, 7).rotation.z = -0.2
		MeshKit.sphere(wings, 0.055, Vector3(-0.076, -0.009, 0.124 * s), "cloth_cream", Vector3(1, 0.17, 0.12)).rotation.z = -0.22
	StaticBatch.bake_accessories(wings)
	var head := Node3D.new()
	bird.add_child(head)
	_heads.append(head)
	head.position = Vector3(0.071, 0.251, 0)
	MeshKit.sphere(head, 0.113, Vector3.ZERO, plume, Vector3.ONE, 14, 9)
	MeshKit.cone(head, 0.025, 0.081, Vector3(0.133, -0.012, 0), "bread").rotation.z = -1.66
	for s: int in [-1, 1]:
		MeshKit.sphere(head, 0.039, Vector3(0.021, -0.03, 0.099 * s), "cloth_cream", Vector3(1, 0.6, 0.32))
		var normal := Vector3(0.65, 0.19, 0.89 * s).normalized()
		var eye := MeshKit.sphere(head, 0.026, normal * 0.109, "hair_black", Vector3(1, 1, 0.5), 12, 6)
		eye.quaternion = Quaternion(Vector3.BACK, normal)
		MeshKit.sphere(head, 0.007, normal * 0.12 + Vector3(0.003, 0.007, 0), "white")
	StaticBatch.bake_accessories(head)
	var bill := Node3D.new()
	head.add_child(bill)
	bill.position = Vector3(0.101, -0.031, 0)
	_bills.append(bill)
	MeshKit.cone(bill, 0.018, 0.065, Vector3(0.032, 0, 0), "bread").rotation.z = -1.46
