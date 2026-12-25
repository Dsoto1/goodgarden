extends Interactable
## Something to play with rather than something to do. Nothing glows round it
## as the child comes near, no picture floats over it, no button asks for it,
## and it is never done for the day. A finger is answered from where the child
## stands; keys and a gamepad have to be beside it.

## The finger has come down. It may still turn out to steer.
signal landed

const FINGER := 7.0

var beside := 1.6
var far := FINGER
## What the finger pointed along when it came down. Without a finger (keys, or
## another part of the game), `_look` is zero.
var _eye := Vector3.ZERO
var _look := Vector3.ZERO


func _init() -> void:
	icon = "wonder"
	leaves_room = true
	from_afar = false


## The place on a surface (in world space) that was touched, or null.
func spot_on(surface: Plane) -> Variant:
	return null if _look == Vector3.ZERO else surface.intersects_ray(_eye, _look)


func answer(on: bool) -> void:
	reach = far if on else beside
	_look = Vector3.ZERO
	if on:
		var child := get_tree().get_first_node_in_group("player") as Player
		if child and child.camera and child._pointer_held:
			_eye = child.camera.project_ray_origin(child._press_at)
			_look = child.camera.project_ray_normal(child._press_at)
		landed.emit()


func set_nearby(_on: bool) -> void:
	pass


func set_highlighted(_on: bool) -> void:
	pass


func has_marker() -> bool:
	return false


func done_today() -> bool:
	return false


## Never pointed out, and a finger that may mean something else means that.
func is_offered() -> bool:
	return false


## So the big button rests, and what is still to do comes first.
func finished_today() -> bool:
	return true
