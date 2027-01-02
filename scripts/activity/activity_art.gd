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
# Tight bounds in the 1254px originals. Keep the lip of a jug, the
# top of a plant and all four edges of a measuring block in their cells.
const TABLES := {
	"bean_patch": {
		"thirsty_bean": Rect2(10, 43, 284, 265), "standing_bean": Rect2(322, 13, 285, 297),
		"oak_sapling": Rect2(622, 4, 318, 308), "sunflower_stalk": Rect2(949, 0, 298, 314),
		"daisy_can": Rect2(1, 328, 342, 280), "water_drop": Rect2(374, 340, 210, 276),
		"unit_block": Rect2(652, 344, 259, 256), "clay_pot": Rect2(942, 344, 303, 265),
		"young_seedling": Rect2(27, 626, 261, 296), "golden_sun": Rect2(315, 623, 302, 299),
		"earth": Rect2(622, 687, 311, 186), "water_dish": Rect2(937, 664, 317, 224),
		"tied_sheaf": Rect2(8, 923, 294, 330), "bean_heart": Rect2(321, 931, 272, 316),
		"trowel": Rect2(601, 922, 317, 330), "garden_gloves": Rect2(928, 919, 318, 328),
	},
	"pantry_tools": {
		"blue_pitcher": Rect2(14, 32, 292, 291), "milk_pitcher": Rect2(325, 43, 294, 279),
		"tin_pail": Rect2(634, 35, 282, 288), "seed_jug": Rect2(944, 34, 306, 291),
		"honey_pot": Rect2(10, 359, 313, 278), "milk_churn": Rect2(332, 331, 268, 308),
		"porridge": Rect2(607, 362, 325, 271), "candle_pot": Rect2(934, 372, 320, 252),
		"plum_basket": Rect2(0, 650, 318, 299), "cargo": Rect2(320, 640, 290, 307),
		"scale_weight": Rect2(648, 665, 223, 282), "flour_scoop_art": Rect2(898, 697, 356, 235),
		"oat_scoop": Rect2(0, 989, 313, 203), "wheat_scoop": Rect2(316, 987, 308, 202),
		"sugar_scoop": Rect2(626, 985, 311, 208), "wax_scoop": Rect2(939, 982, 315, 214),
	}
}
const FRIENDS := {
	"farm_friends": {
		"calf_honey": Rect2(6, 30, 310, 275), "calf_freckles": Rect2(318, 15, 306, 289),
		"calf_cocoa": Rect2(634, 19, 302, 284), "lamb_friend": Rect2(938, 40, 312, 264),
		"pen_lamb": Rect2(8, 320, 304, 302), "swallow_friend": Rect2(325, 321, 292, 288),
		"woven_nest": Rect2(627, 369, 311, 209), "hay_bale": Rect2(951, 366, 295, 204),
		"happy_hen": Rect2(14, 629, 271, 297), "minnow_friend": Rect2(315, 689, 308, 159),
		"swallow_perch": Rect2(628, 646, 296, 263), "chick_friend": Rect2(977, 634, 226, 291),
		"red_pippin": Rect2(32, 955, 262, 281), "cornflowers": Rect2(328, 940, 287, 296),
		"speckled_egg": Rect2(671, 963, 218, 273), "daisies": Rect2(943, 953, 303, 285),
	},
	"little_builders": {
		"hedge_wait": Rect2(22, 11, 251, 295), "hedge_step": Rect2(338, 13, 262, 292),
		"hedge_smile": Rect2(659, 7, 237, 299), "nest_flight": Rect2(940, 9, 304, 274),
		"golden_bee": Rect2(17, 328, 271, 273), "nest_bluebird": Rect2(318, 331, 296, 283),
		"ginger_nap": Rect2(628, 355, 339, 240), "lantern_glow": Rect2(989, 318, 212, 294),
		"fern_rock": Rect2(1, 631, 313, 282), "lupins": Rect2(329, 623, 279, 288),
		"copper_leaf": Rect2(644, 634, 281, 274), "bluebells": Rect2(946, 637, 305, 275),
		"joiner_mallet": Rect2(8, 941, 277, 305), "geranium": Rect2(319, 938, 297, 310),
		"wild_vase": Rect2(639, 939, 291, 309), "little_rosette": Rect2(976, 942, 239, 304),
	},
}
const FESTIVAL := {
	"ribbon_friends": {
		"bunny_wait": Rect2(25, 109, 391, 288), "bunny_leap": Rect2(420, 45, 414, 331),
		"bunny_home": Rect2(904, 1, 323, 415), "flag_red": Rect2(6, 419, 402, 401),
		"flag_blue": Rect2(427, 419, 402, 401), "flag_yellow": Rect2(841, 419, 404, 401),
		"flag_green": Rect2(8, 836, 402, 410), "striped_sail": Rect2(411, 836, 421, 410),
		"butterfly_rest": Rect2(852, 836, 401, 410),
	}
}
const VIEWS := ["stepping_pool", "garden_gate", "lantern_square", "home_port"]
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
	for group: Dictionary in [TABLES, FRIENDS, FESTIVAL]:
		for sheet: String in group:
			if not group[sheet].has(kind):
				continue
			crop = Book.cell(sheet, 0, 1, 1)
			var px := crop.atlas.get_width() / 1254.0
			var region: Rect2 = group[sheet][kind]
			crop.region = Rect2(region.position * px, region.size * px)
			_pictures[kind] = crop
			return crop
	if kind in VIEWS:
		crop = Book.cell("festival_views", VIEWS.find(kind), 2, 2)
		crop.region = crop.region.grow(-2)
	elif kind in SCENES or kind in ["wood_table", "soil_bed"]:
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
