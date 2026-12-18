extends Node3D
## A small scene the child can approach and linger over. The only persistent
## state is the story visit itself. Looking closer never changes the journal.

var story: String
var world: World
var spot: Interactable
var reduced := false
var _time := 0.0
var _view: Dictionary
var _near: Zone
var _back: Button
var _sound: StorySounds

const StorySounds := preload("res://scripts/activity/story_sounds.gd")
const ECHO := {
	"creation": "stars_appear", "noah": "dove_returns", "nativity": "manger_glow",
	"empty_tomb": "dawn", "fishers": "cast_net", "five_thousand": "count_gifts",
	"jesus_and_children": "bless_children", "zacchaeus": "rustling_figs",
	"good_shepherd": "fold_opens", "lost_sheep": "lamb_lifted",
	"good_samaritan": "inn_lamplight", "forgiving_father": "feast_lanterns",
	"sower": "birds_peck", "leaven": "dough_rises",
}


func setup(owner_world: World, id: String, view: Dictionary) -> void:
	world = owner_world
	story = id
	name = id
	_view = view
	position = view.pos


func _ready() -> void:
	set_process_unhandled_input(false)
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
	_near.player_exited.connect(_motion)
	Settings.changed.connect(_settings)
	_animate(0.0, false)
	_motion()


func _settings(key: String) -> void:
	if key == "reduced_motion":
		reduced = Settings.get_value(key)
		if reduced:
			_time = 0.0
			_animate(0.0, _back != null)
		_motion()


func _motion() -> void:
	set_process(not reduced and (_near.inside or _back != null))


func _process(delta: float) -> void:
	if not GameState.is_exploring() and not (_back and GameState.mode() == GameState.Mode.REFLECTION):
		return
	var frame := int(_time * 24.0)
	_time += delta
	if int(_time * 24.0) != frame:
		_animate(_time, _back != null)


func _watch() -> void:
	if not GameState.is_exploring() or _back or not spot.enabled:
		return
	GameState.push_mode(GameState.Mode.REFLECTION)
	Interaction.clear_focus()
	world.player.stop()
	world.player.model.hide()
	var camera: Vector3 = _view.camera
	var target := to_global(_view.focus)
	# Put the foliage cutaway in front of the diorama, away from its moving parts.
	var pitch := deg_to_rad(camera.y)
	var towards_eye := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, deg_to_rad(camera.z))
	world.rig.focus_on(target, camera.x, camera.y, camera.z, target + towards_eye * minf(0.8, camera.x * 0.38))
	_back = UiStyle.button(tr("Back"), false, "back")
	get_tree().call_group("main", "add_overlay", _back)
	_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_back.pressed.connect(_leave)
	_back.call_deferred("grab_focus")
	set_process_unhandled_input(true)
	_time = 0.0
	if ECHO.has(story):
		if not _sound:
			_sound = StorySounds.new()
			add_child(_sound)
		_sound.answer(ECHO[story])
	_animate(0.0, true)
	_motion()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode() == GameState.Mode.REFLECTION and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		_leave()
		get_viewport().set_input_as_handled()


func _leave() -> void:
	if not _back:
		return
	set_process_unhandled_input(false)
	_back.queue_free()
	if _sound:
		_sound.stop()
	_back = null
	world.player.model.show()
	world.rig.release_focus()
	GameState.pop_mode(GameState.Mode.REFLECTION)
	_animate(_time, false)
	_motion()


func _build() -> void:
	pass


func _animate(_seconds: float, _watching: bool) -> void:
	pass
