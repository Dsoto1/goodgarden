extends Node3D
## A small discovery among the cabbages. Nothing to finish or get right:
## look around the leaf or invite the seven-spot to visit the daisy.

const Art := preload("res://scripts/world/ladybird_art.gd")
const MEMORY := "garden_ladybirds"
const LEAF := Vector3(-0.185, 0.0, 0.085)
const SIZE := 0.40

@onready var world := get_parent() as World
var spot: Interactable
var _sprig := Node3D.new()
var _from_path := Node3D.new()
var _red := Node3D.new()
var _gold := Node3D.new()
var _overlay: Control
var _visit: Icon.IconButton
var _done: Button
var _lens := {"fov": 21.3}
var _time := 0.0
var _at_flower := false
var _travel := 0.0
var _heading := 0.7


func _ready() -> void:
	position = world.regions.garden.position + Vector3(GardenRegion.BED_X - 2.94, 0.84, GardenRegion.BED_ROWS.cabbages + 0.26)
	add_child(_from_path)
	_from_path.scale = Vector3.ONE * SIZE
	Art.from_path(_from_path)
	add_child(_sprig)
	_sprig.scale = Vector3.ONE * SIZE
	var plant := Node3D.new()
	_sprig.add_child(plant)
	Art.plant(plant)
	for beetle: Node3D in [_red, _gold]:
		_sprig.add_child(beetle)
		Art.beetle(beetle, beetle == _gold)
	for part: MeshInstance3D in _sprig.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 16.0
	spot = Interactable.create(self, Vector3(0, -0.32, 0.085), "Watch the ladybirds", _open, 0.49, 0.74)
	spot.icon = "bug"
	spot.reach = 1.55
	# Let the child see the picture from the garden gate without pointing
	# them away from the letter when they wake in the cottage.
	if not Journal.has_entry("found", MEMORY):
		var nearby := Zone.create(self, Vector3.ZERO, Vector3(13, 3, 13))
		nearby.player_entered.connect(func() -> void:
			if not Journal.has_entry("found", MEMORY):
				HappeningHints.register(spot, "bug"))
		nearby.player_exited.connect(_hide_hint)
	_morning(Days.current_day)
	Days.day_started.connect(_morning)
	Settings.changed.connect(_settings_changed)
	get_viewport().size_changed.connect(_frame)
	_frame()
	_rest()


func _hide_hint() -> void:
	if spot.is_in_group(HappeningHints.GROUP):
		spot.remove_from_group(HappeningHints.GROUP)


func _frame() -> void:
	# Keep the tips of both the leaf and daisy in view on 4:3 tablets.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	_lens.fov = maxf(21.3, rad_to_deg(2.0 * atan(0.334 / aspect)))


func _morning(_day: int) -> void:
	visible = Days.season() != "Winter" and Days.winter_snow() <= 0
	spot.enabled = visible


func _open() -> void:
	if not GameState.is_exploring() or not visible:
		return
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.stop()
	world.player.model.hide()
	_sprig.show()
	_from_path.hide()
	world.rig.push_zone(_lens)
	world.rig.focus_on(_sprig.to_global(Vector3(0, -0.07, 0.063)), 1.22, 53, 0, global_position + Vector3.UP * 0.32)
	_overlay = Control.new()
	get_tree().call_group("main", "add_overlay", _overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.gui_input.connect(_tap)
	_visit = UiStyle.button(tr("To the daisy"), true, "flower") as Icon.IconButton
	_overlay.add_child(_visit)
	_visit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 22)
	_visit.pressed.connect(_move)
	_done = UiStyle.button(tr("Done"), false, "yes")
	_overlay.add_child(_done)
	_done.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	_done.pressed.connect(_close)
	_visit.call_deferred("grab_focus")
	if not Journal.has_entry("found", MEMORY):
		Journal.add("found", tr("I found two ladybirds on a leaf by the cabbages."), MEMORY)
	_hide_hint()
	AudioService.narrate(tr("Two ladybirds! Shall we follow the red one to the daisy?"))
	_settings_changed("reduced_motion")


