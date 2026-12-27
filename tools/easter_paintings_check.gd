extends RefCounted
## Run with --painted --check-paintings [--save-plates=/absolute/existing/folder].
const Plates := preload("res://tools/easter_paintings.gd")
var failed := false


func _check(ok: bool, detail: String) -> void:
	if not ok:
		push_error("Paintings: " + detail)
		failed = true


func _tap(button: Button) -> void:
	var viewport := button.get_viewport()
	var at := viewport.get_screen_transform() * button.get_global_rect().get_center()
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		await button.get_tree().process_frame
		await button.get_tree().process_frame


func run(plates: Plates, folder: String) -> void:
	var tree := plates.get_tree()
	var story := plates.story
	var bar := plates.bar
	for id: String in Plates.PLATES:
		print("Checking ", id)
		story.begin(id, true)
		_check(not plates.visible and plates.picture.texture != null, id + " load")
		story.time = float(Plates.PLATES[id][1]) + 1.0
		await tree.process_frame
		await tree.process_frame
		await _tap(bar.hold)
		_check(story.paused and plates.visible, id + " hold")
		var rect := plates.picture.get_global_rect()
		_check(plates.get_global_rect().encloses(rect) and not bar.get_global_rect().intersects(rect), id + " fit")
		await RenderingServer.frame_post_draw
		if not folder.is_empty():
			var path := folder.path_join(id + ".jpg")
			_check(plates.get_viewport().get_texture().get_image().save_jpg(path, 0.91) == OK, path)
		await _tap(bar.hold)
		_check(not story.paused, id + " resume")
		if id == "sunday_predawn":
			await _tap(bar.on)
			for i in 100:
				if story.scene.id != id:
					break
				await tree.process_frame
			_check(story.scene.id == "sunday_approach", "continue to free walk")
		else:
			story.time = float(plates.cue[2]) # with --first-ending the meeting ends sooner
			await tree.process_frame
			await tree.process_frame
		_check(not plates.visible and plates.picture.texture == null, id + " release")
	story.begin("sunday_empty_tomb", true)
	_check(not plates.is_processing() and not plates.visible, "empty tomb")
	story.stop()
	print("Paintings check ", "FAILED" if failed else "passed")
	tree.quit(1 if failed else 0)
