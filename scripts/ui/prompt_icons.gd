class_name PromptIcons
extends RefCounted
## The picture on the "what can I do here" prompt, so a child who can't read
## yet knows what tapping will do. An Interactable may name its own `icon`;
## otherwise the picture comes from the prompt's words. The journal's stamps
## come from here too, so some words are the past tense of its lines, and the
## guide bird matches a letter's jobs to places by these pictures.

## First match wins: [the starts of words to look for (lower case), picture].
## A space at the end asks for the whole word: "bell " is the chapel's bell,
## not Bellhaven.
const RULES := [
	[["go in", "go out", "go back", "go aboard", "door"], "door"],
	[["give the flowers"], "flower"],
	[["sit down for lunch"], "bread"], # a meal, not one more seat
	[["pet ", "stroke "], "heart"],
	[["hello", "talk to", "ask ", "say "], "talk"],
	[["hide-and-seek", "found you"], "child"],
	[["snowman", "snowball"], "snowman"],
	[["fish", "catch", "pull it in"], "fish"],
	[["egg"], "egg"],
	[["stone", "stepping-stone", "milestone"], "stone"],
	[["kite"], "kite"],
	[["weigh"], "scales"],
	[["planted"], "seedling"],
	[["measure"], "measure"],
	[["paint"], "paint"],
	[["mend", "patch", "build", "built", "nails", "fence", "work with"], "hammer"],
	[["write", "letter"], "letter"],
	[["label", "signs", "words"], "letters"],
	[["flower", "garland"], "flower"],
	[["map", "chart", "trail", "travel ", "plan the cart"], "map"],
	[["book", "read", "story", "heard", "listened", "copy", "copied"], "book"],
	[["card"], "card"],
	[["sit ", "bench"], "sit"],
	[["honey"], "jam"],
	[["pour", "jug", "singing glasses", "glasses halfway", "drink", "cups"], "mug"],
	[["table", "soup"], "table"],
	[["pie ", "pies"], "pie"],
	[["buns", "rolls"], "bun"],
	[["bread", "loaf", "bake", "oven", "picnic", "breakfast", "lunch", "supper"], "bread"],
	[["apple tree"], "tree"],
	[["apple"], "apple"],
	[["acorn"], "acorn"],
	[["cows"], "cow"],
	[["hay", "sheaves"], "wheat"],
	[["sheep", "lamb", "flock", "wool"], "sheep"],
	[["hens", "grain"], "hen"],
	[["bird", "swallow"], "bird"],
	[["ladybird", "garden creatures"], "bug"],
	[["look", "watch", "see ", "explore", "who "], "lens"],
	[["leaves", "herb"], "leaf"],
	[["weeds"], "weed"],
	[["waterfall", "puddle"], "river"],
	[["water"], "water"],
	[["plant", "replant", "seed", "sow ", "pick "], "seedling"],
	[["rest ", "bed ", "sleep"], "moon"],
	[["pray", "chapel", "quiet", "give thanks"], "cross"],
	[["piano", "music", "play the", "keys", "bell "], "music"],
	[["coin", "shop", "stall", "market", "buy ", "bought", "sell "], "coin"],
	[["flag", "bunting", "festival", "harvest home", "parade", "march"], "flag"],
	[["mill"], "mill"],
	[["regatta", "sail", "boat"], "boat"],
	[["pack", "load", "carry", "basket", "cargo", "stock", "fetch", "cellar"], "box"],
	[["ship"], "boat"],
	[["climb"], "mountain"],
	[["snow"], "hill"],
	[["order the", "seasons"], "sun"],
	[["wooden shapes"], "shapes"],
	[["dress", "hat ", "clothes"], "cap"],
]


static var _known := {} # prompt -> its picture


static func for_prompt(text: String, own := "") -> String:
	if not own.is_empty():
		return own
	if not _known.has(text):
		_known[text] = _find(text)
	return _known[text]


static func _find(text: String) -> String:
	var t := " " + text.to_lower() + " "
	for rule: Array in RULES:
		for word: String in rule[0]:
			if t.contains(" " + word):
				return str(rule[1])
	return "hand"
