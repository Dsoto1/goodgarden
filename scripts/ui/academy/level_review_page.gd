extends "res://scripts/ui/academy/academy_page.gd"
## Behind the parent gate. The decision belongs to this child and this subject.

const BoardSkills := preload("res://scripts/learning/board_skills.gd")


func build() -> void:
	title = "Level suggestions"
	var offers := Suggestions.review(child, plan)
	if offers.is_empty():
		words(card(), "There are no new suggestions right now.")
		return
	var shelf: String = args.get("shelf", "")
	if not offers.has(shelf):
		shelf = offers.keys()[0]
	if offers.size() > 1:
		var tabs := flow()
		for s: Array in Registry.SUBJECTS:
			if offers.has(s[0]):
				chip(tabs, s[3], shelf == s[0], func() -> void:
					args.shelf = s[0]
					desk.redraw()).name = "Review_" + s[0]
	var offer: Dictionary = offers[shelf]
	var panel := card("", self, Look.NOTICE if offer.has("practice") else Look.TINT)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	panel.add_child(line)
	subject_tree(line, shelf, 112)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(info)
	if offer.has("practice"):
		_practice(shelf, offer, panel, info)
	else:
		_move_up(shelf, offer, panel, info)


func _move_up(shelf: String, offer: Dictionary, panel: Control, info: Control) -> void:
	var name_of := tr(Registry.subject_name(shelf))
	var level := tr(Registry.level_short(offer.current))
	var next := tr(Registry.level_short(offer.next))
	words(info, tr("Try %s for %s?") % [tr(Registry.level_name(offer.next)), name_of], "PromptLabel")
	own_words(info, tr("%s finished %d activities at %s without in-game hints across %d garden days.") % [child.name, offer.examples.size(), level, offer.days])
	small(panel, tr("Only the %s setting would change. You can switch back at any time.") % name_of)
	var actions := flow(panel)
	tap(actions, tr("Keep %s") % level, _decide.bind(false, child.key, shelf, offer.current, offer.next)).name = "KeepLevel"
	tap(actions, tr("Use %s") % next, _decide.bind(true, child.key, shelf, offer.current, offer.next), "PrimaryButton").name = "UseLevel"
	var board := Content.get_activity(offer.changed)
	var here := BoardSkills.of(board.steps_at(offer.current))
	var ahead := BoardSkills.of(board.steps_at(offer.next))
	var description := tr("Try the %s version without recording progress.") % next
	for task: String in ahead:
		if task not in here:
			description = tr("%s adds %s. Preview won’t record progress.") % [next, task]
			break
	var sample := setting(list(), Registry.lesson(offer.changed).title, description)
	tap(sample, "Preview", func() -> void: desk.practise(offer.changed, offer.next, false)).name = "PreviewLevel"
	var seen := list("What the garden noticed", self, "  ·  ".join(Registry.skill_words(offer.skills)))
	_examples(seen, offer)
	small(self, "The garden can’t tell if someone helped off screen. If you keep this level, the next suggestion will use fresh work.")


func _practice(shelf: String, offer: Dictionary, panel: Control, info: Control) -> void:
	title = "Practice together"
	foot("Not now", _decide.bind(false, child.key, shelf, offer.current, ""), "SkipPractice", false)
	words(info, Registry.map().label(offer.skill), "PromptLabel")
	own_words(info, tr("%s used “Show me” on two garden days while practicing this skill.") % child.name)
	small(info, tr("%s stays at %s.") % [tr(Registry.subject_name(shelf)), tr(Registry.level_short(offer.current))])
	words(panel, _at_home(offer.skill))
	var ideas := list("Activities to try", self, "Preview leaves the garden unchanged. Schedule lets you choose a day.")
	for id: String in offer.practice:
		var lesson := Registry.lesson(id)
		var line := setting(ideas, lesson.title)
		tap(line, "Preview", func() -> void: desk.practise(id, offer.current, false)).name = "Preview_" + id
		tap(line, "Schedule", _schedule.bind(child.key, shelf, id), "PrimaryButton").name = "Schedule_" + id
	_examples(list("When “Show me” was used"), offer)
	small(self, "Asking for help is part of learning. Choose Not now to wait for fresh examples.")


