extends "res://scripts/ui/academy/academy_page.gd"
## Every filter there is, one line each. The library (lessons_page.gd) is built
## on this page and has the most wanted ones in front.
## args: find, shared with the library.

const SEEN := [["new", "Not started"], ["explored", "Completed before"], ["again", "Worth repeating"], ["soon", "Coming up in the story"]]
const NAMES := [
	["level", "Level"], ["skill", "Skill"], ["theme", "Theme"], ["area", "School subject"], ["strand", "Strand"],
	["kind", "Type of activity"], ["seen", "Progress"], ["place", "Place in the game"], ["minutes", "Length"], ["age", "Age"],
	["season", "Season"], ["together", "Supervision"], ["book", "Book of the Bible"], ["chapter", "Chapter"], ["favourites", "Favorites"],
]


func build() -> void:
	title = "Filters"
	var find: Dictionary = args.find
	var box := list()
	for n: Array in NAMES:
		if n[0] == "chapter" and not find.has("book") or n[0] == "area" and options("area").is_empty():
			continue
		var value := said(n[0])
		row(box, n[1], value if not value.is_empty() else tr("Any"), pick.bind(n[0], n[1])).name = "Filter_" + n[0]
	foot(tr("Show %d lessons") % Registry.find(find, child.progress, child.day).size(), func() -> void: desk.back(), "Show")


static func name_of(key: String) -> String:
	for n: Array in NAMES:
		if n[0] == key or n[0] == "theme" and key == "topic":
			return n[1]
	return key


## The answer a filter has now, in words.
func said(key: String) -> String:
	if key == "theme" and args.find.has("topic"):
		key = "topic"
	if not args.find.has(key):
		return ""
	if key == "favourites":
		return tr("Only favorites")
	if key == "topic":
		return args.find.topic
	for o: Array in options(key):
		if o[0] == args.find[key]:
			return tr(o[1])
	return str(args.find[key])


func options(key: String) -> Array:
	match key:
		"level":
			return Registry.LEVELS
		"seen":
			return SEEN
		"minutes":
			return [5, 10, 15].map(func(m: int) -> Array: return [m, tr("Up to %d min") % m])
		"age":
			return range(4, 13).map(func(a: int) -> Array: return [a, tr("%d years") % a])
		"together":
			return [[false, tr("Child can do it alone")], [true, tr("Best with an adult or reader")]]
		"chapter":
			var chapters := {}
			for l in Registry.find({"book": args.find.get("book")}):
				chapters[l.story.chapter] = true
			var sorted := chapters.keys()
			sorted.sort()
			return sorted.map(func(c: int) -> Array: return [c, "%s %d" % [args.find.book, c]])
	var within := {}
	if args.find.has("subject") and key in ["skill", "strand", "kind", "area"]:
		within.subject = args.find.subject
	return Registry.values_of(key, within).map(func(v: Array) -> Array: return [v[0], "%s (%d)" % [tr(v[1]), v[2]]])


func pick(key: String, question: String) -> void:
	args.at = 0
	var find: Dictionary = args.find
	if key == "theme": # what a lesson is about, and what it is good for
		var options_of := func(kind: String) -> Array: return Registry.values_of(kind).map(func(v: Array) -> Array: return [[kind, v[0]], "%s (%d)" % [v[1], v[2]]])
		var now: Array = ["topic", find.topic] if find.has("topic") else ["theme", find.theme] if find.has("theme") else []
		ask(question, [[[], "Any"]] + options_of.call("topic") + options_of.call("theme"), now, func(chosen: Array) -> void:
			find.erase("topic")
			find.erase("theme")
			if not chosen.is_empty():
				find[chosen[0]] = chosen[1])
		return
	if key == "favourites":
		set_filter(find, "favourites", null if find.has("favourites") else papers.favourites)
		desk.redraw()
		return
	ask(question, [[null, "Any"]] + options(key), find.get(key), func(value: Variant) -> void: set_filter(find, key, value))


static func set_filter(find: Dictionary, key: String, value: Variant) -> void:
	if value == null:
		find.erase(key)
	else:
		find[key] = value
	if key == "theme":
		find.erase("topic")
	if key == "subject":
		for narrower: String in ["skill", "strand", "area"]:
			find.erase(narrower) # it may not be in the new subject
	elif key == "book":
		find.erase("chapter")
