extends "res://scripts/ui/academy/academy_page.gd"
## A parent's own notes for the morning letters (parent_letters.gd).

func build() -> void:
	title = "Letters"
	if elsewhere():
		return
	var composer := preload("res://scripts/ui/parent_letters.gd").new()
	composer.panel = desk
	card().add_child(composer)
