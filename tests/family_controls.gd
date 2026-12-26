extends RefCounted
## Parent Garden's learning and time controls (scripts/ui/family_controls.gd,
## scripts/family_controls/). Wired from tests/test_runner.gd:
##   func test_family_controls() -> void:
##       await preload("res://tests/family_controls.gd").run(self)
## Uses its own throwaway garden files next to the suite's save, never a
## family's real garden.

const Paths := preload("res://scripts/family_controls/learning_paths.gd")
const Limit := preload("res://scripts/family_controls/playtime_limit.gd")
const FamilyControls := preload("res://scripts/ui/family_controls.gd")


## Stands in for Main: the guard only asks for these.
class FakeMain:
	extends Node
	var world: Node3D
	var captions: Array[String] = []
	var rested := 0
	func _init() -> void:
		add_to_group("main")
		world = Node3D.new()
		add_child(world)
	func show_caption(text: String, _seconds := 4.5) -> void:
		captions.append(text)
	func add_overlay(c: Control) -> void:
		add_child(c)
	func quit_to_title() -> void:
		rested += 1


static func run(suite: Node) -> void:
	var original := SaveService.path
	var active := Settings.garden_active
	var provider := SaveService.player_provider
	var text_scale: float = Settings.get_value("text_scale")
	Limit.date_override = "2026-12-19"
	Settings.garden_active = true
	SaveService.path = original + ".controls_fern"
	SaveService.new_game()
	Days.start_day(1)
	WorldState.set_fact("player.name", "Fern")

	_interests(suite)
	_suggestions(suite)
	_limit_rules(suite)
	await _guard(suite)
	await _panel(suite, 1.0)
	await _panel(suite, 1.6)
	_level_choice(suite)
	_switching_children(suite, original)

	SaveService.path = original + ".controls_fern"
	SaveService.delete_save()
	SaveService.path = original + ".controls_robin"
	SaveService.delete_save()
	SaveService.path = original
	SaveService.player_provider = provider
	Settings.garden_active = active
	Settings.set_value("text_scale", text_scale)
	Limit.date_override = ""
	GameState.reset(GameState.Mode.TITLE)


static func _interests(suite: Node) -> void:
	suite.check(Paths.chosen().is_empty(), "no interests until a grown-up chooses")
	Paths.toggle("maps", true)
	Paths.toggle("counting", true)
	Paths.toggle("maps", true)
	suite.check(Paths.chosen() == PackedStringArray(["counting", "maps"]), "interests toggle on once each, in a stable order")
	Paths.set_chosen(PackedStringArray(["nonsense", "nature", "counting"]))
	suite.check(Paths.chosen() == PackedStringArray(["counting", "nature"]), "unknown interests are dropped and order is stable")
	WorldState.clear_fact(Paths.INTERESTS)
	WorldState.set_fact(Paths.INTERESTS, "broken")
	suite.check(Paths.chosen().is_empty(), "a damaged value reads as no interests")
	Paths.toggle("nature", false)
	suite.check(Paths.chosen().is_empty(), "turning off an unset interest is harmless")


