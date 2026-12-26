extends ModalPanel
## Save or bring in a garden: a grown-up keeps a copy of the gardens as a
## file, or opens one from another device. The parent PIN lives here too.
## Bringing in always fills an empty spot and never changes a garden that is
## already here, so it is offered only from the main menu.

signal open_garden(slot: int)

const Pin := preload("res://scripts/parent_pin.gd")
const Backup := preload("res://scripts/garden_backup.gd")
const Profile := preload("res://scripts/child_profile.gd")
const Files := preload("res://scripts/web_files.gd")
var restored := false
var _expected := ""
var _notice: Label
var _pending: Array = []
var _family := {} # what the gardens of that copy share
var _unread := 0 # gardens here that can't be read, and so can't be copied


func _page(page_title: String) -> void:
	if not content:
		painted_page(900, "desk")
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_button_rows.clear()
	heading(page_title, "lock")
	_notice = UiStyle.label("")
	_notice.add_theme_color_override("font_color", UiStyle.LEAF_DARK)
	_notice.visible = false
	content.add_child(_notice)
	refit()


func _say(words: String) -> void:
	_notice.text = words
	_notice.visible = true
	refit()


func _button(words: String, action: Callable, icon := "", primary := false, into: Control = null) -> Button:
	var b := UiStyle.story_button(words, primary, icon)
	b.pressed.connect(action)
	(into if into else content).add_child(b)
	return b


func _footer(home := false) -> void:
	var b := UiStyle.story_button(tr("Done") if home else tr("Back"), home, "yes" if home else "back")
	b.pressed.connect(close if home else show_home)
	add_buttons([b])


func show_home() -> void:
	_page(tr("Save or bring in a garden"))
	_expected = Pin.read()
	var web := OS.has_feature("web")
	content.add_child(UiStyle.label(tr("Gardens save by themselves while you play, in this browser on this device.") if web else tr("Gardens save by themselves while you play, on this device."), "SmallLabel"))
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 14)
	content.add_child(both)
	_tile(both, "keep", tr("Save a copy"), tr("One file with everything in it: letters, pets, names, lesson plans and units. Keep it somewhere private, for another device or just in case."), _choose_copy)
	if Settings.garden_active:
		_tile(both, "bring", tr("Bring in a garden"), tr("Open a copy you saved, here or on another device. You do that from the main menu. This garden is saved first."), _to_menu, tr("Go to the main menu"))
	else:
		_tile(both, "bring", tr("Bring in a garden"), tr("Open a copy you saved, here or on another device. It gets its own spot. The gardens you have stay as they are."), _pick)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	var words := UiStyle.label(tr("A parent PIN keeps children out of this page.") if _expected.is_empty() else tr("The parent PIN is on."), "SmallLabel")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	if not _expected.is_empty():
		_button(tr("Turn off…"), _remove, "", false, row)
	_button(tr("Set a PIN…") if _expected.is_empty() else tr("Change it…"), _setup, "lock", false, row)
	_footer(true)


## One of the two things to do: a picture, a sentence and its button.
func _tile(row: Control, icon: String, title: String, about: String, action: Callable, words := "") -> void:
	var tile := PanelContainer.new()
	var paper := UiStyle.card(Color("fffaf0"), 16)
	paper.border_color = UiStyle.PAPER_EDGE
	paper.shadow_size = 0
	tile.add_theme_stylebox_override("panel", paper)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_stretch_ratio = 1.0
	tile.custom_minimum_size.x = 420
	row.add_child(tile)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	tile.add_child(col)
	var picture := Icon.Glyph.new(icon, 60)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(picture)
	var text := UiStyle.label(about, "SmallLabel")
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(text)
	_button(title if words.is_empty() else words, action, "", true, col)


