class_name LoadingCover
extends Control
## Keep the title painting in place while a garden opens. On Web the page
## animates just the caption so it can move while the main thread is busy.

const Fit := preload("res://scripts/ui/painting_fit.gd")
const LINES := [
	"Waking the hens…",
	"Watering the beans…",
	"Packing a picnic…",
	"Opening the door…",
]

var progress := 0.0
var line := Label.new()
var _picture := TextureRect.new()
var _caption := Control.new()
var _bloom := TextureRect.new()
var _lines: Array[String] = []


func _init() -> void:
	name = "Loading"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l: String in LINES:
		_lines.append(tr(l))
	_picture.name = "Valley"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture = TitleScreen.picture()
	add_child(_picture)
	add_child(_caption)
	_bloom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bloom.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bloom.size = Vector2(224, 154)
	_bloom.position.x = -112
	_bloom.pivot_offset = Vector2(112, 142)
	_caption.add_child(_bloom)
	line.name = "Line"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", UiStyle.font())
	line.add_theme_font_size_override("font_size", 33)
	line.add_theme_color_override("font_color", Color("174e40"))
	line.size = Vector2(480, 48)
	line.position = Vector2(-240, 160)
	_caption.add_child(line)
	set_progress(0.0)
	resized.connect(_layout)


func _ready() -> void:
	_layout()


func _draw() -> void:
	if size.x <= size.y:
		draw_rect(Rect2(Vector2.ZERO, size), TitleScreen.PAPER)
	else:
		Fit.margins(self, Rect2(Vector2.ZERO, size), Fit.title(size))


func _layout() -> void:
	var frame := Fit.title(size)
	_picture.size = frame.size
	_picture.position = frame.position
	queue_redraw()
	var portrait := size.x <= size.y
	var middle := frame.position + frame.size * Vector2(0.20, 0.62)
	if portrait:
		middle = Vector2(size.x / 2, (_picture.size.y + size.y) / 2)
	_caption.scale = Vector2.ONE * (1.8 if portrait else 1.0)
	_caption.position = middle - Vector2(0, 104) * _caption.scale


## Only load the Godot flower if the page can't animate it for us.
func show_caption() -> void:
	_caption.visible = not WebLoading.show_garden_cover(tr("Getting the garden ready…"), lines(), bool(Settings.get_value("reduced_motion")))
	if _caption.visible:
		_bloom.texture = load("res://assets/storybook/bloom.svg")


func lines() -> Array[String]:
	return _lines.duplicate()


func set_progress(fraction: float) -> void:
	progress = maxf(progress, clampf(fraction, 0.0, 1.0))
	_bloom.scale = Vector2.ONE * lerpf(0.62, 1.0, progress)
	line.text = line_for(progress)


func line_for(fraction: float) -> String:
	var i := mini(int(fraction * (_lines.size() - 1)), _lines.size() - 2)
	return _lines[_lines.size() - 1] if fraction >= 1.0 else _lines[i]
