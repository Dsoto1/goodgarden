class_name TitleScreen
extends Control
## Storybook title card: continue the garden or begin a new one.

signal continue_pressed
signal gardens_pressed
signal new_pressed
signal settings_pressed
signal close_pressed

const Fit := preload("res://scripts/ui/painting_fit.gd")
const PAPER := Color("ffedca")
const ChristmasTitle := preload("res://scripts/ui/title_christmas.gd")

var _valley: TextureRect
var _menu := VBoxContainer.new()
var _lights: Control # the string of lights and the snow, at Christmas


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_valley = TextureRect.new()
	_valley.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_valley.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_valley.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_valley)
	_paint()
	Settings.changed.connect(func(key: String) -> void:
		if key == Christmas.KEY:
			_paint())
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 8)
	add_child(_menu)
	resized.connect(_layout)
	_menu.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
	_layout.call_deferred()
	var saved := SaveService.has_save()
	var shared := false
	if SaveService.active_slot() > 0:
		for slot in range(1, SaveService.GARDENS + 1):
			if slot != SaveService.active_slot() and not SaveService.garden_info(slot).is_empty():
				shared = true
				break
	if saved and not shared:
		var cont := UiStyle.story_button(tr("Continue my garden"), true, "next")
		cont.pressed.connect(func() -> void: continue_pressed.emit())
		_menu.add_child(cont)
		cont.call_deferred("grab_focus")
	var label := tr("Family gardens") if saved else tr("Begin a new garden")
	var fresh := UiStyle.story_button(tr("Choose my garden") if shared else label, shared or not saved, "seedling")
	fresh.pressed.connect(func() -> void:
		if saved or shared:
			gardens_pressed.emit()
		else:
			new_pressed.emit())
	_menu.add_child(fresh)
	if shared or not saved:
		fresh.call_deferred("grab_focus")
	var safety := UiStyle.story_button(tr("Save or bring in a garden") if saved or shared else tr("Bring in a garden"), false, "bring")
	safety.pressed.connect(func() -> void: get_tree().call_group("main", "open_safety"))
	_menu.add_child(safety)
	var settings := UiStyle.story_button(tr("Settings"), false, "settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	_menu.add_child(settings)
	if Main.can_close_itself():
		var bye := UiStyle.story_button(tr("Close the game"), false, "door")
		bye.pressed.connect(func() -> void: close_pressed.emit())
		_menu.add_child(bye)


static func picture() -> Texture2D:
	const Story := preload("res://scripts/ui/storybook.gd")
	return ChristmasTitle.picture() if Christmas.on() else Story.art("welcome")


func _draw() -> void:
	if size.x <= size.y:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	else:
		Fit.margins(self, Rect2(Vector2.ZERO, size), Fit.title(size))


## Keep the kitten and lettering in view on 4:3 tablets. The lower left
## is reserved for actual buttons, from three on Web to five on desktop.
func _layout() -> void:
	if not _valley or size.x <= 0.0:
		return
	var frame := Fit.title(size)
	_valley.size = frame.size
	_valley.position = frame.position
	queue_redraw()
	var minimum := _menu.get_combined_minimum_size()
	if size.x <= size.y:
		_menu.size = Vector2(maxf(600, minimum.x), minimum.y)
		var space := size - Vector2(48, _valley.size.y + 48)
		var fit := space / _menu.size
		_menu.scale = Vector2.ONE * minf(1.8, minf(fit.x, fit.y))
		_menu.position = (Vector2(size.x, size.y + _valley.size.y) - _menu.size * _menu.scale) / 2
		return
	_menu.size = Vector2(maxf(414, minimum.x), maxf(frame.size.y * 0.50, minimum.y))
	var room := frame.size * Vector2(0.41, 0.56)
	_menu.scale = Vector2.ONE * minf(1.0, minf(room.x / _menu.size.x, room.y / _menu.size.y))
	var shown := _menu.size * _menu.scale
	_menu.position = frame.position + Vector2(frame.size.x * 0.215 - shown.x / 2, minf(frame.size.y * 0.44, frame.size.y - shown.y - 12))


func _paint() -> void:
	if _lights:
		_lights.queue_free()
		_lights = null
	_valley.texture = picture()
	if Christmas.on():
		_lights = ChristmasTitle.new()
		_valley.add_child(_lights)
