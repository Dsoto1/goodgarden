extends Node3D
## The bluebirds by the stone bridge. The parents can gather their own
## nesting material. A berry twig from the child stays woven into the rim.

const WALL := Vector3(2.23, 0, 9.48)
const YAW := -81.0
const PERCH := Vector3(-0.73, 0.61, 0.09)
const LIP := Vector3(-0.148, 1.11, 0.08)
const OFFER := "bluebird_twig"
const EGGS := "bluebird_eggs"
const YOUNG := "bluebird_chicks"
const TIP := Vector3(0.235, 0.241, 0)
const PECK := -0.81
const PICK := 0.315
const DROP := 1.89
const RELEASE := 2.2
const CYCLE := 11.0
const TAKE_OFF := CYCLE - 1.1

@onready var world := get_parent() as World
var watch: Interactable
var view: Buttons
var robin := Node3D.new()
var mate := Node3D.new()
var wings: Array[Node3D] = []
var sprig := Node3D.new()
var straw := Node3D.new()
var eggs := Node3D.new()
var chicks := Node3D.new()
var _clock := 0.0
var _flight := 4.0
var _carrying := false
var _finishing_straw := false
var _helped := false
var _shelter := false
var _near := false


func _ready() -> void:
	name = "NestingBirds"
	position = world.regions.village.position + WALL
	rotation_degrees.y = YAW
	watch = Interactable.create(self, Vector3(0, 0.64, 0.18), "Watch the birds", _watch, 0.69, 1.22)
	watch.icon = "bird"
	watch.reach = 1.7
	_build()
	Days.day_started.connect(_morning)
	Settings.changed.connect(_settings)
	_morning(Days.current_day)
	set_process(not Settings.get_value("reduced_motion"))


func _morning(day: int) -> void:
	# No deadline for visiting again. Even after a long absence, the
	# child gets to see the eggs before the morning they hatch.
	var twig := Journal.find_entry("found", OFFER)
	_helped = not twig.is_empty()
	var laid := _helped and int(twig.day) < day
	var seen := Journal.find_entry("found", EGGS)
	chicks.visible = laid and not seen.is_empty() and int(seen.day) < day
	eggs.visible = laid and not chicks.visible
	_shelter = Days.raining() or Days.winter_snowfall()
	_rest()


func _settings(key: String) -> void:
	if key == "reduced_motion":
		set_process(not Settings.get_value(key))
		if not is_processing():
			_rest()


func _rest() -> void:
	_carrying = false
	_finishing_straw = false
	_flight = 4.0
	_clock = 0.0
	_pose(0.0)


func _process(delta: float) -> void:
	if not GameState.is_exploring() and (not is_instance_valid(view) or GameState.mode() != GameState.Mode.REFLECTION):
		return
	var radius := 15.0 if Quality.tier() == "low" else 24.0
	var near := world.player.global_position.distance_squared_to(global_position) < radius * radius
	if near != _near:
		_near = near
		if not near:
			_rest()
	if not near or not is_processing():
		return
	_clock += delta
	if _carrying or (not _shelter and not _helped):
		_flight = fmod(_flight + delta, CYCLE)
		if _finishing_straw and _flight >= RELEASE:
			_finishing_straw = false
			_flight = TAKE_OFF
		elif _carrying and _flight >= RELEASE and _flight < TAKE_OFF:
			_carrying = false
			_flight = 4.0
			if is_instance_valid(view):
				AudioService.play("pet")
	_pose(_clock)


func _watch() -> void:
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.model.hide()
	var aim := to_global(Vector3(0, 1.02, 0))
	world.rig.focus_on(aim, 1.75, 23.0, YAW, to_global(Vector3(0, 1.1, 0.5)))
	view = Buttons.new()
	view.leave.connect(_leave)
	view.give.connect(_give)
	get_tree().call_group("main", "add_overlay", view)
	view.init(not _helped)
	if eggs.visible and not Journal.has_entry("found", EGGS):
		Journal.add("found", tr("I saw two little speckled eggs in the nest by the bridge."), EGGS)
		SaveService.autosave()
	elif chicks.visible and not Journal.has_entry("found", YOUNG):
		Journal.add("found", tr("The eggs hatched! Two baby bluebirds peeped over the edge of the nest."), YOUNG)
		SaveService.autosave()