func _schedule(key: String, shelf: String, id: String) -> void:
	if is_inside_tree() and desk.page == self and key == child.key and not plan.ahead().has(id):
		desk.go("assign", {"entry": {"lesson": id}, "practice_subject": shelf, "practice_child": key})


func _examples(seen: Control, offer: Dictionary) -> void:
	for example: Dictionary in offer.examples:
		var id: String = example.id
		var when := tr("Garden day %d") % example.day
		if example.get("part", 0) > 0:
			when += tr("  ·  Part %d") % example.part
		row(seen, Registry.lesson(id).title, when, func() -> void: desk.go("lesson", {"id": id}))


## A small way to play together, with things already at home.
func _at_home(skill: String) -> String:
	match skill:
		"math.groups.left_over":
			return tr("Give two toys seven blocks to share equally. What’s left over? What happens if you add one more?")
		"math.groups.fair_shares":
			return tr("Give two toys six blocks to share. Deal them out one by one. Does each toy have the same number?")
		"math.groups.equal_groups", "math.groups.times", "math.groups.skip_count":
			return tr("Lay out three pairs of socks. Count by twos together, then check by counting each sock.")
		"math.time.clock_hours":
			return tr("Draw a clock with two movable paper hands. Take turns setting the hands and naming the hour.")
		"math.time.elapsed":
			return tr("Draw a clock together. Point to breakfast time, then move the hands forward half an hour.")
		"reading.sounds.first":
			return tr("Play I Spy with the first sound of a word. Try “I spy something that starts with mmm.”")
		"geography.maps.arrows", "geography.maps.compass":
			return tr("Draw a map of the room. Take turns hiding a toy and giving directions to find it.")
		"practical.home.set_table":
			return tr("Set one place at the table together. Let your child copy it for a favorite toy.")
		"nature.animals.homes":
			return tr("Draw a pond and a tree. Pick an animal together. Where might it sleep or find a meal?")
	var group := skill.get_slice(".", 0)
	var strand := skill.get_slice(".", 1)
	if group == "math":
		match strand:
			"fractions": return tr("Fold a piece of paper in half, then in half again. Open it and count the equal parts.")
			"money": return tr("Make a pretend shop with price tags. Take turns paying with paper coins and checking the change.")
			"number": return tr("Count out a few spoons together. Slide each one across the table as you say its number.")
			"shape": return tr("Hunt for shapes in the room. Can you find two things with the same outline?")
			"measure": return tr("Find two objects. Guess which is longer, then line up the ends and check together.")
			"pattern": return tr("Start a pattern with two colors of blocks. Take turns choosing what comes next.")
	if group in ["spelling", "reading"]:
		return tr("Pick a familiar word from a favorite book. Write it together and look for it on another page.")
	return tr("Try the first turn together. Let your child teach a favorite toy how to do the next one.")


func _decide(move_up: bool, key: String, shelf: String, current: String, next: String) -> void:
	# Taps are deferred. A second tap or a child switch must never place a sibling.
	if not is_inside_tree() or desk.page != self or child.key != key or plan.status == "newer" or plan.placement.get(shelf, child.level) != current:
		return
	plan.reviewed[shelf] = child.day
	if move_up:
		plan.place(shelf, next)
	var message := tr("%s now uses %s.") if move_up else tr("%s stays at %s.")
	var said := message % [tr(Registry.subject_name(shelf)), tr(Registry.level_short(next if move_up else current))]
	desk.keep(plan, tr("We’ll wait for new examples.") if next.is_empty() else said)
	desk.back()
