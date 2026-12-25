extends "res://scripts/ui/academy/academy_page.gd"
## Something of the family's own: baking, a walk, a book on the sofa.
## args: then (gets the entry), entry (what has been written so far).

func build() -> void:
	title = "Something of our own"
	icon = "home"
	var entry: Dictionary = args.get_or_add("entry", {"minutes": 30, "how": "guided", "together": true})
	var set_words := func(said: String, what: String) -> void: entry[what] = said
	field(self, "What is it?", entry.get("title", ""), Plan.TITLE, set_words.bind("title"), "Bake bread at home").name = "Name"
	field(self, "Words for your child, just as you’d say them", entry.get("words", ""), Plan.WORDS, set_words.bind("words"), "Come find me when you’re ready…").name = "Words"
	field(self, "What you need", entry.get("materials", ""), Plan.NOTE, set_words.bind("materials"), "Flour, water, yeast, a bowl")
	field(self, "Your notes", entry.get("note", ""), Plan.NOTE, set_words.bind("note"))
	var time := flow()
	for m: int in [10, 20, 30, 45, 60]:
		chip(time, tr("%d min") % m, m == entry.minutes, func() -> void:
			entry.minutes = m
			desk.redraw())
	chip(time, "Together", entry.together, func() -> void:
		entry.together = not entry.together
		entry.how = "guided" if entry.together else "planned"
		desk.redraw(), "heart")
	tap(flow(), "Add it", "yes", func() -> void:
		if str(entry.get("title", "")).strip_edges().is_empty():
			desk.say(tr("Give it a name first."))
			return
		desk.answer(args.then, entry), true).name = "Add"
