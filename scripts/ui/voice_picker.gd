extends RefCounted
## "Reading voice" on the grown-ups' page (Parent Garden): turn reading aloud
## on, choose among the voices that run on this device, hear one, and learn
## how to download a softer voice. The choice is kept on this device
## (Settings "reading_voice"), like the other comfort settings.
##
##   const VoicePicker := preload("res://scripts/ui/voice_picker.gd")
##   VoicePicker.build(_body)

const VoiceRanking := preload("res://scripts/voice/voice_ranking.gd")
const CARD := Color("fffdf6")
const HEADING := Color("7a4a24")
const SAMPLE := "Good morning! Shall we see what the garden needs today?"


static func build(parent: VBoxContainer) -> VBoxContainer:
	var card := PanelContainer.new()
	card.name = "ReadingVoice"
	card.add_theme_stylebox_override("panel", UiStyle.card(CARD, 12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 6)
	card.add_child(body)
	fill(body)
	return body


## (Re)builds the card's contents from the voices the device has now.
static func fill(body: VBoxContainer) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var head := UiStyle.label(TranslationServer.translate("Reading voice"))
	head.add_theme_color_override("font_color", HEADING)
	body.add_child(head)
	body.add_child(UiStyle.label(TranslationServer.translate("Words can be read aloud with a voice that runs on this device. Nothing is sent over the internet."), "SmallLabel"))
	var read := UiStyle.toggle_row(TranslationServer.translate("Read words aloud"), Settings.get_value("read_aloud"), func(on: bool) -> void: Settings.set_value("read_aloud", on))
	read.name = "ReadAloud"
	body.add_child(read)

	var choices := AudioService.voice_choices()
	if choices.is_empty():
		var none := UiStyle.label(TranslationServer.translate("No English voice that works without the internet was found on this device yet. Words stay on screen."))
		none.name = "NoVoice"
		body.add_child(none)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var pick := OptionButton.new()
		pick.name = "Voices"
		pick.custom_minimum_size.y = 52
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.add_item(TranslationServer.translate("Best on this device (%s)") % choices[0].label)
		pick.set_item_metadata(0, "")
		var wanted := str(Settings.get_value("reading_voice"))
		for v: Dictionary in choices:
			pick.add_item(v.label)
			pick.set_item_metadata(pick.item_count - 1, v.id)
			if v.id == wanted:
				pick.select(pick.item_count - 1)
		pick.item_selected.connect(func(i: int) -> void:
			Settings.set_value("reading_voice", str(pick.get_item_metadata(i)))
			AudioService.preview_voice(AudioService.voice_in_use(), TranslationServer.translate(SAMPLE)))
		row.add_child(pick)
		var hear := UiStyle.button(TranslationServer.translate("Hear it"), false, "speaker")
		hear.name = "Hear"
		hear.pressed.connect(func() -> void:
			if not AudioService.preview_voice(AudioService.voice_in_use(), TranslationServer.translate(SAMPLE)):
				hear.text = TranslationServer.translate("Turn up Reading voice in Settings"))
		row.add_child(hear)

	var softer := VoiceRanking.could_be_softer(choices)
	if softer and not choices.is_empty():
		var tip := UiStyle.label(TranslationServer.translate("This device only has a basic voice. A softer one is free to download."))
		tip.name = "SofterTip"
		body.add_child(tip)
	var steps := UiStyle.label(VoiceRanking.how_to_get(AudioService.device_kind(), OS.has_feature("web")), "SmallLabel")
	steps.name = "Steps"
	steps.visible = softer
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 8)
	body.add_child(buttons)
	var how := UiStyle.button(TranslationServer.translate("How to add a softer voice"))
	how.name = "HowTo"
	how.pressed.connect(func() -> void: steps.visible = not steps.visible)
	buttons.add_child(how)
	var again := UiStyle.button(TranslationServer.translate("Look for new voices"))
	again.name = "LookAgain"
	again.pressed.connect(func() -> void:
		AudioService.refresh_voices()
		fill.call_deferred(body))
	buttons.add_child(again)
	body.add_child(steps)
