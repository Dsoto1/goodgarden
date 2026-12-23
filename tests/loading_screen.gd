extends RefCounted
## The loading pictures: the Web page's download screen (html/shell.html),
## the boot splash and the cover shown while a garden opens.


static func run(suite: Node) -> void:
	_cover(suite)
	_web_page(suite)
	_boot_splash(suite)
	# Outside a browser the page calls are quiet no-ops.
	WebLoading.title_ready()
	suite.check(not WebLoading.show_garden_cover("Getting the garden ready…", ["Waking the hens…"], true), "a native build uses the local flower")
	WebLoading.hide_garden_cover()


static func _cover(suite: Node) -> void:
	var season: bool = Christmas.on()
	Settings._values[Christmas.KEY] = true
	var winter := LoadingCover.new()
	suite.eq(winter.get_node("Valley").texture, load("res://assets/storybook/noel.webp"), "opening a Christmas garden keeps the snowy kitten")
	winter.free()
	Settings._values[Christmas.KEY] = false
	var cover := LoadingCover.new()
	Settings._values[Christmas.KEY] = season
	suite.add_child(cover)
	var valley := cover.get_node("Valley") as TextureRect
	suite.eq(valley.texture, load("res://assets/storybook/welcome.webp"), "opening a garden keeps the illustrated title")
	cover.show_caption()
	suite.check(cover._caption.visible and cover._bloom.texture != null, "native loading has the illustrated flower")
	_resize_pages(suite)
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


## Both the live painting and the illustrated buttons must survive a change
## of orientation while open. Compare their actual rectangles after each turn.
static func _resize_pages(suite: Node) -> void:
	const Story := preload("res://scripts/ui/storybook.gd")
	var screen := Control.new()
	suite.add_child(screen)
	var cover := LoadingCover.new()
	screen.add_child(cover)
	var page := Story.Board.new()
	page.texture = Story.art("book")
	page.mount(screen)
	var close := Story.hit("Close")
	Story.place(page, close, 0.925, 0, 0.075, 0.14)
	var titles := []
	var corners := []
	for view: Vector2 in [Vector2(1280, 960), Vector2(1680, 720), Vector2(1280, 1706), Vector2(1280, 720)]:
		screen.size = view
		titles.append(cover.get_node("Valley").get_rect())
		corners.append(page.position + close.position)
	suite.eq(titles, [Rect2(0, 120, 1280, 720), Rect2(200, 0, 1280, 720), Rect2(0, 0, 1280, 720), Rect2(0, 0, 1280, 720)], "tablet, ultrawide, portrait and landscape keep the complete title painting")
	suite.eq(corners, [Vector2(1184, 120), Vector2(1384, 0), Vector2(1184, 493), Vector2(1184, 0)], "the touch target follows the journal's painted corner after each resize")
	screen.free()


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
	suite.check(page.contains('src="$GODOT_SPLASH"'), "the download screen reuses the engine splash")
	var art := FileAccess.get_file_as_string("res://assets/storybook/bloom.svg").strip_edges()
	suite.check(not art.is_empty() and page.contains(art), "the opening flower matches the native illustration")
	# The page frames its painting as PaintingFit does and draws the same
	# strips beside it. Encode the drawing again when it changes.
	var strips := Marshalls.raw_to_base64(FileAccess.get_file_as_bytes("res://assets/storybook/endpaper.svg"))
	suite.check(not strips.is_empty() and page.contains("data:image/svg+xml;base64,%s\"" % strips), "the opening endpapers match the native ones")
	suite.check(page.contains("--unit: min(100vw / %d, 100vh / %d);" % [ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height")]), "the opening page measures in the game's own pixels")
	suite.check(page.length() < 40000, "the page stays light (%d bytes)" % page.length())


static func _boot_splash(suite: Node) -> void:
	var path := str(ProjectSettings.get_setting("application/boot_splash/image", ""))
	var image: Image = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	suite.check(image != null and image.get_width() >= 960, "the engine splash is large enough for the painted lettering")
	suite.check(FileAccess.get_file_as_bytes(path).size() < 300000, "the boot splash stays small")
	suite.check(FileAccess.file_exists(path.get_base_dir().path_join(".gdignore")), "the splash is kept as a file, not imported as a second texture")
