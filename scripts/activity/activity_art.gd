extends RefCounted
## Small shared paintings for activity boards. A region is a view of the
## imported sheet, never another image or a texture per movable piece.
const Book := preload("res://scripts/ui/storybook.gd")
const SHEETS := {
	"wildlife": [
		"tadpole", "water_snail", "minnow", "duckling",
		"bee", "butterfly", "worm", "swallow",
		"crab", "shell", "salmon", "bird",
		"acorn", "pressed_daisy", "pressed_violet", "bean_pod",
	],
	"pantry": [
		"apple", "pear", "plum", "pumpkin",
		"carrot", "onion", "potato", "cabbage",
		"turnip", "cheese", "honey", "pie_slice",
		"loaf_round", "loaf_long", "pretzel", "cake",
	],
	"botany": [
		"leaf_oak", "leaf_maple", "leaf_round", "weed",
		"leaf_sage", "leaf_mint", "leaf_bay", "pressed_leaf",
		"flower_red", "flower_yellow", "flower_blue", "bean_seed",
		"sheaf", "hay", "grain", "chaff",
	],
	"supplies": [
		"nail", "screw", "hook", "rope",
		"plan", "ruler", "saw", "hammer",
		"paint", "cake_slice", "ribbon", "cloth",
		"grapes", "melon", "corn", "mushroom",
	],
	"waymarks": [
		"basket", "sack", "clay", "handled_basket",
		"card_seed", "card_sprout", "card_sapling", "card_blossom",
		"card_apples", "pebble", "plank", "anchor",
		"mountain", "castle", "bridge", "boat",
	],
}
const SCENES := ["pond", "meadow", "sky", "bean_leaf"]
# Keep the hand-painted edges of adjacent objects apart. Coordinates on
# the original 1254px sheets scale with the import cap, including on web.
const CUTS := {
	"wildlife": [0, 313, 624, 940, 1254],
	"pantry": [0, 313, 627, 936, 1254],
	"waymarks": [0, 316, 623, 936, 1254],
}
# Take out blank paper above the rims so the basket fits its drop slot.
const VESSELS := {
	"basket": Rect2(28, 116, 288, 165), "sack": Rect2(335, 76, 281, 219),
	"clay": Rect2(644, 71, 263, 234), "handled_basket": Rect2(936, 47, 286, 254),
}
static var _pictures := {}


static func picture(kind: String) -> AtlasTexture:
	if _pictures.has(kind):
		return _pictures[kind]
	var crop: AtlasTexture
	if kind in SCENES or kind in ["wood_table", "soil_bed"]:
		# Bleed the full-colour paintings just beyond the cropped edge.
		if kind in SCENES:
			crop = Book.cell("habitats", SCENES.find(kind), 2, 2)
		else:
			crop = Book.cell("worktops", int(kind == "soil_bed"), 1, 2)
		crop.region = crop.region.grow(-2)
	else:
		for sheet: String in SHEETS:
			var index: int = SHEETS[sheet].find(kind)
			if index < 0:
				continue
			crop = Book.cell(sheet, index, 4, 4)
			var scale := crop.atlas.get_width() / 1254.0
			if kind in VESSELS:
				var rect: Rect2 = VESSELS[kind]
				crop.region = Rect2(rect.position * scale, rect.size * scale)
			elif sheet in CUTS:
				var cuts: Array = CUTS[sheet]
				var col := index % 4
				crop.region.position.x = cuts[col] * scale
				crop.region.size.x = (cuts[col + 1] - cuts[col]) * scale
			break
	# The diagonal baguette has extra paper above and below. Keep it
	# unmistakably longer than a roll on the shallow baking tray.
	if kind == "loaf_long":
		crop.region = crop.region.grow_individual(0, -crop.region.size.y * .18, 0, -crop.region.size.y * .18)
	_pictures[kind] = crop
	return crop


## Fit the full silhouette inside its target. Only background paintings
## use cover, where we crop the centre of the source instead.
static func fit(source: Vector2, bounds: Rect2) -> Rect2:
	var factor := minf(bounds.size.x / source.x, bounds.size.y / source.y)
	var size := source * factor
	return Rect2(bounds.get_center() - size * 0.5, size)


static func paint(ci: CanvasItem, texture: Texture2D, bounds: Rect2, tint := Color.WHITE) -> void:
	ci.draw_texture_rect(texture, fit(texture.get_size(), bounds), false, tint)


static func cover(ci: CanvasItem, texture: Texture2D, bounds: Rect2) -> void:
	ci.draw_texture_rect_region(texture, bounds, fit(bounds.size, Rect2(Vector2.ZERO, texture.get_size())))