func _leave() -> void:
	AudioService.stop_narration()
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	# Once the chicks have hatched, one may come to live in her pen.
	if chicks.visible:
		set_meta(&"keep_still", true)
		PetInvite.offer("bird", self, 1.3, watch)


func _give() -> void:
	if _helped:
		return
	_helped = true
	Journal.add("found", tr("I left a twig with red berries for the bluebirds by the bridge."), OFFER)
	AudioService.play("place")
	# Finish any straw delivery before going back for the child's twig.
	# The journal is authoritative even if the game closes mid-flight.
	if not Settings.get_value("reduced_motion"):
		_carrying = true
		_finishing_straw = _flight >= PICK and _flight < RELEASE
		if _flight >= RELEASE and _flight < TAKE_OFF:
			_flight = TAKE_OFF
	_pose(_clock)
	SaveService.autosave()


func _pose(t: float) -> void:
	var f := _flight
	var flying := 0.0
	var peck := 0.0
	var yaw := -0.34
	robin.position = LIP
	if f < 0.63:
		robin.position = PERCH
		peck = sin(PI * f / 0.63)
	elif f < 1.58:
		var u := (f - 0.63) / 0.95
		robin.position = PERCH.lerp(LIP, smoothstep(0, 1, u)) + Vector3.UP * (0.29 * sin(PI * u))
		flying = smoothstep(0, 0.16, u) * (1.0 - smoothstep(0.72, 1, u))
	elif f < RELEASE:
		peck = sin(PI * (f - 1.58) / (RELEASE - 1.58))
		yaw -= 0.42 * peck
	elif f >= TAKE_OFF:
		var u := (f - TAKE_OFF) / (CYCLE - TAKE_OFF)
		robin.position = LIP.lerp(PERCH, smoothstep(0, 1, u)) + Vector3.UP * (0.36 * sin(PI * u))
		flying = smoothstep(0, 0.18, u) * (1.0 - smoothstep(0.73, 1, u))
		yaw -= 2.33 * flying
	else:
		# Look around in short bouts, going still before take-off.
		var attention := smoothstep(0.0, 0.52, minf(f - RELEASE, TAKE_OFF - f))
		yaw -= 0.26 * sin(t * 2.1) * attention * (0.55 + 0.45 * cos(t * 0.85))
		peck = 0.09 * sin(t * 3.0) * attention
	robin.rotation = Vector3(0, yaw, PECK * peck + 0.13 * flying)
	for i in wings.size():
		var side := -1.0 if i == 0 else 1.0
		var flap := sin(f * TAU * 6.2) * 0.89 * flying
		wings[i].basis = Basis(Vector3.RIGHT, side * flap) * Basis(Vector3.UP, side * 1.43 * flying)
	var glance := sin(t * 1.62) * (0.6 + 0.4 * cos(t * 0.91))
	mate.rotation = Vector3(0, -2.64 + 0.32 * glance, -0.14 + 0.19 * sin(t * 2.2))
	if chicks.visible:
		for i in 2:
			var chick := chicks.get_child(i) as Node3D
			var time := t * (1.0 + i * 0.16)
			chick.position.y = 1.095 + 0.026 * sin(time * 3.7 + i * 2.0)
			chick.rotation.z = 0.14 * sin(time * 1.8 + i * PI)
	var gripping := f >= PICK and f <= DROP
	sprig.visible = _helped
	straw.visible = (not _helped or _finishing_straw) and gripping
	straw.position = robin.transform * TIP
	if _finishing_straw or (_carrying and (f >= TAKE_OFF or f < PICK)):
		sprig.position = PERCH + Vector3(0.31, 0.0, 0.11)
	elif _carrying and gripping:
		sprig.position = straw.position
	else:
		sprig.position = LIP + Vector3(0.244, -0.018, 0.231)


