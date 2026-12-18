extends Control
## A wordless close-up. No timer, task or progress entry.
var subject: Node
var back: Button
var _body: StaticBody3D
var _start: Transform3D
var _station: int
var _arrived: bool


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	# The worker can cross the place where the child is standing during a
	# close-up. Don't let their moving collision shape push the child away.
	_start = subject.actor.global_transform
	_station = subject.station
	_arrived = subject._arrived
	for child in subject.actor.get_children():
		if child is StaticBody3D:
			_body = child
			subject.world.player.add_collision_exception_with(_body)
			break
	subject.world.player.model.hide()
	subject._frame()
	AudioService.stop_narration()
	back = UiStyle.button(tr("Back"), false, "back")
	back.pressed.connect(_close)
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 25)
	back.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode() == GameState.Mode.REFLECTION and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("grab")):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if is_queued_for_deletion() or GameState.mode() != GameState.Mode.REFLECTION:
		return
	subject.watching = false
	if _body:
		if subject.actor.global_position.distance_to(subject.world.player.global_position) < 0.7:
			subject.actor.global_transform = _start
			subject.station = _station
			subject._arrived = _arrived
			subject.elapsed = 0.0
		subject.world.player.remove_collision_exception_with(_body)
	subject.world.player.model.show()
	subject.world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	queue_free()
