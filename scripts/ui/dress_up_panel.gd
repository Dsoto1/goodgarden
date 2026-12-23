class_name DressUpPanel
extends ModalPanel
## The peg by the door at home: try on a hat and a shirt. Each choice is put
## on at once (the child can see it behind the card) and kept from day to day.

const Profile := preload("res://scripts/child_profile.gd")
const HATS := [["", "No hat"], ["straw", "Straw hat"], ["cap", "Blue cap"], ["scarf", "Red scarf"], ["crown", "Daisy crown"], ["bow", "Bow"]]
const SHIRTS := [["cloth_cream", "Cream"], ["cloth_red", "Red"], ["cloth_blue", "Blue"], ["cloth_green", "Green"], ["cloth_gold", "Yellow"], ["cloth_purple", "Purple"]]


func show_peg() -> void:
	open(1000)
	content.add_child(UiStyle.label(tr("What will you wear today?"), "PromptLabel"))
	content.add_child(UiStyle.label(tr("A hat"), "SmallLabel"))
	var hats := HATS.duplicate()
	if "bobble" in Profile.offered("hat"):
		hats.append(["bobble", "Warm red hat"]) # the first Christmas present
	content.add_child(_row(hats, "player.hat", ""))
	content.add_child(UiStyle.label(tr("A shirt"), "SmallLabel"))
	content.add_child(_row(SHIRTS, "player.shirt", "cloth_cream", true))
	var done := UiStyle.button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	AudioService.narrate(tr("What will you wear today? Choose a hat, and a shirt."))


func _row(choices: Array, fact: String, default: String, swatches := false) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	var group := ButtonGroup.new()
	var current := str(WorldState.get_fact(fact, default))
	for c: Array in choices:
		var b := UiStyle.button(tr(c[1]), false, str(c[0]) if c[0] else "bare")
		b.add_theme_font_size_override("font_size", mini(32, roundi(26 * UiStyle.text_scale())))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = str(c[0]) == current
		if swatches:
			b.add_theme_color_override("font_color", Palette.color(str(c[0])).darkened(0.35))
		var value := str(c[0])
		b.pressed.connect(func() -> void:
			WorldState.set_fact(fact, value)
			AudioService.play("place")
			AudioService.narrate(tr(c[1]))
			var player := get_tree().get_first_node_in_group("player") as Player
			if player:
				player.refresh_look())
		row.add_child(b)
	return row