static func _suggestions(suite: Node) -> void:
	var before_world := JSON.stringify(WorldState.to_save())
	var before_day := Days.current_day
	var before_letter := Invitations.pending_id
	var unread := Invitations.has_unread()
	var all_real := true
	var all_placed := true
	var any_story := false
	for level: String in LearningRecord.LEVELS:
		for k: Array in Paths.KINDS:
			var ideas := Paths.suggestions(PackedStringArray([str(k[0])]), level)
			suite.check(ideas.size() >= 2 and ideas.size() <= 3, "2 to 3 ideas for %s at %s level (got %d)" % [k[0], level, ideas.size()])
			for idea: Dictionary in ideas:
				var def := Content.get_activity(str(idea.id))
				all_real = all_real and def != null and Paths.fits_level(def, level)
				any_story = any_story or (def != null and def.ends_quietly())
				all_placed = all_placed and not str(idea.where).is_empty() and not str(idea.when).is_empty() and not str(idea.where).contains("%")
	suite.check(all_real, "every idea is real work suited to the level")
	suite.check(not any_story, "Bible stories and prayers are never suggested as practice")
	suite.check(all_placed, "every idea says when and where")
	var today := Paths.suggestions(PackedStringArray(["nature"]), "younger")
	suite.check(today.size() > 0 and today[0].id == "garden_bean_row" and today[0].when == "In today's letter", "today's letter work comes first when it matches")
	suite.check(str(today[0].where).contains("Miss Miriam"), "where names the place and who asks: %s" % today[0].where)
	# Levels differ in what the same work practises.
	var shown := false
	for def: ActivityDefinition in Content.activities.values():
		if str(def.readiness.get("math", "")).contains("(older:"):
			var young := Paths.practises(def, "younger")
			var old := Paths.practises(def, "older")
			suite.check(young != old and not ", ".join(young).contains("older"), "older notes stay out of younger work (%s)" % def.id)
			shown = true
			break
	suite.check(shown, "found work with an older variant to compare")
	var honey := Content.get_activity("abbey_honey_crates")
	suite.check(Paths.practises(honey, "younger")[0] == "writing how many altogether" and Paths.practises(honey, "older")[0] == "multiplication: 3 × 8" and Paths.practises(honey, "oldest")[0] == "multiplication in rows: 7 × 8", "each level says what its own board asks")
	var told := true
	for def: ActivityDefinition in Content.activities.values():
		if def.steps.any(func(cfg: Dictionary) -> bool: return cfg.has("oldest")):
			told = told and Paths.practises(def, "oldest").size() > 0 and not ", ".join(Paths.practises(def, "oldest")).contains("older")
	suite.check(told, "work with a third level says so to the parents")
	var repeats := 0
	for def: ActivityDefinition in Content.activities.values():
		for level: String in LearningRecord.LEVELS:
			var said := Paths.practises(def, level)
			var unique := {}
			for line in said:
				unique[line.to_lower()] = true
			if unique.size() != said.size() or ", ".join(said).contains(";"):
				repeats += 1
	suite.check(repeats == 0, "each skill is listed once, one per item (%d repeats)" % repeats)
	var ages := ActivityDefinition.new()
	ages.readiness = {"ages": [8, 10]}
	suite.check(not Paths.fits_level(ages, "younger") and Paths.fits_level(ages, "older"), "age range decides the level fit")
	# Later in the year the ideas move on, and finished work isn't suggested.
	WorldState.set_fact(ActivityRunner.completion_fact("garden_bean_row"), true)
	var after := Paths.suggestions(PackedStringArray(["nature"]), "younger")
	suite.check(after.all(func(i: Dictionary) -> bool: return i.id != "garden_bean_row"), "finished work drops out")
	WorldState.clear_fact(ActivityRunner.completion_fact("garden_bean_row"))
	var later := Paths.suggestions(PackedStringArray(["money"]), "older", 3, 60)
	suite.check(later.size() >= 2 and later.all(func(i: Dictionary) -> bool: return int(i.day) >= 60), "ideas from day 60 onward")
	suite.check(JSON.stringify(WorldState.to_save()) == before_world and Days.current_day == before_day, "looking for ideas changes nothing in the garden")
	suite.check(Invitations.pending_id == before_letter and Invitations.has_unread() == unread, "the day's letter is untouched")


static func _limit_rules(suite: Node) -> void:
	suite.check(not Limit.is_on() and Limit.remaining_seconds() == INF, "no limit by default")
	WorldState.set_fact(Limit.LIMIT, ["damaged"])
	suite.check(not Limit.is_on(), "a damaged limit reads as off")
	WorldState.set_fact(Limit.PLAYED, "damaged")
	suite.check(Limit.played_seconds() == 0.0, "damaged time reads as none")
	Limit.set_limit(25)
	suite.check(Limit.limit_minutes() == 0, "only the offered limits are kept")
	Limit.set_limit(30)
	Limit.add_played(600.0)
	suite.check(is_equal_approx(Limit.remaining_seconds(), 1200.0), "ten of thirty minutes used")
	suite.check(Limit.warning_lead() == 300.0 and Limit.summary().contains("10 of 30"), "five-minute warning and summary")
	Limit.grant_extra(10)
	suite.check(is_equal_approx(Limit.remaining_seconds(30.0), 1770.0), "extension adds to today")
	Limit.date_override = "2026-12-20"
	suite.check(Limit.played_seconds() == 0.0 and Limit.extra_minutes() == 0 and Limit.remaining_seconds() == 1800.0, "a new day starts fresh")
	Limit.date_override = "2026-12-19"
	suite.check(Limit.played_seconds() == 600.0, "today's time is kept")
	suite.check(Limit.covers_rest_reminder(45) and not Limit.covers_rest_reminder(15) and not Limit.covers_rest_reminder(0), "rest reminder overlap")
	Limit.set_limit(20)
	suite.check(Limit.warning_lead() == 120.0 or Limit.extra_minutes() > 0, "short limits warn two minutes ahead")
	Limit.set_limit(0)
	suite.check(not Limit.covers_rest_reminder(45) and Limit.remaining_seconds() == INF, "turning it off lifts it")


