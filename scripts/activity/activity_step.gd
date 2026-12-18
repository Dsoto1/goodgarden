class_name ActivityStep
extends Control
## Base class for a reusable manipulation primitive (one "step" of an activity).
##
## A step is given its JSON config and builds itself on the workspace board
## (BOARD_SIZE design units, scaled to fit any screen). It reports progress
## through signals and never touches world state: the ActivityRunner decides
## what completing an activity means.

## Finished; `result` becomes available to later steps and to world effects
## as $<step_id>.<key> tokens.
signal completed(result: Dictionary)
## Learning observation for grown-ups, e.g. ("self_correction", {...}).
signal observed(kind: String, data: Dictionary)
## The guiding text for the child changed (feedback, next instruction).
signal prompt_changed(text: String)
## Step-specific buttons: [{"label": String, "callback": Callable, "primary": bool}].
signal actions_changed(actions: Array)
## Someone other than the step's speaker is talking (a customer at the
## stall): the name to show over the text, or "" for the step's own speaker.
signal speaker_changed(name: String)

const BOARD_SIZE := Vector2(1000, 560)

var config: Dictionary
## Results of earlier steps keyed by step id, plus "pieces" handed over.
var context: Dictionary
## Workspace-provided helpers: snap tolerance in board units.
var snap_tolerance := 40.0
var reduced_motion := false
var is_done := false


func _init() -> void:
	size = BOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS


## Lights the place a held piece would land in. Steps that override
## _process call super(delta).
func _process(_delta: float) -> void:
	var held: DragPiece = null
	for c in get_children():
		if c is DragPiece and (c as DragPiece).dragging:
			held = c
			break
	for c in get_children():
		if c is DropSlot:
			var slot: DropSlot = c
			slot.glow = held != null and not slot.is_full() and slot.near(held.center(), snap_tolerance * 0.5)


## Build the step's pieces. Called once after the node is in the tree.
func begin(step_config: Dictionary, step_context: Dictionary) -> void:
	config = step_config
	context = step_context
	# The step's prompt first, so anything the step says while building (a
	# story's opening line) is what the child sees, not an empty prompt.
	prompt_changed.emit(_initial_prompt())
	_build()


## A step may use a visual instruction when a reading voice is off or absent.
func _initial_prompt() -> String:
	return tr(str(config.get("prompt", "")))


## Override: construct pieces and slots.
func _build() -> void:
	pass


## Override: put everything back to how it started (the "Start over" button).
func reset_step() -> void:
	pass


## Override: show the child one next move ("Show me"). Default shows the hint text.
func show_hint() -> void:
	var hint := str(config.get("hint", ""))
	if not hint.is_empty():
		prompt_changed.emit(tr(hint))


## Whether the workspace should offer Start over / Show me for this step.
func supports_reset() -> bool:
	return true


func supports_hint() -> bool:
	return config.has("hint")


## Pieces the next step may keep using (e.g. story figures to be put away).
func handoff() -> Array[DragPiece]:
	return []


## The board after the work is done, while the closing words are said: the
## last step stays in place (nothing more to drag), so the child sees what
## they made rather than an empty board.
func freeze() -> void:
	for c in find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A closing touch some boards show during the outro (an outro line with
## "board": "tuck_in"), e.g. soil heaped over the sown seeds. Override.
func tuck_in() -> void:
	pass


func finish(result: Dictionary = {}) -> void:
	if is_done:
		return
	is_done = true
	completed.emit(result)


## A number as a beginning reader says it: "seven", "twenty-four".
static func number_word(n: int) -> String:
	const ONES := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	if n < 0 or n >= 100:
		return str(n)
	if n < 20:
		return TranslationServer.translate(ONES[n])
	var word := TranslationServer.translate(TENS[n / 10])
	return word if n % 10 == 0 else "%s-%s" % [word, TranslationServer.translate(ONES[n % 10])]


## Fills "{key}" with each value as a word, and "{Key}" with the same word
## starting with a capital, so one feedback line fits every level's numbers
## ("{Places} crates of {each}" reads "Three crates of eight").
static func put_number_words(text: String, values: Dictionary) -> String:
	for key: String in values:
		var word: String = values[key] if values[key] is String else number_word(int(values[key]))
		text = text.replace("{%s}" % key, word).replace("{%s}" % _initial_capital(key), _initial_capital(word))
	return text


static func _initial_capital(s: String) -> String:
	return s if s.is_empty() else s[0].to_upper() + s.substr(1)


## Feedback text from config with a built-in fallback.
func say(key: String, fallback: String) -> void:
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))))


func tween_to(piece: DragPiece, pos: Vector2, seconds := 0.25) -> void:
	# A newer move replaces one still under way (e.g. when the story is
	# advanced quickly), so the piece always ends where it was last sent.
	piece.stop_move()
	if reduced_motion:
		piece.position = pos
		return
	var t := create_tween()
	t.tween_property(piece, "position", pos, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	piece.set_meta(&"move_tween", t)


## Gentle "doesn't fit" shake, then slide home.
func reject(piece: DragPiece, home: Vector2) -> void:
	AudioService.play("return")
	piece.stop_move()
	if reduced_motion:
		piece.position = home
		return
	var t := create_tween()
	piece.set_meta(&"move_tween", t)
	var p := piece.position
	t.tween_property(piece, "position", p + Vector2(10, 0), 0.05)
	t.tween_property(piece, "position", p - Vector2(10, 0), 0.08)
	t.tween_property(piece, "position", p, 0.05)
	t.tween_property(piece, "position", home, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func vec(value: Variant, fallback := Vector2.ZERO) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback
