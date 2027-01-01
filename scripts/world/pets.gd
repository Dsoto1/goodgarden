class_name Pets
extends RefCounted
## The child's own animals (docs/design/PLAYTEST_FUN.md, "My pets"): who has
## come home, their names and looks, and which one walks along. Everything
## lives in flat WorldState facts, so letters and conditions can read them and
## an old save without any `pets.` facts simply has the home cat, unnamed:
##   pets.<kind>.since   the day it came home (the cat is home without one)
##   pets.<kind>.name    a cleaned typed name, or a picture name such as "@clover"
##   pets.<kind>.coat / .marks / .extra   ids from LOOKS; unknown ids use defaults
##   pets.<kind>.met     the day the child first opened its card
##   pets.walking        the kind walking with the child, or ""
## A typed name is display only, like the child's nickname: it is shown on the
## sign and the pet card and never spoken, journalled or reported. Use
## spoken_name() for anything that might be read aloud.

const KINDS := ["cat", "bunny", "bird", "lamb", "puppy", "piglet", "calf", "foal"]
## The kinds that live in the pen (the cat lives in the cottage).
const PEN_KINDS := ["bunny", "bird", "lamb", "puppy", "piglet", "calf", "foal"]
## The little bird that shows the way. It lives in nobody's pen and never
## walks along, but the child names and dresses it on the same page (facts
## pets.guide.name / .coat / .extra).
const GUIDE := "guide"
const MAX_NAME := 12
## Picture names, one set for every kind: [id, word]. Chosen to avoid the
## villagers' and the hens' names.
const PICTURE_NAMES := [
	["clover", "Clover"], ["button", "Button"], ["honey", "Honey"], ["pebble", "Pebble"],
	["sunny", "Sunny"], ["biscuit", "Biscuit"], ["snowdrop", "Snowdrop"], ["bramble", "Bramble"],
]
## The words for each kind, as a sign or a caption says them.
const WORDS := {"cat": "cat", "bunny": "bunny", "bird": "bird", "lamb": "lamb", "puppy": "puppy", "piglet": "piglet", "calf": "calf", "foal": "foal", "guide": "guide bird"}
## Choices per kind and part: [id, words, Palette colour for the swatch]. The
## first is the default (today's look).
const COLLARS := [["", "No collar", ""], ["cloth_red", "Red", "cloth_red"], ["cloth_blue", "Blue", "cloth_blue"], ["cloth_green", "Green", "cloth_green"], ["cloth_purple", "Purple", "cloth_purple"], ["flower_pink", "Pink", "flower_pink"]]
const PATCHES := [["none", "Plain", ""], ["socks", "Socks", "white"], ["blaze", "Blaze", "white"], ["spots", "Patches", "hair_brown"]]
const LOOKS := {
	"cat": {
		"coat": [["ginger", "Ginger", "ginger_fur"], ["grey", "Grey", "fur_grey"], ["black", "Black", "hair_black"], ["cream", "Cream", "cloth_cream"]],
		"marks": [["none", "Plain", ""], ["socks", "White socks", "white"], ["bib", "White bib", "white"], ["tabby", "Stripes", "hair_brown"]],
		"extra": COLLARS,
	},
	"bunny": {
		"coat": [["brown", "Brown", "cloth_brown"], ["grey", "Grey", "fur_grey"], ["white", "White", "white"], ["black", "Black", "hair_black"]],
		"marks": [["blaze", "White blaze", "white"], ["band", "White band", "white"], ["spots", "Spots", "white"]],
		"extra": COLLARS,
	},
	"bird": {
		"coat": [["bluebird", "Bluebird", "cloth_blue"], ["robin", "Robin", "cloth_red"], ["canary", "Canary", "flower_yellow"], ["dove", "Dove", "white"]],
		"marks": [["none", "Plain", ""], ["bars", "Wing bars", "white"], ["crest", "Little crest", "gold"]],
	},
	"lamb": {
		"coat": [["white", "Snow", "white"], ["tan", "Toffee", "cloth_tan"], ["grey", "Mist", "fur_grey"], ["brown", "Cocoa", "cloth_brown"]],
		"marks": PATCHES, "extra": COLLARS,
	},
	"puppy": {
		"coat": [["tan", "Fawn", "cloth_tan"], ["brown", "Cocoa", "cloth_brown"], ["white", "Snow", "white"], ["black", "Black", "hair_black"]],
		"marks": PATCHES, "extra": COLLARS,
	},
	"piglet": {
		"coat": [["pink", "Pink", "cheek"], ["peach", "Peach", "skin_peach"], ["brown", "Cocoa", "cloth_brown"], ["black", "Black", "hair_black"]],
		"marks": PATCHES, "extra": COLLARS,
	},
	"calf": {
		"coat": [["white", "Snow", "white"], ["tan", "Honey", "cloth_tan"], ["red", "Rust", "hair_red"], ["black", "Black", "hair_black"]],
		"marks": [PATCHES[3], PATCHES[1], PATCHES[2], PATCHES[0]], "extra": COLLARS,
	},
	"foal": {
		"coat": [["red", "Chestnut", "hair_red"], ["gold", "Golden", "hair_blond"], ["grey", "Mist", "fur_grey"], ["black", "Black", "hair_black"]],
		"marks": PATCHES, "extra": COLLARS,
	},
	"guide": { # its feathers are in guide_bird.gd
		"coat": [["bluebird", "Blue", "bird_blue"], ["robin", "Robin", "cloth_brown"], ["canary", "Yellow", "flower_yellow"], ["finch", "Green", "cloth_green"], ["rose", "Pink", "flower_pink"], ["violet", "Purple", "cloth_purple"]],
		"extra": COLLARS,
	},
}
## Palette colours for each coat id.
const COATS := {
	"ginger": "ginger_fur", "grey": "fur_grey", "black": "hair_black", "cream": "cloth_cream",
	"brown": "cloth_brown", "white": "white", "tan": "cloth_tan", "pink": "cheek",
	"peach": "skin_peach", "red": "hair_red", "gold": "hair_blond",
	"bluebird": "cloth_blue", "robin": "cloth_brown", "canary": "flower_yellow", "dove": "white",
}


