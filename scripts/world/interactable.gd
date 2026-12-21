class_name Interactable
extends Area3D
## Something the child can approach and use: a letter, a garden bed, a person,
## a shelf. Keyboard/gamepad use the nearest one; mouse/touch can tap it
## directly and the avatar walks over first. A soft floating marker shows
## which thing is in reach, so the HUD stays nearly empty.

signal triggered

## Verb phrase for the prompt, e.g. "Read the letter".
@export var prompt := "Look"
## Horizontal distance from which the child can use it.
@export var reach := 2.0
@export var enabled := true
## The prompt's picture (an Icon kind); "" picks one from the words.
var icon := ""
## Additional activity ids or facts this spot helps with. A workbench can
## serve several different letters, even when their words and pictures differ.
var guide_jobs: Array[String] = []
## WorldState conditions that must hold for this to be offered.
var conditions: Array = []
## Someone who can be given flowers (their name): while the child carries a
## bunch, tapping them gives it instead (see Gifts).
var gift_name := "":
	set(value):
		gift_name = value
		if not value.is_empty() and not has_node("NeighbourReaction"):
			var reaction := preload("res://scripts/world/neighbour_reaction.gd").new()
			reaction.name = "NeighbourReaction"
			add_child(reaction)
## What happens on use. Regions assign this when they build the object.
var action: Callable
## Optional point the camera frames during an activity started here.
var focus_point: Vector3

var _marker: Node3D
var _marker_height := 1.6
var _marker_time := 0.0
var _highlighted := false
var _nearby := false
const NEARBY_SCALE := 0.65


static func create(parent: Node3D, pos: Vector3, prompt_text: String, on_use: Callable, radius := 0.8, marker_height := 1.6) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt_text
	it.action = on_use
	it.position = pos
	parent.add_child(it)
	it.set_shape(radius, marker_height)
	return it


func _ready() -> void:
	# Hundreds of spots can be tapped, but only the focused gem animates.
	set_process(false)
	collision_layer = MeshKit.LAYER_INTERACTABLE
	collision_mask = 0
	monitoring = false
	monitorable = true
	Interaction.register(self)
	if focus_point == Vector3.ZERO:
		focus_point = global_position


func _exit_tree() -> void:
	Interaction.unregister(self)


func set_shape(radius: float, marker_height: float) -> void:
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = radius
	shape.shape = s
	shape.position.y = radius * 0.6
	add_child(shape)
	_marker_height = marker_height
	_marker = Node3D.new()
	_marker.position.y = marker_height
	_marker.visible = false
	add_child(_marker)
	var gem := MeshKit.sphere(_marker, 0.17, Vector3.ZERO, "marker", Vector3(0.8, 1.3, 0.8), 4, 2)
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := MeshKit.sphere(_marker, 0.17 * 1.3, Vector3.ZERO, "marker_rim", Vector3(0.8, 1.3, 0.8), 4, 2)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Keep the walking destination in the aisle while the tap volume
## follows the visible object. The empty floor stays available for walking.
func tap_box(center_in_parent: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = center_in_parent - position
	add_child(shape)


## What the prompt button says now ("Give the flowers" while carrying some).
func shown_prompt() -> String:
	if not gift_name.is_empty() and Gifts.count() > 0:
		return Gifts.PROMPT
	return prompt


func is_available() -> bool:
	return enabled and is_visible_in_tree() and WorldState.matches(conditions) and not used_today()


## A WorldState fact for things that are only worth doing once a day (a
## friend's hello): once used, it isn't offered again until tomorrow, so the
## same line doesn't pop up every time the child walks by. Giving flowers
## to that friend still works.
var once_a_day := ""


func used_today() -> bool:
	if once_a_day.is_empty() or (not gift_name.is_empty() and Gifts.count() > 0):
		return false
	return int(WorldState.get_fact(once_a_day, 0)) == Days.current_day


func trigger() -> void:
	if not once_a_day.is_empty():
		WorldState.set_fact(once_a_day, Days.current_day)
	triggered.emit()
	if action.is_valid():
		action.call()


func set_highlighted(on: bool) -> void:
	_highlighted = on
	_show_marker()


## Something usable a few steps away shows a smaller, still marker, so the
## child can see from afar what there is to do (Interaction.update_focus).
func set_nearby(on: bool) -> void:
	_nearby = on
	_show_marker()


func has_marker() -> bool:
	return _marker != null


func is_marked() -> bool:
	return _marker != null and _marker.visible


func _show_marker() -> void:
	if _marker == null:
		return
	_marker.visible = _highlighted or _nearby
	_marker.scale = Vector3.ONE if _highlighted else Vector3.ONE * NEARBY_SCALE
	if not _highlighted:
		_marker.position.y = _marker_height
	set_process(_highlighted)


## How tall the thing looks, for taps near it (Interaction.near_tap).
func tap_height() -> float:
	return _marker_height


## Doors need a tap on the door itself (see Interaction.near_tap).
func is_door() -> bool:
	return PromptIcons.for_prompt(prompt, icon) == "door"


## Where the avatar should stand to use this, approaching from `from`.
func approach_point(from: Vector3) -> Vector3:
	var to := from - global_position
	to.y = 0.0
	if to.length() < 0.01:
		to = Vector3(0, 0, 1)
	return global_position + to.normalized() * minf(reach * 0.7, to.length())


func _process(delta: float) -> void:
	if _marker and _marker.visible and not Settings.get_value("reduced_motion"):
		_marker_time += delta
		_marker.position.y = _marker_height + sin(_marker_time * 2.4) * 0.06
		_marker.rotation.y += delta * 1.2
