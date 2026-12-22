class_name PauseMenu
extends ModalPanel
## Pause anywhere. The world stops while this is open. The garden has just
## been saved (`saved`, see Main.open_pause), and the menu says so.


func show_menu(saved := true) -> void:
	var walking := GameState.is_exploring()
	painted_page(674, "meadow", Color("fff5df"))
	get_tree().paused = true
	heading(tr("Resting for a moment"), "bird")
	AudioService.narrate(tr("Resting for a moment."))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	row.add_child(Icon.Glyph.new("yes" if saved else "stop", 34))
	var words := UiStyle.label(tr("Garden saved") if saved else tr("Not saved just now"), "SmallLabel")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	# For a grown-up: the page behind it has its own gate.
	var copy := UiStyle.story_button(tr("Save a copy…"), false, "keep")
	copy.name = "Copy"
	copy.pressed.connect(func() -> void: _sub("open_safety"))
	row.add_child(copy)
	for item: Array in [
		[tr("Keep playing"), close, true, "next"],
	] + ([[tr("Take me home"), _ask_home, false, "home"]] if walking else []) + [
		[tr("Settings"), func() -> void: _sub("open_settings"), false, "settings"],
		[tr("For grown-ups"), func() -> void: _sub("open_parents"), false, "lock"],
		[tr("Save and go to the main menu"), _ask_to_stop, false, "journal"],
	] + ([[tr("Save and close the game"), _ask_to_close, false, "door"]] if Main.can_close_itself() else []):
		var b := UiStyle.story_button(item[0], item[2], item[3])
		b.pressed.connect(item[1])
		content.add_child(b)
		if item[2]:
			b.call_deferred("grab_focus")


func _ask_home() -> void:
	var main := get_tree().get_first_node_in_group("main") as Main
	var root := get_parent()
	close()
	var card := ConfirmCard.new()
	root.add_child(card)
	card.ask(tr("Go back to your cottage? It will still be the same day."), tr("Go home"), tr("Stay here"), main.return_home)


func _ask_to_stop() -> void:
	# The answer must not belong to this menu: it is freed as soon as it closes,
	# and a "Yes" tied to it would silently do nothing.
	var main := get_tree().get_first_node_in_group("main")
	var parent := get_parent()
	close()
	var card := ConfirmCard.new()
	parent.add_child(card)
	card.ask(tr("Go to the main menu? Your garden will be saved."), tr("Yes, save and go"), tr("Keep playing"), Callable(main, "quit_to_title"))


func _ask_to_close() -> void:
	var main := get_tree().get_first_node_in_group("main")
	var parent := get_parent()
	close()
	var card := ConfirmCard.new()
	parent.add_child(card)
	card.ask(tr("Close the game? Your garden will be saved."), tr("Yes, save and close"), tr("Keep playing"), Callable(main, "quit_game"))


func _sub(method: String) -> void:
	close()
	get_tree().call_group("main", method)


func close() -> void:
	get_tree().paused = false
	super.close()
