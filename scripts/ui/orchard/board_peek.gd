extends Control
## A lesson's own board, small and still, so that a child sees what the work is
## before choosing it. The real board with its real pieces, laid out at the
## child's level: no picture to keep up to date, and nothing in it answers.

const WIDE := 460.0

var _board: Control


static func of(activity: String, level: String, wide := WIDE) -> Control:
	var def := Content.get_activity(activity).at_level(level)
	if def.steps.is_empty() or def.ends_quietly():
		return null
	var peek := new()
	peek.custom_minimum_size = Vector2(wide, wide * ActivityStep.BOARD_SIZE.y / ActivityStep.BOARD_SIZE.x)
	peek.size_flags_horizontal = SIZE_SHRINK_CENTER
	peek.clip_contents = true
	peek.mouse_filter = MOUSE_FILTER_IGNORE
	peek.set_meta(&"lesson", def)
	return peek


func _ready() -> void:
	var def: ActivityDefinition = get_meta(&"lesson")
	_board = ActivityWorkspace.Board.new()
	_board.kind = ActivityWorkspace.Board.for_lesson(def)
	_board.size = ActivityStep.BOARD_SIZE
	_board.scale = custom_minimum_size / ActivityStep.BOARD_SIZE
	add_child(_board)
	var step := PrimitiveRegistry.create(str(def.steps[0]["primitive"]))
	step.reduced_motion = true
	_board.add_child(step)
	step.begin(def.steps[0], {"pieces": [], "activity_id": def.id})
	AudioService.stop_narration() # some boards say their first word
	_quiet(_board)
	# A frame for the pieces to find their places, and then it stands still.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_quiet(_board)
		_board.process_mode = PROCESS_MODE_DISABLED


## Nothing on it takes a tap, a key or the reading voice.
func _quiet(node: Node) -> void:
	if node is Control:
		node.mouse_filter = MOUSE_FILTER_IGNORE
		node.focus_mode = FOCUS_NONE
	node.remove_from_group(&"buttons")
	for child in node.get_children(true):
		_quiet(child)
