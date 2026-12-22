extends VBoxContainer
## Accessible only inside the grown-up gate.
const Family := preload("res://scripts/family.gd")
const Mail := preload("res://scripts/family_letters.gd")
var panel: ModalPanel
var _anchors: Array[String] = []


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_home()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	panel.refit()
	var scroll := panel.content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0


func _button(row: Control, title: String, icon: String, action: Callable, primary := false) -> Button:
	var b := UiStyle.story_button(title, primary, icon)
	b.pressed.connect(action, CONNECT_DEFERRED)
	row.add_child(b)
	return b


func _home(message := "") -> void:
	_clear()
	if message:
		add_child(UiStyle.label(message, "PromptLabel"))
	add_child(UiStyle.label("Connect this garden", "PromptLabel"))
	add_child(UiStyle.label("Allow one picture gift with a preset note per sibling each game day, both ways. Only the latest stays on display. Disconnecting hides both cards. Anyone here can open any garden.", "SmallLabel"))
	var count := 0
	for slot in range(1, SaveService.GARDENS + 1):
		var person := Family.peer(slot)
		if person.is_empty():
			continue
		count += 1
		var row := HFlowContainer.new()
		add_child(row)
		var connected: bool = not person.token.is_empty()
		_button(row, ("Disconnect " if connected else "Connect ") + person.name, person.icon, _toggle.bind(person), not connected)
		if connected:
			_button(row, "Kindness ideas", "heart", _ideas.bind(person))
			for side in ["sent", "received"]:
				var card: Dictionary = person[side]
				if not card.is_empty():
					var older: bool = person.older if side == "sent" else Settings.get_value("work_level") == "older"
					add_child(UiStyle.label(("%s %s · %s · %s" % ["To" if side == "sent" else "From", person.name, Family.GIFTS[card.gift], Family.words(card.note, card.older, older)]), "SmallLabel"))
	if count == 0:
		add_child(UiStyle.label("To add a sibling, choose Family gardens on the title screen. You can still build a tree here.", "SmallLabel"))
	add_child(UiStyle.label("Our family tree", "PromptLabel"))
	add_child(UiStyle.label("One shared tree on this device. Only show it to gardens that share these relationships. Use familiar names, not private details. The tree and connections aren’t in garden backups.", "SmallLabel"))
	var allow := CheckButton.new()
	allow.text = "Show the tree in this garden"
	allow.custom_minimum_size.y = 58
	allow.button_pressed = Family.can_read()
	allow.toggled.connect(Family.share_tree)
	add_child(allow)
	_button(self, "Add a relative", "tree", _edit.bind({}), true)
	var names := {"": "the children"}
	for p in Family.tree():
		names[p.id] = p.name
		var row := HBoxContainer.new()
		add_child(row)
		var title := UiStyle.label("%s · %s of %s" % [p.name, p.role, names.get(p.of, "the children")], "SmallLabel")
		title.auto_translate = false
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(title)
		_button(row, "Edit", "flower" if p.remembered else "leaf", _edit.bind(p))


func _toggle(person: Dictionary) -> void:
	var ok := Family.toggle(person)
	_home("" if ok else "This garden changed. Please choose again.")


func _ideas(person: Dictionary) -> void:
	_clear()
	add_child(UiStyle.label("For this gardener to do for " + person.name, "PromptLabel"))
	add_child(UiStyle.label("Choose one for the next available weekday letter. Edit or remove it in Letters. Disconnecting won’t erase a letter.", "SmallLabel"))
	var older: bool = Settings.get_value("work_level") == "older"
	var ideas := [
		"Ask %s what they would like to play and let them teach you." if older else "Let %s pick a game to play together.",
		"Ask %s what would help today. Could you do one small part together?" if older else "Help %s put away a toy.",
		"Draw a picture of a happy time with %s and tell them why you remember it." if older else "Draw a sunny picture for %s."
	]
	for i in ideas.size():
		var text: String = ideas[i] % person.name
		add_child(UiStyle.label(text, "LetterLabel"))
		_button(self, "Add to letter", ["kite", "heart", "paint"][i], _assign.bind(text))
	_button(self, "Back", "back", _home)


func _assign(text: String) -> void:
	_home("Added to Letters." if Mail.write(text) else "No space for another letter. Check Letters.")


func _edit(person: Dictionary) -> void:
	_clear()
	var id: String = person.get("id", "")
	add_child(UiStyle.label("Someone in our family", "PromptLabel"))
	var nickname := LineEdit.new()
	nickname.placeholder_text = "Name the children know, like Grandma Rose"
	nickname.max_length = 32
	nickname.text = person.get("name", "")
	nickname.custom_minimum_size.y = 58
	add_child(nickname)
	var row := HFlowContainer.new()
	add_child(row)
	var role := OptionButton.new()
	for title in Family.RELATIONS:
		role.add_item(title)
	role.select(Family.RELATIONS.find(person.get("role", "Parent")))
	role.custom_minimum_size.y = 58
	row.add_child(role)
	var of := UiStyle.label(" of ")
	of.autowrap_mode = TextServer.AUTOWRAP_OFF
	of.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(of)
	var anchor := OptionButton.new()
	anchor.custom_minimum_size.y = 58
	row.add_child(anchor)
	anchor.add_item("the children")
	_anchors = [""]
	var blocked := [] if id.is_empty() else Family.branch(id)
	for p in Family.tree():
		if p.id not in blocked:
			anchor.add_item(p.name)
			_anchors.append(p.id)
	anchor.select(_anchors.find(person.get("of", "")))
	var origin := LineEdit.new()
	origin.placeholder_text = "Where they grew up, like the mountains of Peru (optional)"
	origin.max_length = 56
	origin.text = person.get("origin", "")
	origin.custom_minimum_size.y = 58
	add_child(origin)
	var memory := LineEdit.new()
	memory.placeholder_text = "A place, family tradition or little memory (optional)"
	memory.max_length = 160
	memory.text = person.get("story", "")
	memory.custom_minimum_size.y = 58
	add_child(memory)
	var remembered := CheckButton.new()
	remembered.text = "Show “In loving memory” with a flower"
	remembered.custom_minimum_size.y = 58
	remembered.button_pressed = person.get("remembered", false)
	add_child(remembered)
	var actions := HFlowContainer.new()
	add_child(actions)
	var save := _button(actions, "Save to tree", "tree", func() -> void:
		if Family.store_person(id, nickname.text, Family.RELATIONS[role.selected], _anchors[anchor.selected], memory.text, remembered.button_pressed, origin.text):
			_home("Saved to the family tree."), true)
	save.disabled = nickname.text.strip_edges().is_empty()
	nickname.text_changed.connect(func(v: String) -> void: save.disabled = v.strip_edges().is_empty())
	_button(actions, "Cancel", "back", _home)
	if not id.is_empty():
		if blocked.size() > 1:
			add_child(UiStyle.label("Move the relatives connected to this person before removing them.", "SmallLabel"))
		else:
			_button(actions, "Remove…", "door", _confirm.bind(person))


func _confirm(person: Dictionary) -> void:
	_clear()
	add_child(UiStyle.label("Remove %s and their story from the shared tree?" % person.name))
	_button(self, "Keep", "heart", _home)
	_button(self, "Remove", "door", func() -> void:
		Family.remove_person(person.id)
		_home())
