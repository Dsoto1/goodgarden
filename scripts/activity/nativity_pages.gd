extends Control
## Painted spreads share the telling's page turns. Only the current spread
## and the previous one during a dissolve need to be on screen.

const Story := preload("res://scripts/ui/storybook.gd")
const VIEWS := {
	"road": ["bethlehem", 0], "manger": ["bethlehem", 1],
	"host": ["bethlehem", 2], "praise": ["bethlehem", 3],
	"watch": ["shepherds", 0], "angel": ["shepherds", 1],
	"visit": ["shepherds", 2], "heart": ["shepherds", 3],
}
var scene := ""
var _old: TextureRect
var _page: TextureRect
var _turn: Tween
var _lights := Lights.new()


func _init() -> void:
	size = ActivityStep.BOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_old = _layer()
	_page = _layer()
	add_child(_lights)
	hide()


func _layer() -> TextureRect:
	var layer := TextureRect.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.size = size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func present(key: String, still: bool) -> void:
	if not VIEWS.has(key):
		hide()
		return
	if scene == key and visible:
		return
	if _turn:
		_turn.kill()
	var view: Array = VIEWS[key]
	var art := Story.cell(view[0], view[1], 2, 2)
	art.region = art.region.grow(-3.0)
	_old.texture = _page.texture if visible and not still else null
	_page.texture = art
	_page.modulate.a = 1.0
	if _old.texture:
		_page.modulate.a = 0.0
		_turn = create_tween()
		_turn.tween_property(_page, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
		_turn.tween_callback(func() -> void: _old.texture = null)
	scene = key
	_lights.paint(key, still)
	show()


class Lights extends Node2D:
	var _age := 0.0
	var _points := PackedVector2Array()
	var _moving := false

	func paint(key: String, still: bool) -> void:
		_age = 0
		_points.clear()
		_moving = not still
		var count := 34 if key == "host" else 12
		for i in count:
			var point := Vector2(52 + (i * 217) % 889, 32 + (i * 83) % 140)
			match key:
				"host":
					point.y = 235 + (i * 71) % 178
					if point.x < 245 or point.x > 725:
						point.y -= 195
				"angel":
					point = Vector2(34 + (i * 139) % 420, 300 + (i * 37) % 132)
				"watch":
					point.x = 450 + (i * 101) % 440
					point.y *= 0.57
				"road":
					point.x = 568 + (i * 117) % 390
					point.y *= 0.51
				_:
					continue
			_points.append(point)
		set_process(_moving and not _points.is_empty())
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or GameState.mode() == GameState.Mode.MENU:
			return
		var frame := int(_age * 16)
		_age += delta
		if frame != int(_age * 16):
			queue_redraw()

	func _draw() -> void:
		var ink := Color("e9ba68")
		draw_rect(Rect2(2, 2, 996, 556), ink, false, 4)
		draw_rect(Rect2(10, 10, 980, 540), Color(ink, 0.72), false, 1.5)
		for x: float in [10.0, 990.0]:
			for y: float in [10.0, 550.0]:
				_star(Vector2(x, y), 13, ink)
		for i in _points.size():
			var wave := 0.5 + 0.5 * sin(i * 2.7 + _age * (1.1 + 0.22 * (i % 5)))
			var strength := wave * smoothstep(0.2, 1.4, _age) if _moving else wave
			var at := _points[i] + Vector2.UP * (6.0 * sin(i + _age) if _moving else 0.0)
			_star(at, 2 + 7 * strength, Color(1, 0.94, 0.70, 0.18 + 0.8 * strength))

	func _star(at: Vector2, r: float, tint: Color) -> void:
		var points := PackedVector2Array()
		for i in 8:
			points.append(at + Vector2.from_angle(i * PI / 4) * (r if i % 2 == 0 else r * 0.28))
		draw_colored_polygon(points, tint)
