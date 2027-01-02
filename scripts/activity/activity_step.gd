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
var _picked: DragPiece
## The sum on this board, once it has been asked for (written_sum.gd).
var sum: RefCounted
# These boards all resolve drops from the centre of the piece. Rotation,
# free drawing, pouring and story poses retain their own tap gestures.
const TAP_BOARDS := ["match_to_outline", "sort_into_bins", "count_into_slots", "share_equally",
	"sequence_cards", "continue_pattern", "label_pictures", "build_word",
	"compose_letter", "measure_with_units", "balance_scale", "pay_with_coins", "give_change", "fill_order", "space_along_line", "share_loaf"]
## How far beside a place still counts, in shares of the snap distance: first
## well on it, then ever further off.
const TAP_REACH := [0.0, 0.5, 1.0]
const DROP_REACH := [0.0, 0.6]
# On a board with just one destination, a tap can also take an item back.
const RETURN_BOARDS := ["balance_scale", "pay_with_coins", "give_change", "fill_order"]


func _init() -> void:
	size = BOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS


## Lights the place a held piece would land in. Steps that override
## _process call super(delta).
func _process(_delta: float) -> void:
	var children := get_children()
	var held: DragPiece = null
	for c in children:
		if c is DragPiece and (c as DragPiece).dragging:
			held = c
			break
	var under := _meant(held.center(), held, DROP_REACH) if held else null
	for c in children:
		if c is DropSlot:
			var slot: DropSlot = c
			# After a tap, outline the possible destinations without giving
			# away which one is correct. Dragging lights the one it would land in.
			slot.glow = not slot.is_full() and (_picked != null or slot == under)


## Build the step's pieces. Called once after the node is in the tree.
func begin(step_config: Dictionary, step_context: Dictionary) -> void:
	config = step_config
	if config.get("primitive", "") in TAP_BOARDS:
		child_entered_tree.connect(_watch_piece)
		child_exiting_tree.connect(_forget_piece)
	context = step_context
	# The step's prompt first, so anything the step says while building (a
	# story's opening line) is what the child sees, not an empty prompt.
	prompt_changed.emit(_initial_prompt())
	_build()


## The words this board asks the child to read without a picture to help, or
## none. Only for a board that has some, a finished lesson notes whether the
## voice read any of them out: yes or no, never which.
func words_to_read() -> PackedStringArray:
	return PackedStringArray()


## `text` has been spoken. Tells ActivityRunner when it gave such words away.
func was_spoken(text: String) -> void:
	if is_done:
		return
	var said := " %s " % text.to_lower()
	for mark: String in [".", ",", "!", "?", ":", "“", "”", "\""]:
		said = said.replace(mark, " ")
	for words in words_to_read():
		if said.contains(" %s " % words.to_lower().trim_suffix(".")):
			observed.emit("words_heard", {})
			return


func _watch_piece(child: Node) -> void:
	if child is DragPiece:
		child.tapped.connect(_pick)
		child.grabbed.connect(_cancel_pick)


func _forget_piece(child: Node) -> void:
	if child is DragPiece:
		if child == _picked:
			clear_pick()
		if child.tapped.is_connected(_pick):
			child.tapped.disconnect(_pick)
			child.grabbed.disconnect(_cancel_pick)


func _cancel_pick(_piece: DragPiece) -> void:
	clear_pick()


func clear_pick() -> void:
	if is_instance_valid(_picked):
		_picked.selected = false
	_picked = null


func _pick(piece: DragPiece) -> void:
	if is_done or not piece.draggable:
		return
	if piece.placed_in is DropSlot:
		if _picked and _picked != piece and _can_place(piece.placed_in):
			_place_at(piece.placed_in.center())
			return
		if config.get("primitive", "") in RETURN_BOARDS:
			clear_pick()
			piece.stop_move()
			piece.grabbed.emit(piece)
			tween_to(piece, piece.home)
			return
	var again := piece == _picked
	clear_pick()
	if not again:
		_picked = piece
		piece.selected = true


func _gui_input(event: InputEvent) -> void:
	if _picked and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_place_at(event.position)
		accept_event()


