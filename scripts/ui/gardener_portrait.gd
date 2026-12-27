extends Control
## A private miniature stage. The preview never moves the village camera,
## replaces the player's skeleton or writes to the garden.

const Poses := preload("res://scripts/world/work_poses.gd")
const WAVE_SECONDS := 1.35
const Profile := preload("res://scripts/child_profile.gd")
var model: CharacterModel
## A scrapbook portrait gets one small frame. The mirror remains interactive.
var snapshot := false
var _stage := SubViewport.new()
var _camera := Camera3D.new()
var _angle := PI
var _goal := PI
var _zoom := 0.0
var close_up := false
var _wave := 0.0
var _drag := false
var _moved := 0.0
var _still := false
var _pending := {}
var _relative := false


func _ready() -> void:
	if snapshot:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_process(false)
		_zoom = 1.0
	else:
		mouse_default_cursor_shape = CURSOR_DRAG
	_still = snapshot or Settings.get_value("reduced_motion")
	_stage.transparent_bg = true
	_stage.own_world_3d = true
	_stage.size = Vector2i(160, 200) if snapshot else Vector2i(480, 600)
	_stage.handle_input_locally = false
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE if snapshot else SubViewport.UPDATE_WHEN_VISIBLE
	if not snapshot and Settings.get_value("scenery_quality") != "low":
		_stage.msaa_3d = Viewport.MSAA_2X
	add_child(_stage)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.texture = _stage.get_texture()
	add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var room := Environment.new()
	room.background_mode = Environment.BG_COLOR
	room.background_color = Color.TRANSPARENT
	room.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room.ambient_light_color = Color("ffefe0")
	room.ambient_light_energy = 0.68
	_camera.environment = room
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_stage.add_child(_camera)
	_compose()
	_light(Vector3(-29, -24, 0), Color("fff4e4"), 0.94)
	_light(Vector3(-22, 147, 0), Color("ffe9be"), 0.54)


func _light(angles: Vector3, tone: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tone
	lamp.light_energy = energy
	_stage.add_child(lamp)


func show_child(choices: Dictionary, wave := false) -> void:
	_pending = choices.duplicate()
	if wave and not _still:
		_wave = WAVE_SECONDS
	if not model:
		_build()


func show_relative(look: Dictionary) -> void:
	_pending = look
	_relative = true
	_wave = 0 if _still else WAVE_SECONDS
	if not model:
		_build()


func _build() -> void:
	if model:
		model.free()
	model = CharacterModel.new().build(_pending if _relative else Profile.look(_pending))
	_pending = {}
	_stage.add_child(model)
	model.position.x = 1000.0
	model.rotation.y = _angle
	model.animate(0.0, 0.0, _still)
	if snapshot:
		_compose()


func turn() -> void:
	_goal += PI / 2.0
	_drag = false


func face_front() -> void:
	_goal += wrapf(PI - _goal, -PI, PI)


func show_back() -> void:
	_goal += wrapf(-0.48 - _goal, -PI, PI)


func _compose() -> void:
	# Leave some space between a little gardener and the crown of the
	# mirror. Keep the feet on the oval rug as the character changes.
	_camera.size = lerpf(1.76, 0.94, _zoom)
	var eyes := model.eye_height() if model else 1.04
	_camera.position = Vector3(1000, lerpf(0.765, eyes - 0.105, _zoom), 3.2)
	if _relative and not snapshot and eyes > 1.26:
		_camera.size = 2.18
		_camera.position.y = .96


func _process(delta: float) -> void:
	if not _pending.is_empty():
		_build()
	if not model:
		return
	_angle = _goal if _still or _drag else lerpf(_angle, _goal, 1.0 - exp(-10 * delta))
	var target := 1.0 if close_up else 0.0
	_zoom = target if _still else lerpf(_zoom, target, 1.0 - exp(-12 * delta))
	_compose()
	model.rotation.y = _angle
	if _wave > 0.0:
		_wave = maxf(0.0, _wave - delta)
		# Meet the child's gaze before the eyes crinkle with laughter.
		var mood := "delighted" if _wave > 1.02 else "joy"
		model.set_expression(mood if _wave > 0.48 else "smile")
	model.animate(delta, 0.0, _still)
	if _wave > 0.0 and not _still:
		# Use the same little wave they see outside, fitted to the mirror.
		Poses.wave(model, (1.0 - _wave / WAVE_SECONDS) * 1.63)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag = true
			_moved = 0
		elif _drag:
			_drag = false
			if _moved < 6.0:
				face_front()
				if not _still:
					_wave = WAVE_SECONDS
				AudioService.play("pet")
		accept_event()
	elif event is InputEventMouseMotion and _drag and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_goal += event.relative.x * 0.015
		_moved += absf(event.relative.x)
		accept_event()