func _field(hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.secret = true
	field.max_length = 6
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.custom_minimum_size.y = 62
	content.add_child(field)
	return field


func _setup() -> void:
	_page(tr("Set a six-digit parent PIN"))
	content.add_child(UiStyle.label(tr("It guards the grown-ups’ pages on this device. Children can still choose any garden."), "SmallLabel"))
	var first := _field(tr("New PIN"))
	var second := _field(tr("Repeat PIN"))
	_button(tr("Continue"), func() -> void:
		if not Pin.valid(first.text) or first.text != second.text:
			_say(tr("Enter the same six digits in both boxes."))
			return
		var code := Crypto.new().generate_random_bytes(8).hex_encode()
		var record := Pin.record(first.text, code)
		first.clear()
		second.clear()
		_page(tr("Keep your recovery code"))
		content.add_child(UiStyle.label(tr("Write this down privately. If you forget your PIN, enter this code to unlock the parent page. It won’t be shown again.")))
		content.add_child(UiStyle.label("%s-%s-%s-%s" % [code.left(4), code.substr(4, 4), code.substr(8, 4), code.right(4)], "HeadingLabel"))
		_button(tr("I saved the code. Set PIN"), _commit.bind(record), "lock")
		_footer())
	_footer()


func _remove() -> void:
	_page(tr("Turn off the PIN?"))
	content.add_child(UiStyle.label(tr("Anyone who holds the button for three seconds will be able to change parent settings and restart gardens.")))
	_button(tr("Turn off PIN"), _commit.bind(""))
	_footer()


func _commit(value: String) -> void:
	if Pin.store(value, _expected):
		show_home()
		_say(tr("Three-second hold restored.") if value.is_empty() else tr("PIN saved. Choose Done to lock the parent page."))
	else:
		_say(tr("Couldn’t update parent access. Close this page and check your storage."))


# --- Save a copy ----------------------------------------------------------------

## Every garden here that can be read, as {slot, data}.
func _gardens() -> Array:
	var out := []
	_unread = 0
	for slot in range(1, SaveService.GARDENS + 1):
		var data := SaveService.garden_data(slot)
		if data.has("unavailable"):
			_unread += 1
		if data.is_empty() or data.has("unavailable"):
			continue
		# Slot one can inherit preferences from pre-profile installations.
		# Make those choices portable even on a fresh device.
		if slot == 1:
			for key: String in Settings.PERSONAL:
				if not data.world.has("family.settings." + key):
					data.world["family.settings." + key] = Settings.device_value(key)
		out.append({"slot": slot, "data": data})
	return out


## "Fern  ·  Day 97", or "Garden 2  ·  Day 5" for a child without a name.
static func title_of(data: Dictionary, slot := 0) -> String:
	var child := Profile.clean(str(data.world.get("player.name", "")))
	if child.is_empty():
		child = TranslationServer.translate("Garden %d") % slot if slot else TranslationServer.translate("A garden")
	return "%s  ·  %s" % [child, TranslationServer.translate("Day %d") % int(data.days.current_day)]


func _choose_copy() -> void:
	if Settings.garden_active and not SaveService.save_game():
		_say(tr("Couldn’t save the open garden. Check storage and other open tabs."))
		return
	var gardens := _gardens()
	if gardens.is_empty():
		_say(tr("There is no garden to copy yet.") + _left_out())
	elif gardens.size() == 1:
		_copy(gardens)
	else:
		_page(tr("Which gardens go in the copy?"))
		if _unread:
			_say(_left_out().strip_edges())
		_button(tr("All of them"), _copy.bind(gardens), "keep", true)
		for g: Dictionary in gardens:
			_button(title_of(g.data, g.slot), _copy.bind([g]), "seedling")
		_footer()


## A copy must not look complete when it isn't.
func _left_out() -> String:
	return " " + tr("Gardens that could not be read, and are not in it: %d.") % _unread if _unread else ""


func _copy(gardens: Array) -> void:
	var text := Backup.pack(gardens.map(func(g: Dictionary) -> Dictionary: return LearningPlan.with_waiting(g.slot, g.data)), LearningPlan.family())
	if Backup.unpack(text).size() != gardens.size():
		_say(tr("The copy could not be checked. Keep your gardens on this device."))
		return
	var filename := "good-garden-" + Time.get_datetime_string_from_system().replace(":", "-") + ".json"
	if OS.has_feature("web"):
		Files.give(text, filename, _handed_over)
		return
	var dialog := _dialog(FileDialog.FILE_MODE_SAVE_FILE)
	dialog.current_file = filename
	dialog.file_selected.connect(func(path: String) -> void:
		if FileAccess.file_exists(path):
			_say(tr("Choose a new filename to keep the previous copy safe."))
			return
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text)
			f.close()
		_handed_over("saved" if f and FileAccess.get_file_as_string(path) == text else "failed"))


