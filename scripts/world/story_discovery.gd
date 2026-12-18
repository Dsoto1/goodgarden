extends Node3D
## Each discovery starts fresh, but the village remembers the child's part
## in it. Approaching a friend again is enough to see the response.

const SHARED_FIGS := "village.zacchaeus.shared"
const GREET_AT := 4.5
const WALK_AWAY := 6.0

var story: String
var world: World
var spot: Interactable
var reduced := false
var _time := 0.0
var _view: Dictionary
var _near: Zone
var _back: Button
var _controls: HBoxContainer
var _primary: Button
var _sound: StorySounds
var _last_sound := -1000
var play_count := 0
var played := -1
var play_age := 0.0
var greeting := false
var greeting_age := 0.0
var _waiting_for_return := false

const StorySounds := preload("res://scripts/activity/story_sounds.gd")


func setup(owner_world: World, id: String, view: Dictionary) -> void:
	world = owner_world
	story = id
	name = id
	_view = view
	position = view.pos


func _ready() -> void:
	set_process_unhandled_input(false)
	_install()


func _install() -> void:
	reduced = Settings.get_value("reduced_motion")
	_build()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if part.visibility_range_end == 0.0:
			part.visibility_range_end = 28.0
	var target: Vector3 = _view.focus
	var touch: Vector3 = _view.get("touch", Vector3(target.x, 0, target.z))
	var radius := float(_view.get("radius", 0.64))
	spot = Interactable.create(self, touch, _view.prompt, _watch, radius, radius + 0.8)
	spot.icon = _view.icon
	spot.reach = float(_view.get("reach", 1.8))
	_near = Zone.create(self, Vector3.UP, Vector3(28, 5, 28))
	_near.player_entered.connect(_motion)
	_near.player_exited.connect(_on_exit)
	Settings.changed.connect(_settings)
	_animate(0.0, false)
	_motion()


func _settings(key: String) -> void:
	if key == "reduced_motion" and is_inside_tree():
		reduced = Settings.get_value(key)
		if reduced:
			_time = 0.0
			_animate(0.0, _back != null)
		_motion()


func _motion() -> void:
	var nearby := visible and _near != null and _near.inside
	set_process(not reduced and (nearby or _back != null))
	# In Less motion only crossing the threshold changes the still pose.
	set_physics_process(nearby and _back == null and story != "zacchaeus")
	if not visible:
		_walked_away()


func _on_exit() -> void:
	_walked_away()
	_motion()


func memory_key() -> String:
	return SHARED_FIGS if story == "zacchaeus" else "village.%s.played" % story


func _forms_memory() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if not GameState.is_exploring() or _back or not visible or not spot:
		return
	var distance := global_position.distance_squared_to(world.player.global_position)
	if distance >= WALK_AWAY * WALK_AWAY:
		_walked_away()
	elif not _waiting_for_return and not greeting and distance <= GREET_AT * GREET_AT:
		if world.mood == "outdoor" and WorldState.get_fact(memory_key(), false):
			greeting = true
			greeting_age = 0.0
			_greet()
			_animate(_time, false)


func _walked_away() -> void:
	_waiting_for_return = false
	if greeting:
		greeting = false
		greeting_age = 0.0
		_animate(_time, false)


func _greet() -> void:
	pass


func greet_beat(duration: float, delay := 0.0) -> float:
	if not greeting:
		return 0.0
	return 1.0 if reduced else smoothstep(delay, delay + duration, greeting_age)


func _process(delta: float) -> void:
	if not GameState.is_exploring() and not (_back and GameState.mode() == GameState.Mode.REFLECTION):
		return
	var frame := int(_time * 24.0)
	_time += delta
	if played >= 0:
		play_age += delta
	if greeting:
		greeting_age += delta
	if int(_time * 24.0) != frame:
		_animate(_time, _back != null)