func _can_place(slot: DropSlot) -> bool:
	return not slot.is_full()


func _place_at(point: Vector2) -> void:
	var piece := _picked
	if is_done or not piece or not piece.draggable:
		clear_pick()
		return
	var best := _meant(point, piece)
	if best == null:
		return # nowhere near a place: the piece stays picked up for the next try
	clear_pick()
	# Use the usual drop validation, including mistakes and feedback.
	piece.stop_move()
	piece.grabbed.emit(piece)
	piece.set_center(best.center())
	piece.dropped.emit(piece)


## The place a finger or a dropped piece means: the one it is well on, or the
## nearest around. Between two, it is the one where the piece belongs.
func _meant(point: Vector2, piece: DragPiece, reach := TAP_REACH) -> DropSlot:
	var children := get_children()
	for tolerance: float in reach:
		var best: DropSlot
		var distance := INF
		for child in children:
			var slot := child as DropSlot
			if slot == null or not slot.visible or not _can_place(slot) or not (slot.well_on(point) if tolerance == 0.0 else slot.near(point, snap_tolerance * tolerance)):
				continue
			var d := point.distance_squared_to(slot.center()) + (0.0 if tolerance == 0.0 or _suits(piece, slot) else 1e9)
			if d < distance:
				best = slot
				distance = d
		if best:
			return best
	return null


## True for a tap that sets the picked piece down. Any other tap on a note
## reads the line it is on, also while the child is holding something.
func _places(event: InputEvent) -> bool:
	return _picked != null and event is InputEventMouseButton and _meant((event as InputEventMouseButton).position, _picked) != null


## Whether the piece belongs there.
func _suits(piece: DragPiece, slot: DropSlot) -> bool:
	return slot.fits(piece)


## True while a finger there on the bare table can only be after a piece. Where
## a tap on the table itself does something, the board says no.
func free_hands(_at: Vector2) -> bool:
	return _picked == null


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


## After the work with the hands, the child writes down what came out of it.
## `parts` is the sum with its answers as numbers (see written_sum.gd), `help`
## what is said when it isn't right yet; `done` goes on from there.
## Boards draw it with draw_sum() at the end of their _draw.
func ask_sum(parts: Array, paper: Rect2, box: Rect2, question: String, help: String, done: Callable) -> void:
	actions_changed.emit([])
	AudioService.play("step")
	sum = load("res://scripts/activity/written_sum.gd").new()
	sum.help = help
	sum.lay(self, parts, paper, box)
	sum.tiles.written.connect(func(n: int) -> void:
		if sum.right(n):
			sum.tiles.keep()
			if sum.missed:
				observed.emit("self_correction", {"step": config.get("id", "")})
			done.call()
		else:
			sum.missed = true
			observed.emit("miscount", {"step": config.get("id", "")})
			AudioService.play("return")
			sum.tiles.wipe()
			prompt_changed.emit(tr(str(config.get("feedback", {}).get("write_wrong", "Not quite. {help}"))).replace("{help}", help))
		queue_redraw())
	say("write", question)
	queue_redraw()


func draw_sum() -> void:
	if sum:
		sum.draw(self)


## True when "Show me" was about the sum.
func hint_sum() -> bool:
	if sum == null:
		return false
	prompt_changed.emit(sum.help)
	return true


func clear_sum() -> void:
	if sum:
		sum.tiles.clear()
	sum = null


## Seconds to admire the completed board. Progress is already committed.
func result_hold() -> float:
	return 1.4


func finish(result: Dictionary = {}) -> void:
	if is_done:
		return
	clear_pick()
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
	piece.set_meta(&"came_back", true)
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


## A piece found its place. If it had come back before, the child has put it
## right without help: that is worth a note for the grown-ups.
func came_right(piece: DragPiece) -> void:
	if piece.has_meta(&"came_back"):
		piece.remove_meta(&"came_back")
		observed.emit("self_correction", {"step": config.get("id", ""), "piece": piece.kind})


static func vec(value: Variant, fallback := Vector2.ZERO) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback
