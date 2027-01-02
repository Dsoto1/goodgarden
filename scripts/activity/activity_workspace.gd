class_name ActivityWorkspace
extends Control
## The reusable close-up work surface every activity runs in.
##
## Shows the guide's words, the board for the current step and a few calm
## controls (Hear it, Show me, Start over, Finish later). Steps come from the
## activity definition and are created through PrimitiveRegistry, so the same
## workspace serves the garden row, the supper table and the Atrium.

## Last correct action and dismissal are separate moments.
signal work_completed(results: Dictionary)
signal finished(results: Dictionary)
signal observed(kind: String, data: Dictionary)

const Paint := preload("res://scripts/activity/activity_art.gd")
const StepExamples := preload("res://scripts/activity/step_examples.gd")
const ScriptureLeaf := preload("res://scripts/ui/scripture_leaf.gd")
const StoryFigures := preload("res://scripts/activity/primitives/story_figures.gd")
const StoryCover := preload("res://scripts/activity/story_cover.gd")

var definition: ActivityDefinition
var results: Dictionary = {}
var step: ActivityStep
var step_index := -1
## Gamepad pointer; idle until a stick or the grab button is used.
var cursor: VirtualCursor

var _board: Board
var _board_holder: Control
var _speaker: Label
var _prompt: Control
var _words := ""
var _cover: StoryCover
const NativityPages := preload("res://scripts/activity/nativity_pages.gd")
var _paintings: NativityPages
var _switch: Icon.IconButton
var _show_art := true
var _verse: Button
var _prompt_buttons: HBoxContainer
var _guide: VBoxContainer
var _answers: HBoxContainer
var _restart_button: Button
var _hint_button: Button
var _leave_button: Button
var _lines: Array = []
var _line_index := 0
var _after_lines: Callable
var _handed: Array[DragPiece] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_fit_board)


## Only the active work board needs a pen to take over from a resting hand.
## A pause or music panel above it still gets every finger. See tools/web_sound.gd.
func _web_touch_mode(mode: GameState.Mode) -> void:
	if ActivityRunner.workspace == self or ActivityRunner.workspace == null:
		var active := mode == GameState.Mode.ACTIVITY and ActivityRunner.workspace == self
		JavaScriptBridge.get_interface("window").ggDragBoard = active


func _exit_tree() -> void:
	if OS.has_feature("web") and ActivityRunner.workspace == self:
		JavaScriptBridge.get_interface("window").ggDragBoard = false


func run(def: ActivityDefinition) -> void:
	definition = def
	if OS.has_feature("web") and ActivityRunner.workspace == self and not def.is_reflection():
		GameState.mode_changed.connect(_web_touch_mode)
		_web_touch_mode(GameState.mode())
	_build_layout()
	_fit_board()
	if not Settings.get_value("reduced_motion"):
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	# A child who chose work has already said yes. The first instruction
	# belongs with the pieces. A story still opens on its illustrated cover.
	if def.is_reflection():
		_play_lines(def.intro, _next_step)
		preload("res://scripts/activity/paintings_ahead.gd").start(self, ["bethlehem"] if _paintings else [])
	else:
		_next_step()
	if ActivityRunner.workspace == self:
		preload("res://scripts/ui/board_backdrop.gd").new().place_behind(self, 1.0)


# --- Layout ---------------------------------------------------------------

