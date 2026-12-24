class_name PauseMenu
extends ModalPanel
## Pause anywhere. The world stops while this is open. The garden has just
## been saved (`saved`, see Main.open_pause), and the menu says so.


const Album := preload("res://scripts/ui/scrapbook.gd")
const Garden := preload("res://scripts/world/cottage_garden.gd")


var _keepsake: Album.Print
var _book: Button


func _memories() -> void:
	# Keep the game paused, even halfway through an activity. Return
	# directly to the new favourite without building another portrait.
	hide()
	set_process_unhandled_input(false)
	var journal := JournalPanel.new()
	get_parent().add_child(journal)
	journal.closed.connect(func() -> void:
		show()
		_update_print()
		set_process_unhandled_input(true)
		_focus_button.call_deferred(_book), CONNECT_ONE_SHOT)
	journal.show_journal(true)


func _update_print() -> void:
	var i := Album.favourite()
	var e := Journal.entries()[i] if not Journal.entries().is_empty() else {"kind":"invitation"}
	_keepsake.design = e.get("details",{}).get("design",[])
	_keepsake.motif = Album.Pages.motif(e)
	_keepsake.photo = Album.picture(e)
	_keepsake.seal = Album.token(e)
	_keepsake.chosen = i >= 0
	_keepsake.queue_redraw()


func _my_garden() -> VBoxContainer:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 356
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	var face := Control.new()
	face.custom_minimum_size.y = 151
	face.draw.connect(func() -> void:
		var c := face.size * .5
		face.draw_circle(c, 73, Color("b07042"))
		face.draw_circle(c, 70, Color("ffecb7"))
		face.draw_circle(c, 64, Color("c4dfd6"))
		Icon.draw(face, "leaf", Rect2(c+Vector2(-100,4),Vector2(60,60)))
		Icon.draw(face, "flower", Rect2(c+Vector2(42,14),Vector2(56,56))))
	side.add_child(face)
	var holder := Control.new()
	Album.Story.place(face,holder,.31,0,.38,1)
	# Mount before composing the SubViewport. Its only frame is painted
	# while the main camera is asleep behind this page.
	holder.ready.connect(func() -> void: Album.portrait(holder), CONNECT_ONE_SHOT)
	var title := UiStyle.label(Garden.garden_name(), "HeadingLabel")
	title.add_theme_font_size_override("font_size", 35)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color("185346"))
	side.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(row)
	var weather := "snowman" if Days.snowing() else ("rain" if Days.raining() else "sun")
	row.add_child(Icon.Glyph.new(weather,42))
	var date := UiStyle.label(tr(Days.weekday_name(Days.current_day)) + " · " + (tr("Christmas") if Christmas.on() else tr(Days.season())))
	date.autowrap_mode = TextServer.AUTOWRAP_OFF
	date.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	date.add_theme_font_size_override("font_size", 26)
	row.add_child(date)
	var hit := Album.Story.hit(tr("Open my scrapbook"))
	hit.custom_minimum_size.y = 178
	_keepsake = Album.Print.new()
	_update_print()
	side.add_child(hit)
	Album.Story.place(hit, _keepsake, 0, 0, 1, 1)
	hit.pressed.connect(_memories)
	_book = UiStyle.story_button(tr("My scrapbook"), false, "journal")
	_book.add_theme_font_size_override("font_size", 26)
	_book.pressed.connect(_memories)
	side.add_child(_book)
	return side


func show_menu(saved := true) -> void:
	var walking := GameState.is_exploring()
	painted_page(1032, "meadow", Color("fff5df"))
	get_tree().paused = true
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 26)
	content.add_child(spread)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 11)
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	spread.add_child(_my_garden())
	spread.add_child(buttons)
	var rest := UiStyle.label(tr("Resting for a moment"), "HeadingLabel")
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rest.add_theme_color_override("font_color",Color("185346"))
	buttons.add_child(rest)
	AudioService.narrate(tr("Resting for a moment."))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	buttons.add_child(row)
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
		buttons.add_child(b)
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
