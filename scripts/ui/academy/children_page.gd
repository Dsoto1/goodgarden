extends "res://scripts/ui/academy/academy_page.gd"
## Whose papers to open. One child at a time, and nobody beside another.

func build() -> void:
	title = "Who are you planning for?"
	icon = "tree"
	words(self, "Each child has a plan and records of their own. Opening one here doesn’t open or change their garden.", "SmallLabel")
	for one: Dictionary in desk.children:
		row(self, one.name, tr("Garden day %d") % one.day + ("  ·  " + tr("their garden is open now") if one.open else ""), one.icon, func() -> void:
			desk.use_child(one)
			desk.go("home"), CHOSEN if one.key == child.key else CARD, true)
