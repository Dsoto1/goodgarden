extends Node
## The learning orchard's files, checked: godot --headless --path . res://tools/check_curriculum.tscn
## Add "-- --write" to write docs/design/CURRICULUM_INVENTORY.md again, and to
## add new ids to the published ones. It never takes an id away.

const IDS := "res://tools/curriculum_ids.json"
const Checker := preload("res://scripts/learning/checker.gd")


func _ready() -> void:
	var began := Time.get_ticks_usec()
	var memory := OS.get_static_memory_usage()
	var map := Curriculum.open()
	var took := (Time.get_ticks_usec() - began) / 1000.0
	print("Read in %.1f ms, %.1f MB." % [took, (OS.get_static_memory_usage() - memory) / 1048576.0])
	var checker := Checker.new(map)
	var errors := checker.run()
	var published: Array = JSON.parse_string(FileAccess.get_file_as_string(IDS))["ids"] if FileAccess.file_exists(IDS) else []
	for id: Variant in checker.lost_ids(published):
		errors.append("the published id '%s' is gone. Keep it with \"now\": \"<new id>\"." % id)
	for e in errors:
		printerr("CURRICULUM: ", e)
	for n in checker.notes:
		print("note: ", n)
	var there := map.skills.keys().filter(func(id: String) -> bool: return map.status(id) == "existing").size()
	print("Curriculum: %d skills (%d in the garden, %d proposed), %d passages; %d problem(s), %d note(s)." % [map.skills.size(), there, map.skills.size() - there, map.passages.size(), errors.size(), checker.notes.size()])
	if "--write" in OS.get_cmdline_user_args():
		preload("res://tools/curriculum_inventory.gd").write(map)
		for id: String in map.skills.keys() + map.passages.keys() + map.materials.keys():
			if id not in published:
				published.append(id)
		published.sort()
		var file := FileAccess.open(IDS, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": map.version, "comment": "Every curriculum id ever published. Written by tools/check_curriculum.tscn -- --write.", "ids": published}, "\t", false) + "\n")
		file.close()
	get_tree().quit(1 if errors.size() > 0 else 0)
