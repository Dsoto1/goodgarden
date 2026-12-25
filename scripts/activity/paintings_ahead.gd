extends Node
## The first time a board shows a jar of jam or a snail, the sheet it is
## painted on has to be unpacked, and on a tablet that holds up the very touch
## that lays the pieces out. So while the child listens to the opening words of
## the first board of the day, this unpacks the sheets that boards use, one at
## a time. They stay, as every painting does: some 15 MB for all of them.
## Whatever isn't ready when the pieces come is read then, as it always was.

const Storybook := preload("res://scripts/ui/storybook.gd")
const SHEETS := ["waymarks", "pantry", "supplies", "botany", "wildlife", "habitats", "animal_cards", "village_cards", "figures", "flock", "hearth"]
const SETTLED := 0.5 # seconds: by then the board has faded in

var _settling := SETTLED
var _waiting: Array
var _board: ActivityWorkspace


## `first` are sheets that only this board shows.
static func start(board: ActivityWorkspace, first := []) -> void:
	var waiting := (first + SHEETS).filter(func(sheet: String) -> bool: return not Storybook.is_read(sheet))
	if waiting.is_empty():
		return
	var reader := new()
	reader._waiting = waiting
	reader._board = board
	board.add_child(reader)


## One in every other frame, so that the buttons go on answering, and none
## once there are pieces to pick up: the next board goes on from there.
func _process(delta: float) -> void:
	if _board.step_index >= 0:
		queue_free()
		return
	_settling -= delta
	if _settling > 0.0 or Engine.get_process_frames() % 2:
		return
	Storybook.art(_waiting.pop_front())
	if _waiting.is_empty():
		queue_free()
