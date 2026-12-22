extends RefCounted
## One local gardener per garden. Keep the original peg's hat and shirt
## facts so a saved child can visit the mirror without losing their outfit.

const MAX_NAME := 14
const CHOICES := {
	"gender": ["girl", "boy"],
	"skin": ["skin_peach", "skin_1", "skin_2", "skin_umber", "skin_3", "skin_deep", "skin_4"],
	"eyes": ["iris_brown", "iris_hazel", "iris_green", "iris_blue", "iris_grey"],
	"hair": ["hair_blond", "hair_dirty_blond", "hair_brown", "hair_red", "hair_dark", "hair_black"],
	"hair_style": ["long", "braid", "pigtails", "bob", "bun", "curly", "puffs", "tousled", "cropped"],
	"outfit": ["explorer", "dress", "overalls", "play"],
	"shirt": ["cloth_cream", "cloth_red", "cloth_gold", "cloth_green", "cloth_blue", "cloth_purple"],
	"pants": ["cloth_blue", "cloth_brown"],
	"shoes": ["shoe", "cloth_red", "cloth_blue", "cloth_green"],
	"hat": ["", "bow", "crown", "straw", "cap", "scarf", "bobble"],
	"backpack": ["", "cloth_tan", "cloth_red", "cloth_blue", "cloth_green"],
	"glasses": [false, true],
	"freckles": [false, true],
}


## What the child may pick from. The red bobble hat is a Christmas present
## (ChristmasHome), so it joins the others once it has come out of its box.
static func offered(key: String, new_garden := false) -> Array:
	var out: Array = CHOICES[key].duplicate()
	if key == "hat" and (new_garden or int(WorldState.get_fact(Christmas.PRESENTS, 0)) == 0):
		out.erase("bobble")
	return out


static func defaults() -> Dictionary:
	return {
		"name": "", "gender": "boy", "hair": "hair_dark", "hair_style": "tousled",
		"skin": "skin_2", "eyes": "iris_brown", "freckles": false, "glasses": false,
		"outfit": "explorer", "shirt": "cloth_cream", "pants": "cloth_brown",
		"shoes": "shoe", "hat": "", "backpack": "cloth_tan",
	}


## No account or real name required. Keep letters, combining marks and
## internal apostrophes/hyphens. Exclude markup, controls and line breaks.
static func clean(value: String) -> String:
	var allowed := RegEx.create_from_string("[^\\p{L}\\p{M}'’-]")
	var letters := allowed.sub(value, "", true).left(MAX_NAME)
	var edges := RegEx.create_from_string("^[^\\p{L}]+|['’-]+$")
	return edges.sub(letters, "", true)


static func nickname() -> String:
	var raw: Variant = WorldState.get_fact("player.name", "")
	return clean(raw) if raw is String and not raw.is_empty() else ""


static func _validated(data: Dictionary) -> Dictionary:
	var safe := defaults()
	for key: String in CHOICES:
		var value: Variant = data.get(key)
		if typeof(value) == typeof(safe[key]) and value in CHOICES[key]:
			safe[key] = value
	if data.get("name") is String:
		safe.name = clean(data.name)
	return safe


static func read() -> Dictionary:
	var data := {}
	for key: String in defaults():
		data[key] = WorldState.get_fact("player." + key)
	return _validated(data)


static func apply(data: Dictionary) -> void:
	var safe := _validated(data)
	for key: String in safe:
		if typeof(WorldState.get_fact("player." + key, safe[key])) != typeof(safe[key]):
			WorldState.clear_fact("player." + key)
		if key == "name" and safe.name.is_empty():
			WorldState.clear_fact("player.name")
		else:
			WorldState.set_fact("player." + key, safe[key])


## Both the mirror and the walking child build exactly the same model.
static func look(data: Dictionary) -> Dictionary:
	var profile := _validated(data)
	var appearance := World.look_for("player").duplicate()
	appearance.own_clothes = true # Christmas.dressed leaves them alone
	for key: String in CHOICES:
		appearance[key] = profile[key]
	if profile.hat.is_empty():
		appearance.erase("hat")
	else:
		appearance.hat_color = "cloth_red" if profile.hat in ["scarf", "bow", "bobble"] else "cloth_blue"
	if profile.backpack.is_empty():
		appearance.erase("backpack")
	if profile.outfit != "explorer":
		appearance.erase("vest")
	if profile.outfit == "dress":
		appearance.skirt = profile.pants
	return appearance
