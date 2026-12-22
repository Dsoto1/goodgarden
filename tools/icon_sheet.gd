extends Node
## Draws every code-made icon with its name, large (as on a tile) and small (as
## in a button), on the game's paper. A quick look for whoever changes an icon.
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/icon_sheet.tscn -- --out=/abs/dir [--only=clap,drum]

const FILES := ["res://scripts/ui/icon.gd", "res://scripts/ui/pet_icons.gd", "res://scripts/ui/calendar_icons.gd"]
const COLUMNS := 10
const EDGE := 62.0
const CELL := Vector2(122, 108)
const ROWS := 6


func _ready() -> void:
	Settings.persist = false
	var out := "user://icon_sheet"
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var paper := ColorRect.new()
	paper.color = Color("fff5dc")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	var kinds := Array(only) if not only.is_empty() else _kinds()
	var each := COLUMNS * ROWS
	for page in ceili(kinds.size() / float(each)):
		var sheet := Control.new()
		sheet.theme = UiStyle.build_theme(1.0)
		add_child(sheet)
		for i in mini(each, kinds.size() - page * each):
			_show(sheet, kinds[page * each + i], Vector2(28 + (i % COLUMNS) * CELL.x, 24 + (i / COLUMNS) * CELL.y))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := "%s/icons_%d.jpg" % [out, page + 1]
		get_viewport().get_texture().get_image().save_jpg(path, 0.92)
		print(path)
		sheet.queue_free()
	get_tree().quit()


func _show(sheet: Control, kind: String, at: Vector2) -> void:
	for look: Array in [[EDGE, Vector2.ZERO], [30.0, Vector2(EDGE + 8, EDGE - 30)]]:
		var glyph := Icon.Glyph.new(kind, look[0])
		glyph.position = at + look[1]
		sheet.add_child(glyph)
	var words := Label.new()
	words.text = kind
	words.add_theme_font_size_override("font_size", 14)
	words.position = at + Vector2(0, EDGE + 2)
	sheet.add_child(words)


## The names each `match kind:` answers to, in the order they are written.
func _kinds() -> Array:
	var found := []
	var line := RegEx.create_from_string("^\\t\\t((?:\"[a-z_0-9]+\",? ?)+):")
	var name := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	for path: String in FILES:
		for text in FileAccess.get_file_as_string(path).split("\n"):
			var hit := line.search(text)
			if hit != null:
				for one in name.search_all(hit.get_string(1)):
					if one.get_string(1) not in found:
						found.append(one.get_string(1))
	for shape: String in SignShapes.KINDS:
		found.append("sign_" + shape)
	return found
