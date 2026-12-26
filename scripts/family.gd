extends RefCounted
## Permissions live on this device. A card stays in its sender's garden.
## Only approved pairs can see each other's latest card. No sibling writes.
const Profile := preload("res://scripts/child_profile.gd")
const MARKS := preload("res://scripts/ui/family_gardens.gd").MARKS
const GIFTS := {"flower": "Flower", "apple": "Apple", "kite": "Kite", "bluebird": "Bluebird"}
const NOTES := {
	"heart": ["Love", "I love you!", "I love you. I’m glad we’re family.", "I’m so glad we’re growing up together."],
	"sun": ["Thanks", "Thank you!", "Thank you for helping me.", "You made my day brighter. Thank you!"],
	"kite": ["Play", "Let’s play!", "Can we play together?", "Could we make up a new game together?"],
	"wonder": ["Cheer", "You did it!", "I’m cheering for you!", "I noticed how hard you tried. I’m cheering for you!"],
}
const RELATIONS := ["Parent", "Grandparent", "Great-grandparent", "Sibling", "Aunt", "Uncle", "Cousin", "Guardian", "Other relative"]
const CARD := "family.post."


static func identity(slot: int, facts: Dictionary) -> String:
	return "%d-%s" % [slot, facts.get("family.branch", "original")]


static func me() -> String:
	return identity(SaveService.active_slot(), {"family.branch": WorldState.get_fact("family.branch", "original")})


static func peer(slot: int) -> Dictionary:
	if slot == SaveService.active_slot() or slot < 1 or slot > SaveService.GARDENS or not SaveService.active_slot():
		return {}
	var data := SaveService.garden_data(slot)
	if not data.has("world"):
		return {}
	var facts: Dictionary = data.world
	var nickname := Profile.clean(str(facts.get("player.name", "")))
	var level: Variant = facts.get("family.settings.work_level", Settings.device_value("work_level") if slot == 1 else "younger")
	var id := identity(slot, facts)
	var key := pair(me(), id)
	var token := link(key)
	return {"name": nickname if nickname else "Garden %d" % slot, "slot": slot, "id": id,
		"icon": MARKS[slot-1], "older": level in ["older", "oldest"], "key": key, "token": token,
		"received": card(facts.get(CARD + str(SaveService.active_slot())), token),
		"sent": card(WorldState.get_fact(CARD + str(slot)), token)}


static func pair(a: String, b: String) -> String:
	return a + ":" + b if a < b else b + ":" + a


static func link(key: String) -> String:
	var value: Variant = Settings.device_value("family_links").get(key)
	return value if value is String else ""


static func has_links() -> bool:
	for key in Settings.device_value("family_links"):
		if key is String and me() in key.split(":") and not link(key).is_empty():
			return true
	return false


static func toggle(person: Dictionary) -> bool:
	var current := peer(person.slot)
	if current.is_empty() or current.key != person.key or current.token != person.token:
		return false
	var links: Dictionary = Settings.device_value("family_links").duplicate()
	if person.token.is_empty():
		links[person.key] = Crypto.new().generate_random_bytes(12).hex_encode()
	else:
		links.erase(person.key)
	Settings.set_value("family_links", links)
	return true


static func card(value: Variant, token: String) -> Dictionary:
	if token.is_empty() or not value is Dictionary or value.get("token") != token:
		return {}
	if not GIFTS.has(value.get("gift")) or not NOTES.has(value.get("note")) or not str(value.get("day")).is_valid_float():
		return {}
	return {"gift": value.gift, "note": value.note, "day": int(value.day), "older": value.get("older") == true}


static func words(note: String, sender_older: bool, reader_older: bool) -> String:
	return NOTES[note][1 if not reader_older else (3 if sender_older else 2)]


static func send(person: Dictionary, gift: String, note: String) -> bool:
	var current := peer(person.slot)
	if current.is_empty() or current.token.is_empty() or current.token != person.token or current.id != person.id:
		return false
	if current.sent.get("day") == Days.current_day or not GIFTS.has(gift) or not NOTES.has(note):
		return false
	WorldState.set_fact(CARD + str(person.slot), {"day": Days.current_day, "gift": gift, "note": note,
		"token": current.token, "older": LearningRecord.level_for() != "younger"})
	return true


static func can_read() -> bool:
	return Settings.device_value("tree_readers").get(me()) == true


static func share_tree(on: bool) -> void:
	var readers: Dictionary = Settings.device_value("tree_readers").duplicate()
	if on:
		readers[me()] = true
	else:
		readers.erase(me())
	Settings.set_value("tree_readers", readers)


