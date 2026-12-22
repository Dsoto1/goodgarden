class_name TitleScreen
extends Control
## Storybook title card: continue the garden or begin a new one.

signal continue_pressed
signal gardens_pressed
signal new_pressed
signal settings_pressed
signal close_pressed

const ChristmasTitle := preload("res://scripts/ui/title_christmas.gd")

var _valley: TextureRect
var _lights: Control # the string of lights and the snow, at Christmas


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_valley = TextureRect.new()
	_valley.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_valley.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_valley.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_valley.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_valley)
	_paint()
	Settings.changed.connect(func(key: String) -> void:
		if key == Christmas.KEY:
			_paint())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var cover := VBoxContainer.new()
	cover.add_theme_constant_override("separation", 28)
	center.add_child(cover)
	var title := UiStyle.label(tr("The Good Garden"), "TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color("254e40"))
	title.add_theme_color_override("font_shadow_color", Color("fff5d4"))
	title.add_theme_constant_override("shadow_offset_y", 3)
	cover.add_child(title)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size.x = 410
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cover.add_child(col)
	var saved := SaveService.has_save()
	var shared := false
	if SaveService.active_slot() > 0:
		for slot in range(1, SaveService.GARDENS + 1):
			if slot != SaveService.active_slot() and not SaveService.garden_info(slot).is_empty():
				shared = true
				break
	if saved and not shared:
		var cont := UiStyle.button(tr("Continue my garden"), true, "next")
		cont.pressed.connect(func() -> void: continue_pressed.emit())
		col.add_child(cont)
		cont.call_deferred("grab_focus")
	var label := tr("Family gardens") if saved else tr("Begin a new garden")
	var fresh := UiStyle.button(tr("Choose my garden") if shared else label, shared or not saved, "seedling")
	fresh.pressed.connect(func() -> void:
		if saved or shared:
			gardens_pressed.emit()
		else:
			new_pressed.emit())
	col.add_child(fresh)
	if shared or not saved:
		fresh.call_deferred("grab_focus")
	var safety := UiStyle.button(tr("Save or bring in a garden") if saved or shared else tr("Bring in a garden"), false, "bring")
	safety.pressed.connect(func() -> void: get_tree().call_group("main", "open_safety"))
	col.add_child(safety)
	var settings := UiStyle.button(tr("Settings"), false, "settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	col.add_child(settings)
	if Main.can_close_itself():
		var bye := UiStyle.button(tr("Close the game"), false, "door")
		bye.pressed.connect(func() -> void: close_pressed.emit())
		col.add_child(bye)


## The valley on a summer morning, or at Christmas.
func _paint() -> void:
	if _lights:
		_lights.queue_free()
		_lights = null
	var snowy := ChristmasTitle.picture() if Christmas.on() else null
	if snowy:
		_valley.texture = snowy
		_lights = ChristmasTitle.new()
		add_child(_lights)
		move_child(_lights, _valley.get_index() + 1)
		return
	# On first import Godot parses this script before the SVG has a loader.
	# Read it when the title opens, still before building the 3D world.
	_valley.texture = load("res://assets/title_valley.svg")