func _build_layout() -> void:
	var reflective := definition.is_reflection()
	var dim := ColorRect.new()
	dim.color = Color(0.045, 0.08, 0.14, 0.78) if reflective else Color(0.1, 0.08, 0.05, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 10)
	column.offset_left = 16
	column.offset_right = -16
	column.offset_top = 12
	column.offset_bottom = -12
	add_child(column)

	var card := PanelContainer.new()
	var paper := UiStyle.card(Color("2c3550") if reflective else Color("fbf5e8"), 14)
	paper.content_margin_top = 10
	paper.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", paper)
	card.custom_minimum_size.y = 110
	column.add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 16)
	card.add_child(card_row)
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_row.add_child(text_col)
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(_on_hear_pressed)
	_speaker = Label.new()
	var controls := HBoxContainer.new()
	_answers = controls
	controls.add_theme_constant_override("separation", 10)
	if reflective:
		_prompt = ScriptureLeaf.passage(true)
		_speaker.hide()
		card_row.add_child(_speaker)
		controls.add_child(hear)
		_verse = UiStyle.story_button("", false, "bible")
		_verse.hide()
		_verse.pressed.connect(_open_verse)
		controls.add_child(_verse)
		# Reserve two lines (three in large type) to keep the felt still
		# when the story moves between a short line and a longer one.
		var lines := 3 if UiStyle.text_scale() > 1.25 else 2
		var height := UiStyle.font().get_height(roundi(31 * UiStyle.text_scale()))
		var space := VBoxContainer.new()
		space.alignment = BoxContainer.ALIGNMENT_CENTER
		space.custom_minimum_size.y = ceilf(height + 2) * lines
		space.add_child(_prompt)
		text_col.add_child(space)
		paper.border_color = Color("d8b572b3")
		paper.set_border_width_all(2)
		text_col.add_theme_constant_override("separation", 10)
	else:
		var prompt := UiStyle.label("", "PromptLabel")
		prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		prompt.add_theme_color_override("font_color", Color("3b3430"))
		prompt.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_prompt = prompt
		text_col.add_child(_prompt)
		var guide := VBoxContainer.new()
		_guide = guide
		guide.alignment = BoxContainer.ALIGNMENT_CENTER
		card_row.add_child(guide)
		_speaker.add_theme_color_override("font_color", Color("3b3430", 0.8))
		_speaker.theme_type_variation = "SmallLabel"
		_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		guide.add_child(_speaker)
		_speaker.add_theme_font_size_override("font_size", mini(28, _speaker.get_theme_font_size("font_size")))
		guide.add_child(hear)
	text_col.add_child(controls)
	_prompt_buttons = HBoxContainer.new()
	_prompt_buttons.alignment = BoxContainer.ALIGNMENT_END
	_prompt_buttons.add_theme_constant_override("separation", 8)
	_prompt_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(_prompt_buttons)

	_board_holder = Control.new()
	_board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_holder.resized.connect(_fit_board)
	_board = Board.new()
	_board.kind = Board.for_lesson(definition)
	_board.size = ActivityStep.BOARD_SIZE
	_board_holder.add_child(_board)
	var left: BoxContainer
	var right: BoxContainer
	if reflective:
		# Keep the felt as tall as possible between two small side controls.
		var stage := HBoxContainer.new()
		stage.add_theme_constant_override("separation", 20)
		stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(stage)
		left = VBoxContainer.new()
		right = VBoxContainer.new()
		for side: BoxContainer in [left, right]:
			side.alignment = BoxContainer.ALIGNMENT_END
			side.add_theme_constant_override("separation", 12)
		stage.add_child(left)
		_board_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage.add_child(_board_holder)
		stage.add_child(right)
		if definition.surface == "atrium_felt":
			_cover = StoryCover.new()
			_board.add_child(_cover)
			_cover.setup(definition)
	else:
		column.add_child(_board_holder)
		left = HBoxContainer.new()
		left.add_theme_constant_override("separation", 12)
		column.add_child(left)
		right = left
	if definition.id == "nativity":
		_paintings = NativityPages.new()
		_board.add_child(_paintings)
		_switch = UiStyle.story_button(tr("Figures"), false, "box") as Icon.IconButton
		_switch.pressed.connect(func() -> void:
			_show_art = not _show_art
			_update_controls())
		left.add_child(_switch)
	var pause := UiStyle.story_button(tr("Pause"), false, "pause")
	pause.pressed.connect(func() -> void: get_tree().call_group("main", "open_pause"))
	left.add_child(pause)
	_restart_button = UiStyle.story_button(tr("Start over"), false, "restart")
	_restart_button.pressed.connect(_on_restart_pressed)
	left.add_child(_restart_button)
	if not reflective:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_child(spacer)
	_hint_button = UiStyle.story_button(tr("Show me"), false, "hint")
	_hint_button.pressed.connect(_on_hint_pressed)
	right.add_child(_hint_button)
	_leave_button = UiStyle.story_button(tr("Shelf") if reflective else tr("Finish later"), false, "box" if reflective else "door")
	_leave_button.pressed.connect(_on_leave_pressed)
	if reflective:
		_leave_button.set_meta(&"spoken", tr("Return to the shelf"))
	right.add_child(_leave_button)
	for tool: Button in [pause, _restart_button, _hint_button, _leave_button]:
		tool.add_theme_font_size_override("font_size", mini(31, tool.get_theme_font_size("font_size")))
	_update_controls()
	cursor = VirtualCursor.new()
	add_child(cursor)


