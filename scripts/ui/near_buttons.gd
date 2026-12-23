extends Node
## A small finger often lands a little beside a button. On a touch screen such
## a tap goes to the button it only just missed, unless something there takes
## taps itself or the page scrolls.

## How far beside a button, in the game's own pixels: some 4 mm on a tablet.
const REACH := 24.0
## Round the few buttons over the garden itself, where a tap may mean the garden.
const REACH_OUTDOORS := 12.0

var _shift := Vector2.ZERO
var _passing_on := false


func _init() -> void:
	name = "NearButtons"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if _passing_on or not event is InputEventMouse or event.device != InputEvent.DEVICE_ID_EMULATION:
		return
	var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if press:
		_shift = _to_button(event.position)
	if _shift == Vector2.ZERO:
		return
	_send(event)
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and not press:
		_shift = Vector2.ZERO


## The same event, moved onto the button.
func _send(event: InputEventMouse) -> void:
	var moved := event.duplicate() as InputEventMouse
	moved.position += _shift
	moved.global_position += _shift
	_passing_on = true
	get_viewport().push_input(moved, true)
	_passing_on = false


## The way from `at` to a button just beside it, or none.
func _to_button(at: Vector2) -> Vector2:
	var over := get_viewport().gui_get_hovered_control()
	if over and _takes_taps(over):
		return Vector2.ZERO
	var least := REACH if over else REACH_OUTDOORS
	var button: BaseButton
	for b: BaseButton in get_tree().get_nodes_in_group(&"buttons"):
		if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			var box := (b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)).grow(-3.0)
			var way := at.clamp(box.position, box.end) - at
			if way.length() < least:
				least = way.length()
				button = b
				_shift = way
	if button == null:
		return Vector2.ZERO
	# Really there to be pressed, and not under another page?
	var look := InputEventMouseMotion.new()
	look.device = InputEvent.DEVICE_ID_EMULATION
	look.position = at
	look.global_position = at
	_send(look)
	return _shift if get_viewport().gui_get_hovered_control() == button else Vector2.ZERO


func _takes_taps(control: Control) -> bool:
	if control is BaseButton or control is Range or control is LineEdit or control is TextEdit or control.has_method(&"_gui_input") or not control.gui_input.get_connections().is_empty():
		return true
	var parent: Node = control
	while parent is Control:
		if parent is ScrollContainer and (parent.get_v_scroll_bar().visible or parent.get_h_scroll_bar().visible):
			return true
		parent = parent.get_parent()
	return false
