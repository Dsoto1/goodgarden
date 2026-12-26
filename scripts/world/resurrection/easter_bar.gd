extends PanelContainer
## What the family sees while the Easter story is told: the day, the time and
## where it is written, with Pause and Go on. Large, quiet, touch only. It never
## asks for anything and shows no progress.

const Story := preload("res://scripts/world/resurrection/easter_story.gd")
const Scenes := preload("res://scripts/world/resurrection/easter_scenes.gd")

var story: Story
var hold: Button
var on: Button
var _day: Label
var _when: Label


func build(of: Story, game: Main) -> void:
	name = "EasterBar"
	story = of
	var box := UiStyle.card(Color(UiStyle.PAPER, 0.93), 22)
	box.set_content_margin_all(12)
	box.content_margin_left = 24
	add_theme_stylebox_override("panel", box)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	_day = UiStyle.label("", "HeadingLabel")
	_day.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_child(_day)
	_when = UiStyle.label("")
	_when.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_child(_when)
	hold = UiStyle.button(tr("Pause"), false, "pause")
	hold.pressed.connect(func() -> void:
		if story.paused:
			story.resume()
		else:
			story.pause())
	row.add_child(hold)
	on = UiStyle.button(tr("Go on"), true, "next")
	on.pressed.connect(story.skip)
	row.add_child(on)
	for b: Button in [hold, on]:
		b.focus_mode = Control.FOCUS_NONE # the keys are for walking
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	game.add_overlay(self)
	story.scene_changed.connect(func(_id: String) -> void: refresh())
	story.paused_changed.connect(func(_p: bool) -> void: refresh())
	story.stopped.connect(hide)
	story.tree_exiting.connect(queue_free)
	GameState.mode_changed.connect(func(_m: GameState.Mode) -> void: refresh())
	refresh()


func refresh() -> void:
	# Under the pause page and other cards there is no story to steer.
	visible = is_instance_valid(story) and story.running and GameState.mode() not in [GameState.Mode.MENU, GameState.Mode.TITLE]
	if not visible:
		return
	var s := story.scene
	_day.text = tr(s.day)
	_when.text = tr(s.title) if s.from.is_empty() else "%s · %s" % [tr(s.title), s.from]
	hold.text = tr("Carry on") if story.paused else tr("Pause")
	# In the free scenes there is nothing to hold, and the garden's own Pause shows.
	hold.visible = s.kind == Scenes.WATCH or story.paused
	on.visible = Scenes.index_of(s.id) < Scenes.ORDER.size() - 1
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