class Buttons:
	extends HBoxContainer

	signal leave
	signal give

	func init(can_help: bool) -> void:
		add_theme_constant_override("separation", 16)
		alignment = BoxContainer.ALIGNMENT_CENTER
		grow_horizontal = GROW_DIRECTION_BOTH
		grow_vertical = GROW_DIRECTION_BEGIN
		var back := UiStyle.button(tr("Back"), false, "back")
		back.pressed.connect(_close)
		add_child(back)
		if can_help:
			var offer := UiStyle.button(tr("Leave a twig"), true, "bird")
			offer.pressed.connect(func() -> void:
				if GameState.mode() != GameState.Mode.REFLECTION:
					return
				offer.hide()
				back.grab_focus()
				give.emit())
			add_child(offer)
			offer.call_deferred("grab_focus")
			AudioService.narrate(tr("Leave a twig for the birds, or go back?"))
		else:
			back.call_deferred("grab_focus")
		set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 26)

	func _close() -> void:
		if GameState.mode() == GameState.Mode.REFLECTION and not is_queued_for_deletion():
			queue_free()
			leave.emit()

	func _unhandled_input(event: InputEvent) -> void:
		if GameState.mode() != GameState.Mode.REFLECTION:
			return
		if event.is_action_pressed("ui_cancel"):
			_close()
		elif event.is_action_pressed("interact"):
			var button := get_viewport().gui_get_focus_owner() as Button
			if button and is_ancestor_of(button):
				button.pressed.emit()
			else:
				_close()
		else:
			return
		get_viewport().set_input_as_handled()


func _build() -> void:
	var branch := Node3D.new()
	add_child(branch)
	_branch(branch)
	_weave(branch)
	StaticBatch.bake_accessories(branch, true)
	_bird(robin, true)
	_bird(mate, false)
	mate.position = Vector3(0.697, 1.213, -0.132)
	_sprig()
	_nursery()
	# The valley is continuous. Cull the details well before the distant
	# player could see them. No per-feather draw calls or moving lights.
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 18.0 if Quality.tier() == "low" else 30.0
		part.visibility_range_end_margin = 2.0
		if not Quality.value("small_shadows"):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A fork of the hedge just over the stone wall. Place the nest in the
## crook, under a small spray of leaves and red berries.
func _branch(root: Node3D) -> void:
	var fork := Vector3(0.28, 0.8, -0.115)
	_rod(root, Vector3(0.42, 0.0, -0.16), fork, 0.095, "wood_dark")
	_rod(root, fork, Vector3(0.04, 0.92, 0.14), 0.06, "wood")
	_rod(root, fork, Vector3(-0.19, 0.946, -0.16), 0.052, "wood_dark")
	_rod(root, fork, Vector3(0.78, 1.19, -0.13), 0.06, "wood")
	_rod(root, Vector3(0.58, 1.035, -0.13), Vector3(0.55, 1.2, -0.15), 0.035, "wood_dark")
	_rod(root, Vector3(0.68, 1.15, -0.13), Vector3(1.04, 1.19, -0.22), 0.032, "wood_dark")
	MeshKit.sphere(root, 0.25, PERCH + Vector3(0.08, -0.077, -0.049), "stone", Vector3(1.36, 0.31, 0.84))
	for tip: Vector3 in [Vector3(-0.37, 1.1, -0.27), Vector3(0.32, 1.52, -0.45), Vector3(0.94, 1.44, -0.34), Vector3(0.73, 0.78, 0.0)]:
		_rod(root, fork, tip, 0.025, "wood_dark")
		for i in 5:
			var a := i * 2.4
			var pivot := fork.lerp(tip, 0.95 - i * 0.13)
			var end := pivot + Vector3(sin(a) * 0.2, 0.13, cos(a) * 0.11)
			_leaf(root, pivot, end, ["leaf_light", "leaf", "pine"][i % 3])
		for i in 3:
			MeshKit.sphere(root, 0.032, tip + Vector3(0.05 * (i - 1), -0.05 if i == 1 else 0.0, 0.025), "lips")
	for i in 9:
		var a := i * TAU / 9
		_leaf(root, fork, Vector3(0.2 + cos(a) * 0.52, 0.91 + 0.06 * sin(a), sin(a) * 0.41), "leaf" if i % 2 else "leaf_light")


