extends Node
## A development preview of the Easter story, from Good Friday to Resurrection
## morning. NEVER part of the game: the `tools` folder is left out of every build.
##
##   godot --path . res://tools/easter_preview.tscn
##   godot --path . res://tools/easter_preview.tscn -- --play        the whole story at once
##   ... -- --play=sunday_stone      from one scene on     --guided    the child walks by itself
##   ... -- --painted --play       optional illustrated close-ups, P for the panel
##   ... -- --painted --stay --play=sunday_meeting    the other ending, close on the women
##   ... -- --still                  Less motion           --quality=low
##
## Pictures and a recording for the review page:
##   ... -- --shots=/abs/dir [--only=friday_cross,sunday_meeting] [--at=0.5]
##   ... --fixed-fps 12 ... -- --film=/abs/dir [--painted] [--only=...]     a frame of the short
##                                   recording for each tick, at the story's own speed
##   ... -- --measure [--only=...] [--quality=low]     what each scene draws, and how many nodes there are
##
## A scratch garden in a save of its own; nobody's real garden is read or written.
## Keys: P hides the panel, Space pauses, N goes on, M shows the staging marks.

const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Story := preload("res://scripts/world/resurrection/easter_story.gd")
const Scenes := preload("res://scripts/world/resurrection/easter_scenes.gd")
const Bar := preload("res://scripts/world/resurrection/easter_bar.gd")
const Family := preload("res://scripts/family.gd")

var main: Main
var gate: Gate
var story: Story
var bar: Bar
var panel: PanelContainer
var _words: Label
var _marks: CheckBox