func _close() -> void:
	if GameState.mode() != GameState.Mode.REFLECTION or not is_instance_valid(_overlay):
		return
	_overlay.queue_free()
	_overlay = null
	AudioService.stop_narration()
	world.player.model.show()
	world.rig.pop_zone(_lens)
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	_rest()


func _rest() -> void:
	set_process(false)
	_sprig.hide()
	_from_path.show()
	_time = 0.0
	_travel = 0.0
	_at_flower = false
	_heading = 0.7
	_pose(0.0)


func _settings_changed(key: String) -> void:
	if key != "reduced_motion" or not is_instance_valid(_overlay):
		return
	var still: bool = Settings.get_value(key)
	set_process(not still)
	if still:
		_time = 0
		_travel = 1.0 if _at_flower else 0.0
		_heading = -0.57 if _at_flower else 0.7
		_pose(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_overlay) or GameState.mode() != GameState.Mode.REFLECTION:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("interact"):
		if get_viewport().gui_get_focus_owner() == _done:
			_close()
		else:
			_move()
	else:
		return
	get_viewport().set_input_as_handled()


func _tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var camera := world.rig.camera
		var flower := camera.unproject_position(_sprig.to_global(Art.DAISY))
		var leaf := camera.unproject_position(_sprig.to_global(LEAF))
		var radius := flower.distance_to(leaf) * 0.51
		if event.position.distance_to(flower if not _at_flower else leaf) <= radius or event.position.distance_to(camera.unproject_position(_red.global_position)) < radius * 0.65:
			_move()


func _move() -> void:
	if GameState.mode() != GameState.Mode.REFLECTION:
		return
	_at_flower = not _at_flower
	_visit.text = tr("Back to the leaf") if _at_flower else tr("To the daisy")
	_visit.kind = "seedling" if _at_flower else "flower"
	AudioService.play("pet")
	_settings_changed("reduced_motion")


func _process(delta: float) -> void:
	if GameState.mode() != GameState.Mode.REFLECTION:
		return
	_time += delta
	var previous := _travel
	_travel = move_toward(_travel, 1.0 if _at_flower else 0.0, delta * 0.39)
	var heading := lerpf(1.3, 2.09, _travel) if _at_flower else -1.22
	var turn := smoothstep(0.78, 1.0, _travel) if _at_flower else smoothstep(0.76, 1.0, 1.0 - _travel)
	_heading = lerp_angle(_heading, lerp_angle(heading, -0.57 if _at_flower else 0.7, turn), 1.0 - exp(-delta * 6.7))
	_pose(1.0 if previous != _travel else 0.0)


func _pose(walking: float) -> void:
	var u := smoothstep(0.0, 1.0, _travel)
	var x := lerpf(LEAF.x, Art.DAISY.x, u)
	var z := lerpf(LEAF.z, Art.DAISY.z, u) + 0.067 * sin(PI * u)
	var p := Art.surface(x, z)
	# Up the overlapping petal onto the pollen, then turn back to face us.
	p.y = lerpf(p.y, 0.085 - z * 0.31, smoothstep(0.015, 0.235, x)) + 0.116 * smoothstep(0.237, 0.46, x)
	_walk(_red, p, _heading, 0.146, sin(_time * 19.5) * walking)
	var s := sin(_time * 0.8)
	var friend := Art.surface(-0.538 + 0.039 * s, -0.12 + 0.026 * s)
	_walk(_gold, friend, 0.83 + 0.22 * s, 0.081, sin(_time * 8) * 0.63)


static func _walk(bug: Node3D, p: Vector3, yaw: float, size: float, step: float) -> void:
	var normal := Vector3(0.44 * (p.x + 0.13), 1, 0.17 - 0.36 * p.z).normalized()
	if p.x > 0.015:
		# The front and back feet straddle the petal, so keep the body
		# shallower than the local slope at the edge of the flower.
		var slope := 0.39 * sin(PI * clampf((p.x - 0.015) / 0.45, 0, 1))
		normal = Vector3(-slope, 1, 0.31).normalized()
	bug.position = p
	bug.basis = (Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, yaw)).scaled(Vector3.ONE * size)
	for i in 2:
		var stride := step if i == 0 else -step
		(bug.get_child(i + 1) as Node3D).position = Vector3(0, maxf(0, stride) * 0.091, stride * 0.137)
