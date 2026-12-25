extends "res://scripts/ui/academy/academy_page.gd"
## Every filter there is, one line each. args: find, shared with the library.

const Lessons := preload("res://scripts/ui/academy/lessons_page.gd")
const NAMES := [
	["area", "School subject", "book"], ["skill", "A certain skill", "yes"], ["strand", "Kind of learning", "leaf"], ["kind", "What the hands do", "hammer"],
	["seen", "What your child has done", "seedling"], ["place", "Where in the valley", "map"], ["minutes", "How long", "sun"],
	["age", "Age", "child"], ["season", "Season", "tree"], ["together", "Alone or with a reader", "heart"],
	["book", "Book of the Bible", "bible"], ["chapter", "Chapter", "bible"], ["theme", "Theme", "wonder"], ["favourites", "Favourites", "star"],
]


func build() -> void:
	title = "Find a certain kind of lesson"
	icon = "settings"
	var find: Dictionary = args.find
	var g := grid(columns(2))
	for n: Array in NAMES:
		if n[0] == "chapter" and not find.has("book") or n[0] == "area" and options("area").is_empty():
			continue
		var value := said(n[0])
		row(g, n[1], value if not value.is_empty() else tr("any"), n[2], _pick.bind(n), CHOSEN if not value.is_empty() else CARD)
	tap(flow(), tr("Show %d lessons") % Registry.find(find, child.progress, child.day).size(), "book", func() -> void: desk.back(), true)


## The answer a filter has now, in words.
func said(key: String) -> String:
	if not args.find.has(key):
		return ""
	if key == "favourites":
		return tr("only favourites")
	for o: Array in options(key):
		if o[0] == args.find[key]:
			return tr(o[1])
	return str(args.find[key])


func options(key: String) -> Array:
	match key:
		"seen":
			return Lessons.SEEN
		"minutes":
			return [5, 10, 15].map(func(m: int) -> Array: return [m, tr("up to %d min") % m])
		"age":
			return range(4, 13).map(func(a: int) -> Array: return [a, tr("%d years") % a])
		"together":
			return [[false, tr("A child can do it alone")], [true, tr("Better with somebody who reads")]]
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


func _pick(n: Array) -> void:
	if n[0] == "favourites":
		Lessons.set_filter(args.find, "favourites", null if args.find.has("favourites") else papers.favourites)
		desk.redraw()
		return
	ask(n[1], [[null, "Any"]] + options(n[0]), args.find.get(n[0]), func(value: Variant) -> void: Lessons.set_filter(args.find, n[0], value))
