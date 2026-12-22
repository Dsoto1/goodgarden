extends ModalPanel

const Pin := preload("res://scripts/parent_pin.gd")
const Backup := preload("res://scripts/garden_backup.gd")
const Profile := preload("res://scripts/child_profile.gd")
var restored := false
var _expected := ""
var _callback: JavaScriptObject
var _notice: Label
var _pending: Array = []


func _page(page_title: String) -> void:
	if not content:
		painted_page(900, "desk")
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_button_rows.clear()
	heading(page_title, "lock")
	_notice = UiStyle.label("", "SmallLabel")
	_notice.visible = false
	content.add_child(_notice)
	refit()


func _say(words: String) -> void:
	_notice.text = words
	_notice.visible = true
	refit()


func _button(words: String, action: Callable, icon := "") -> void:
	var b := UiStyle.story_button(words, false, icon)
	b.pressed.connect(action)
	content.add_child(b)


func _footer(home := false) -> void:
	var b := UiStyle.story_button("Done" if home else "Back", true)
	b.pressed.connect(close if home else show_home)
	add_buttons([b])


func show_home() -> void:
	_page("Parent Garden")
	_expected = Pin.read()
	content.add_child(UiStyle.label("The PIN protects grown-up actions on this device. Children can still choose any garden.", "SmallLabel"))
	_button("Set parent PIN" if _expected.is_empty() else "Change parent PIN", _setup, "lock")
	if not _expected.is_empty():
		_button("Turn off PIN…", _remove)
	content.add_child(UiStyle.label("Back up all gardens, including names and letters. Keep the file somewhere private, away from this device. The file is not encrypted.", "SmallLabel"))
	_button("Save a family backup", _export, "journal")
	if Settings.garden_active:
		content.add_child(UiStyle.label("To restore, save and return to the main menu, then choose Parent PIN and backups.", "SmallLabel"))
	else:
		_button("Restore from a backup…", _pick, "seedling")
	_footer(true)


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
	_page("Set a six-digit parent PIN")
	var first := _field("New PIN")
	var second := _field("Repeat PIN")
	_button("Continue", func() -> void:
		if not Pin.valid(first.text) or first.text != second.text:
			_say("Enter the same six digits in both boxes.")
			return
		var code := Crypto.new().generate_random_bytes(8).hex_encode()
		var record := Pin.record(first.text, code)
		first.clear()
		second.clear()
		_page("Keep your recovery code")
		content.add_child(UiStyle.label("Write this down privately. If you forget your PIN, enter this code to unlock the parent page. It won’t be shown again."))
		content.add_child(UiStyle.label("%s-%s-%s-%s" % [code.left(4), code.substr(4, 4), code.substr(8, 4), code.right(4)], "HeadingLabel"))
		_button("I saved the code. Set PIN", _commit.bind(record), "lock")
		_footer())
	_footer()


func _remove() -> void:
	_page("Turn off the PIN?")
	content.add_child(UiStyle.label("Anyone who holds the button for three seconds will be able to change parent settings and restart gardens."))
	_button("Turn off PIN", _commit.bind(""))
	_footer()


func _commit(value: String) -> void:
	if Pin.store(value, _expected):
		show_home()
		_say("Three-second hold restored." if value.is_empty() else "PIN saved. Choose Done to lock the parent page.")
	else:
		_say("Couldn’t update parent access. Close this page and check your storage.")