func _rod(root: Node3D, start: Vector3, end: Vector3, radius: float, color: String) -> void:
	var span := end - start
	var stem := MeshKit.cylinder(root, radius * 0.78, radius, span.length() + 0.008, (start + end) / 2, color, 6)
	stem.quaternion = Quaternion(Vector3.UP, span.normalized())


func _leaf(root: Node3D, start: Vector3, end: Vector3, tint: String) -> void:
	var span := end - start
	var leaf := MeshKit.sphere(root, 1, (start + end) / 2, tint, Vector3(0.058, span.length() * 0.52, 0.022), 7, 4)
	leaf.quaternion = Quaternion(Vector3.UP, span.normalized())


func _weave(root: Node3D) -> void:
	var base := Vector3(0.19, 0.99, 0)
	MeshKit.sphere(root, 0.29, base, "leather", Vector3(1.0, 0.36, 1.0), 18, 6)
	MeshKit.cylinder(root, 0.315, 0.209, 0.133, base + Vector3.UP * 0.013, "wood_dark", 16)
	MeshKit.cylinder(root, 0.26, 0.26, 0.012, base + Vector3.UP * 0.083, "roof_thatch", 20)
	for row in 5:
		var r := 0.235 + sin(row * 0.42) * 0.096
		for i in 14:
			var a := TAU * i / 14 + 0.39 * row
			var height := -0.055 + row * 0.046
			var p := base + Vector3(r * cos(a), height, r * sin(a))
			var d := Vector3(-sin(a), sin(a * 3.1) * 0.13, cos(a)) * (0.096 + 0.041 * cos(i * row))
			_rod(root, p - d, p + d, 0.025, ["wood", "wood_light", "wood_dark", "roof_thatch"][(i + row * 3) % 4])


func _sprig() -> void:
	add_child(straw)
	_rod(straw, Vector3(-0.13, 0, -0.07), Vector3(0.13, 0, 0.06), 0.015, "roof_thatch")
	_rod(straw, Vector3(-0.068, 0, -0.035), Vector3(-0.137, 0.041, 0.012), 0.01, "wood_light")
	StaticBatch.bake_accessories(straw)
	add_child(sprig)
	_rod(sprig, Vector3(-0.205, 0.035, 0), Vector3(0.18, 0.01, 0), 0.018, "wood_dark")
	_rod(sprig, Vector3(0.117, 0.01, 0), Vector3(0.21, 0.083, -0.018), 0.012, "wood_dark")
	_leaf(sprig, Vector3(-0.11, 0.02, 0), Vector3(-0.23, 0.116, -0.02), "sprout")
	_leaf(sprig, Vector3(0.127, 0.01, 0), Vector3(0.248, 0.025, 0.03), "leaf_light")
	for i in 2:
		MeshKit.sphere(sprig, 0.042, Vector3(0.129 + i * 0.063, 0.071 + i * 0.045, 0.02), "lips")
	StaticBatch.bake_accessories(sprig)


