extends RefCounted
## Art uses normalized coordinates so painted controls and their hit areas
## stay together on wider screens.

## Reading a page's painting takes a browser 20 to 50 ms, and a child opens
## the backpack again and again. So a painting stays once it has been read:
## all of them together are 30 MB. Not the two of the title, the largest.
const SEEN_ONCE := ["welcome", "noel"]
## What nearly every visit opens. Main reads it while the loading picture is up.
const EVERYDAY := ["pack", "flap", "book", "letter", "desk", "meadow", "paper", "miriam", "faces", "keepsakes", "village", "play",
	"moments", "memory2", "worktops", "parables"]

static var _kept := {}


static func art(piece: String) -> Texture2D:
	if _kept.has(piece):
		return _kept[piece]
	var painting := load("res://assets/storybook/%s.webp" % piece) as Texture2D
	if not piece in SEEN_ONCE:
		_kept[piece] = painting
	return painting


static func is_read(piece: String) -> bool:
	return _kept.has(piece)


static func read_ahead() -> void:
	for piece: String in EVERYDAY:
		art(piece)


## One shared sheet per set.
static func cell(sheet: String, index: int, columns: int, rows: int) -> AtlasTexture:
	var crop := AtlasTexture.new()
	crop.atlas = art(sheet)
	var tile := crop.atlas.get_size() / Vector2(columns, rows)
	crop.region = Rect2(Vector2(index % columns, index / columns) * tile, tile)
	crop.filter_clip = true
	return crop


const FACES := ["tobias", "ruth", "amos", "greta", "elias", "mara", "finn", "hannah", "silas"]


static func portrait(speaker: String) -> Texture2D:
	if speaker == "miriam":
		return art("miriam")
	var index := FACES.find(speaker)
	return cell("faces", index, 3, 3) if index >= 0 else null


static func place(parent: Control, node: Control, x: float, y: float, w: float, h: float) -> void:
	parent.add_child(node)
	node.anchor_left = x
	node.anchor_top = y
	node.anchor_right = x + w
	node.anchor_bottom = y + h
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0


static func hit(label: String) -> Button:
	var b := Button.new()
	b.tooltip_text = label
	b.custom_minimum_size = Vector2(72, 72)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT
		box.set_corner_radius_all(32)
		if state == "hover" or state == "pressed":
			box.bg_color = Color(1, 0.88, 0.45, 0.24 if state == "pressed" else 0.1)
		if state == "focus":
			box.set_border_width_all(4)
			box.border_color = Color("ffcc60")
		b.add_theme_stylebox_override(state, box)
	return b


static func caption(parent: Control, words: String, points: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.add_theme_color_override("font_color", Color("402418"))
	label.add_theme_font_size_override("font_size", points)
	parent.add_child(label)
	return label


## These opaque full-screen paintings need no camera snapshot. Restore the
## viewport synchronously when switching from the bag to another activity.
class Board:
	extends TextureRect
	const Fit := preload("res://scripts/ui/painting_fit.gd")
	var _card: Control
	var _holding := false

	func _init() -> void:
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		visibility_changed.connect(_sync)

	## Unlike a scenic backdrop, a page has information right to the edges.
	## Resize the whole page, never the image independently of its controls.
	func mount(parent: Control, card: Control = null) -> void:
		_card = card
		parent.add_child(self)
		parent.resized.connect(_fit)
		if _card:
			_card.resized.connect(_fit)
		_fit()

	func _fit() -> void:
		var view := get_parent_control().size
		var frame := Fit.page(view, _card.size.y / 0.90 if _card else 0.0)
		position = frame.position
		size = frame.size
		queue_redraw()

	func _draw() -> void:
		Fit.margins(self, Rect2(-position, get_parent_control().size), Rect2(Vector2.ZERO, size))

	func _ready() -> void:
		_sync()

	func _sync() -> void:
		if is_visible_in_tree() and texture != null:
			if not get_viewport().disable_3d:
				get_viewport().disable_3d = true
				_holding = true
		else:
			_release()

	func _exit_tree() -> void:
		_release()

	func _release() -> void:
		if _holding:
			get_viewport().disable_3d = false
			_holding = false
