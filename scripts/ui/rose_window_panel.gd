extends ModalPanel
## A child can try colours freely. Back leaves the real window alone.

const Rose := preload("res://scripts/world/regions/rose_window.gd")
const NAMES := {"red": "Red", "gold": "Gold", "green": "Green", "blue": "Blue", "purple": "Purple", "pink": "Pink"}
const DIAMETER := 360.0
# Match the pane centre and radii in rose_pattern.gdshaderinc.
const PETAL_OFFSET := DIAMETER * 0.5 * 0.575
const PETAL_RADII := Vector2(0.183, 0.33) * DIAMETER * 0.5

var _draft := []
var _history := []
var _colour := "gold"
var _preview := ShaderMaterial.new()
var _petals: Array[BaseButton] = []
var _paints: Array[Button] = []
var _undo: Button


## Each pane has its own focus and spoken name. The touch area extends
## through the dark leading between neighbouring pieces of glass.
class Petal extends BaseButton:
	var angle: float
	var highlighted := false

	func _has_point(point: Vector2) -> bool:
		var p := (point - size / 2).rotated(-angle)
		var v := p + Vector2.UP * PETAL_OFFSET
		return v.length() < DIAMETER / 2 and v.length() > DIAMETER * 0.088 and absf(v.angle_to(Vector2.UP)) <= PI / 8

	# Shape the oval in the pane's local axes before rotating it. Scaling
	# draw_arc in canvas axes left every ring upright and squeezed the stroke.
	func outline() -> PackedVector2Array:
		var points := PackedVector2Array()
		for step in 48:
			var local := Vector2.from_angle(step * TAU / 48) * PETAL_RADII
			points.append(size / 2 + local.rotated(angle))
		points.append(points[0])
		return points

	func _draw() -> void:
		if highlighted:
			var ring := outline()
			draw_polyline(ring, Color("102037"), 10, true)
			draw_polyline(ring, Color.WHITE, 5, true)


func show_workshop() -> void:
	name = "RoseWindowPanel"
	_draft = Rose.design()
	open(838)
	preload("res://scripts/ui/board_backdrop.gd").new().place_behind(self)
	var title := UiStyle.label(tr("The chapel window"), "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var work := HBoxContainer.new()
	work.add_theme_constant_override("separation", 30)
	content.add_child(work)
	_make_window(work)
	_make_palette(work)
	var back := UiStyle.button(tr("Back"), false, "back")
	back.pressed.connect(close)
	_undo = UiStyle.button(tr("Undo"), false, "restart")
	_undo.pressed.connect(_undo_last)
	var keep := UiStyle.button(tr("Keep it"), true, "yes")
	keep.pressed.connect(_keep)
	add_buttons([back, _undo, keep])
	_refresh()
	# Left and right walk around the rose. Up always leads back to the
	# colours, and down reaches the actions. Tab also follows scene order.
	for i in _petals.size():
		var b := _petals[i]
		b.focus_neighbor_left = b.get_path_to(_petals[i - 1])
		b.focus_neighbor_right = b.get_path_to(_petals[(i + 1) % 8])
		b.focus_neighbor_top = b.get_path_to(_paints[1])
		b.focus_neighbor_bottom = b.get_path_to(keep)
	for i in [0, 2, 4]:
		_paints[i].focus_neighbor_left = _paints[i].get_path_to(_petals[2])
	_paints[1].grab_focus.call_deferred()
	AudioService.narrate(tr("Choose a color, then a petal. Your window will shine above the chapel door."))


func _make_window(work: HBoxContainer) -> void:
	var disc := ColorRect.new()
	disc.custom_minimum_size = Vector2.ONE * DIAMETER
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_preview.shader = preload("res://shaders/rose_preview.gdshader")
	disc.material = _preview
	work.add_child(disc)
	for i in 8:
		var b := Petal.new()
		b.angle = i * TAU / 8
		b.name = "Petal%d" % (i + 1)
		b.size = Vector2.ONE * DIAMETER * 0.42
		b.position = (disc.custom_minimum_size - b.size) / 2 + Vector2.UP.rotated(b.angle) * PETAL_OFFSET
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.focus_entered.connect(_show_ring.bind(b))
		b.focus_exited.connect(_show_ring)
		b.mouse_entered.connect(_show_ring.bind(b))
		b.mouse_exited.connect(func() -> void: _show_ring(get_viewport().gui_get_focus_owner()))
		b.pressed.connect(_paint.bind(i))
		disc.add_child(b)
		_petals.append(b)


# A tap can leave an emulated mouse hovering on the last pane. Follow
# the most recent pointer or keyboard move with one ring, preserving focus.
func _show_ring(target: Control = null) -> void:
	for petal: Petal in _petals:
		var selected := petal == target
		if petal.highlighted != selected:
			petal.highlighted = selected
			petal.queue_redraw()


func _make_palette(work: HBoxContainer) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	work.add_child(column)
	column.add_child(UiStyle.label(tr("Choose a color, then a petal."), "PromptLabel"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 10)
	grid.add_theme_constant_override("h_separation", 10)
	column.add_child(grid)
	var group := ButtonGroup.new()
	for key: String in Rose.COLORS:
		var colour: Color = Rose.COLORS[key]
		var b := UiStyle.button(tr(NAMES[key]))
		b.icon = _swatch(colour)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_group = group
		b.toggle_mode = true
		b.button_pressed = key == _colour
		var chosen := UiStyle.card(colour.lightened(0.74), 14)
		chosen.border_color = UiStyle.INK
		chosen.set_border_width_all(4)
		chosen.set_content_margin_all(8)
		chosen.shadow_size = 0
		b.add_theme_stylebox_override("pressed", chosen)
		b.add_theme_stylebox_override("hover_pressed", chosen)
		b.pressed.connect(_choose.bind(key))
		grid.add_child(b)
		_paints.append(b)


func _swatch(colour: Color) -> GradientTexture2D:
	var chip := GradientTexture2D.new()
	chip.width = 38
	chip.height = 38
	chip.fill = GradientTexture2D.FILL_RADIAL
	chip.fill_from = Vector2(0.5, 0.5)
	chip.fill_to = Vector2(1.0, 0.5)
	chip.gradient = Gradient.new()
	chip.gradient.offsets = PackedFloat32Array([0.0, 0.72, 0.84, 0.95, 1.0])
	chip.gradient.colors = PackedColorArray([colour.lightened(0.17), colour, colour.darkened(0.3), UiStyle.INK, Color.TRANSPARENT])
	return chip


func _choose(key: String) -> void:
	_colour = key
	AudioService.play("place")


func _paint(i: int) -> void:
	if _draft[i] != _colour:
		if _history.size() == 64:
			_history.pop_front()
		_history.append(_draft.duplicate())
		_draft[i] = _colour
		_refresh()
		AudioService.play("place")


func _undo_last() -> void:
	if not _history.is_empty():
		_draft = _history.pop_back()
		_refresh()


func _refresh() -> void:
	Rose.paint(_preview, _draft)
	_undo.disabled = _history.is_empty()
	for i in _petals.size():
		_petals[i].set_meta(&"spoken", tr("Petal %d, %s") % [i + 1, tr(NAMES[_draft[i]])])


func _keep() -> void:
	if _draft != WorldState.get_fact(Rose.FACT):
		WorldState.set_fact(Rose.FACT, _draft.duplicate())
		SaveService.autosave()
	close()