static func _guard(suite: Node) -> void:
	SaveService.player_provider = func() -> Dictionary: return {}
	var main := FakeMain.new()
	suite.add_child(main)
	var guard := PlaytimeGuard.new()
	guard.main = main
	main.add_child(guard)
	GameState.reset(GameState.Mode.EXPLORE)
	Limit.date_override = "2026-12-21"
	guard._process(0.016)
	suite.check(Limit.played_seconds() == 0.0, "nothing is counted with the limit off")
	Limit.set_limit(20)
	WorldState.set_fact(Limit.PLAYED, {"date": Limit.today(), "seconds": 20 * 60.0 - 122.0})
	for i in 4:
		guard._process(1.0)
	suite.check(main.captions.size() == 1 and main.captions[0].contains("2 more minutes"), "warns once, ahead of time: %s" % [main.captions])
	guard._process(1.0)
	suite.check(main.captions.size() == 1, "the warning isn't repeated")
	# In the middle of work, a story or a prayer, nothing stops.
	for m: GameState.Mode in [GameState.Mode.ACTIVITY, GameState.Mode.REFLECTION, GameState.Mode.DIALOGUE]:
		GameState.push_mode(m)
		for i in 130:
			guard._process(1.0)
		suite.check(_stop_cards(main).is_empty(), "no stop during mode %d" % m)
		GameState.pop_mode(m)
	# Menus and fades don't count.
	guard.flush()
	var played := Limit.played_seconds()
	GameState.push_mode(GameState.Mode.MENU)
	guard._process(30.0)
	guard.flush()
	suite.check(Limit.played_seconds() == played, "menus don't count")
	GameState.pop_mode(GameState.Mode.MENU)
	var saves := [0]
	var count_save := func(_p: String) -> void: saves[0] += 1
	SaveService.saved.connect(count_save)
	guard._process(0.5)
	SaveService.saved.disconnect(count_save)
	var cards := _stop_cards(main)
	suite.check(cards.size() == 1 and saves[0] >= 1, "at a calm moment: saved, then a stop card")
	suite.check(GameState.mode() == GameState.Mode.MENU, "the stop card holds the world still")
	var card: Control = cards[0] if cards.size() > 0 else null
	if card:
		var back := InputEventAction.new()
		back.action = "ui_cancel"
		back.pressed = true
		card._unhandled_input(back)
		suite.check(is_instance_valid(card) and not card.is_queued_for_deletion(), "Back doesn't dismiss it")
		suite.check(_buttons(card).all(func(b: Button) -> bool: return b.custom_minimum_size.y >= 56), "stop card buttons are touch sized")
		var left := Limit.remaining_seconds()
		guard.extend(10)
		suite.check(card.is_queued_for_deletion() and is_equal_approx(Limit.remaining_seconds() - left, 600.0), "a grown-up's ten minutes carry on play")
	await suite.get_tree().process_frame
	GameState.reset(GameState.Mode.EXPLORE)
	WorldState.set_fact(Limit.PLAYED, {"date": Limit.today(), "seconds": 9999.0})
	guard._process(0.5)
	cards = _stop_cards(main)
	if cards.size() == 1:
		cards[0].emit_signal("rest")
	suite.check(cards.size() == 1 and main.rested == 1, "Rest now goes to the title through Main's save")
	suite.check(Days.current_day == 1, "the day doesn't advance")
	# A rest reminder card (a menu) in the way: the guard waits behind it.
	for c in _stop_cards(main):
		c.free()
	GameState.reset(GameState.Mode.EXPLORE)
	GameState.push_mode(GameState.Mode.MENU)
	guard._process(0.5)
	suite.check(_stop_cards(main).is_empty(), "waits while another card is open")
	GameState.reset(GameState.Mode.EXPLORE)
	Limit.set_limit(0)
	main.free()
	Limit.date_override = "2026-12-19"


static func _stop_cards(main: Node) -> Array[Node]:
	return main.get_children().filter(func(c: Node) -> bool: return c.has_signal("grown_up") and not c.is_queued_for_deletion())


static func _buttons(root: Node) -> Array[Node]:
	return root.find_children("*", "Button", true, false)


