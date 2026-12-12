extends SceneTree
## Writes docs/review/ATRIUM_STORIES.md: every Atrium presentation as plain
## text (the story part by part, the wondering questions, what the child
## writes in the journal and the at-home invitation), in shelf order, for
## theological and educational reviewers who should not have to read JSON.
##
##     godot --headless --path . -s res://tools/story_script.gd

const OUT := "res://docs/review/ATRIUM_STORIES.md"
const WALLS := {
	"east": "East wall: God's people and the life of Jesus",
	"north": "North wall: the parables",
}


func _init() -> void:
	var shelf: Dictionary = _json("res://content/world/atrium_shelf.json")
	var lines := PackedStringArray([
		"# The Atrium presentations",
		"",
		"Generated from `content/activities/` by `tools/story_script.gd`; edit the",
		"activity files, not this page, and run the tool again. Each story is told",
		"in parts: the child hears or reads one part, sees the figures move, and",
		"taps Continue. After the last part come the wondering questions (never",
		"answered or checked), then the child retells the story freely with the",
		"figures and puts them away.",
	])
	var n := 0
	for wall: String in WALLS:
		lines.append_array(["", "## " + str(WALLS[wall])])
		for item: Dictionary in shelf.get("items", []):
			if str(item.get("shelf", "east")) != wall:
				continue
			n += 1
			lines.append_array(_story(n, str(item["activity"])))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("STORY_SCRIPT %d presentations -> %s" % [n, OUT])
	quit()


func _story(n: int, id: String) -> PackedStringArray:
	var a: Dictionary = _json("res://content/activities/%s.json" % id)
	var src: Dictionary = a.get("source", {})
	var step: Dictionary = a.get("steps", [{}])[0]
	var out := PackedStringArray(["", "### %d. %s (%s)" % [n, a.get("title", id), src.get("reference", "")], ""])
	out.append("`content/activities/%s.json` · ages %s · %s" % [id, "–".join(PackedStringArray((a.get("readiness", {}).get("ages", []) as Array).map(func(x: Variant) -> String: return str(int(x))))), a.get("review_status", "")])
	out.append_array(["", "**Notes for reviewers:** " + str(src.get("note", "")), ""])
	for line: Dictionary in a.get("intro", []):
		out.append("**Opening:** " + str(line.get("text", "")))
	out.append_array(["", "**The story**", ""])
	var segs: Array = step.get("segments", [])
	for i in segs.size():
		out.append("%d. %s" % [i + 1, segs[i].get("text", "")])
	out.append_array(["", "**Wondering**", ""])
	for w: String in step.get("wonderings", []):
		out.append("- " + w)
	out.append_array(["", "**Journal line:** " + str(a.get("journal_line", ""))])
	var rw := str(a.get("real_world_invitation", ""))
	if not rw.is_empty():
		out.append("**At home (optional):** " + str(_json("res://content/real_world/%s.json" % rw).get("text", "")))
	return out


func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}
