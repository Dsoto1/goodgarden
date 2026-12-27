extends "res://scripts/ui/academy/academy_page.gd"
## What belongs to this device and every garden on it.

func build() -> void:
	title = "This device"
	var all := list("All gardens on this device")
	toggle(all, "Christmas Mode", Settings.get_value(Christmas.KEY), func(on: bool) -> void: Settings.set_value(Christmas.KEY, on), "Snow, lights and carols. Days, letters and lessons stay the same.").name = "Christmas"
	tap(setting(all, "Backup and parent PIN", "Save the gardens as a file, bring one in from another device, or protect these pages with a PIN."), "Open", _leave_for.bind("show_safety")).name = "Backup"
	tap(setting(all, "Preview any day", "Opens a trial garden on any day of the year. Your children’s gardens don’t change."), "Open", _leave_for.bind("open_trial")).name = "AnyDay"
	tap(setting(all, "Learning Orchard (preview)", "A child’s own view of the lessons, and the keepsake for a finished unit. Opens in a trial garden. Children don’t see it in their gardens yet."), "Open", _leave_for.bind("open_orchard_preview")).name = "Orchard"
	note(all, "Everything is stored only on this device. The game sends nothing over the internet.")


func _leave_for(where: String) -> void:
	var tree := get_tree()
	desk.close()
	tree.call_group("main", where)
