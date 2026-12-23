class_name Gifts
extends RefCounted
## Picking wildflowers and giving them away. The child picks flowers from the
## meadow clumps (up to five at a time) and carries the little bunch in their
## hand; then anyone they can talk to (neighbours, friends in the wider world,
## travellers on the roads) takes it gladly instead of talking, the first
## time they are tapped. Unscored: the only point is a smile.

const MAX := 5
const FACT := "player.flowers"
const GIVEN := "play.gift_counts"
const STEMS := "player.flower_kinds"
# Old gardens only stored a number. Use the original bouquet for missing
# stems, including a child returning with a half-full hand.
const DEFAULT := ["wild_pink", "wild_gold", "wild_white", "wild_blue", "wild_red"]
const COLOURS := {
	"wild_pink": "flower_pink", "wild_gold": "flower_yellow", "wild_white": "flower_white",
	"wild_blue": "flower_blue", "wild_red": "cloth_red",
	"daisy": "flower_white", "rose": "flower_pink", "sunflower": "flower_yellow",
	"poppy": "cloth_red", "lavender": "cloth_purple", "sweetpea": "flower_pink", "thrift": "flower_pink",
}

## A flower can come from a seed bed, even in winter. Each friend notices
## something different, whether the child brought one flower or five.
const THANKS := {
	"Miss Miriam": "Thank you! Shall we let the bees have a sniff, too?",
	"Mr. Tobias": "I usually wear flour. Today I get to wear a flower! Thank you!",
	"Mrs. Ruth": "Thank you, dear. My grandson used to pick flowers for me, too.",
	"Mr. Amos": "Thank you! I think I'll carve a little flower like this one.",
	"Mrs. Greta": "Oh, thank you! Even my sweetest spices don't smell this good.",
	"Brother Elias": "Thank you. I'll draw a flower just like this in my book.",
	"Captain Mara": "A little garden to take to sea! Thank you, shipmate.",
	"Mr. Finn": "Thank you! I wonder what the ducks will think of my new flower.",
	"Mrs. Hannah": "Thank you! I hope my hens don't try to peck the petals.",
	"Mr. Silas": "A little bit of the valley, all the way up here! Thank you.",
	"Pip": "Thanks! Do you think a butterfly will land on me now?",
	"Rosie": "For me? Oh, thank you! I want to wear this all day!",
	"Tom": "Thanks! Look, I'm a walking garden!",
	"the woodcutter": "Thank you! I can smell the meadow through all this pine.",
	"the drover": "Thank you! My ewe thinks you've brought her lunch.",
	"the fisher girl": "A flower for me? Thanks! I'll show Mr. Finn.",
	"the pedlar": "Thank you! I have a ribbon just this colour in my basket.",
	"the pilgrim": "Thank you, little traveller. I'll remember you in my prayers.",
	"the shepherd boy": "Thanks! Even my dog wants a sniff!",
	"the watchtower keeper": "Thank you! The swallows will see me coming today.",
}
const PROMPT := "Give the flowers"


static func count() -> int:
	return clampi(int(WorldState.get_fact(FACT, 0)), 0, MAX)


static func _stems(raw: Variant, n: int) -> Array:
	var result := []
	for i in clampi(n, 0, MAX):
		var kind: Variant = raw[i] if raw is Array and i < raw.size() else null
		result.append(kind if kind is String and COLOURS.has(kind) else DEFAULT[i])
	return result


static func carried() -> Array:
	return _stems(WorldState.get_fact(STEMS), count())


static func blooms(entry: Dictionary) -> Array:
	if entry.is_empty():
		return []
	var details: Variant = entry.get("details")
	return _stems(details.get("blooms") if details is Dictionary else null, bunch_size(entry))


static func worn(who: String, n: int) -> Array:
	var today := blooms(Journal.find_entry("work", _journal_ref(who)))
	return today.slice(-n) if n > 0 and today.size() >= n else _stems([], n)


## Picks one flower (if the child's hands aren't full). Returns how many now.
static func pick(tree: SceneTree, kind := "", amount := 1) -> int:
	var stems := carried()
	var take := clampi(amount, 0, MAX - stems.size())
	if take == 0:
		return stems.size()
	for i in take:
		stems.append(kind if COLOURS.has(kind) else DEFAULT[stems.size()])
	WorldState.set_fact(STEMS, stems)
	WorldState.set_fact(FACT, stems.size())
	_show_bunch(tree)
	return stems.size()