func _fit_board() -> void:
	if _board == null or _board_holder == null:
		return
	var avail := _board_holder.size
	if avail.x < 10 or avail.y < 10:
		return
	var s := minf(avail.x / ActivityStep.BOARD_SIZE.x, avail.y / ActivityStep.BOARD_SIZE.y)
	_board.scale = Vector2(s, s)
	_board.position = (avail - ActivityStep.BOARD_SIZE * s) / 2.0
	if step:
		step.snap_tolerance = Settings.get_value("snap_tolerance") / s


func board_scale() -> float:
	return _board.scale.x if _board else 1.0


# --- Spoken lines (intro/outro) --------------------------------------------

func _play_lines(lines: Array, then: Callable) -> void:
	_lines = lines
	_line_index = 0
	_after_lines = then
	_show_line()


func _show_line() -> void:
	if _line_index >= _lines.size():
		_set_prompt_buttons([])
		_after_lines.call()
		return
	var line: Dictionary = _lines[_line_index]
	if str(line.get("board", "")) == "tuck_in" and is_instance_valid(step):
		step.tuck_in()
	var speaker := str(line.get("speaker", ""))
	_speaker.text = Dialogue.character_name(speaker) if not speaker.is_empty() else ""
	_set_prompt(tr(str(line.get("text", ""))))
	var last := _line_index == _lines.size() - 1
	var label := str(line.get("button", "Begin" if last and step_index < 0 else ("Done" if last else "Next")))
	if label == "Listen" and not AudioService.can_narrate():
		label = "Begin"
	_set_prompt_buttons([{"label": tr(label), "primary": true, "icon": "up" if label == "Stand up" else "next", "callback": func() -> void:
		_line_index += 1
		_show_line()}])


# --- Steps -------------------------------------------------------------------

func _next_step() -> void:
	if is_instance_valid(_cover):
		_cover.queue_free()
		_cover = null
	if step_index + 1 >= definition.steps.size():
		# A story keeps its own ending and the choice to stand up.
		if is_instance_valid(step) and definition.is_reflection():
			step.freeze()
		step_index += 1
		_update_controls()
		if definition.is_reflection():
			_play_lines(definition.outro, func() -> void: finished.emit(results))
		else:
			finished.emit(results)
		return
	if is_instance_valid(step):
		_handed = step.handoff()
		for p in _handed:
			p.reparent(_board, false)
		step.queue_free()
		step = null
	step_index += 1
	var cfg: Dictionary = definition.steps[step_index]
	var surface := Board.for_lesson(definition, step_index)
	if _board.kind != surface:
		_board.set_surface(surface)
	step = PrimitiveRegistry.create(str(cfg["primitive"]))
	step.reduced_motion = Settings.get_value("reduced_motion")
	step.snap_tolerance = Settings.get_value("snap_tolerance") / board_scale()
	step.prompt_changed.connect(_set_prompt)
	step.actions_changed.connect(_set_prompt_buttons)
	step.observed.connect(func(kind: String, data: Dictionary) -> void: observed.emit(kind, data))
	step.completed.connect(_on_step_completed)
	_board.add_child(step)
	var ctx := results.duplicate()
	ctx["pieces"] = _handed
	ctx["activity_id"] = definition.id
	var own_speaker := Dialogue.character_name(str(cfg.get("speaker", ""))) if cfg.has("speaker") else ""
	_speaker.text = own_speaker
	step.speaker_changed.connect(func(name: String) -> void: _speaker.text = name if not name.is_empty() else own_speaker)
	_set_prompt_buttons([])
	step.begin(cfg, ctx)
	if not step.words_to_read().is_empty():
		observed.emit("words_to_read", {})
	if not definition.is_reflection() and not WorldState.has_fact("activity.%s.last_day" % definition.id):
		StepExamples.offer(step)
	_update_controls()


func _on_step_completed(result: Dictionary) -> void:
	if not definition.is_reflection():
		StepExamples.complete(step)
	if _verse:
		_verse.hide()
	results[str(definition.steps[step_index].get("id", step_index))] = result
	if step_index + 1 == definition.steps.size():
		_leave_button.hide()
		work_completed.emit(results)
		if not definition.is_reflection():
			# Keep the child's finished work in view for the last feedback.
			# Sown seeds still disappear beneath the soil during that moment.
			step.freeze()
			_set_prompt_buttons([])
			if definition.outro.any(func(line: Dictionary) -> bool: return line.get("board") == "tuck_in"):
				step.tuck_in()
	_update_controls()
	await get_tree().create_timer(step.result_hold()).timeout
	# Let the "well done" words finish before the next step speaks over them.
	var waited := 0.0
	while is_inside_tree() and AudioService.is_speaking() and waited < 8.0:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	if is_inside_tree():
		_next_step()


