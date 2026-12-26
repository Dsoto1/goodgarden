extends Node
## The learning orchard answers nine questions about a made-up garden:
##   godot --headless --path . res://tools/ask_curriculum.tscn
## Add "-- --write" to write docs/design/CURRICULUM_ANSWERS.md again.

const Learner := preload("res://scripts/learning/learner.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")
const PATH := "res://docs/design/CURRICULUM_ANSWERS.md"

var _out := PackedStringArray()


func _ready() -> void:
	var sample: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/curriculum_sample.json"))
	var map := Curriculum.open()
	var child := Learner.new(map)
	child.read(sample["garden"], sample["record"])
	child.add_home(sample["plan"])
	var where := Lessons.garden(sample["garden"], sample["placement"])
	_say("# Nine questions, answered")
	_say("> Written by `tools/ask_curriculum.tscn -- --write` from a made-up garden ([curriculum_sample.json](../../tools/curriculum_sample.json)) on day 52. Mathematics is at Growing and everything else at First steps. The calls behind each answer are in [CURRICULUM_DATA.md](CURRICULUM_DATA.md).")

	_ask("What has this child met?", "learner.skills_with(\"encountered\", subject)")
	for subject: String in map.subjects:
		var met := child.skills_with("encountered", subject)
		if not met.is_empty():
			_say("- **%s:** %s" % [map.label(subject), ", ".join(PackedStringArray(met.map(map.label)))])
	for s: Dictionary in child.scripture():
		_say("- **Scripture:** %s (%s), heard to the end %s, retold for about %d minutes. Understanding: %s." % [s["label"], s["reference"], _times(s["heard"]), s["retold_minutes"], s["understood"]])

	_ask("What has the child shown alone?", "learner.about(skill), learner.words(skill)")
	for skill in child.skills_with("independent"):
		_say("- **%s.** %s" % [map.label(skill), child.words(skill)])
	_say()
	_say("Worked at, but not shown alone, and why:")
	_say()
	for skill in child.skills_with("attempted"):
		if not child.shown_alone(skill):
			var last: Array = child.about(skill)["occasions"]
			_say("- **%s.** %s *(%s: %s.)*" % [map.label(skill), child.words(skill), map.label(last.back()["lesson"]), last.back()["why"]])

	_ask("What could the child try next?", "Lessons.try_next(map, learner, where, \"math\", 5)")
	for n in Lessons.try_next(map, child, where, "math", 5):
		_say("- **%s.** %s For example %s." % [n["label"], Lessons.why(map, n["reason"]), _work(n["work"][0])])
	_say()
	_say("These are suggestions in an order. Nothing is locked, and asking for all of them (`limit` 0) lists what usually comes later too.")

	_ask("How far does mathematics reach?", "map.extent(\"math\")")
	var e := map.extent("math")
	_say("%d skills are in the garden and %d are only proposed. The longest way up has %d steps." % [e["existing"], e["proposed"], e["deepest"]])
	_say()
	for strand: Dictionary in e["strands"]:
		_say("- **%s:** %s" % [strand["label"], ", ".join(PackedStringArray(strand["skills"].map(func(s: Dictionary) -> String: return s["label"] if s["status"] == "existing" else "*%s (proposed)*" % s["label"])))])

	_ask("Which work builds “Sharing equally”?", "map.materials_for(\"math.groups.fair_shares\")")
	for level in map.game_levels():
		var rows := map.materials_for("math.groups.fair_shares", level)
		_say("- **%s:** %s" % [map.level(level)["label"], ", ".join(PackedStringArray(rows.map(func(r: Dictionary) -> String: return map.label(r["material"]) + (" (only some mornings)" if not r["days"].is_empty() else ""))))])

	_ask("When and where do they appear?", "Lessons.practice(map, \"math.groups.fair_shares\", where)")
	for w in Lessons.practice(map, "math.groups.fair_shares", where).slice(0, 8):
		_say("- %s" % _work(w))

	_ask("Which work joins several subjects?", "map.joined_work(3, \"younger\")")
	for j in map.joined_work(3).slice(0, 8):
		_say("- **%s:** %s" % [map.label(j["material"]), ", ".join(PackedStringArray(j["subjects"].map(map.label))).to_lower()])

	_ask("How would a parent put a unit together?", "Lessons.gather(map, {\"topic\": \"bread\", ...}, where), Lessons.look_at_unit(map, unit, where)")
	var first := Lessons.gather(map, {"topic": "bread", "name": "Bread week"}, where)
	_say("Start from a topic, a theme, a skill or a Bible chapter. \"Bread\" gathers %d lessons, with today's first. A parent keeps the ones they like. The sample unit, seen from this garden:" % first["lessons"].size())
	_say()
	var unit := Lessons.look_at_unit(map, map.units["seed_to_bread"], where)
	_say("**%s.** %s It touches %s." % [unit["name"], unit["about"], ", ".join(PackedStringArray(unit["subjects"].map(map.label))).to_lower()])
	_say()
	for i in unit["lessons"].size():
		var row: Dictionary = unit["lessons"][i]
		var there := _there(row)
		if not row["instead"].is_empty():
			there += ". Instead: " + ", ".join(PackedStringArray(row["instead"].map(map.label)))
		_say("%d. **%s**%s. %s *%s.*" % [i + 1, row["label"], " (%s)" % row["reference"] if row.has("reference") else "", row["why"], there.left(1).to_upper() + there.substr(1)])

	_ask("How is progress told without misleading numbers?", "learner.words(skill), learner.so_far(strand, level)")
	for skill in ["math.groups.fair_shares", "math.groups.left_over", "math.money.count_ones", "math.pattern.sort_rule", "math.shape.match", "practical.home.pour", "math.money.give_change"]:
		_say("- **%s.** %s" % [map.label(skill), child.words(skill)])
	var far := child.so_far("math.groups.fair_shares", "older")
	_say()
	_say("A count is only given for a list that can be opened: \"%d of the %d sharing lessons\" is %s, out of %s." % [far["finished"].size(), far["all"].size(), ", ".join(PackedStringArray(far["finished"].map(map.label))), ", ".join(PackedStringArray(far["all"].map(map.label)))])
	print("\n".join(_out))
	if "--write" in OS.get_cmdline_user_args():
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string("\n".join(_out) + "\n")
		file.close()
	get_tree().quit()


func _say(line := "") -> void:
	if line.begins_with("#") or line.begins_with(">"):
		if not _out.is_empty():
			_out.append("")
	_out.append(line)


func _ask(question: String, call: String) -> void:
	_say("## " + question)
	_say()
	_say("`%s`" % call)
	_say()


func _times(n: int) -> String:
	return "once" if n == 1 else "%d times" % n


func _work(w: Dictionary) -> String:
	return "**%s** (%s)" % [w["label"], _there(w)]


func _there(w: Dictionary) -> String:
	var at: Dictionary = w["at"]
	var place := str(at.get("place", ""))
	match w["is"]:
		"now": return "there now, %s" % place
		"later": return "from day %d, %s" % [at["from_day"], place]
		"passed": return "its week is over" + (". A practice page could still open the board" if w["practise"] else "")
		"done": return "done, and offered once" + (". A practice page could still open the board" if w["practise"] else "")
		"today": return "done today, back tomorrow, %s" % place
		"needs": return "waits for other work first, %s" % place
		"season": return "comes back in %s, %s" % [", ".join(PackedStringArray(at["seasons"])).to_lower(), place]
		"home": return "at home, any time"
	return "no way to it is known"
