extends RefCounted
## All full-page paintings share this shape. Fit the actual page so its
## anchored controls (pockets, labels, page corners) travel with the paint.
const ASPECT := 16.0 / 9.0
static var _endpaper: Texture2D


static func page(view: Vector2, paper_height := 0.0) -> Rect2:
	# A taller card can use more paper. Crop only the desk at the sides.
	var height := minf(view.y, maxf(view.x / ASPECT, paper_height))
	var size := Vector2(height * ASPECT, height)
	return Rect2((view - size) * 0.5, size)


static func title(view: Vector2) -> Rect2:
	if view.x <= view.y:
		return Rect2(0, 0, view.x, view.x / ASPECT)
	return page(view)


## Trim a source region symmetrically, without sampling a neighbouring tile.
static func crop(source: Rect2, target: Vector2) -> Rect2:
	var region := target * minf(source.size.x / target.x, source.size.y / target.y)
	return Rect2(source.get_center() - region * 0.5, region)


## Two narrow strips at most, only drawn when the page leaves space.
static func margins(canvas: Control, view: Rect2, picture: Rect2) -> void:
	var axis := Vector2.AXIS_X if picture.position.x > view.position.x else Vector2.AXIS_Y
	var gap := picture.position[axis] - view.position[axis]
	if gap < 0.5:
		return
	# A fresh checkout compiles scripts before importing SVGs. Only load the
	# binding when the first page actually needs a margin.
	if not _endpaper:
		_endpaper = load("res://assets/storybook/endpaper.svg")
	var strip := view
	strip.size[axis] = gap
	for side in 2:
		if side == 1:
			strip.position[axis] = picture.end[axis]
		canvas.draw_texture_rect(_endpaper, strip, true)
		if gap >= 18.0:
			var line := strip
			line.position[axis] += gap - 9 if side == 0 else 7
			line.size[axis] = 2
			canvas.draw_rect(line, Color("c6a461"))
