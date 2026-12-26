extends ActivityWorkspace
## One lesson, opened by a parent, with the child's garden left exactly as it
## is. It is the same work surface as in the game, but it never goes through
## ActivityRunner, so nothing is planted, given, journalled, noted or saved:
## no world effects, no letter ticked, no star, no reward.
##
## The board itself remembers one thing, which gestures a child has learned
## (gesture_guide.gd). Whatever facts change while this is open are put back
## when it closes.

signal left(seen: Dictionary)

const Storybook := preload("res://scripts/ui/storybook.gd")

## What happened, for the parent's own record. A story has only "finished".
var seen := {"finished": false, "help": 0, "fixed": 0}
var _facts := {}
var _together := false
var _mode: GameState.Mode
var _closed := false


## The lesson as it is on an ordinary day, like ActivityRunner.practise.
static func lesson(id: String, level: String) -> ActivityDefinition:
	return Content.get_activity(id).at_level(level)


## `together`: a child is doing it, so nothing on the board leads to the
## grown-ups' pages (hand_back.gd comes next).
func begin(host: Control, def: ActivityDefinition, together := false) -> void:
	_together = together
	_facts = WorldState.to_save()
	process_mode = Node.PROCESS_MODE_ALWAYS # the grown-ups' page keeps the garden waiting
	host.add_child(self)
	# Opaque, so the parent's page doesn't show between the pieces.
	var backdrop := Storybook.Board.new()
	backdrop.texture = Storybook.art("meadow")
	backdrop.mount(self)
	_mode = GameState.Mode.REFLECTION if def.is_reflection() else GameState.Mode.ACTIVITY
	GameState.push_mode(_mode)
	observed.connect(_note)
	work_completed.connect(func(_results: Dictionary) -> void: seen.finished = true)
	finished.connect(func(_results: Dictionary) -> void: _leave())
	run(def)


func _build_layout() -> void:
	super()
	# The game's pause menu could save or leave the garden from in here.
	for button: Button in find_children("*", "Button", true, false):
		if button.text == tr("Pause"):
			button.hide()
	_leave_button.text = tr("Stop for now") if _together else tr("Back to the Academy")


func _note(kind: String, _data: Dictionary) -> void:
	if definition.ends_quietly():
		return
	if kind == "help_requested":
		seen.help += 1
	elif kind == "self_correction":
		seen.fixed += 1


func _on_leave_pressed() -> void:
	var card := ConfirmCard.new()
	card.theme = theme # the child's look, not the grown-ups'
	get_parent().add_child(card)
	card.ask(tr("Stop for now? The garden stays as it is."), tr("Yes, stop"), tr("Keep going"), _leave)


## Back asks whether to stop. The pages underneath must not hear it: they
## would close, and take this with them.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_leave_pressed()
		get_viewport().set_input_as_handled()
	else:
		super(event)


func _leave() -> void:
	if _closed:
		return
	_end()
	left.emit(seen)
	queue_free()


## However this closes, the garden gets its own facts back.
func _exit_tree() -> void:
	if not _closed:
		_end()


func _end() -> void:
	_closed = true
	AudioService.stop_narration()
	GameState.pop_mode(_mode)
	put_back()


func put_back() -> void:
	for key: String in WorldState.to_save():
		if not _facts.has(key):
			WorldState.clear_fact(key)
	for key: String in _facts:
		WorldState.set_fact(key, _facts[key]) # does nothing when it is the same
