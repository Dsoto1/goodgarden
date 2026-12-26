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
## The one place to stand and see into it, in the parent's space, if there is
## one: a child who is not there yet goes there first.
var stand := Vector3.INF
## Whether the child plays with it now. A finger right on it then means it,
## and not a door or a person far behind.
var at_play := func() -> bool: return false
## And what else a finger may touch then, in the parent's space: the water a
## stone has just skipped over. Anything else there comes first.
var in_play: Array[AABB] = []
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


## How near to `at` (in world space) the finger points, in metres.
func misses(at: Vector3) -> float:
	return INF if _look == Vector3.ZERO else (at - _eye).cross(_look).length()


func answer(on: bool) -> void:
	reach = far if on else beside
	_look = Vector3.ZERO
	var child := get_tree().get_first_node_in_group("player") as Player
	if not on or child == null or child.camera == null:
		return
	if child._pointer_held:
		_eye = child.camera.project_ray_origin(child._press_at)
		_look = child.camera.project_ray_normal(child._press_at)
		landed.emit()
	elif stand != Vector3.INF:
		reach = 0.1 # on the way there: all the way, not just near it


func approach_point(from: Vector3) -> Vector3:
	return super(from) if stand == Vector3.INF else (get_parent() as Node3D).to_global(stand)


func set_nearby(_on: bool) -> void:
	pass


func set_highlighted(_on: bool) -> void:
	pass


func has_marker() -> bool:
	return false


func done_today() -> bool:
	return false


## Never pointed out, and until the child plays with it a finger that may mean
## something else means that.
func is_offered() -> bool:
	return at_play.call()


## In play the place under the finger counts, however wide the thing is: small
## things win over large ones (Interaction.near_tap).
func patches(camera: Camera3D) -> Array[Rect2]:
	var found := super(camera)
	if not at_play.call():
		return found
	var child := get_tree().get_first_node_in_group("player") as Player
	if child and child._pointer_held:
		for patch in found:
			if patch.has_point(child._press_at):
				found.append(Rect2(child._press_at, Vector2.ZERO))
				break
	for part in in_play:
		_patch(found, camera, (get_parent() as Node3D).global_transform * part)
	return found


## So the big button rests, and what is still to do comes first.
func finished_today() -> bool:
	return true