static func is_kind(kind: Variant) -> bool:
	return kind is String and (kind in KINDS or kind == GUIDE)


## The home cat is the child's from the start; the others once invited.
static func is_home(kind: String) -> bool:
	if kind == "cat" or kind == GUIDE:
		return true
	if not kind in PEN_KINDS:
		return false
	var since: Variant = WorldState.get_fact("pets.%s.since" % kind)
	return since is int or since is float


static func home_kinds() -> Array[String]:
	var out: Array[String] = []
	for k: String in KINDS:
		if is_home(k):
			out.append(k)
	return out


## The pet kind a world animal belongs to (a neighbour's dog sends a puppy).
static func kind_for_animal(animal_kind: String) -> String:
	return str({"cat": "cat", "lamb": "lamb", "dog": "puppy", "pig": "piglet", "cow": "calf", "horse": "foal", "rabbit": "bunny", "bird": "bird"}.get(animal_kind, ""))


## Brings a kind home today. Returns false if it was already home.
static func invite(kind: String) -> bool:
	if not kind in PEN_KINDS or is_home(kind):
		return false
	WorldState.set_fact("pets.%s.since" % kind, Days.current_day)
	return true


## Back to its first home: the animal is still out in the world to pet.
static func send_back(kind: String) -> void:
	if not kind in PEN_KINDS:
		return
	if str(WorldState.get_fact("pets.walking", "")) == kind:
		set_walking("")
	WorldState.clear_fact("bond." + kind)
	for part: String in ["name", "coat", "marks", "extra", "met", "since"]:
		WorldState.clear_fact("pets.%s.%s" % [kind, part])


## Letters, marks and apostrophes only (as for the child's nickname), at
## most twelve letters.
static func clean(value: String) -> String:
	return preload("res://scripts/child_profile.gd").clean(value).left(MAX_NAME)


static func picture_word(id: String) -> String:
	for p: Array in PICTURE_NAMES:
		if p[0] == id:
			return str(p[1])
	return ""


## The raw choice: "@clover" for a picture name, a typed name, or "".
static func _stored_name(kind: String) -> String:
	var raw: Variant = WorldState.get_fact("pets.%s.name" % kind, "")
	if not raw is String:
		return ""
	var s := str(raw)
	if s.begins_with("@"):
		return s if not picture_word(s.substr(1)).is_empty() else ""
	return clean(s)


## The picture-name id ("clover"), or "" when unnamed or typed.
static func picture_name(kind: String) -> String:
	var s := _stored_name(kind)
	return s.substr(1) if s.begins_with("@") else ""


## A name the child typed: for the sign and the card only.
static func typed_name(kind: String) -> String:
	var s := _stored_name(kind)
	return "" if s.begins_with("@") else s