## Test/automation hook: the step currently on the board.
func current_step() -> ActivityStep:
	return step


## Test/automation hook: presses the main button on the prompt card
## (Next/Begin/Continue). Returns false when there is none.
func press_primary() -> bool:
	if has_node("ScripturePage"):
		return false
	for i in range(_prompt_buttons.get_child_count() - 1, -1, -1):
		var b := _prompt_buttons.get_child(i) as Button
		if b and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false


func prompt_text() -> String:
	return _words


func _update_controls() -> void:
	var active := step != null and not step.is_done
	_restart_button.visible = active and step.supports_reset()
	_hint_button.visible = active and step.supports_hint()
	if _paintings:
		var view: String = step.picture_page() if active and step is StoryFigures else ""
		_switch.visible = not view.is_empty()
		_switch.text = tr("Figures") if _show_art else tr("Pictures")
		_switch.kind = "box" if _show_art else "paint"
		_switch.queue_redraw()
		_paintings.present(view if _show_art else "", bool(Settings.get_value("reduced_motion")))
		# Keep one live set of pieces. The telling can position them while
		# the painting is visible, but touches cannot move a hidden piece.
		if step is StoryFigures:
			step.visible = not _paintings.visible


func _set_prompt(text: String) -> void:
	_words = text
	var force := false
	if _prompt is RichTextLabel:
		var excerpt: Dictionary = {}
		if step is StoryFigures and not step.is_done:
			excerpt = step.scripture
			force = step.force_reading
		ScriptureLeaf.set_words(_prompt, text, excerpt, true)
		_verse.visible = not excerpt.is_empty()
		_verse.text = str(excerpt.get("reference", ""))
		_verse.set_meta(&"spoken", tr("Open the Bible at %s") % _verse.text)
	else:
		# Keep the largest lettering for short instructions. Long sentences
		# still grow with the text setting, leaving room to use the board.
		var large := roundi(30 * UiStyle.text_scale())
		var limit := 35 if text.length() > 86 else (40 if text.length() > 55 else large)
		_prompt.add_theme_font_size_override("font_size", mini(large, limit))
		(_prompt as Label).text = text
	# A board can move from arranging pieces to answering a question
	# within the same step. Offer only controls that work at this point.
	_update_controls()
	if AudioService.narrate(text, force) and is_instance_valid(step):
		step.was_spoken(text)


func _open_verse() -> void:
	if step is StoryFigures and not step.is_done:
		ScriptureLeaf.show_verse(self, step.scripture, _verse)
		var page := get_node_or_null("ScripturePage") as ModalPanel
		if page:
			# A page can open midway through the rain clearing or a figure
			# moving. Pause the board's tweens until the reader returns.
			step.process_mode = Node.PROCESS_MODE_DISABLED
			page.closed.connect(step.set_process_mode.bind(Node.PROCESS_MODE_INHERIT))


func _set_prompt_buttons(actions: Array) -> void:
	for c in _prompt_buttons.get_children():
		# A touch can replace these buttons from inside their own pressed
		# signal. The viewport still checks can_process() on the receiver
		# until input dispatch returns. Retire it in place until frame end.
		c.hide()
		c.queue_free()
	# Place one action beside the instruction, under the speaker. Keep
	# several answers together across the full width below the words.
	if _guide and not actions.is_empty():
		var destination: Container = _guide if actions.size() == 1 else _answers
		if _prompt_buttons.get_parent() != destination:
			_prompt_buttons.reparent(destination, false)
	for a: Dictionary in actions:
		var primary: bool = a.get("primary", false)
		var b := UiStyle.story_button(str(a.get("label", "")), primary, str(a.get("icon", "next" if primary else "")))
		b.pressed.connect(a["callback"])
		_prompt_buttons.add_child(b)
		b.add_theme_font_size_override("font_size", mini(33, b.get_theme_font_size("font_size")))
		if b.text.is_valid_int():
			b.custom_minimum_size = Vector2(84, 76)
	# The main button starts selected. A row of answers (numbers to choose
	# from) starts with none selected, so no answer looks suggested.
	if actions.size() > 0 and actions.back().get("primary", false):
		_focus_action.call_deferred(_prompt_buttons.get_child(-1))


func _focus_action(button: Button) -> void:
	# A quick turn of the page can already have replaced this action.
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
		button.grab_focus()


# --- Controls ----------------------------------------------------------------

