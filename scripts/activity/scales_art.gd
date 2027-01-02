extends Node2D
## Enamel, maple and brass. The beam and each hanging pan keep their
## own drawing commands. A swing only moves these three parts.
const Paint := preload("res://scripts/activity/activity_art.gd")
const Paper := preload("res://scripts/activity/literacy_art.gd")
# The market and feast both use Tobias's brass weight and scoops of flour.
const DEFAULT := ["scale_weight", "flour_scoop_art"]
const GOODS := {
	"farm_jam_sugar": ["plum_basket", "sugar_scoop"],
	"winter_porridge": ["porridge", "oat_scoop"],
	"abbey_candles": ["candle_pot", "wax_scoop"],
	"lake_fish_cakes": ["salmon", "flour_scoop_art"],
	"coast_weigh": ["cargo", "wheat_scoop"],
	"harvest_flour": ["loaf_round", "flour_scoop_art"],
	"mill_flour": ["pebble", "flour_scoop_art"],
}
const INK := Color("542813")
const DARK := Color("163f3a")
const TEAL := Color("126958")
const GOLD := Color("f6b338")
const LIGHT := Color("fff5c0")
const IVORY := Color("fff6db")

var beam := Node2D.new()
var left := Node2D.new()
var right := Node2D.new()
var subject: String
var scoop: String


func build(pivot: Vector2, arm: float, hang: float, supply: Vector2,
		weight: int, config: Dictionary, id: String) -> void:
	var what := str(config.get("weight_label", "the weight"))
	var ingredient := str(config.get("supply_label", "flour"))
	var pair: Array = GOODS.get(id, DEFAULT)
	subject = pair[0]
	scoop = pair[1]
	draw.connect(_stand.bind(pivot, supply, tr(ingredient)))
	beam.position = pivot
	beam.draw.connect(_beam.bind(arm))
	add_child(beam)
	for dish: Node2D in [left, right]:
		dish.draw.connect(_pan.bind(dish, hang))
		add_child(dish)
	left.draw.connect(_weight.bind(tr(what), weight))


func _stud(on: Node2D, c: Vector2, r: float) -> void:
	on.draw_circle(c, r, INK, true, -1, true)
	on.draw_circle(c, r * .78, GOLD, true, -1, true)
	on.draw_circle(c - Vector2.ONE * r * .29, r * .29, LIGHT, true, -1, true)


func _brass(on: Node2D, box: Rect2) -> void:
	Paper.panel(on, box, 8, Color("bd6522"), INK, 3)
	Paper.panel(on, box.grow_individual(-1, -1, -1, -4), 5, GOLD, Color("dc8b27"))
	on.draw_line(box.position + Vector2(6, 3), Vector2(box.end.x - 7, box.position.y + 3), LIGHT, 2.5, true)


func _stand(pivot: Vector2, supply: Vector2, label: String) -> void:
	# The brass needle meets the point on the dial at equal weight.
	draw_set_transform(pivot)
	Paper._oval(self, Vector2(3, 365), Vector2(97, 12), Color("4d24154a"))
	Paper.panel(self, Rect2(-23, -53, 46, 393), 22, TEAL, INK, 4)
	Paper.panel(self, Rect2(-15, 102, 30, 208), 13, DARK, Color("eab955"), 2)
	draw_line(Vector2(-8, 114), Vector2(-8, 296), Color("338470"), 4)
	for box: Rect2 in [Rect2(-33, -36, 66, 15), Rect2(-32, 95, 64, 16), Rect2(-32, 302, 64, 17), Rect2(-55, 318, 110, 20)]:
		_brass(self, box)
	Paper.panel(self, Rect2(-92, 337, 184, 30), 12, Color("884022"), INK, 4)
	_brass(self, Rect2(-83, 334, 166, 16))
	Paper.panel(self, Rect2(-40, 24, 80, 69), 16, IVORY, INK, 3)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 89), Vector2(10, 89), Vector2(0, 76)]), TEAL)
	for side: float in [-1., 1.]:
		for i in range(1, 4):
			draw_line(Vector2(side * i * 10, 80), Vector2(side * i * 10, 87), INK, 2)
	_stud(self, Vector2(0, -50), 15)
	Paint.paint(self, Paint.picture("pressed_daisy"), Rect2(-31, 180, 62, 62))
	draw_set_transform(supply)
	BoardArt.wood_box(self, Rect2(-210, -67, 420, 134))
	Paper.panel(self, Rect2(-198, -58, 396, 116), 12, Color("ffebbc"), INK, 2)
	Paper.panel(self, Rect2(-101, 56, 202, 39), 14, DARK, GOLD, 3)
	draw_string(UiStyle.font(), Vector2(-81, 84), label, HORIZONTAL_ALIGNMENT_CENTER, 162, 29, IVORY)
	for side: float in [-1., 1.]:
		_stud(self, Vector2(side * 86, 75), 6)
	draw_set_transform(Vector2.ZERO)


