class_name CollectionStars
extends Node
## Watches the "Things I've Found" page. When a whole section is found (every
## place, every fish...), the child gets a star: a happy caption, a line in
## the journal and a `stars.<section>` fact. Each star is given only once.

## What the caption says for each finished section.
const CHEERS := {
	"places": "You've been to every place in the valley!",
	"animals": "You've petted every kind of animal!",
	"wonders": "You've found every wonder along the roads!",
	"seeds": "You've found every kind of seed!",
	"eggs": "You've found every egg the hens hid!",
	"fish": "You've caught every kind of fish, and let them all go!",
	"signs": "You've mended the sign at every pen!",
}

var _pending := false


func _ready() -> void:
	WorldState.fact_changed.connect(_on_fact)
	Journal.entry_added.connect(_on_entry)
	Discovery.discovered.connect(_on_place)


func _on_fact(key: String, _value: Variant) -> void:
	if not key.begins_with("stars."):
		_check_soon()


func _on_entry(_entry: Dictionary) -> void:
	_check_soon()


func _on_place(_id: String) -> void:
	_check_soon()


## Checks once, after whatever is changing now has settled.
func _check_soon() -> void:
	if _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		check()).call_deferred()


## Gives any stars now earned; returns the keys of the new ones.
func check() -> Array[String]:
	var earned: Array[String] = []
	for section: Array in JournalPanel.found_sections():
		var key := str(section[2])
		if WorldState.has_fact("stars." + key):
			continue
		var items: Array = section[1]
		if items.is_empty() or items.any(func(i: Array) -> bool: return not i[2]):
			continue
		WorldState.set_fact("stars." + key, Days.current_day)
		var cheer := tr(str(CHEERS.get(key, "You found them all!")))
		Journal.add("found", "★ " + cheer, "star_" + key)
		get_tree().call_group("main", "show_caption", "★ " + cheer + " " + tr("A star for your journal!"), 5.0)
		earned.append(key)
	return earned


static func has_star(key: String) -> bool:
	return WorldState.has_fact("stars." + key)
