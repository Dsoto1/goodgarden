extends RefCounted
## The nickname belongs only on screen. Preserve each writer's voice and
## leave the original words intact for the reader, journal and family report.

const Profile := preload("res://scripts/child_profile.gd")

## The openings of the letters and first conversations. Keep the rest of
## the line untouched, including each neighbour's choice of punctuation.
const GREETINGS := [
	"Oh! Good morning", "Good morning", "Good day", "A happy Sunday to you",
	"Hello again", "Hello there", "Hello", "Well, hello", "Ahoy there", "Ahoy",
	"Come and look", "There you are", "Big news", "Good to see you", "You came",
	"Welcome back", "Welcome to Bellhaven", "Welcome to the farm", "Back again",
	"Peace be with you",
]
const ADDRESSES := [
	"my friend", "friend", "young friend", "dear", "my dear",
	"my helper", "little one", "young traveller", "shipmate",
]


static func opening(words: String) -> String:
	var child := Profile.nickname()
	if child.is_empty() or words.is_empty():
		return words
	var first := words.get_slice("\n", 0)
	match first:
		"Dear friend,", "Dear young friend,":
			return TranslationServer.translate("Dear %s,") % child + words.trim_prefix(first)
		"My dear friend,":
			return TranslationServer.translate("My dear %s,") % child + words.trim_prefix(first)
		"Oh, my dear!":
			return TranslationServer.translate("Hello, %s!") % child + words.trim_prefix(first)
		"Shipmate!":
			return TranslationServer.translate("Ahoy, %s!") % child + words.trim_prefix(first)
	for start: String in GREETINGS:
		if not words.begins_with(start):
			continue
		var rest := words.trim_prefix(start)
		for address: String in ADDRESSES:
			if rest.begins_with(", " + address):
				rest = rest.trim_prefix(", " + address)
				break
		if rest.begins_with("!") or rest.begins_with(".") or rest.begins_with(","):
			return TranslationServer.translate("%s, %s") % [start, child] + rest
	return TranslationServer.translate("Hello, %s! ") % child + words


## A friend giving thanks or recalling something the child did.
static func neighbour(words: String) -> String:
	var child := Profile.nickname()
	if child.is_empty():
		return words
	for thanks: String in ["Thank you, dear.", "Thank you, shipmate.", "Thank you, little traveller.", "Thank you.", "Thank you!", "thank you!", "Thanks!"]:
		var at := words.find(thanks)
		if at >= 0:
			var phrase := thanks.get_slice(",", 0).trim_suffix(".").trim_suffix("!")
			var named := TranslationServer.translate("%s, %s") % [phrase, child]
			return words.left(at) + named + words.substr(at + thanks.length() - 1)
	if words.begins_with("I "):
		return TranslationServer.translate("%s, %s") % [child, words]
	return TranslationServer.translate("%s! %s") % [child, words]