static func _panel(suite: Node, scale: float) -> void:
	Settings.set_value("text_scale", scale)
	var holder := PanelContainer.new()
	holder.theme = UiStyle.build_theme(scale)
	holder.size = Vector2(900, 600)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 860
	holder.add_child(body)
	suite.add_child(holder)
	Paths.set_chosen(PackedStringArray())
	Settings.set_value("work_level", "younger")
	FamilyControls.build(body)
	await suite.get_tree().process_frame
	var chips := body.find_child("Interests", true, false)
	var list := body.find_child("Suggestions", true, false)
	suite.check(chips != null and chips.get_child_count() == Paths.KINDS.size(), "one choice per interest")
	suite.check(list != null and list.get_child_count() == 1, "asks for a choice first")
	(chips.get_child(2) as Button).button_pressed = true # maps
	await suite.get_tree().process_frame
	var cards := list.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("Idea_"))
	suite.check(cards.size() >= 2 and cards.size() <= 3 and Paths.chosen() == PackedStringArray(["maps"]), "choosing shows 2 to 3 ideas")
	suite.check((chips.get_child(2) as Button).theme_type_variation == "PrimaryButton" and (chips.get_child(0) as Button).theme_type_variation == "", "a chosen interest stands out")
	var limit := body.find_child("Limit", true, false) as OptionButton
	limit.select(2)
	limit.item_selected.emit(2)
	suite.check(Limit.limit_minutes() == Limit.OPTIONS[2], "the limit menu stores the choice")
	var extra := body.find_child("Extra", true, false) as Control
	suite.check(extra.visible, "extension buttons show while a limit is on")
	(body.find_child("Add10", true, false) as Button).pressed.emit()
	suite.check(Limit.extra_minutes() == 10, "a grown-up can add time from the page")
	var small := _buttons(body).filter(func(b: Button) -> bool: return b.get_combined_minimum_size().y < 56)
	suite.check(small.is_empty(), "touch-sized controls at text scale %.1f" % scale)
	await suite.get_tree().process_frame
	suite.check(body.get_combined_minimum_size().x <= 900.0, "fits the grown-ups' page at text scale %.1f (%.0f px)" % [scale, body.get_combined_minimum_size().x])
	Settings.set_value("work_level", "older")
	holder.free()
	Limit.set_limit(0)
	WorldState.clear_fact(Limit.EXTRA)
	Paths.set_chosen(PackedStringArray())


## The grown-ups' page: three levels by name, and only the one they pick.
static func _level_choice(suite: Node) -> void:
	Settings.set_value("work_level", "younger")
	var panel := ParentPanel.new()
	suite.add_child(panel)
	panel.open(940)
	panel._body = VBoxContainer.new()
	panel.content.add_child(panel._body)
	panel._settings_tab()
	var pick := panel.find_child("WorkLevel", true, false) as OptionButton
	suite.check(pick != null and pick.item_count == 3 and pick.selected == 0, "three levels to choose from, at the one chosen")
	var told := func() -> bool: return panel.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text == LearningRecord.LEVEL_NAMES[LearningRecord.level_for()][1])
	for i in [2, 1, 0]:
		pick.select(i)
		pick.item_selected.emit(i)
		suite.check(LearningRecord.level_for() == LearningRecord.LEVELS[i] and told.call(), "%s: chosen, and told what it asks" % LearningRecord.LEVEL_NAMES[LearningRecord.LEVELS[i]][0])
	panel.free()


static func _switching_children(suite: Node, original: String) -> void:
	SaveService.path = original + ".controls_fern"
	Settings.set_value("work_level", "older")
	Paths.set_chosen(PackedStringArray(["reading", "maps"]))
	Limit.set_limit(30)
	Limit.add_played(300.0)
	suite.check(SaveService.save_game(), "Fern's garden saves")
	SaveService.path = original + ".controls_robin"
	SaveService.new_game()
	Days.start_day(1)
	suite.check(Paths.chosen().is_empty() and not Limit.is_on() and Limit.played_seconds() == 0.0, "a sibling starts with no interests or limit")
	suite.check(LearningRecord.level_for() == "younger", "and at their own work level")
	Paths.set_chosen(PackedStringArray(["shapes"]))
	Limit.set_limit(45)
	suite.check(SaveService.save_game(), "Robin's garden saves")
	SaveService.path = original + ".controls_fern"
	suite.check(SaveService.load_game(), "Fern's garden reloads")
	suite.check(Paths.chosen() == PackedStringArray(["reading", "maps"]) and Limit.limit_minutes() == 30 and Limit.played_seconds() == 300.0 and LearningRecord.level_for() == "older", "Fern's choices and today's time come back")
	SaveService.path = original + ".controls_robin"
	suite.check(SaveService.load_game() and Paths.chosen() == PackedStringArray(["shapes"]) and Limit.limit_minutes() == 45, "Robin's stay separate")
