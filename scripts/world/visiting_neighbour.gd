extends Node
## For guests at the long table and in the cottage. They have no walking
## route to drive their animation. Leave their place at the table fixed.

var _actor: CharacterModel
var _noticed := false


func _ready() -> void:
	_actor = get_parent() as CharacterModel
	_actor.visibility_changed.connect(_shown)
	_shown()


func _shown() -> void:
	_noticed = false
	set_process(_actor.is_visible_in_tree())


func _process(delta: float) -> void:
	var child := get_tree().get_first_node_in_group("player") as Player
	if not child:
		return
	var local := _actor.to_local(child.global_position)
	if local.length_squared() > 5.0 * 5.0:
		_noticed = false
	var near := local.z < 0.15 and local.length_squared() < 2.8 * 2.8
	if near and not _noticed and GameState.is_exploring():
		_actor.greet()
		_noticed = true
	_actor.look_at_point(child.global_position + Vector3.UP * child.model.eye_height() if near else null)
	_actor.animate(delta, 0.0, Settings.get_value("reduced_motion"))
