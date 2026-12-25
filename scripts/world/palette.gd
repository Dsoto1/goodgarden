class_name Palette
extends RefCounted
## The shared storybook palette. Every procedural mesh uses one of these few
## materials (created once and shared), drawn with the storybook shader so it
## matches imported art.

const COLORS := {
	"grass": Color("8fb867"),
	"grass_dark": Color("6f9a52"),
	"path": Color("c9a97c"),
	"cobble": Color("c2b8a6"),
	"soil": Color("7a5236"),
	"soil_dark": Color("5c3d28"),
	"way_pine": Color("205347"),
	"way_blue": Color("244567"),
	"way_plum": Color("603c62"),
	"way_honey": Color("814321"),
	"way_russet": Color("843a32"),
	"way_slate": Color("394657"),
	"wood": Color("a8774f"),
	"wood_dark": Color("7b5338"),
	"wood_light": Color("d1a878"),
	"plaster": Color("f2e6cf"),
	"plaster_warm": Color("f0d9b5"),
	"stone": Color("b7aea0"),
	"stone_dark": Color("8d857a"),
	"roof_red": Color("b8584a"),
	"roof_blue": Color("5f7da0"),
	"roof_thatch": Color("c9a25a"),
	"roof_slate": Color("6c6a7a"),
	"leaf": Color("5e9a4e"),
	"leaf_light": Color("86b85a"),
	"leaf_autumn": Color("c9a24a"),
	"pine": Color("3f7a52"),
	"trunk": Color("7a5a3e"),
	"water": Color("6fa8c7"),
	"enamel": Color("5d999f"),
	"enamel_dark": Color("27596c"),
	"glass": Color("f7e7a8"),
	"glass_blue": Color("8fb2e8"),
	"glass_red": Color("e89a8f"),
	"glass_gold": Color("f2cf6e"),
	"smoke": Color("eef0f2"),
	"awning_red": Color("c8483c"),
	"awning_blue": Color("3f6fb0"),
	"awning_green": Color("4f8f4a"),
	"lantern": Color("ffd88a"),
	"cloth_blue": Color("6d8fc0"),
	"cloth_red": Color("c96f5a"),
	"cloth_green": Color("7aa36a"),
	"cloth_cream": Color("efe3c6"),
	"cloth_gold": Color("d9a944"),
	"cloth_purple": Color("8c6fa8"),
	"skin_1": Color("e3b08a"),
	"skin_2": Color("c99a72"),
	"skin_3": Color("8d5f42"),
	"skin_4": Color("d9a07a"),
	"skin_peach": Color("f3c9a4"),
	"skin_umber": Color("ac7550"),
	"skin_deep": Color("654031"),
	"cheek": Color("f0a79a"),
	"lips": Color("b8574f"),
	"eye_white": Color("fbf8f2"),
	"iris_brown": Color("5a3a22"),
	"iris_blue": Color("4b78b4"),
	"iris_green": Color("4f8a4a"),
	"iris_hazel": Color("97732f"),
	"iris_grey": Color("627781"),
	"hair_red": Color("b5582e"),
	"ginger_fur": Color("ef963e"),
	"hair_black": Color("2a201c"),
	"monk_brown": Color("6e4b33"),
	"shoe": Color("4a3326"),
	"cloth_brown": Color("8a6244"),
	"cloth_tan": Color("c9a77c"),
	"bread": Color("c98a3e"),
	"dough": Color("f1e2c4"),
	"flour": Color("f7f2e8"),
	"leather": Color("6b4730"),
	"hair_brown": Color("6b4430"),
	"hair_dark": Color("3a2a22"),
	"hair_grey": Color("c9c3bb"),
	"fur_grey": Color("8d857a"),
	"hair_blond": Color("d9b56a"),
	"hair_dirty_blond": Color("a67a44"),
	"white": Color("f5f2ea"),
	"dark": Color("3b3430"),
	"gold": Color("e0b64c"),
	"flower_pink": Color("e88fa6"),
	"flower_yellow": Color("f1cf55"),
	"flower_white": Color("f6f1e4"),
	"flower_blue": Color("8fa8e0"),
	"sprout": Color("8ccf5a"),
	"bean_flower": Color("f4f0f8"),
	"felt_blue": Color("41577f"),
	"bird_blue": Color("5f9fe0"),
	"bird_wing": Color("3f78c6"),
	"bird_tip": Color("b5daf8"),
	"bird_breast": Color("f0a06a"),
	"bird_belly": Color("fbf1dc"),
	"distant": Color("a9b6c8"),
	"distant_dark": Color("8e9bb0"),
}

## Painted surface pattern per palette colour (see shaders/patterns.gdshaderinc).
const PATTERNS := {
	"wood": 1, "wood_dark": 1, "wood_light": 1, "trunk": 1,
	"stone": 2, "stone_dark": 2,
	"roof_red": 3, "roof_blue": 3, "roof_slate": 3,
	"roof_thatch": 4,
	"plaster": 5, "plaster_warm": 5,
	"path": 6,
	"cobble": 9,
	"awning_red": 10, "awning_blue": 10, "awning_green": 10,
	"soil": 7, "soil_dark": 7,
	"cloth_brown": 8, "cloth_tan": 8,
	"cloth_cream": 8, "cloth_blue": 8, "cloth_red": 8, "cloth_green": 8, "cloth_gold": 8, "cloth_purple": 8, "felt_blue": 8,
}

const WindowLight := preload("res://scripts/world/window_light.gd")

static var _materials := {}


static func color(name: String) -> Color:
	return COLORS.get(name, Color.MAGENTA)


## Shared material for a palette colour. Most use the storybook shader; a few
## need special handling (glowing windows, the unlit walking marker, distant haze).
static func mat(name: String) -> Material:
	if _materials.has(name):
		return _materials[name]
	var m: Material
	if "@" in name:
		# A window with a moment of its own in the evening, "glass@3" of 0 to 8.
		# It travels in the colour's alpha, so all windows still share one draw.
		var pane := name.split("@")
		m = Style.flat(Color(color(pane[0]), 1.0 - 0.5 * int(pane[1]) / WindowLight.TURNS), {"window_pane": true})
		_materials[name] = m
		return m
	match name:
		"water":
			m = Style.material("water")
		"glass", "glass_blue", "glass_red", "glass_gold":
			m = Style.flat(color(name), {"window_pane": true})
		"lantern":
			m = Style.flat(color(name), {"emission_color": color(name) * 0.45})
		"distant", "distant_dark":
			var d := StandardMaterial3D.new()
			d.albedo_color = color(name)
			d.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m = d
		"skin_1", "skin_2", "skin_3", "skin_4", "skin_peach", "skin_umber", "skin_deep":
			# Skin: light wraps softly around the form, like a painted face.
			m = Style.flat(color(name), {"wrap": 0.4, "rim_strength": 0.08})
		"eye_white", "lips", "cheek":
			m = Style.flat(color(name), {"wrap": 0.8})
		"leaf", "leaf_light", "leaf_autumn", "pine", "sprout", "grass_dark":
			# Soft materials let light wrap around, like foliage.
			m = Style.flat(color(name), {"wrap": 0.5, "deciduous": name in ["leaf", "leaf_light"]})
		_:
			var params := {}
			if PATTERNS.has(name):
				params["pattern"] = PATTERNS[name]
				if PATTERNS[name] == 8:
					params["pattern_strength"] = 0.35 # cloth: a hint of weave, not gingham
			if name.begins_with("cloth") or name == "white":
				params["wrap"] = 0.5
			m = Style.flat(color(name), params)
	_materials[name] = m
	return m
