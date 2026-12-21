class_name PictureCard
extends PanelContainer
## A picture card that pops up at the top of the screen for a few seconds:
## a drawing of something just found (a fish, a hidden egg) and its name,
## with "New!" the first time.

## Makes a card around `picture` (a Control that draws itself).
static func make(picture: Control, title: String, first: bool) -> PictureCard:
	var card := PictureCard.new()
	card.name = "PictureCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UiStyle.card(Color("fbf3dc"), 18))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(col)
	if first:
		var new := UiStyle.label(TranslationServer.translate("New!"), "SmallLabel")
		new.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		new.autowrap_mode = TextServer.AUTOWRAP_OFF
		new.add_theme_color_override("font_color", Color("c0582f"))
		col.add_child(new)
	picture.custom_minimum_size = Vector2(220, 120)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(picture)
	var label := UiStyle.label(title, "HeadingLabel")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(label)
	return card


## Shows `card` at the top of the screen, then lets it fade away.
static func pop(tree: SceneTree, card: PictureCard, seconds := 3.6) -> PictureCard:
	tree.call_group("main", "add_overlay", card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	_below_caption(tree, card)
	# The caption may still be growing to fit its words this frame.
	(func() -> void: if is_instance_valid(card): _below_caption(tree, card)).call_deferred()
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * 0.6
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.2)
	tw.tween_interval(seconds)
	tw.tween_property(card, "modulate:a", 0.0, 0.4)
	tw.tween_callback(card.queue_free)
	return card


## Keeps the card clear of the caption's words ("You caught a minnow!").
static func _below_caption(tree: SceneTree, card: Control) -> void:
	var hud := tree.get_first_node_in_group("hud")
	var top := 20.0
	if hud and hud.has_method("caption_bottom"):
		top = maxf(top, float(hud.caption_bottom()) + 12.0)
	card.offset_top = top
	card.offset_bottom = top + card.get_combined_minimum_size().y
