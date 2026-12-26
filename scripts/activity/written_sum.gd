extends RefCounted
## A sum on a slip of paper with empty places for the answer, and the box of
## number tiles below. It comes after the work with the hands: the child has
## just filled four baskets with six, and now writes how many that is.
## ActivityStep.ask_sum() opens one on any board.

const Tiles := preload("res://scripts/activity/number_tiles.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")

var tiles: Tiles
var paper := Rect2()
var help := "" # said when the answer isn't right yet, and by "Show me"
var missed := false
var _words: Array = [] # [left edge, text]
var _print := 46
var _answer := 0


## `parts`: what stands on the paper, in order. A String is printed, a number
## is an answer the child writes. ["22 ÷ 5 =", 4, "left over", 2]
func lay(step: ActivityStep, parts: Array, on: Rect2, box: Rect2) -> void:
	paper = on
	while _print > 22 and _wide(parts) > paper.size.x - 30.0:
		_print -= 1
	var x := paper.get_center().x - _wide(parts) / 2.0
	var spots: Array[Vector2] = []
	var written := ""
	for part: Variant in parts:
		if part is String:
			_words.append([x, part])
		else:
			written += str(int(part))
			for i in str(int(part)).length():
				spots.append(Vector2(x + i * (Tiles.TILE.x + Tiles.GAP), paper.get_center().y))
		x += _width(part) + 16.0
	_answer = int(written)
	tiles = Tiles.new()
	tiles.lay_at(step, spots, box)


func _width(part: Variant) -> float:
	return UiStyle.font().get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, _print).x if part is String else Tiles.width(str(int(part)).length())


func _wide(parts: Array) -> float:
	return parts.reduce(func(sum: float, part: Variant) -> float: return sum + _width(part) + 16.0, -16.0)


func right(written: int) -> bool:
	return written == _answer


func draw(on: ActivityStep) -> void:
	LiteracyArt.panel(on, paper, 8, Color("fbf3dc"), Color("cdb68a"), 2.0)
	for word: Array in _words:
		on.draw_string(UiStyle.font(), Vector2(word[0], paper.get_center().y + _print * .34), word[1], HORIZONTAL_ALIGNMENT_LEFT, -1, _print, Color("3f2a1c"))
	tiles.draw(on)