static func tree() -> Array:
	var people: Array = []
	var ids := {}
	for p in Settings.device_value("family_tree"):
		if not p is Dictionary or not p.get("id") is String or ids.has(p.id) or p.id.is_empty():
			continue
		if not p.get("name") is String or not p.get("story") is String or not p.get("of") is String or p.get("role") not in RELATIONS:
			continue
		ids[p.id] = true
		people.append(p)
	return people


static func branch(id: String) -> Array:
	var found := [id]
	for p in tree():
		if p.of in found:
			found.append(p.id)
	return found


static func store_person(id: String, nickname: String, role: String, parent: String, story: String, remembered: bool, origin := "") -> bool:
	var people := tree()
	var index := -1
	var anchor := parent.is_empty()
	for i in people.size():
		if people[i].id == id:
			index = i
		if people[i].id == parent:
			anchor = true
	if not anchor or role not in RELATIONS or nickname.strip_edges().is_empty() or nickname.length() > 32 or story.length() > 160:
		return false
	if not id.is_empty() and (index < 0 or parent in branch(id)):
		return false
	if id.is_empty():
		id = Crypto.new().generate_random_bytes(12).hex_encode()
	var person := {"id": id, "name": nickname.strip_edges(), "role": role, "of": parent, "story": story.strip_edges(), "remembered": remembered, "origin": origin.strip_edges().left(56)}
	if index >= 0:
		people.remove_at(index)
	people.append(person)
	# Always save ancestors before their dependants, even after a move.
	var sorted := []
	var placed := {"": true}
	while sorted.size() < people.size():
		var before := sorted.size()
		for p in people:
			if placed.has(p.of) and not placed.has(p.id):
				sorted.append(p)
				placed[p.id] = true
		if sorted.size() == before:
			return false
	if remembered:
		_forget_places(id)
	Settings.set_value("family_tree", sorted)
	return true


static func remove_person(id: String) -> bool:
	if id.is_empty() or branch(id).size() > 1:
		return false
	var people := tree()
	_forget_places(id)
	Settings.set_value("family_tree", people.filter(func(p): return p.id != id))
	return true


# A separate opt-in for each garden. Reading the album never places
# anyone in the world. These local approvals do not travel in a save.
const PLACES := {"home":"At home", "market":"Market", "bakery":"Bakery", "shop":"Workshop", "flowers":"Garden"}
const OPTIONS := {
	"place": ["home", "market", "bakery", "shop", "flowers"],
	"size": ["Grown-up", "Child"],
	"hair_style": ["long", "tousled", "bun", "cropped", "braid", "curly", "bald"],
	"hair": ["hair_brown","hair_dark","hair_black","hair_blond","hair_dirty_blond","hair_red","hair_grey"],
	"skin": Profile.CHOICES.skin, "shirt": Profile.CHOICES.shirt,
	"outfit": ["Trousers", "Skirt"], "glasses": [false, true], "beard": [false, true]
}


static func outfit(person: Dictionary, choices: Dictionary) -> Dictionary:
	var style := {}
	for key: String in OPTIONS:
		var list: Array = OPTIONS[key]
		style[key] = choices[key] if choices.get(key) in list else list[0]
	if person.role in ["Parent","Grandparent","Great-grandparent","Guardian"]:
		style.size = "Grown-up"
	elif person.role == "Sibling" and not choices.has("size"):
		style.size = "Child"
	return style


static func portrait(style: Dictionary) -> Dictionary:
	var child: bool = style.size == "Child"
	var look := {"skin":style.skin, "shirt":style.shirt, "hair_style":style.hair_style, "hair":style.hair,
		"eyes":"iris_brown", "glasses":style.glasses, "pants":"cloth_blue", "shoes":"shoe",
		"height":.77 if child else 1.0, "collar":"cloth_cream"}
	if style.outfit == "Skirt":
		look.skirt = "cloth_blue"
	if style.beard and not child:
		look.beard = style.hair
	return look


static func household() -> Array:
	var out := []
	var saved: Variant = Settings.device_value("households").get(me())
	if saved is Dictionary:
		for p in tree():
			if p.get("remembered",true) == false and saved.get(p.id) is Dictionary:
				out.append({"id":p.id, "name":p.name, "style":outfit(p,saved[p.id])})
	return out


static func place(id: String, choices: Dictionary) -> bool:
	for p in tree():
		if p.id != id or p.get("remembered",true) != false:
			continue
		var spots: Dictionary = Settings.device_value("households").duplicate(true)
		var people: Dictionary = spots[me()] if spots.get(me()) is Dictionary else {}
		if choices.is_empty():
			people.erase(id)
		else:
			people[id] = outfit(p, choices)
		spots[me()] = people
		Settings.set_value("households",spots)
		return true
	return false


static func _forget_places(id: String) -> void:
	var spots: Dictionary = Settings.device_value("households").duplicate(true)
	for people in spots.values():
		if people is Dictionary:
			people.erase(id)
	Settings.set_value("households",spots)