func _watch() -> void:
	if not GameState.is_exploring() or _back or not spot.enabled:
		return
	greeting = false
	greeting_age = 0.0
	if _sound:
		_sound.stop()
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.stop()
	world.player.model.hide()
	var camera: Vector3 = _view.camera
	var target := to_global(_view.focus)
	# Put the foliage cutaway in front of the diorama, away from its moving parts.
	var pitch := deg_to_rad(camera.y)
	var towards_eye := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, deg_to_rad(camera.z))
	var cutaway := target + towards_eye * minf(0.8, camera.x * 0.38)
	if _view.has("cutaway"):
		cutaway = to_global(_view.cutaway)
	world.rig.focus_on(target, camera.x, camera.y, camera.z, cutaway)
	_controls = HBoxContainer.new()
	_controls.name = "DiscoveryPlay"
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().call_group("main", "add_overlay", _controls)
	_back = UiStyle.button(tr("Back"), false, "back")
	_controls.add_child(_back)
	_controls.add_spacer(false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_primary = UiStyle.button(tr(_view.action), true, _view.icon)
	_controls.add_child(_primary)
	_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_controls.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_primary.focus_neighbor_left = _primary.get_path_to(_back)
	_back.focus_neighbor_right = _back.get_path_to(_primary)
	_back.pressed.connect(_leave)
	_primary.pressed.connect(_activate)
	_primary.call_deferred("grab_focus")
	set_process_unhandled_input(true)
	_time = 0.0
	_clear_play()
	_animate(0.0, true)
	_motion()


func _unhandled_input(event: InputEvent) -> void:
	if not _playing():
		return
	if event.is_action_pressed("ui_cancel"):
		_leave()
	elif event.is_action_pressed("interact"):
		_activate()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_tap(event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(event.position)
	else:
		return
	get_viewport().set_input_as_handled()


func _playing() -> bool:
	return _back != null and GameState.mode() == GameState.Mode.REFLECTION


func _activate() -> void:
	if _playing():
		_act(_choice())


func _act(index: int) -> void:
	if not _playing() or index < 0:
		return
	play_count += 1
	played = index
	play_age = 0.0
	_play(index)
	_animate(_time, true)
	if _forms_memory() and not WorldState.get_fact(memory_key(), false):
		WorldState.set_fact(memory_key(), true)
		SaveService.autosave()


func _clear_play() -> void:
	play_count = 0
	played = -1
	play_age = 0.0
	_last_sound = -1000
	_reset_play()


func _echo(cue: String) -> void:
	# Rapid strokes on fur or repeated taps shouldn't pile up loud sounds.
	var now := Time.get_ticks_msec()
	if now - _last_sound < 160:
		return
	_last_sound = now
	if not _sound:
		_sound = StorySounds.new()
		add_child(_sound)
	_sound.answer(cue)


func beat(duration: float, delay := 0.0) -> float:
	if played < 0:
		return 0.0
	return 1.0 if reduced else smoothstep(delay, delay + duration, play_age)


## The projected centres follow moving animals, even during the camera glide.
## Tap the nearest of overlapping targets, with extra room for small fingers.
func _target_at(point: Vector2) -> int:
	var camera := world.rig.camera
	var points := _targets()
	var closest := INF
	var selected := -1
	for i in points.size():
		var center := to_global(points[i])
		if camera.is_position_behind(center):
			continue
		var screen := camera.unproject_position(center)
		var edge := camera.unproject_position(center + camera.global_basis.x * float(_view.get("tap_size", 0.42)))
		var distance := screen.distance_to(point)
		if distance <= maxf(52.0, screen.distance_to(edge)) and distance < closest:
			closest = distance
			selected = i
	return selected


func _tap(point: Vector2) -> bool:
	if not _playing():
		return false
	var index := _target_at(point)
	if index < 0:
		return false
	_act(index)
	return true


func _leave() -> void:
	if not _back:
		return
	set_process_unhandled_input(false)
	_controls.hide()
	_controls.queue_free()
	_controls = null
	_primary = null
	if _sound:
		_sound.stop()
	_back = null
	_waiting_for_return = true
	_clear_play()
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	_animate(_time, false)
	_motion()


func _build() -> void:
	pass


func _animate(_seconds: float, _watching: bool) -> void:
	pass


func _targets() -> Array[Vector3]:
	return [_view.focus]


func _choice() -> int:
	return 0


func _play(_index: int) -> void:
	pass


func _drag(_point: Vector2) -> void:
	pass


func _reset_play() -> void:
	pass