static func speaker(who: String) -> String:
	return who.left(1).to_upper() + who.substr(1)


static func journal_key(who: String) -> String:
	return "gift_" + who.to_snake_case()


static func _journal_ref(who: String) -> String:
	return "%s_%d" % [journal_key(who), Days.current_day]


## Keep just one day's bunches, sharing the day stamp with letter jobs.
static func _todays_gifts() -> Dictionary:
	if int(WorldState.get_fact("play.gift_day", -1)) != Days.current_day:
		return {}
	var counts: Variant = WorldState.get_fact(GIVEN, {})
	return counts if counts is Dictionary else {}


static func received(who: String) -> int:
	var gifts := _todays_gifts()
	if gifts.get(who) is int or gifts.get(who) is float:
		return clampi(int(gifts[who]), 1, MAX)
	# Older saves remember the recipient in the journal, but not the count.
	return 1 if Journal.has_entry("work", _journal_ref(who)) else 0


## Gives the bunch to whoever `target` belongs to (named `who`).
static func give(target: Interactable) -> void:
	var n := count()
	var who := target.gift_name
	if n <= 0 or who.is_empty():
		return
	var tree := target.get_tree()
	var ref := _journal_ref(who)
	var earlier := Journal.find_entry("work", ref)
	var line := str(THANKS.get(who, "A flower for me? Thank you, my friend!"))
	if not earlier.is_empty():
		line = "More flowers! Thank you for thinking of me again."
	var words := TranslationServer.translate(line)
	var gifts := _todays_gifts().duplicate()
	gifts[who] = n
	# Keep the most recent five stems in picking order. The buttonhole
	# takes the last n of these, even after a second gift on the same day.
	var stems := blooms(earlier)
	stems.append_array(carried())
	stems = stems.slice(-MAX)
	WorldState.clear_fact(STEMS)
	WorldState.set_fact(FACT, 0)
	WorldState.set_fact(GIVEN, gifts)
	WorldState.set_fact("play.gift_day", Days.current_day)
	_show_bunch(tree)
	# Keep one memory per friend per day. The pin shows the latest bunch,
	# while the flower box can remember them all, up to its five spaces.
	var total := stems.size()
	var details := {"flowers": total, "blooms": stems}
	var note := "I gave a flower to %s." if total == 1 else "I gave a bunch of flowers to %s."
	var text := TranslationServer.translate(note) % who
	var first: String = stems[0]
	if not first.begins_with("wild_") and stems.count(first) == total:
		var flowers := TranslationServer.translate(SeedGarden.crop_name(first))
		text = TranslationServer.translate("I gave %s from my garden to %s.") % [flowers, who]
	if earlier.is_empty():
		Journal.add("work", text, ref, details)
	else:
		earlier["text"] = text
		earlier["details"] = details
		Journal.changed.emit()
	# A friend can also appear as a supper guest or at the Saturday picnic.
	tree.call_group("recipient_" + who.to_snake_case(), "wear", n)
	var reaction := target.get_node_or_null("NeighbourReaction")
	if reaction:
		reaction.thank(words)
	AudioService.play("pet")
	tree.call_group("hud", "show_neighbour", speaker(who), words)


## Older journals recorded the friend but not the size of the bunch.
static func bunch_size(entry: Dictionary) -> int:
	var details: Variant = entry.get("details")
	var n: Variant = details.get("flowers") if details is Dictionary else null
	return clampi(int(n), 1, MAX) if n is float or n is int else 1


## The last version saved only the most recent giving day's bunch sizes.
## Copy the counts it still knows before another day can overwrite them.
static func restore_sizes() -> void:
	var counts: Variant = WorldState.get_fact(GIVEN)
	var day := int(WorldState.get_fact("play.gift_day", 0))
	if not counts is Dictionary or day < 1:
		return
	for who: String in counts:
		var e := Journal.find_entry("work", "%s_%d" % [journal_key(who), day], day)
		if not e.is_empty() and not e.has("details") and (counts[who] is int or counts[who] is float):
			e["details"] = {"flowers": clampi(int(counts[who]), 1, MAX)}


## The bunch in the child's hand matches how many flowers they carry.
static func _show_bunch(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group("player") as Player
	if player and player.model is CharacterModel:
		(player.model as CharacterModel).hold_flowers(count())
