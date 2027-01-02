extends RefCounted
## The design plate is 768 × 560. Print it once offline at 125%, then
## use regions of a single sheet. Clock numbers and hands remain live.
const Book := preload("res://scripts/ui/storybook.gd")


static func print_at(ci: CanvasItem, region: Rect2, where: Vector2) -> void:
	var sheet := Book.art("dials")
	var pixel := sheet.get_width() / 768.
	ci.draw_texture_rect_region(sheet, Rect2(where, region.size), Rect2(region.position * pixel, region.size * pixel))
