extends "res://scripts/ui/academy/academy_page.gd"
## What the game does by itself in this child's garden, and for how long.

func build() -> void:
	title = "Play and time"
	if elsewhere():
		return
	var time := card("Time")
	preload("res://scripts/ui/family_controls.gd").build(time)
	var play := list("In the game")
	_switch(play, "Guide bird", "guide_bird", "A small bird shows the way to the next job.")
	_switch(play, "Real-world activities", "real_world_invitations", "Suggests things to try away from the screen.")
	_switch(play, "Pets can follow", "pets_follow", "Your child can take pets along.")
	_switch(play, "Bedtime prayer", "bedtime_prayer", "A short prayer at the end of the day.")


func _switch(into: Control, said: String, key: String, under: String) -> void:
	toggle(into, said, Settings.get_value(key), func(on: bool) -> void: Settings.set_value(key, on), under).name = key
