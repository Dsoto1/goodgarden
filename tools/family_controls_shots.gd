extends Node
## Pictures of Parent Garden's learning and time controls for review, at the
## sizes a tablet shows them. Not part of the game.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 \
##     res://tools/family_controls_shots.tscn -- --out=/abs/dir [--text=1.6] [--level=older]
## Uses a throwaway garden; the controls go on the grown-ups' page the way
## docs/family-controls-integration.md describes, without changing it.

const FamilyControls := preload("res://scripts/ui/family_controls.gd")
const Paths := preload("res://scripts/family_controls/learning_paths.gd")
const Limit := preload("res://scripts/family_controls/playtime_limit.gd")
var out_dir := "user://family_controls_shots"
var main: Main


func _ready() -> void:
	var text := 1.0
	var level := "younger"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		if arg.begins_with("--text="):
			text = float(arg.substr(7))
		if arg.begins_with("--level="):
			level = arg.substr(8)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Settings.persist = false
	Settings.set_value("text_scale", text)
	Settings.set_value("bedtime_prayer", false)
	Settings.set_value("parents_intro_seen", true)
	SaveService.path = "user://family_controls_shots/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.start_new_game()
	await _frames(30)
	_close_modals()
	WorldState.set_fact("player.name", "Fern")
	Settings.set_value("work_level", level)
	Settings.set_value("session_minutes", 30)
	Paths.set_chosen(PackedStringArray(["maps", "nature"]))
	Limit.set_limit(45)
	Limit.add_played(17 * 60.0)
	var tag := "%s_text%.1f" % [level, text]
	var page := ParentPanel.new()
	main.add_overlay(page)
	page.show_gate()
	page._show_page()
	page.show_tab("settings")
	for c in page._body.get_children():
		page._body.remove_child(c)
		c.queue_free()
	FamilyControls.build(page._body)
	page.refit()
	await _frames(20)
	await shot("controls_" + tag)
	# The bottom of the page: scroll to the end.
	for s in page.find_children("*", "ScrollContainer", true, false):
		(s as ScrollContainer).scroll_vertical = 100000
	await _frames(10)
	await shot("controls_" + tag + "_end")
	page.close()
	await _frames(5)
	# The stop card, at a calm moment, once the time is up.
	var guard := PlaytimeGuard.new()
	main.add_child(guard)
	await _frames(5)
	Limit.add_played(60 * 60.0)
	await _frames(240)
	await shot("stop_card_" + tag)
	get_tree().quit()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _close_modals() -> void:
	for c in main.find_children("*", "ModalPanel", true, false):
		(c as ModalPanel).close()