## What the sign and the card show: the name, or the kind ("lamb").
static func display_name(kind: String) -> String:
	var typed := typed_name(kind)
	if not typed.is_empty():
		return typed
	var pic := picture_name(kind)
	if not pic.is_empty():
		return TranslationServer.translate(picture_word(pic))
	return TranslationServer.translate(str(WORDS.get(kind, kind)))


## Safe to read aloud or write in the journal: a picture name or "your
## lamb", never what the child typed.
static func spoken_name(kind: String) -> String:
	var pic := picture_name(kind)
	if not pic.is_empty():
		return TranslationServer.translate(picture_word(pic))
	return TranslationServer.translate("your " + str(WORDS.get(kind, kind)))


static func is_named(kind: String) -> bool:
	return not _stored_name(kind).is_empty()


static func set_picture_name(kind: String, id: String) -> void:
	if is_kind(kind) and not picture_word(id).is_empty():
		WorldState.set_fact("pets.%s.name" % kind, "@" + id)


## What the child typed, cleaned. Nothing usable leaves the pet unnamed.
static func set_typed_name(kind: String, text: String) -> void:
	if not is_kind(kind):
		return
	var cleaned := clean(text)
	if cleaned.is_empty():
		WorldState.clear_fact("pets.%s.name" % kind)
	else:
		WorldState.set_fact("pets.%s.name" % kind, cleaned)


static func clear_name(kind: String) -> void:
	WorldState.clear_fact("pets.%s.name" % kind)


static func choices(kind: String, part: String) -> Array:
	return LOOKS.get(kind, {}).get(part, [])


## The pet's look with every part checked against the fixed lists.
static func look(kind: String) -> Dictionary:
	var out := {}
	for part: String in ["coat", "marks", "extra"]:
		var options := choices(kind, part)
		if options.is_empty():
			continue
		var value: Variant = WorldState.get_fact("pets.%s.%s" % [kind, part], options[0][0])
		out[part] = str(options[0][0])
		for o: Array in options:
			if value is String and o[0] == value:
				out[part] = value
	if Christmas.on():
		out["ribbon"] = "cloth_red" # everyone dresses up a little
	return out


static func set_look(kind: String, part: String, value: String) -> void:
	for o: Array in choices(kind, part):
		if o[0] == value:
			WorldState.set_fact("pets.%s.%s" % [kind, part], value)
			return


## Whether a grown-up lets pets walk along (Parent Academy, per child).
static func may_walk() -> bool:
	return bool(Settings.get_value("pets_follow"))


## The kind the child chose to walk along, kept even while a grown-up has
## walking switched off.
static func chosen_walker() -> String:
	var k: Variant = WorldState.get_fact("pets.walking", "")
	return str(k) if k is String and k in KINDS and is_home(k) else ""


## The kind walking with the child now, or "" (none, or not allowed).
static func walking() -> String:
	return chosen_walker() if may_walk() else ""


## One pet at a time: choosing another sends the first one home.
static func set_walking(kind: String) -> void:
	WorldState.set_fact("pets.walking", kind if kind in KINDS and is_home(kind) else "")


## The card has been opened once, so a pat is only a pat from now on.
static func has_met(kind: String) -> bool:
	return WorldState.has_fact("pets.%s.met" % kind)


static func mark_met(kind: String) -> void:
	if not has_met(kind):
		WorldState.set_fact("pets.%s.met" % kind, Days.current_day)


## On load, a hand-edited or damaged save cannot break the pen: names are
## cleaned again and unknown ids are cleared.
static func repair() -> void:
	for kind: String in KINDS + [GUIDE]:
		var raw: Variant = WorldState.get_fact("pets.%s.name" % kind)
		if raw != null and _stored_name(kind) != str(raw):
			if _stored_name(kind).is_empty():
				WorldState.clear_fact("pets.%s.name" % kind)
			else:
				WorldState.set_fact("pets.%s.name" % kind, _stored_name(kind))
		var since: Variant = WorldState.get_fact("pets.%s.since" % kind)
		if since != null and (not kind in PEN_KINDS or not (since is int or since is float)):
			WorldState.clear_fact("pets.%s.since" % kind)
		var good := look(kind)
		for part: String in ["coat", "marks", "extra"]:
			var v: Variant = WorldState.get_fact("pets.%s.%s" % [kind, part])
			if v != null and (not good.has(part) or v != good[part]):
				WorldState.clear_fact("pets.%s.%s" % [kind, part])
	var w: Variant = WorldState.get_fact("pets.walking")
	if w != null and not (w is String and (w == "" or w in KINDS and is_home(w))):
		WorldState.set_fact("pets.walking", "")