## A cobalt back, warm bib, folded tail and creamy cheeks. Wings turn
## away from the flanks for take-off before beating around the shoulder.
func _bird(root: Node3D, flyer: bool) -> void:
	add_child(root)
	root.name = "Bluebird" if flyer else "Mate"
	var plume := "iris_blue" if flyer else "enamel"
	var dark := "felt_blue" if flyer else "enamel_dark"
	var bib := "hair_red" if flyer else "bread"
	MeshKit.sphere(root, 0.151, Vector3(0, 0.157, 0), plume, Vector3(1.12, 0.87, 0.81), 15, 9)
	MeshKit.sphere(root, 0.121, Vector3(0.044, 0.141, 0), "cloth_cream", Vector3(1.04, 0.89, 0.93), 12, 7)
	MeshKit.sphere(root, 0.111, Vector3(0.084, 0.188, 0), bib, Vector3(0.88, 0.9, 0.99), 12, 7)
	MeshKit.sphere(root, 0.122, Vector3(0.075, 0.273, 0), plume, Vector3(1.0, 0.93, 0.95), 15, 9)
	for s: int in [-1, 1]:
		MeshKit.sphere(root, 0.05, Vector3(0.094, 0.24, 0.099 * s), "cloth_cream", Vector3(1.18, 0.57, 0.32))
		MeshKit.sphere(root, 0.027, Vector3(0.145, 0.288, 0.092 * s), "hair_dark", Vector3.ONE, 10, 5)
		MeshKit.sphere(root, 0.008, Vector3(0.157, 0.3, 0.111 * s), "white")
		MeshKit.sphere(root, 0.12, Vector3(-0.182, 0.153, 0.021 * s), dark, Vector3(1, 0.132, 0.243)).rotation = Vector3(0, s * 0.18, -0.19)
		_rod(root, Vector3(-0.022, 0.089, s * 0.044), Vector3(0, 0.009, s * 0.044), 0.012, "cloth_gold")
		_rod(root, Vector3(-0.024, 0.01, s * 0.044), Vector3(0.054, 0.01, s * 0.044), 0.012, "bread")
	MeshKit.cone(root, 0.033, 0.081, Vector3(0.208, 0.254, 0), "gold").rotation.z = -1.76
	if flyer:
		StaticBatch.bake_accessories(root)
	for s: int in [-1, 1]:
		var wing := Node3D.new()
		wing.position = Vector3(0.061, 0.187, 0.093 * s)
		root.add_child(wing)
		for i in 4:
			var p := Vector3(-0.14 + i * 0.018, 0.027 - i * 0.023, s * 0.009)
			var feather := MeshKit.sphere(wing, 0.108, p, dark, Vector3(1, 0.19, 0.175))
			feather.rotation.z = i * 0.117
		MeshKit.sphere(wing, 0.097, Vector3(-0.081, 0, 0), plume, Vector3(1.17, 0.71, 0.382), 10, 6)
		MeshKit.sphere(wing, 0.05, Vector3(-0.096, 0.012, 0.036 * s), "glass_blue", Vector3(1.0, 0.23, 0.122)).rotation.z = 0.23
		if flyer:
			StaticBatch.bake_accessories(wing)
			wings.append(wing)
	if not flyer:
		StaticBatch.bake_accessories(root)


func _nursery() -> void:
	add_child(eggs)
	add_child(chicks)
	for s: int in [-1, 1]:
		var centre := Vector3(0.19 + s * 0.1, 1.154, 0.026 * s)
		var shell := MeshKit.sphere(eggs, 0.082, centre, "glass_blue", Vector3(1, 1.28, 1), 14, 8)
		shell.rotation.z = s * 0.22
		for i in 21:
			var angle := i * 2.4 + s
			var y := 0.97 - i * 0.079
			var r := sqrt(1.0 - y * y)
			var dot := Vector3(cos(angle) * r, y, sin(angle) * r)
			MeshKit.sphere(eggs, 0.004 + 0.002 * (i % 3), centre + shell.basis * dot * 0.081, "enamel", Vector3.ONE, 6, 3)
		var chick := Node3D.new()
		chicks.add_child(chick)
		chick.position = Vector3(centre.x, 1.095, centre.z)
		chick.rotation.y = -0.49 * s
		MeshKit.sphere(chick, 0.097, Vector3(0, 0.05, 0), "roof_blue", Vector3.ONE, 12, 6)
		MeshKit.sphere(chick, 0.091, Vector3(0, 0.135, 0.015), "cloth_blue", Vector3.ONE, 12, 7)
		MeshKit.sphere(chick, 0.052, Vector3(0, 0.106, 0.088), "cloth_cream", Vector3(1.08, 0.84, 0.43))
		for k in [-1, 1]:
			MeshKit.sphere(chick, 0.017, Vector3(0.052 * k, 0.151, 0.088), "hair_dark")
			MeshKit.sphere(chick, 0.005, Vector3(0.052 * k, 0.157, 0.102), "white")
			MeshKit.cone(chick, 0.021, 0.055, Vector3(0, 0.12 + k * 0.014, 0.121), "gold").rotation.x = 1.48 + k * 0.43
			MeshKit.sphere(chick, 0.029, Vector3(0.015 * k, 0.225, 0), "cloth_blue", Vector3(0.42, 1, 0.58)).rotation.z = k * 0.4
		StaticBatch.bake_accessories(chick)
	StaticBatch.bake_accessories(eggs)
