extends SceneTree
## Writes the Atrium and chapel library scripts in shelf order for reviewers.
##
##     godot --headless --path . -s res://tools/story_script.gd

const OUT := "res://docs/review/ATRIUM_STORIES.md"
const WALLS := {
	"east": "East wall · God's people and the life of Jesus",
	"north": "North wall · The parables",
}

var _bible: Dictionary
var _failed := false


func _init() -> void:
	var shelf := _json("res://content/world/atrium_shelf.json")
	var library := _json("res://content/world/library.json")
	_bible = _json("res://content/world/scripture.json")
	var lines := PackedStringArray([
		"# The Atrium presentations and chapel library",
		"",
		"Each numbered line is one part of a story or one page of a book. On the felt,",
		"the figures move with the story. After the wondering questions, children",
		"can retell it freely with the figures and put them away. No one checks their answers.",
		"",
		"**Bold words** in a numbered line mark the exact Scripture excerpt. The italic",
		"reference identifies its verse for review. The readings after each script show",
		"what children can open with the book icon, including any surrounding verses.",
		"Each reading preserves the punctuation of the source text. The game joins",
		"the verses of a passage and pairs any open quotation marks at its edges.",
		"",
		"[%s](%s) · [Quotation permissions](%s)" % [_bible.translation, _bible.source, _bible.permissions],
		"",
		str(_bible.get("license", "")),
		"",
		"To revise this script, edit the source files in `content/` and regenerate",
		"with `godot --headless --path . -s res://tools/story_script.gd`.",
	])
	var n := 0
	for wall: String in WALLS:
		lines.append_array(["", "## " + str(WALLS[wall])])
		for item: Dictionary in shelf.get("items", []):
			if str(item.get("shelf", "east")) != wall:
				continue
			n += 1
			lines.append_array(_story(n, str(item["activity"])))
	lines.append_array(["", "## Chapel library"])
	var books: Array = library.get("books", [])
	for i in books.size():
		lines.append_array(_book(i + 1, books[i]))
	if _failed:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	if f == null:
		push_error("Could not write " + OUT)
		quit(1)
		return
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("STORY_SCRIPT %d presentations, %d books -> %s" % [n, books.size(), OUT])
	quit()


func _story(n: int, id: String) -> PackedStringArray:
	var a := _json("res://content/activities/%s.json" % id)
	var src: Dictionary = a.get("source", {})
	var steps: Array = a.get("steps", [])
	var step: Dictionary = steps.front() if not steps.is_empty() else {}
	var ages := PackedStringArray()
	for age: float in a.get("readiness", {}).get("ages", []):
		ages.append(str(int(age)))
	var out := PackedStringArray([
		"", "### %d. %s (%s)" % [n, a.get("title", id), src.get("reference", "")],
		"", "`content/activities/%s.json` · ages %s · %s" % [id, "–".join(ages), a.get("review_status", "")],
		"", "**Notes for reviewers**", "", str(src.get("note", "")),
		"", "**Opening**",
	])
	for line: Dictionary in a.get("intro", []):
		out.append_array(["", str(line["text"])])
	out.append_array(["", "**The story**", ""])
	var readings := {}
	var segs: Array = step.get("segments", [])
	for i in segs.size():
		out.append(_line(i + 1, segs[i]["text"], segs[i].get("scripture", {}), readings))
	out.append_array(["", "**Wondering**", ""])
	for w: String in step.get("wonderings", []):
		out.append("- " + w)
	for s: Dictionary in steps:
		if s.get("id") == "put_away":
			out.append_array(["", "**Putting away**", "", str(s["prompt"])])
	out.append_array(["", "**Closing**"])
	for line: Dictionary in a.get("outro", []):
		out.append_array(["", str(line["text"])])
	out.append_array(["", "**Journal line**", "", str(a.get("journal_line", ""))])
	var rw := str(a.get("real_world_invitation", ""))
	if not rw.is_empty():
		var invitation := _json("res://content/real_world/%s.json" % rw)
		out.append_array(["", "**At home (optional)**", "", str(invitation.get("text", ""))])
	_append_readings(out, readings, "Part")
	return out


func _book(n: int, book: Dictionary) -> PackedStringArray:
	var heading := "### %d. %s" % [n, book["title"]]
	if not str(book.get("source", "")).is_empty():
		heading += " (%s)" % book["source"]
	var details := "`content/world/library.json` · `%s`" % book["id"]
	if book.has("review_status"):
		details += " · " + str(book["review_status"])
	var out := PackedStringArray(["", heading, "", details, ""])
	var pages: Array = book["pages"]
	var excerpts: Dictionary = book.get("scripture", {})
	var readings := {}
	for i in pages.size():
		out.append(_line(i + 1, pages[i], excerpts.get(str(i), {}), readings))
	_append_readings(out, readings, "Page")
	return out


func _line(n: int, words: String, excerpt: Dictionary, readings: Dictionary) -> String:
	var line := "%d. " % n
	if excerpt.is_empty():
		return line + words
	var ref := str(excerpt["reference"])
	var phrase := str(excerpt["text"])
	var at := words.find(phrase)
	var verses: Dictionary = _bible.get("verses", {})
	var passage: Array = _bible.get("readings", {}).get(ref, [ref])
	if phrase.is_empty() or at < 0 or phrase not in str(verses.get(ref, "")) or ref not in passage:
		push_error("Check the Scripture excerpt for %s in “%s”" % [ref, words])
		_failed = true
		return line + words
	var text := PackedStringArray()
	for key: String in passage:
		if not verses.has(key):
			push_error("Missing Scripture reading for " + key)
			_failed = true
			continue
		text.append("> **%s** %s" % [key, verses[key]])
	# Two parts can offer the same passage, as in the parable of the mustard seed.
	var block := "\n>\n".join(text)
	if not readings.has(block):
		readings[block] = []
	readings[block].append(str(n))
	return line + "%s**%s**%s  *%s*" % [words.left(at), phrase, words.substr(at + phrase.length()), ref]


func _append_readings(out: PackedStringArray, readings: Dictionary, label: String) -> void:
	if readings.is_empty():
		return
	out.append_array(["", "**Readings at the book icon**"])
	for block: String in readings:
		var heading := label if readings[block].size() == 1 else label + "s"
		out.append_array(["", "*%s %s*" % [heading, ", ".join(readings[block])], "", block])


func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		return data
	push_error("Could not read " + path)
	_failed = true
	return {}