func _on_hear_pressed() -> void:
	observed.emit("read_aloud_requested", {})
	if not AudioService.narrate(_words, true):
		# No system voice: the caption is already on screen; make it a little more prominent.
		_prompt.modulate = Color(1.2, 1.2, 1.2)
		create_tween().tween_property(_prompt, "modulate", Color.WHITE, 0.6)
	elif is_instance_valid(step):
		step.was_spoken(_words)


func _on_hint_pressed() -> void:
	if step and not step.is_done:
		observed.emit("help_requested", {"step": step.config.get("id", "")})
		step.clear_pick()
		step.show_hint()
		if not definition.is_reflection():
			StepExamples.offer(step, true)


func _on_restart_pressed() -> void:
	if step and not step.is_done:
		observed.emit("restarted", {"step": step.config.get("id", "")})
		step.clear_pick()
		step.reset_step()


## Leaving asks first, so a stray tap doesn't sweep the child's work away.
func _on_leave_pressed() -> void:
	var card := ConfirmCard.new()
	get_parent().add_child(card)
	var reflective := definition.is_reflection()
	var question := tr("Put the story away for now?") if reflective else tr("Stop for now? Next time, this work starts from the beginning.")
	card.ask(question, tr("Yes, stop"), tr("Keep going"), func() -> void:
		AudioService.stop_narration()
		ActivityRunner.set_aside())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		# Keyboard/gamepad: activate the focused prompt button.
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			(f as Button).pressed.emit()
			get_viewport().set_input_as_handled()


## The work surface: a table, garden soil or Atrium felt.
class Board:
	extends Control
	var kind: String
	var surface: Texture2D

	static func for_lesson(lesson: ActivityDefinition, index := 0) -> String:
		if index < lesson.steps.size() and lesson.steps[index].primitive == "cut_timber":
			return "wood_table"
		if index < lesson.steps.size() and lesson.steps[index].primitive == "continue_pattern":
			match lesson.id:
				"book_border":
					return "wood_table"
				"harvest_garland", "paint_tables":
					return "lantern_square"
				"sea_signal_flags":
					return "home_port"
			match lesson.steps[index].get("look", "border"):
				"path":
					return "stepping_pool"
				"bunting":
					return "lantern_square"
				_:
					return "garden_gate"
		if lesson.id == "road_footbridge":
			return "brook_crossing"
		if lesson.id == "farm_egg_boxes" and lesson.steps[0].primitive == "count_into_slots":
			return "meadow_bench"
		if lesson.id in [
			"farm_feed", "winter_hay", "winter_flock", "lake_swallows", "sheepfold_hay",
			"mountain_lambs", "mtn_flock_down", "road_drovers", "coast_nets",
			"abbey_bee_house", "workshop_birdhouse", "patch_roof",
			"garden_water", "garden_measure", "garden_measure_again", "abbey_sunflowers", "wild_saplings",
			"abbey_seedlings", "abbey_sow_pots", "garden_rain_gauge", "grove_bird_feeders", "farm_sheaves",
			"feast_milk", "farm_milk", "abbey_honey", "harvest_jugs",
		]:
			return "meadow_bench"
		return lesson.surface

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = false
		set_surface(kind)

	func set_surface(next_kind: String) -> void:
		kind = next_kind
		# Resolve paintings on opening the board, after the editor has imported assets.
		if kind == "atrium_felt":
			surface = load("res://assets/boards/felt.svg")
		elif kind in Paint.VIEWS:
			surface = Paint.picture(kind)
		elif kind in ["meadow_bench", "brook_crossing"]:
			surface = preload("res://scripts/ui/storybook.gd").art(kind)
		else:
			surface = Paint.picture("soil_bed" if kind == "soil_bed" else "wood_table")
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# A bevel around the art leaves all 1000 × 560 units for the work.
		var felt := kind == "atrium_felt"
		var frame := StyleBoxFlat.new()
		frame.set_corner_radius_all(18)
		frame.bg_color = Color("273a59") if felt else Color("945633")
		frame.border_color = Color("14233c") if felt else Color("56301d")
		frame.set_border_width_all(3)
		frame.shadow_color = Color(0.09, 0.05, 0.02, 0.42)
		frame.shadow_size = 12
		frame.shadow_offset = Vector2(3, 5)
		draw_style_box(frame, r.grow(11))
		var lip := StyleBoxFlat.new()
		lip.set_corner_radius_all(15)
		lip.bg_color = Color("3a5376") if felt else Color("c58b53")
		lip.border_color = Color("61779a") if felt else Color("ffd694")
		lip.border_width_top = 3
		lip.border_width_left = 2
		draw_style_box(lip, r.grow(7))
		Paint.cover(self, surface, r)
