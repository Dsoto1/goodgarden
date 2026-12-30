extends Button
## A picture, name and record are one touch target. The words stay live at
## large print. Wide and tall tiles use the same art at its natural aspect.

const Ink := preload("res://scripts/ui/academy/look.gd")
const DARK := Color("493016")
const GREEN := Color("125648")
const LIGHT := Color("fff5cc")


func place(parent: Control, key: String, area: Rect2, action: Callable, primary := false) -> void:
	name = key
	theme_type_variation = "PrimaryButton" if primary else "StoryButton"
	clip_text = true
	parent.add_child(self)
	position = area.position
	size = area.size
	pressed.connect(action)


func _put(node: Control, box: Rect2) -> void:
	node.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(node)
	node.position = box.position
	node.size = box.size


func _art(texture: Texture2D, rect: Rect2) -> void:
	if texture == null:
		return
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = texture
	_put(image, rect)


## Fit the words in their allotted space without growing the touch target.
func _words(value: String, rect: Rect2, normal: int, colour: Color, centre := false) -> void:
	var letter := Label.new()
	letter.text = value
	letter.clip_text = true
	letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.add_theme_color_override("font_color", colour)
	var font := UiStyle.font()
	var high := mini(roundi(normal * UiStyle.text_scale()), 66)
	var pt := 17
	while pt < high:
		var guess := (pt + high + 1) / 2
		if font.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 2, guess).y <= rect.size.y - 4:
			pt = guess
		else:
			high = guess - 1
	letter.add_theme_font_size_override("font_size", pt)
	_put(letter, rect)


func _go(x: float, y: float, colour: Color) -> void:
	draw.connect(func() -> void:
		draw_polyline(PackedVector2Array([Vector2(x - 6, y - 11), Vector2(x + 5, y), Vector2(x - 6, y + 11)]), colour, 5.0, true))


## Cover and topics. A gold stripe plus a distinct shape and live numbers
## keep the key readable even without colour. Bible stories have no meter.
func chapter(title: String, image: Texture2D, seen: Dictionary, heard := -1) -> void:
	var stack := size.y > size.x * .53
	var edge := minf(size.y - 38, size.x * .29)
	var left := edge + 33
	var right := size.x - 54
	var above := (size.y - 124) * .5
	if stack:
		edge = size.y - 165
		_art(image, Rect2((size.x - edge) / 2, 17, edge, edge))
		left = 32
		right = size.x - 32
		above = edge + 21
	else:
		_art(image, Rect2(20, (size.y - edge) / 2, edge, edge))
	_go(size.x - 32, size.y / 2, Color("985428"))
	var width := right - left
	_words(title, Rect2(left, above, width, 54), 42, GREEN, stack)
	if heard >= 0:
		var words := tr("Pick a story") if heard == 0 else tr("1 story heard") if heard == 1 else tr("%d stories heard") % heard
		_words(words, Rect2(left, above + 58, width, 46), 31, DARK, stack)
		set_meta(&"spoken", title + ". " + words)
		return
	var amount := tr("%d of %d explored") % [seen.met, seen.all]
	var total := maxf(1.0, seen.all)
	var meter := Ink.Bar.new(seen.met / total, seen.alone / total)
	meter.name = "Progress"
	_put(meter, Rect2(left, above + 59, width, 19))
	_words(amount, Rect2(left, above + 81, width, 39), 28, DARK, stack)
	set_meta(&"spoken", title + ". " + amount + ". " + tr("%d on my own") % seen.alone)


## Only animate changed fills on returning from play. The target owns
## the tween, so turning the page also stops it.
func fill_from(old: Vector2) -> void:
	var bar := get_node_or_null("Progress") as Ink.Bar
	if not bar:
		return
	var target := Vector2(bar.part, bar.strong)
	if target.is_equal_approx(old):
		return
	bar.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE).tween_method(_paint.bind(bar), old, target, .48)


func _paint(fill: Vector2, bar: Ink.Bar) -> void:
	bar.part = fill.x
	bar.strong = fill.y
	bar.queue_redraw()


## The child can go directly from this invitation to a real activity.
func invitation(title: String, image: Texture2D) -> void:
	var r := size.y - 33
	_art(image, Rect2(26, 16, r, r))
	var label := tr("Play")
	var space := size.x * .17
	_words(title, Rect2(r + 46, 12, size.x - r - space - 76, size.y - 24), 41, LIGHT)
	_words(label, Rect2(size.x - space - 33, 14, space, size.y - 28), 39, Color.WHITE, true)
	_go(size.x - 38, size.y / 2, LIGHT)
	set_meta(&"spoken", label + ". " + title)


func choice(title: String, image: Texture2D, note: String, mark := "", symbol := "") -> void:
	var edge := minf(size.x * .28, size.y - 42)
	var left := edge + 34
	var width := size.x - left - 47
	var pict := Rect2(19, (size.y - edge) * .5, edge, edge)
	if symbol.is_empty():
		_art(image, pict)
	else:
		_words(symbol, pict, 35, GREEN, true)
	_words(title, Rect2(left, 12, width, size.y - 67), 33, DARK)
	if not mark.is_empty():
		_art(Icon.stamp(mark), Rect2(left, size.y - 57, 37, 37))
		left += 44
		width -= 44
	_words(note, Rect2(left, size.y - 61, width, 43), 28, GREEN)
	_go(size.x - 29, size.y / 2, Color("985428"))
	set_meta(&"spoken", title + ". " + note)
