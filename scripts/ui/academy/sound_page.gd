extends "res://scripts/ui/academy/academy_page.gd"
## Reading aloud, and the way to the rest of the sound and display settings.

func build() -> void:
	title = "Sound"
	preload("res://scripts/ui/voice_picker.gd").build(self)
	var more := list("Display and volume")
	tap(setting(more, "Text size, volume and motion", "Your child can change these from the pause menu too."), "Open", func() -> void: get_tree().call_group("main", "open_settings")).name = "OpenSettings"
