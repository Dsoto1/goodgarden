class_name FocusBadge
extends Control
## One small picture over the thing in reach, saying what a tap does (a
## heart to pet, a hen to feed, a speech bubble to say hello). Everything
## else on offer only glows softly (Interactable), so the view stays calm.
## The picture goes once the thing is done for today.

const EDGE := 40.0 # pixels, before the text size setting
const RISE := 0.25 # metres above the thing's marker point (where its gem used to float)

var _target: Interactable
var _offered := false
var _check := 0
var _t := 0.0
var _ring: Ring


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring = Ring.new()
	add_child(_ring)
	_ring.hide()
	# Pet invitations change the prompt on the same animal. Retire its
	# old badge immediately instead of waiting for the next periodic check.
	Interaction.focus_changed.connect(_refresh_offer)


func _refresh_offer(target: Interactable) -> void:
	_check = 0
	if target == null or target.icon == "come_home":
		_ring.hide()


## The thing whose picture shows now (null when none, for tests).
func shown_for() -> Interactable:
	return _target if _ring.visible else null


func shown_icon() -> String:
	return _ring.icon.kind if _ring.visible else ""


func _process(delta: float) -> void:
	_t += delta
	# Read the focus untyped: a thing freed this frame must never be cast.
	var focus: Variant = Interaction.focused
	var target: Interactable = null
	if is_instance_valid(focus):
		target = focus
	if not is_instance_valid(_target) or target != _target:
		_target = target
		_check = 0
	# Whether it's still on offer changes rarely; look a few times a second.
	if _target and _check <= 0:
		_check = 8
		# (The pet that walks behind the child has no marker: it is always there.
		# An invitation has its own bubble, which floats off home: see PetInvite.)
		_offered = _target.has_marker() and _target.icon != "come_home" and _target.is_offered() and PromptIcons.for_prompt(_target.prompt, _target.icon) != "sit"
	_check -= 1
	var cam := get_viewport().get_camera_3d()
	var show := _target != null and _offered and cam != null and GameState.is_exploring() and is_visible_in_tree() and _target.is_inside_tree()
	if show:
		var above := _target.marker_position() + Vector3.UP * RISE
		show = not cam.is_position_behind(above)
		if show:
			var kind := PromptIcons.for_prompt(_target.shown_prompt(), _target.icon)
			if not _ring.visible or _ring.icon.kind != kind:
				_ring.icon.kind = kind
				_ring.icon.queue_redraw()
				_ring.show()
				Celebrate.pop(_ring)
			var bob := 0.0 if Settings.get_value("reduced_motion") else sin(_t * 2.6) * 3.0
			_ring.position = cam.unproject_position(above) - _ring.size / 2.0 + Vector2(0, bob)
	if not show:
		_ring.hide()


## A small round picture on cream, with a thin warm edge.
class Ring:
	extends Control
	var icon: Icon.Glyph

	func _init() -> void:
		var edge := EDGE * UiStyle.text_scale()
		custom_minimum_size = Vector2(edge, edge)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon = Icon.Glyph.new("hand", edge * 0.64)
		icon.position = Vector2(edge * 0.18, edge * 0.18)
		add_child(icon)

	func _ready() -> void:
		pivot_offset = size / 2.0

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.14))
		draw_circle(c, r, Color(1.0, 0.98, 0.94, 0.94))
		draw_arc(c, r - 1.5, 0.0, TAU, 36, Color("e8b85a"), 2.5, true)
