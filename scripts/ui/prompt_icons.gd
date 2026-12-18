class_name PromptIcons
extends RefCounted
## The picture on the "what can I do here" prompt, so a child who can't read
## yet knows what tapping will do. An Interactable may name its own `icon`;
## otherwise the picture comes from the prompt's words.

## First match wins: [words to look for (lower case), icon].
const RULES := [
	[["give the flowers", "flowers"], "flower"],
	[["pet ", "stroke"], "heart"],
	[["fish", "pull it in"], "fish"],
	[["egg"], "egg"],
	[["skip a stone", "stone"], "stone"],
	[["kite"], "kite"],
	[["picnic", "lunch", "supper", "bread", "loaf", "pie"], "bread"],
	[["snow"], "hill"],
	[["hide-and-seek", "found you"], "child"],
	[["hello", "talk to", "ask ", "say "], "talk"],
	[["letter"], "letter"],
	[["book", "read"], "book"],
	[["water", "pour", "drink"], "water"],
	[["plant", "seed", "pick"], "seedling"],
	[["hay", "sheep", "lamb"], "sheep"],
	[["hens", "grain"], "hen"],
	[[" sit ", "bench"], "sit"],
	[["rest", "bed", "sleep"], "moon"],
	[["go in", "go out", "door", "enter", "leave"], "door"],
	[["pray", "chapel", "quiet"], "cross"],
	[["map", "travel"], "map"],
	[["piano", "music", "play the", "keys"], "music"],
	[["look", "watch", "see "], "lens"],
	[["dress", "hat", "clothes"], "heart"],
]


static func for_prompt(text: String, own := "") -> String:
	if not own.is_empty():
		return own
	var t := " " + text.to_lower() + " "
	for rule: Array in RULES:
		for word: String in rule[0]:
			if t.contains(word):
				return str(rule[1])
	return "hand"