func _export() -> void:
	if Settings.garden_active and not SaveService.save_game():
		_say("Couldn’t save the open garden. Check storage and other open tabs.")
		return
	var gardens := []
	var skipped := 0
	for slot in range(1, SaveService.GARDENS + 1):
		var data := SaveService.garden_data(slot)
		if data.has("unavailable"):
			skipped += 1
		elif not data.is_empty():
			# Slot one can inherit preferences from pre-profile installations.
			# Make those choices portable even on a fresh device.
			if slot == 1:
				for key: String in Settings.PERSONAL:
					if not data.world.has("family.settings." + key):
						data.world["family.settings." + key] = Settings.device_value(key)
			gardens.append(data)
	if gardens.is_empty():
		_say("No readable gardens to back up yet.")
		return
	var text := Backup.pack(gardens)
	if Backup.unpack(text).size() != gardens.size():
		_say("Backup could not be verified. Keep your current gardens on this device.")
		return
	var filename := "good-garden-" + Time.get_datetime_string_from_system().replace(":", "-") + ".json"
	var info := "Gardens included: %d." % gardens.size()
	if skipped:
		info += " Couldn’t read %d other gardens." % skipped
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), filename, "application/json")
		_say(info + " Check Downloads for the file before clearing any data.")
	else:
		var dialog := _dialog(FileDialog.FILE_MODE_SAVE_FILE)
		dialog.current_file = filename
		dialog.file_selected.connect(func(path: String) -> void:
			if FileAccess.file_exists(path):
				_say("Choose a new filename to keep the previous backup safe.")
				return
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f:
				f.store_string(text)
				f.close()
			_say(info + " Backup verified." if f and FileAccess.get_file_as_string(path) == text else "Couldn’t save the backup. Choose another folder."))


func _dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = mode
	dialog.add_filter("*.json", "Garden backup")
	add_child(dialog)
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dialog.popup_centered_ratio(0.85)
	return dialog


func _pick() -> void:
	if not Backup.vacant():
		_say("All six gardens are in use. Restore on another device or browser profile to keep them safe.")
		return
	_say("Choose a backup your family saved. You’ll review it before restoring.")
	if OS.has_feature("web"):
		_callback = JavaScriptBridge.create_callback(_picked)
		JavaScriptBridge.eval("""
		window.goodGardenPicker = { open(done, limit) {
		  const el = document.createElement('input');
		  el.type = 'file';
		  el.accept = '.json,application/json';
		  el.onchange = async () => {
		    const file = el.files[0];
		    try { done(file && file.size <= limit ? await file.text() : ''); }
		    catch { done(''); }
		  };
		  el.click();
		}};
		""", true)
		JavaScriptBridge.get_interface("goodGardenPicker").open(_callback, Backup.MAX_BYTES)
	else:
		_dialog(FileDialog.FILE_MODE_OPEN_FILE).file_selected.connect(func(path: String) -> void:
			var f := FileAccess.open(path, FileAccess.READ)
			_preview(f.get_as_text() if f and f.get_length() <= Backup.MAX_BYTES else ""))


func _picked(args: Array) -> void:
	_preview(str(args[0]))


func _preview(text: String) -> void:
	_pending = Backup.unpack(text)
	if _pending.is_empty():
		_say("This file is damaged, too large or incompatible. No gardens changed.")
		return
	_list()


func _list() -> void:
	_page("Which garden would you like to restore?")
	content.add_child(UiStyle.label("Each restore makes a separate copy in an empty spot. Your existing gardens stay as they are.", "SmallLabel"))
	for i in _pending.size():
		var data: Dictionary = _pending[i]
		var child := Profile.clean(data.world.get("player.name", ""))
		var label := "%s  ·  Day %d" % [child if child else "Gardener", int(data.days.current_day)]
		_button(label, _confirm.bind(i, label), "seedling")
	_footer()


func _confirm(index: int, label: String) -> void:
	var slot := Backup.vacant()
	if not slot:
		show_home()
		_say("All six gardens are in use.")
		return
	_page("Restore a copy?")
	content.add_child(UiStyle.label("%s will go into empty garden %d." % [label, slot]))
	_button("Restore this garden", func() -> void:
		var ok := _expected == Pin.read() and Backup.install(slot, _pending[index])
		if ok:
			restored = true
			_pending.remove_at(index)
		if ok and not _pending.is_empty() and Backup.vacant():
			_list()
		else:
			show_home()
		if ok:
			_say("Restored %s." % label)
		else:
			_say("Couldn’t verify the restore. Check storage and the garden list before trying again."), "yes")
	_footer()
