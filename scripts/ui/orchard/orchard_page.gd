extends ModalPanel
## Every child entry opens the picture book, including direct links from
## keepsakes. The old wide map remains available to diagnostic tools only.

signal planted

const Orchard := preload("res://scripts/learning/orchard.gd")
const Front := preload("res://scripts/ui/orchard/painted_orchard.gd")
const Celebration := preload("res://scripts/ui/milestone_card.gd")
const Storybook := preload("res://scripts/ui/storybook.gd")

var orchard: Orchard
var front: Front # Astra's paintings, while they are the page
## The garden's levels, for the preview and the tests.
var levels := {}
var _paper: TextureRect
var _bar: HFlowContainer
var _waiting_for := "" # the place work was opened from


## The meadow and the way back stand there at once. The orchard is worked out
## and painted in the next frames, so that no tap waits for all of it. `at` is a
## subject, a skill, a story or a lesson to go straight to.
func show_orchard(at := "") -> void:
	open_surface()
	clip_contents = true
	_paper = Storybook.Board.new() # which keeps the garden asleep behind the page
	_paper.texture = Storybook.art("meadow")
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.size = size
	add_child(_paper)
	resized.connect(func() -> void: _paper.size = size)
	_way_back()
	for step: Callable in [func() -> void: orchard = Orchard.new(), func() -> void: orchard.map.get_ready(), func() -> void: orchard.read({}, levels)]:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		step.call()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	ActivityRunner.practice_finished.connect(_came_back)
	show_front(at)


# --- The painted front ------------------------------------------------------------------------

## The page a child comes to first.
func show_front(at := "") -> void:
	if front == null:
		front = Front.new()
		Storybook.place(self, front, 0, 0, 1, 1)
		front.leave.connect(close)
		front.learned.connect(_open_book.bind("learned"))
		front.practice.connect(func(id: String, level: String) -> void: play(id, level))
		front.scrapbook.connect(_open_book.bind("ribbons"))
		front.display_keepsake.connect(_display)
		front.present.connect(func() -> void: celebrate(Milestones.waiting()))
		front.laid.connect(func() -> void: planted.emit(), CONNECT_ONE_SHOT)
		front.setup(orchard, at)
		AudioService.narrate(tr("My learning book. Pick a picture."))
	else:
		front.refresh()
		AudioService.play("page")
	front.show()
	_bar.hide()


## A keepsake goes to the shelf over the bed, or comes down.
func _display(entry: Dictionary, there: bool) -> void:
	Milestones.put_on_shelf(entry, there)
	SaveService.autosave()
	AudioService.play("place")
	front.refresh()
	var what := tr(Milestones.keepsake(entry)["name"])
	AudioService.narrate((tr("%s stands on the shelf in your room.") if there else tr("%s, to keep.")) % what)


func at_front() -> bool:
	return front != null and front.visible


func _way_back() -> void:
	_bar = HFlowContainer.new() # two rows of buttons with the largest words
	_bar.add_theme_constant_override("h_separation", 10)
	_bar.add_theme_constant_override("v_separation", 8)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 14)
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	_button("Leave", tr("Garden"), "back", _step_back).set_meta(&"spoken", tr("Back to the garden"))


func _step_back() -> void:
	close()


func _button(called: String, words: String, icon: String, then: Callable, first := false) -> Button:
	var b := UiStyle.story_button(words, first, icon)
	b.name = called
	b.pressed.connect(then)
	_bar.add_child(b)
	return b


## What was made and done is kept in one place: the scrapbook.
func _open_book(section := "learned") -> void:
	var book := JournalPanel.new()
	_aside(true)
	get_parent().add_child(book)
	book.closed.connect(func() -> void: _aside(false), CONNECT_ONE_SHOT)
	book.show_section(section)


## Out of the way for the scrapbook, a piece of work or a celebration.
func _aside(away: bool) -> void:
	AudioService.stop_narration()
	process_mode = PROCESS_MODE_DISABLED if away else PROCESS_MODE_ALWAYS
	visible = not away


func _unhandled_input(event: InputEvent) -> void:
	if at_front() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		front.back()
		get_viewport().set_input_as_handled()
	else:
		super(event)


## Opens a lesson from here. The game remembers it like any other practice:
## nothing in the village changes (ActivityRunner.practise).
func play(activity: String, level := "", from := "") -> bool:
	if not ActivityRunner.practise(activity, level):
		return false
	_waiting_for = from
	_aside(true)
	return true


func _came_back(_def: ActivityDefinition, completed: bool) -> void:
	if visible:
		return
	_aside(false)
	orchard.read({}, levels)
	front.refresh(completed)
	if completed:
		AudioService.play("celebrate")


## A gift never opens automatically over a lesson.
func celebrate(entry: Dictionary) -> void:
	_aside(true)
	var party := Celebration.new()
	get_parent().add_child(party)
	party.closed.connect(_gift_closed, CONNECT_ONE_SHOT)
	party.show_for(entry, false)


func _gift_closed() -> void:
	_aside(false)
	if front:
		front.refresh()
