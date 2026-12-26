extends "res://scripts/ui/academy/academy_page.gd"
## Siblings, the family tree and who lives in the village (family_setup.gd).
## args: house, to begin with who lives in the village.

func build() -> void:
	title = "Siblings and family tree"
	if elsewhere():
		return
	var family := preload("res://scripts/ui/family_setup.gd").new()
	family.panel = desk
	family.house_first = args.get("house", false)
	args.erase("house")
	card().add_child(family)
