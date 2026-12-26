extends RefCounted
## Every sign in the game's words is in its lettering. A browser has no other
## font to borrow one from: it shows an empty box.


static func run(suite: Node) -> void:
	var font := UiStyle.font()
	var odd := RegEx.create_from_string("[^\\x00-\\x7E]")
	var quoted := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"")
	var files := PackedStringArray()
	for dir: String in ["res://scripts", "res://autoload", "res://content"]:
		_walk(dir, files)
	var missing := {}
	var seen := {}
	for file in files:
		var text := FileAccess.get_file_as_string(file)
		var said := PackedStringArray([text])
		if file.ends_with(".gd"): # what it says, not what is said about it
			said.clear()
			for one in quoted.search_all(text):
				said.append(one.get_string())
		for one in odd.search_all(" ".join(said)):
			seen[one.get_string()] = true
			if not font.has_char(one.get_string().unicode_at(0)):
				missing[one.get_string()] = file
	suite.check(files.size() > 1000 and seen.has("’") and seen.has("✓"), "all the game's words are looked through (%d files)" % files.size())
	suite.eq(missing, {}, "and its lettering has every sign in them (tools/make_marks_font.py)")
	var plain := FontVariation.new()
	plain.base_font = load(UiStyle.FONT_PATH)
	plain.variation_opentype = (font as FontVariation).variation_opentype
	suite.eq([font.get_height(26), font.get_ascent(26)], [plain.get_height(26), plain.get_ascent(26)], "a line with one of its own signs is no taller than another")


static func _walk(dir: String, out: PackedStringArray) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub), out)
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() in ["gd", "json"]:
			out.append(dir.path_join(file))