func _handed_over(how: String) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	show_home()
	_say(str({
		"shared": tr("The copy is on its way. Keep the file somewhere private: it has names and letters in it."),
		"downloaded": tr("Look for the copy in your Downloads. Keep it somewhere private: it has names and letters in it."),
		"saved": tr("Copy saved. Keep it somewhere private: it has names and letters in it."),
		"cancelled": tr("No copy was made."),
	}.get(how, tr("Couldn’t save the copy. Choose another folder."))) + (_left_out() if how in ["shared", "downloaded", "saved"] else ""))


func _dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = mode
	dialog.add_filter("*.json", tr("Garden copy"))
	add_child(dialog)
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dialog.popup_centered_ratio(0.85)
	return dialog


# --- Bring in a garden ------------------------------------------------------------

func _to_menu() -> void:
	close()
	get_tree().call_group("main", "leave_for_safety")


func _pick() -> void:
	if not Backup.vacant():
		_say(tr("All six gardens are in use. Bring this one in on another device to keep them safe."))
		return
	if OS.has_feature("web"):
		Files.pick(Backup.MAX_BYTES, _preview)
	else:
		_dialog(FileDialog.FILE_MODE_OPEN_FILE).file_selected.connect(func(path: String) -> void:
			var f := FileAccess.open(path, FileAccess.READ)
			_preview(f.get_as_text() if f and f.get_length() <= Backup.MAX_BYTES else ""))


func _preview(text: String) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_pending = Backup.unpack(text)
	_family = Backup.family_of(text)
	if _pending.is_empty():
		show_home()
		_say(tr("That file isn’t a garden this game can open. Nothing was changed."))
	elif _pending.size() == 1:
		_confirm(0)
	else:
		_list()


func _list() -> void:
	_page(tr("Which garden would you like to bring in?"))
	content.add_child(UiStyle.label(tr("Each one gets its own empty spot. The gardens you have stay as they are."), "SmallLabel"))
	for i in _pending.size():
		_button(title_of(_pending[i]), _confirm.bind(i), "seedling")
	_footer()


func _confirm(index: int) -> void:
	var slot := Backup.vacant()
	if not slot:
		show_home()
		_say(tr("All six gardens are in use."))
		return
	var label := title_of(_pending[index])
	_page(tr("Bring in this garden?"))
	content.add_child(UiStyle.label(label, "HeadingLabel"))
	var where := tr("It goes into spot %d, which is empty.") % slot
	if not _gardens().is_empty():
		where += " " + tr("The gardens you have stay as they are.")
	content.add_child(UiStyle.label(where))
	_button(tr("Bring it in"), _install.bind(slot, index), "bring", true)
	_footer()


func _install(slot: int, index: int) -> void:
	var label := title_of(_pending[index])
	# Its plan names learning units. They come first, so that it finds them.
	var papers: RefCounted = load("res://scripts/academy/family_papers.gd").open()
	var had: int = papers.units.size() + papers.templates.size()
	var names: Dictionary = papers.bring(_family)
	if _expected != Pin.read() or not Backup.install(slot, LearningPlan.with_units(_pending[index], papers.known_as.bind(names))):
		show_home()
		_say(tr("Couldn’t bring it in. Check storage and the garden list before trying again."))
		return
	if not _family.is_empty():
		papers.save()
	restored = true
	_pending.remove_at(index)
	_page(tr("%s is here now") % label)
	content.add_child(UiStyle.label(tr("From now on you find it in the main menu, with your other gardens.") if _gardens().size() > 1 else tr("From now on you find it in the main menu.")))
	if papers.units.size() + papers.templates.size() > had:
		content.add_child(UiStyle.label(tr("Its learning units and kept weeks are in the Parent Academy.")))
	_button(tr("Open this garden"), func() -> void:
		restored = false # the main menu is about to go
		close()
		open_garden.emit(slot), "next", true)
	if not _pending.is_empty() and Backup.vacant():
		_button(tr("Bring in another one"), _list, "bring")
	_footer(true)
