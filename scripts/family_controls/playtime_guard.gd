class_name PlaytimeGuard
extends Node
## Keeps the optional daily playtime limit (PlaytimeLimit) while a garden is
## open. Main adds one as its child (docs/family-controls-integration.md).
##
## It counts time the same way as the gentle rest reminder: work, stories
## and conversations count; menus, the pause card, fades and the title don't.
## Near the end it says so once, in a caption. When time is up it waits for a
## calm moment (walking about, nothing open, no work, story, prayer,
## conversation or fade in progress), saves the garden and shows a card. The
## child can rest from there, or a grown-up can add time behind the usual
## press-and-hold gate. Nothing is cut off in the middle.

const Limit := preload("res://scripts/family_controls/playtime_limit.gd")
const StopCard := preload("res://scripts/family_controls/stop_card.gd")
## Counted time is written to the garden at most this often.
const FLUSH_SECONDS := 60.0
## A moment to arrive after a garden opens before a card can appear.
const SETTLE_SECONDS := 3.0

var main: Node
var _unsaved := 0.0
var _since_open := 0.0
var _warned := false
var _card: Control
var _garden := ""
var _world_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if main == null:
		main = get_parent() if get_parent() != null and get_parent().is_in_group("main") else get_tree().get_first_node_in_group("main")
	# Leaving a garden always passes through a menu, so write what has been
	# counted before the garden is saved and closed.
	GameState.mode_changed.connect(func(m: GameState.Mode) -> void:
		if m == GameState.Mode.MENU and _same_garden():
			flush())


func _process(delta: float) -> void:
	if not _garden_open():
		return
	if not _same_garden():
		_garden = SaveService.path
		_world_id = main.world.get_instance_id()
		_unsaved = 0.0
		_since_open = 0.0
		_warned = false
	if not Limit.is_on():
		_unsaved = 0.0
		return
	if get_tree().paused or GameState.mode() in [GameState.Mode.TITLE, GameState.Mode.MENU, GameState.Mode.TRANSITION]:
		return
	_unsaved += delta
	_since_open += delta
	if _unsaved >= FLUSH_SECONDS:
		flush()
	var left := Limit.remaining_seconds(_unsaved)
	if left > Limit.warning_lead():
		_warned = false
		return
	if not is_calm():
		return
	if left > 0.0:
		if not _warned:
			_warned = true
			main.show_caption(warning_text(left), 8.0)
	elif not is_instance_valid(_card):
		show_stop()


## A natural stopping point: nothing on screen, nothing being done, said,
## prayed, saved or faded.
func is_calm() -> bool:
	return _since_open >= SETTLE_SECONDS and GameState.mode() == GameState.Mode.EXPLORE \
		and not ActivityRunner.is_running() and not Dialogue.is_active() and not get_tree().paused


func flush() -> void:
	if _unsaved > 0.0 and Limit.is_on():
		Limit.add_played(_unsaved)
	_unsaved = 0.0


static func warning_text(seconds_left: float) -> String:
	var minutes := maxi(1, ceili(seconds_left / 60.0))
	if minutes == 1:
		return TranslationServer.translate("One more minute of play today. Finish what you're doing, then it's time to rest.")
	return TranslationServer.translate("%d more minutes of play today. Finish what you're doing, then it's time to rest.") % minutes


func show_stop() -> void:
	flush()
	# Save now, while nothing is happening, before anything else is asked.
	SaveService.autosave()
	_card = StopCard.new()
	main.add_overlay(_card)
	_card.show_stop()
	_card.rest.connect(func() -> void: main.quit_to_title())
	_card.grown_up.connect(_ask_grown_up)


func _ask_grown_up() -> void:
	var gate := ParentPanel.new()
	main.add_overlay(gate)
	gate.show_gate(tr("Add a little more playtime for today."), _choose_extra)


func _choose_extra() -> void:
	var pick := ModalPanel.new()
	main.add_overlay(pick)
	pick.open(560)
	pick.content.add_child(UiStyle.label(tr("How much more playtime today?"), "PromptLabel"))
	pick.content.add_child(UiStyle.label(Limit.summary(), "SmallLabel"))
	var buttons: Array = []
	var no := UiStyle.button(tr("No more today"), false, "back")
	no.pressed.connect(pick.close)
	buttons.append(no)
	for m: int in Limit.EXTENSIONS:
		var more := UiStyle.button(tr("%d more minutes") % m, m == Limit.EXTENSIONS[0], "sun")
		more.pressed.connect(func() -> void:
			pick.close()
			extend(m))
		buttons.append(more)
	pick.add_buttons(buttons, 0)


## A grown-up's "a little longer": the stop card goes and play carries on.
func extend(minutes: int) -> void:
	flush()
	Limit.grant_extra(minutes)
	_warned = false
	if is_instance_valid(_card):
		_card.close()
	_card = null


func _garden_open() -> bool:
	return main != null and is_instance_valid(main.get("world")) and SaveService.player_provider.is_valid()


func _same_garden() -> bool:
	return _garden == SaveService.path and _garden_open() and main.world.get_instance_id() == _world_id