static func _arg(called: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.substr(called.length() + 3)
	return ""


static func _has(flag: String) -> bool:
	return "--" + flag in OS.get_cmdline_user_args()


func _ready() -> void:
	Settings.persist = false
	if _has("check-paintings"):
		get_viewport().disable_3d = true
	Settings.set_value("bedtime_prayer", false)
	Settings.set_value("reduced_motion", _has("still"))
	Settings.set_value("christmas_mode", false)
	if not _arg("quality").is_empty():
		Settings.set_value("scenery_quality", _arg("quality"))
	SaveService.path = "user://easter_preview/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(10)
	main.start_new_game()
	RenderingServer.render_loop_enabled = (_arg("film") + _arg("shots")).is_empty() and not _has("measure")
	while main.world == null or main.world.weather == null:
		await get_tree().process_frame
	await _wait(5)
	_sample_family()
	gate = Gate.new()
	gate.build(main.world)
	story = Story.new()
	story.build(gate, main)
	story.stay_with_women = _has("stay")
	bar = Bar.new()
	bar.build(story, main)
	if _has("painted"):
		var plates := preload("res://tools/easter_paintings.gd").new()
		main.add_overlay(plates)
		plates.get_parent().move_child(plates, bar.get_index())
		plates.build(story, bar)
		if _has("check-paintings"):
			await preload("res://tools/easter_paintings_check.gd").new().run(plates, _arg("save-plates"))
			return
	if _has("measure"):
		await _measure()
		get_tree().quit()
		return
	var filming := not (_arg("film") + _arg("shots")).is_empty()
	story.show_marks = (not filming and not _has("painted")) or _has("marks")
	story.guided = _has("guided")
	main.world.player.teleport(Vector3(-22.0, 0, -18.5), 0.0)
	main.world.settle()
	main.world.rig.arrive()
	if filming:
		if _arg("film").is_empty():
			await _pictures()
		else:
			await _film()
		get_tree().quit()
		return
	_panel()
	panel.visible = not _has("painted") or (not _has("play") and _arg("play").is_empty())
	if _has("play") or not _arg("play").is_empty():
		story.play_from(_arg("play") if not _arg("play").is_empty() else str(Scenes.ORDER[0].id))


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


## A make-believe household, in this preview's own settings only.
func _sample_family() -> void:
	if not Family.household().is_empty():
		return
	for person: Array in [["Mama", "Parent", {"hair_style": "bun"}], ["Papa", "Parent", {"beard": true}], ["Sam", "Sibling", {"size": "Child"}]]:
		var id := "preview-" + str(person[0]).to_lower()
		var folk: Array = Settings.device_value("family_tree").duplicate()
		folk.append({"id": id, "name": person[0], "role": person[1], "of": "", "story": "", "remembered": false, "origin": ""})
		Settings.set_value("family_tree", folk)
		Family.place(id, person[2])


# --- The panel ---------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or panel == null:
		return
	match key.keycode:
		KEY_P:
			panel.visible = not panel.visible
		KEY_SPACE:
			_hold()
		KEY_N:
			story.skip()
		KEY_M:
			_marks.button_pressed = not _marks.button_pressed


func _hold() -> void:
	if story.paused:
		story.resume()
	else:
		story.pause()


func _panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	panel = PanelContainer.new()
	panel.position = Vector2(10, 84)
	panel.modulate.a = 0.94
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	_words = Label.new()
	_words.add_theme_font_size_override("font_size", 12)
	box.add_child(_words)
	_row(box, [["Whole story", func() -> void: story.guided = false; story.play_from()], ["Walkthrough, hands off", func() -> void: story.guided = true; story.play_from()]])
	_row(box, [["Pause / resume", _hold], ["Skip", func() -> void: story.skip()], ["Stop", func() -> void: story.stop()]])
	var day := ""
	var row: Container
	for s: Dictionary in Scenes.ORDER:
		if s.day != day:
			day = s.day
			var head := Label.new()
			head.text = day
			head.add_theme_font_size_override("font_size", 12)
			box.add_child(head)
			row = GridContainer.new()
			(row as GridContainer).columns = 2
			box.add_child(row)
		_button(row, str(s.id).get_slice("_", 1).capitalize() + " " + str(s.id).get_slice("_", 2) if s.id != "afterwards" else "Afterwards", func() -> void:
			story.going_on = false
			story.guided = false
			story.begin(s.id))
	_tick(box, "Less motion", Settings.get_value("reduced_motion"), func(on: bool) -> void: Settings.set_value("reduced_motion", on))
	_marks = _tick(box, "Staging marks", story.show_marks, func(on: bool) -> void: story.show_marks = on)
	_tick(box, "Stay with the women (news, meeting)", story.stay_with_women, _stay)
	_row(box, [["High", _tier.bind("high")], ["Balanced", _tier.bind("medium")], ["Light", _tier.bind("low")]])


## The other ending: the scene starts again, so the two can be compared.
func _stay(on: bool) -> void:
	story.stay_with_women = on
	if story.running:
		story.begin(story.scene.id)


## Another picture quality grows the garden anew, so the scene starts again.
func _tier(which: String) -> void:
	var id: String = story.scene.get("id", "")
	var going := story.going_on
	story.stop()
	gate.leave()
	Settings.set_value("scenery_quality", which)
	Quality.apply_viewport(get_viewport())
	if not id.is_empty():
		story.begin(id)
		story.going_on = going


func _tick(box: Container, words: String, on: bool, what: Callable) -> CheckBox:
	var it := CheckBox.new()
	it.text = words
	it.button_pressed = on
	it.focus_mode = Control.FOCUS_NONE
	it.add_theme_font_size_override("font_size", 12)
	it.toggled.connect(what)
	box.add_child(it)
	return it


func _row(box: Container, buttons: Array) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	for b: Array in buttons:
		_button(row, b[0], b[1])


func _button(row: Container, words: String, what: Callable) -> void:
	var button := Button.new()
	button.text = words.strip_edges()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(what)
	row.add_child(button)


func _process(_delta: float) -> void:
	if _words == null:
		return
	if not story.running:
		_words.text = "Easter prototype. Awaiting Scripture review."
	else:
		_words.text = "%s  %.0f / %.0f s%s\n%d fps · %d draws" % [story.scene.id, story.time, story.scene.seconds, "  paused" if story.paused else "", Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


# --- Pictures ------------------------------------------------------------------------

## Plays each scene quickly without drawing, and draws it at the shares of its
## length given by --at (default: one third and four fifths).
func _pictures() -> void:
	var dir := _arg("shots")
	DirAccess.make_dir_recursive_absolute(dir)
	var only := _arg("only").split(",", false)
	var shares := _arg("at").split(",", false) if not _arg("at").is_empty() else PackedStringArray(["0.33", "0.8"])
	bar.modulate.a = 1.0 if _has("bar") else 0.0
	main.hud.modulate.a = 1.0 if _has("bar") else 0.0
	# Nothing is drawn between the pictures, only played. Needs --fixed-fps, and
	# would have to go if a scene ever used GPU particles.
	RenderingServer.render_loop_enabled = false
	for i in Scenes.ORDER.size():
		var s: Dictionary = Scenes.ORDER[i]
		if not only.is_empty() and not only.has(s.id):
			continue
		story.going_on = false
		story.guided = true
		story.begin(s.id, true)
		for share in shares:
			var until := float(share) * float(s.seconds)
			while story.time < until and not story.over:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			await _wait(2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("%02d_%s_%02d.png" % [i + 1, s.id, roundi(until)]))
			RenderingServer.render_loop_enabled = false
		print("%s after %.1f s" % [s.id, Time.get_ticks_msec() / 1000.0])


## Which seconds of each scene go into the short recording.
const EXCERPTS := {
	"friday_village": [13, 19], "friday_cross": [17, 24], "friday_grove": [3, 10], "friday_burial": [13, 31], "friday_sealed": [6, 11],
	"saturday_morning": [3, 10], "saturday_lily": [7, 11], "saturday_evening": [4, 9], "sunday_predawn": [8, 24], "sunday_approach": [6, 12],
	"sunday_stone": [6, 27], "sunday_news": [6, 27], "sunday_first_light": [6, 18], "sunday_empty_tomb": [3, 10], "sunday_meeting": [2, 66],
	"sunday_gold": [2, 10], "sunday_lilies": [2, 15], "sunday_village": [4, 14], "afterwards": [27, 40],
}

const STAY_EXCERPTS := {"sunday_news": [9, 28], "sunday_meeting": [42, 70]} # with --stay


func _film() -> void:
	var dir := _arg("film")
	DirAccess.make_dir_recursive_absolute(dir)
	var only := _arg("only").split(",", false)
	main.hud.modulate.a = 0.0
	RenderingServer.render_loop_enabled = false
	for i in Scenes.ORDER.size():
		var s: Dictionary = Scenes.ORDER[i]
		if not only.is_empty() and not only.has(s.id):
			continue
		var part: Array = STAY_EXCERPTS.get(s.id, EXCERPTS[s.id]) if story.stay_with_women else EXCERPTS[s.id]
		story.going_on = false
		story.guided = true
		story.begin(s.id, true)
		while story.time < float(part[0]):
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var frame := 0
		while story.time < float(part[1]) and not story.over:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(dir.path_join("%02d_%04d.jpg" % [i + 1, frame]), 0.93)
			frame += 1
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		print("%s, %d frames after %.1f s" % [s.id, frame, Time.get_ticks_msec() / 1000.0])


## Draws and faces two thirds into each scene. Needs --fixed-fps, as the pictures do.
func _measure() -> void:
	RenderingServer.render_loop_enabled = false
	story.guided = true
	print("scene | draws | faces | nodes | static memory MB | set up ms")
	var only := _arg("only").split(",", false)
	for s: Dictionary in Scenes.ORDER:
		if not only.is_empty() and not only.has(s.id):
			continue
		story.going_on = false
		var began := Time.get_ticks_usec()
		story.begin(s.id, true)
		var took := (Time.get_ticks_usec() - began) / 1000.0
		Engine.time_scale = 4.0 # only what stands there matters
		while story.time < float(s.seconds) * 0.66 and not story.over: # the way up ends on arriving
			await get_tree().process_frame
		Engine.time_scale = 1.0
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		print("%s | %d | %dk | %d | %.1f | %.0f" % [s.id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, took])
	story.stop()
	await _wait(5)
	print("after the story | nodes %d | %.1f MB" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
