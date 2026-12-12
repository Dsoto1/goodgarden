class_name WeekSummary
extends RefCounted
## A one-page picture of the child's week for grown-ups to keep or share:
## the days played, a few numbers, the week's postcards and questions to talk
## about. Drawn off screen and saved as a PNG (downloaded in a browser, in the
## Pictures folder elsewhere). The game sends it nowhere; where it is saved,
## the family decides who sees it, so the page is told where it goes first.

const SIZE := Vector2i(1200, 900)


## The page itself, ready to draw at SIZE.
static func build() -> Control:
	var root := PanelContainer.new()
	root.size = Vector2(SIZE)
	var paper := UiStyle.card(Color("fbf3dc"), 0)
	paper.border_color = Color("c9a675")
	paper.set_border_width_all(10)
	paper.set_content_margin_all(36)
	root.add_theme_stylebox_override("panel", paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	root.add_child(col)
	var s := ParentPanel.week_stats()
	var span := ParentPanel.week_days()
	var title := UiStyle.label(TranslationServer.translate("The Good Garden: week %d") % int(s["week"]), "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	# The week's days, filled in where the child played.
	var days := HBoxContainer.new()
	days.alignment = BoxContainer.ALIGNMENT_CENTER
	days.add_theme_constant_override("separation", 14)
	col.add_child(days)
	var played := {}
	for e: Dictionary in Journal.entries():
		played[int(e.get("day", 0))] = true
	for k in 7:
		var d := span.x + k
		days.add_child(DayDot.new(Days.weekday_name(d).left(1), played.has(d), d <= span.y))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	col.add_child(grid)
	grid.add_child(ParentPanel.stat_card("sun", "%d / %d" % [int(s["days"]), int(s["of_days"])], TranslationServer.translate("days played")))
	grid.add_child(ParentPanel.stat_card("seedling", str(s["work"]), TranslationServer.translate("pieces of work")))
	grid.add_child(ParentPanel.stat_card("letter", str(s["letters"]), TranslationServer.translate("letters read")))
	grid.add_child(ParentPanel.stat_card("lens", str(s["found"]), TranslationServer.translate("things found")))
	var cards := GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 14)
	cards.add_theme_constant_override("v_separation", 12)
	col.add_child(cards)
	for e in ParentPanel.week_postcards(6):
		cards.add_child(JournalPanel.postcard(e))
	col.add_child(UiStyle.label(TranslationServer.translate("Talk about it:"), "SmallLabel"))
	for q in ParentPanel.talk_questions():
		col.add_child(UiStyle.label("• " + q, "SmallLabel"))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var foot := UiStyle.label(TranslationServer.translate("Made from your child's journal in The Good Garden."), "SmallLabel")
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)
	return root


## False where the picture has nowhere a grown-up could find it: the iPad
## app has no Pictures folder Godot can reach (it would need a share sheet).
static func can_save() -> bool:
	return not OS.has_feature("ios")


## Where the picture will go, said before it is saved.
static func where_it_goes() -> String:
	if OS.has_feature("web"):
		return TranslationServer.translate("Your browser downloads it, like any other file.")
	if OS.has_feature("android"):
		return TranslationServer.translate("It goes to this tablet's Pictures folder, where photo apps can see it.")
	return TranslationServer.translate("It goes to your Pictures folder.")


## Draws the page and saves it. Returns where it went, without the full path
## ("" if it couldn't).
static func save(tree: SceneTree) -> String:
	var img := await render(tree)
	if img == null:
		return ""
	var name := "GoodGarden-week-%d.png" % int(ParentPanel.week_stats()["week"])
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), name, "image/png")
		return TranslationServer.translate("as a download: %s") % name
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir.is_empty() or not DirAccess.dir_exists_absolute(dir):
		dir = ProjectSettings.globalize_path("user://")
	if img.save_png(dir.path_join(name)) != OK:
		return ""
	var folder := dir.trim_suffix("/").trim_suffix("\\").get_file()
	return TranslationServer.translate("in %s: %s") % [folder, name]


## The page as an image (null where nothing is drawn, as in tests).
static func render(tree: SceneTree) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := build()
	var ui_root := tree.get_first_node_in_group("ui_roots") as Control
	if ui_root:
		page.theme = ui_root.theme
	vp.add_child(page)
	tree.root.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	return img


## One day of the week: its letter in a circle, filled green once played.
class DayDot:
	extends Control
	var letter := ""
	var played := false
	var reached := true

	func _init(l: String, p: bool, r: bool) -> void:
		letter = l
		played = p
		reached = r
		custom_minimum_size = Vector2(64, 64)

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 30.0, Color("6f9a52") if played else (Color("fffdf6") if reached else Color("efe4c8")))
		draw_arc(c, 30.0, 0.0, TAU, 40, Color("6f9a52") if played else Color("c9a675"), 3.0, true)
		var font := get_theme_default_font()
		var fs := 26
		var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if played else Color("7a5a3a"))
