extends RefCounted
## The loading pictures: the Web page's download screen (html/shell.html),
## the boot splash and the cover shown while a garden opens.


static func run(suite: Node) -> void:
	_cover(suite)
	_web_page(suite)
	_boot_splash(suite)
	# Outside a browser the page calls are quiet no-ops.
	WebLoading.title_ready()
	WebLoading.show_garden_cover("Getting the garden ready…", ["Waking the hens…"], true)
	WebLoading.hide_garden_cover()
	suite.check(true, "the page's loading calls do nothing outside a browser")


static func _cover(suite: Node) -> void:
	var cover := LoadingCover.new()
	suite.add_child(cover)
	var valley := cover.get_node("Valley") as TextureRect
	suite.check(valley.texture != null and valley.texture.get_width() > 0, "the garden cover shows the title valley")
	suite.eq(cover.mouse_filter, Control.MOUSE_FILTER_STOP, "the cover keeps taps off the half-built world")
	var first := cover.line.text
	var seen := {first: true}
	for step in 21:
		cover.set_progress(step / 20.0)
		seen[cover.line.text] = true
	suite.eq(seen.size(), LoadingCover.LINES.size(), "every friendly line shows once on the way")
	suite.eq(cover.line.text, cover.lines()[-1], "the last line waits for the finished garden")
	cover.set_progress(0.2)
	suite.eq(cover.progress, 1.0, "the seedling never shrinks back")
	suite.check(cover.lines().size() == LoadingCover.LINES.size() and first == cover.lines()[0], "the page gets the same lines in order")
	cover.free()


static func _web_page(suite: Node) -> void:
	var preset := ConfigFile.new()
	suite.eq(preset.load("res://export_presets.cfg"), OK, "export presets read")
	var web := ""
	for section in preset.get_sections():
		if preset.get_value(section, "platform", "") == "Web":
			web = section + ".options"
	suite.eq(preset.get_value(web, "html/custom_html_shell", ""), "res://html/shell.html", "the Web export uses the game's own page")
	suite.eq(preset.get_value(web, "html/canvas_resize_policy", -1), 2, "the page still lets the game fill the frame")
	suite.check(preset.get_value(web, "html/focus_canvas_on_start", false), "the game still takes keyboard focus on start")
	var page := FileAccess.get_file_as_string("res://html/shell.html")
	for part in ["$GODOT_URL", "$GODOT_CONFIG", "$GODOT_THREADS_ENABLED", "$GODOT_HEAD_INCLUDE", "$GODOT_PROJECT_NAME",
			"id=\"canvas\"", "id=\"status\"", "id=\"status-notice\"", "Engine.getMissingFeatures", "displayFailureNotice",
			"engine.startGame", "onProgress", "statusOverlay.remove()", "window.goodGardenLoading", "role=\"progressbar\""]:
		suite.check(page.contains(part), "the page keeps %s" % part)
	suite.check(page.contains("prefers-reduced-motion") and page.contains("gg-still"), "the page's picture holds still for reduced motion")
	# The game promises to send nothing over the internet: no fonts, images
	# or scripts from elsewhere.
	var outside := RegEx.create_from_string("(src|href)\\s*=\\s*[\"']?(https?:)?//|url\\(\\s*[\"']?(https?:)?//|@import|fetch\\(|XMLHttpRequest|sendBeacon")
	suite.check(outside.search(page) == null, "the page asks nothing of other websites")
	# The page's valley is a copy of the title art. Copy it again after
	# changing assets/title_valley.svg (all but its first line).
	var art := FileAccess.get_file_as_string("res://assets/title_valley.svg").strip_edges()
	suite.check(page.contains(art.substr(art.find("\n") + 1)), "the page's valley matches assets/title_valley.svg")
	suite.check(page.length() < 40000, "the page stays light (%d bytes)" % page.length())


static func _boot_splash(suite: Node) -> void:
	var path := str(ProjectSettings.get_setting("application/boot_splash/image", ""))
	var image: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	suite.check(image != null and image.get_width() >= 960, "the engine's boot splash is the title valley")
	suite.check(FileAccess.get_file_as_bytes(path).size() < 300000, "the boot splash stays small")
	suite.check(FileAccess.file_exists(path.get_base_dir().path_join(".gdignore")), "the splash is kept as a file, not imported as a second texture")
