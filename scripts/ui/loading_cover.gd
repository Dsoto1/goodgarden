class_name LoadingCover
extends Control
## The picture shown while a garden opens: the title valley, a soft card and
## a seedling that grows as the world is built, with a friendly line that
## changes as it goes. Building the world holds the main thread, so the
## seedling only moves when `set_progress` is called (Main redraws it then
## on desktop and Android) and in the few frames before and after.

## One line per stretch of the build, in order. The last shows while the
## first view of the garden warms up.
const LINES := [
	"Waking the hens…",
	"Watering the beans…",
	"Shaking out the picnic blanket…",
	"Opening the cottage door…",
]
const INK := Color("254e40")
const CARD := Color(1.0, 0.973, 0.886, 0.92)

var progress := 0.0
var line: Label
var _sprout: Sprout
var _lines: Array[String] = []


func _init() -> void:
	name = "Loading"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l: String in LINES:
		_lines.append(tr(l))
	# The valley's sky colour, in case the picture is slow to appear.
	var sky := ColorRect.new()
	sky.color = Color("d7e9df")
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	var valley := TextureRect.new()
	valley.name = "Valley"
	# Loaded here, not preloaded: see TitleScreen._ready.
	valley.texture = load("res://assets/title_valley.svg")
	valley.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	valley.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	valley.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valley.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(valley)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = CARD
	box.set_corner_radius_all(32)
	box.content_margin_left = 48
	box.content_margin_right = 48
	box.content_margin_top = 26
	box.content_margin_bottom = 30
	box.shadow_color = Color(0.15, 0.25, 0.2, 0.18)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 6)
	card.add_theme_stylebox_override("panel", box)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(card)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	_sprout = Sprout.new()
	_sprout.custom_minimum_size = Vector2(150, 150)
	_sprout.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_sprout)
	var title := Label.new()
	title.text = tr("Getting the garden ready…")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", INK)
	col.add_child(title)
	line = Label.new()
	line.name = "Line"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 28)
	line.add_theme_color_override("font_color", INK.lightened(0.25))
	col.add_child(line)
	set_progress(0.0)


func lines() -> Array[String]:
	return _lines.duplicate()


## `fraction` of the build done, 0 to 1. Never goes backwards.
func set_progress(fraction: float) -> void:
	progress = maxf(progress, clampf(fraction, 0.0, 1.0))
	_sprout.grow = 0.25 + 0.75 * progress
	_sprout.queue_redraw()
	line.text = line_for(progress)


## The friendly line for this much of the build.
func line_for(fraction: float) -> String:
	var i := mini(int(fraction * (_lines.size() - 1)), _lines.size() - 2)
	return _lines[_lines.size() - 1] if fraction >= 1.0 else _lines[i]


func _process(delta: float) -> void:
	if not Settings.get_value("reduced_motion"):
		_sprout.sway += delta
		_sprout.queue_redraw()


## A seedling in a mound of soil, drawn: a stem, two leaves and, once grown,
## a little bud. `grow` runs from a sprout (0.25) to full (1.0).
class Sprout:
	extends Control

	const SOIL := Color("9a6b45")
	const SOIL_TOP := Color("b9845a")
	const STEM := Color("4f7a3a")
	const LEAF := Color("76a45a")
	const LEAF_LIGHT := Color("a5c662")
	const BUD := Color("e36c43")

	var grow := 0.25
	var sway := 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var base := Vector2(w * 0.5, h * 0.86)
		var tilt := sin(sway * 1.6) * 0.06
		var top := base + Vector2(sin(tilt) * h * 0.62 * grow, -h * 0.62 * grow)
		var mid := base.lerp(top, 0.5) + Vector2(w * 0.03, 0)
		draw_polyline(PackedVector2Array([base, mid, top]), STEM, maxf(4.0, w * 0.04), true)
		var leaf := clampf((grow - 0.25) / 0.45, 0.0, 1.0)
		_leaf(base.lerp(top, 0.55), -1.0, w * 0.26 * (0.35 + 0.65 * leaf), tilt, LEAF)
		_leaf(base.lerp(top, 0.72), 1.0, w * 0.22 * leaf, tilt, LEAF_LIGHT)
		if grow > 0.9:
			draw_circle(top, w * 0.06 * (grow - 0.9) / 0.1 + 1.0, BUD)
		draw_colored_polygon(_mound(base, w * 0.42, h * 0.12), SOIL)
		draw_colored_polygon(_mound(base + Vector2(0, -2), w * 0.3, h * 0.06), SOIL_TOP)

	func _leaf(at: Vector2, side: float, length: float, tilt: float, colour: Color) -> void:
		if length < 2.0:
			return
		var dir := Vector2(side, -0.55).normalized().rotated(tilt * 2.0)
		var tip := at + dir * length
		var bulge := dir.orthogonal() * length * 0.32
		var pts := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			pts.append(at.lerp(tip, t) + bulge * sin(t * PI))
		for i in range(7, 0, -1):
			var t := i / 8.0
			pts.append(at.lerp(tip, t) - bulge * 0.35 * sin(t * PI))
		draw_colored_polygon(pts, colour)

	func _mound(center: Vector2, half: float, rise: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			pts.append(center + Vector2((t * 2.0 - 1.0) * half, -sin(t * PI) * rise))
		return pts