func _beam(arm: float) -> void:
	_brass(beam, Rect2(-arm, -13, arm * 2, 26))
	Paper.panel(beam, Rect2(-arm, -6, arm * 2, 12), 6, TEAL, INK, 2)
	for side: float in [-1., 1.]:
		_stud(beam, Vector2(side * arm, 0), 17)
	beam.draw_colored_polygon(PackedVector2Array([Vector2(-7, 12), Vector2(0, 76), Vector2(7, 12)]), INK)
	beam.draw_line(Vector2(0, 21), Vector2(0, 56), Color("ce452c"), 5, true)
	_stud(beam, Vector2.ZERO, 30)
	beam.draw_circle(Vector2.ZERO, 18, DARK, true, -1, true)
	_stud(beam, Vector2.ZERO, 12)


func _pan(on: Node2D, hang: float) -> void:
	var hook := Vector2.UP * (hang - 15)
	for side: float in [-1., 1.]:
		var rim := Vector2(side * 95, 0)
		on.draw_line(hook, rim, INK, 6, true)
		on.draw_line(hook, rim, GOLD, 2.5, true)
		for i in range(1, 5):
			_stud(on, hook.lerp(rim, i / 5.), 5)
	# Deep rolled lip, wide enough for four scoops in the tallest stacks.
	Paper._oval(on, Vector2(0, 1), Vector2(111, 28), INK)
	Paper._oval(on, Vector2(0, 1), Vector2(107, 25), Color("c57422"))
	Paper._oval(on, Vector2(0, -4), Vector2(108, 24), Color("f5b63d"))
	Paper._oval(on, Vector2(0, -8), Vector2(111, 19), LIGHT)
	Paper._oval(on, Vector2(0, -8), Vector2(105, 15), Color("a9561f"))
	Paper._oval(on, Vector2(0, -5), Vector2(100, 11), Color("da8836"))
	for side: float in [-1., 1.]:
		_stud(on, Vector2(side * 95, -4), 8)


func _weight(label: String, count: int) -> void:
	var goods := Paint.picture(subject)
	var face := Paint.fit(goods.get_size(), Rect2(-82, -135, 164, 135))
	# Align the shared pictures by their visible base, allowing for transparent margins.
	var padding: float = {"salmon": .31, "loaf_round": .13, "pebble": .22}.get(subject, .04)
	face.position.y = -face.size.y * (1. - padding) - 3
	left.draw_texture_rect(goods, face, false)
	# A tag hangs below the goods so even fifteen dots leave the picture clear.
	var rows := ceili(count / 5.)
	var tag := Rect2(-128, 43, 256, 56 + rows * 26)
	Paper.bevel(left, tag, Color("b76c2c"), 5, 14, 3)
	for side: float in [-1., 1.]:
		var at := Vector2(side * 110, 58)
		left.draw_line(Vector2(side * 69, 14), at, INK, 6, true)
		left.draw_line(Vector2(side * 69, 14), at, GOLD, 3, true)
		_stud(left, at, 7)
	left.draw_string(UiStyle.font(), Vector2(-107, 77), label, HORIZONTAL_ALIGNMENT_CENTER, 214, 26, INK)
	for i in count:
		var row := i / 5
		var across := mini(5, count - row * 5)
		var at := Vector2((i % 5 - (across - 1) * .5) * 32, 99 + row * 26)
		left.draw_circle(at, 10, DARK, true, -1, true)
		left.draw_circle(at - Vector2(0, 1), 8, TEAL, true, -1, true)
		left.draw_circle(at - Vector2(3, 4), 2.5, Color("77bd97"), true, -1, true)
