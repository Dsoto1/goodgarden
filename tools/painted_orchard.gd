extends Control
## Disposable, standalone art review. Never use this host in a family's garden.
const View := preload("res://scripts/ui/orchard/painted_orchard.gd")
const Children := preload("res://tests/orchard_children.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")

var view: View
var out := ""
var samples := View.Awards.REGIONS.keys()
var selected := ""
var touch := false
var failures := 0
var library: Page


func _ready() -> void:
	Settings.persist = false
	SaveService.path = "user://painted_orchard_preview/save.json"
	SaveService.new_game()
	for arg in OS.get_cmdline_user_args():
		if arg == "--touch":
			touch = true
		if arg == "--still":
			Settings.set_value("reduced_motion", true)
		if arg.begins_with("--out="):
			out = arg.substr(6)
		if arg.begins_with("--text="):
			Settings.set_value("text_scale", float(arg.substr(7)))
	Children.move_in("begun")
	theme = UiStyle.build_theme(UiStyle.text_scale())
	ActivityRunner.host = self
	ActivityRunner.practice_finished.connect(_return)
	var model := View.Branch.new()
	model.map.get_ready()
	model.read()
	view = View.new()
	add_child(view)
	view.setup(model, samples)
	view.leave.connect(get_tree().quit)
	view.shelf.connect(_shelf)
	view.practice.connect(_play)
	view.display_keepsake.connect(_show_sample)
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(out)
		await _check()
		get_tree().quit(1 if failures or selected != "bookmark" else 0)


func _show_sample(id: String) -> void:
	selected = id
	var panel := ModalPanel.new()
	add_child(panel)
	var box := panel.open(540)
	panel.heading("Bedroom preview", "star")
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(310, 310)
	image.texture = View.Awards.picture(id)
	box.add_child(image)
	var done := UiStyle.story_button("Done", true)
	done.pressed.connect(panel.close)
	box.add_child(done)


func _play(id: String, level: String) -> void:
	if ActivityRunner.practise(id, level):
		view.hide()


func _return(_activity: ActivityDefinition, _completed: bool) -> void:
	if not view.visible:
		view.orchard.read()
		view.refresh(samples)
		view.show()


func _shelf() -> void:
	if is_instance_valid(library):
		return
	library = Page.new()
	add_child(library)
	library.show_orchard()
	await library.planted
	library.visit(library.orchard.book)


func _tap(id: String) -> void:
	var b := view.find_child(id, true, false) as Button
	if not b or not b.is_visible_in_tree():
		failures += 1
		push_error("Missing button " + id)
		return
	for down in [true, false]:
		var ev: InputEvent = InputEventScreenTouch.new() if touch else InputEventMouseButton.new()
		if not touch:
			ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = b.get_global_rect().get_center()
		ev.pressed = down
		if touch:
			ev.position = get_viewport().get_screen_transform() * ev.position
			Input.parse_input_event(ev)
		else:
			get_viewport().push_input(ev, true)
		await get_tree().process_frame
	await get_tree().process_frame


func _shot(tag: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(tag + ".jpg"), 0.88)


func _check() -> void:
	await _shot("meadow")
	await _tap("Bible")
	assert(is_instance_valid(library))
	for i in 30:
		if is_instance_valid(library.card):
			break
		await get_tree().process_frame
	assert(is_instance_valid(library.card))
	assert(library.card.find_children("Story_*", "Button", true, false).size() == 5)
	library.close()
	await get_tree().process_frame
	await _tap("Reading")
	assert(view.screen == "sharing")
	await _tap("Back")
	await _tap("Numbers")
	assert(view.screen == "branch")
	await _tap("Skill2")
	assert(view._index == 2)
	await _shot("branch")
	await _tap("Try")
	assert(ActivityRunner.is_running())
	ActivityRunner.set_aside()
	await get_tree().process_frame
	assert(view.visible and view.screen == "branch" and view._index == 2)
	await _tap("More")
	await _tap("More")
	await _tap("Earlier")
	await _tap("Sharing")
	assert(view.screen == "sharing")
	await _shot("sharing")
	for action in ["Rolls", "Read"]:
		await _tap(action)
		assert(ActivityRunner.current.id == ("share_rolls" if action == "Rolls" else "five_thousand"))
		ActivityRunner.set_aside()
		await get_tree().process_frame
		assert(view.visible and view.screen == "sharing")
	await _tap("Back")
	assert(view.screen == "branch")
	await _tap("Back")
	await _tap("Continue")
	assert(view.screen == "branch")
	await _tap("Back")
	view.refresh([])
	await get_tree().process_frame
	await _tap("Keepsakes")
	assert(view.find_child("Display", true, false) == null)
	view.refresh(samples)
	await _shot("case")
	for id: String in samples:
		await _tap("Pin" + id)
		assert(view._chosen == id)
	await _tap("Display")
	assert(selected == "bookmark")
	if failures == 0:
		print("Painted orchard checks passed")
