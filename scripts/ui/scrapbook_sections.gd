extends RefCounted
## The scrapbook sorted, so that there is one place to look back: things the
## child made, what they learned, keepsakes and memories. Nothing is kept for
## it. A section is only a way of looking at the journal, and at the learning
## record for lessons done from the orchard, which leave no line in a journal.

const Gate := preload("res://scripts/learning/orchard_gate.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")

## id -> [name, picture]. "" is every page there is.
const SECTIONS := {
	"": ["All my pages", "journal"],
	"made": ["Things I made", "paint"],
	"learned": ["What I learned", "tree"],
	"ribbons": ["My keepsakes", "star"],
	"moments": ["Special memories", "heart"],
}
## Work that leaves something made by hand.
const HANDWORK := ["art.", "practical.making", "practical.home.bake"]
## What an empty section says. No page is owed.
const EMPTY := {
	"made": "What you draw, sew, bake and build comes here.",
	"learned": "The work you do and the stories you hear come here.",
	"ribbons": "When you finish a whole piece of learning, its keepsake comes here.",
	"moments": "Gifts, finds and days with friends come here.",
}


## Sorted pages belong to what is still in preview (orchard_gate.gd).
static func there() -> bool:
	return Gate.open()


static func entries(section: String) -> Array:
	var all: Array = Journal.entries()
	match section:
		"made":
			var known := {}
			return all.filter(func(e: Dictionary) -> bool: return _is_made(e, known))
		"learned":
			return _learned(all)
		"ribbons":
			return all.filter(func(e: Dictionary) -> bool: return e["kind"] == Milestones.KIND and e.get("details") is Dictionary)
		"moments":
			return all.filter(func(e: Dictionary) -> bool: return e["kind"] in ["found", "family"] and Pages.number(e) == 0)
	return all


static func _is_made(e: Dictionary, known: Dictionary) -> bool:
	if Pages.number(e) > 0 or e.get("ref") == "first_picture":
		return true
	var id := str(e.get("ref", ""))
	if e["kind"] != "work" or Content.get_activity(id) == null:
		return false
	if not known.has(id):
		known[id] = WorldState.has_fact("made." + id) or Curriculum.open().links_of(id).any(func(link: Dictionary) -> bool:
			return HANDWORK.any(func(start: String) -> bool: return str(link["skill"]).begins_with(start)))
	return known[id]


## Each piece of work once, where it was last done.
static func _learned(all: Array) -> Array:
	var newest := {} # activity -> entry
	for e: Dictionary in all:
		if e["kind"] == "work" and Content.get_activity(str(e.get("ref", ""))):
			newest.erase(e["ref"]) # so that it moves to the end
			newest[e["ref"]] = e
	var out: Array = newest.values()
	var record := LearningRecord.read(WorldState.to_save())
	var elsewhere := []
	for id: String in record:
		if not newest.has(id) and int(record[id].get("times", 0)) > 0:
			var def := Content.get_activity(id)
			if def:
				elsewhere.append({"day": int(record[id].get("last", Days.current_day)), "kind": "work", "ref": id, "text": TranslationServer.translate("I did “%s”.") % TranslationServer.translate(def.title)})
	if elsewhere.is_empty():
		return out
	# By day, and otherwise as they were: sort_custom alone may swap equal days.
	var rows: Array = (out + elsewhere).map(func(e: Dictionary) -> Array: return [int(e["day"]), e])
	for i in rows.size():
		rows[i].insert(1, i)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	return rows.map(func(row: Array) -> Dictionary: return row[2])
