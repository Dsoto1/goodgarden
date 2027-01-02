extends Node
## Headless test suite. Run:
##   godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 when every test passes, 1 otherwise.
##
## Unit tests cover world facts, conditions, saves and each activity
## primitive; the end-to-end test plays the vertical slice's required flow
## (letter -> Miriam -> planting -> table -> Atrium -> rest -> save/reload)
## through the same calls real input uses.

const SAVE_PATH := "user://test_saves/test_garden.json"
const AcademyFamily := preload("res://scripts/academy/academy_family.gd")
## Raise this as tests are added; fewer checks means some never ran.
const MIN_CHECKS := 11246 # excludes the check of this count itself

var _failures := 0
var _checks := 0
var _current := ""


func _ready() -> void:
	OS.low_processor_usage_mode_sleep_usec = 1 # with --fixed-fps 60, waiting takes no time at all
	Settings.persist = false
	Settings.set_value("reduced_motion", true) # tweens become instant
	Settings.set_value("bedtime_prayer", false) # its own test says Amen; the others go straight to sleep
	SaveService.path = SAVE_PATH
	SaveService.delete_save()
	var tests := [
		test_content_is_valid, test_validator_catches_errors, test_conditions_and_tokens,
		test_save_round_trip_and_migration, test_space_along_line, test_count_into_slots,
		test_match_to_outline_self_correction, test_story_handoff_and_put_away, test_parable_growth_and_put_away, test_chapel_library_books, test_storybook_paint, test_scripture_review, test_story_moments, test_atrium_stories, test_calling_of_the_fishermen, test_sit_and_hold_rod, test_build_word, test_label_pictures, test_measure_with_units, test_pour_to_line, test_pay_with_coins, test_look_closely, test_young_child_access, test_older_work_level, test_sequence_cards,
		test_observations_never_score_reflection, test_keeps_only_what_it_shows, test_pointer_events_drag_pieces, test_props_catalog, test_recorded_sounds, test_animal_moments, test_animal_friends, test_large_text_fits, test_lettering, test_free_time, test_gentle_evening, test_small_finds,
		test_continue_pattern, test_world_remembers, test_learning_contract, test_reaching_boards, test_year_of_work, test_fit_shapes, test_give_change, test_fill_order, test_compose_letter, test_follow_directions, test_words_heard, test_share_equally,
		test_weeks_3_to_12_activities_build, test_wider_world_opens_in_time,
		test_board_review, test_chores_review, test_activity_checkpoint, test_character_poses, test_personal_greetings, test_interaction_review, test_scenery_quality_and_batching, test_family_gardens, test_garden_safety, test_family_controls, test_parent_academy, test_camera_glide, test_loading_screen, test_songbook, test_celebration, test_scrapbook, test_calendar, test_valley_wonders, test_seats, test_curriculum, test_orchard, test_milestones, test_first_farm_trip, test_my_garden, test_vertical_slice_end_to_end,
	]
	for t: Callable in tests:
		_current = t.get_method()
		var before := _checks
		SaveService.new_game()
		await t.call()
		print("%s: %d checks" % [_current, _checks - before])
	SaveService.delete_save()
	# A script that fails to compile makes its checks vanish rather than fail.
	check(_checks >= MIN_CHECKS, "at least %d checks ran (did a script fail to compile?)" % MIN_CHECKS)
	print("\n%d checks, %d failure(s)" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL [%s] %s" % [_current, what])


func eq(a: Variant, b: Variant, what: String) -> void:
	check(a == b, "%s (got %s, expected %s)" % [what, a, b])


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


# --- Unit tests -----------------------------------------------------------------

func test_content_is_valid() -> void:
	var errors := ContentValidator.new().run()
	for e in errors:
		printerr("  content: ", e)
	eq(errors.size(), 0, "authored content has no validation errors")
	# Every working day asks for three jobs; the day of rest asks for none.
	for d in range(1, 253):
		var weekend := d % 7 == 0 or d % 7 == 6
		eq(TodaysWork.jobs(Content.get_invitation("inv_day_%03d" % d)).size(), 0 if weekend else 3, "day %d has %s" % [d, "no jobs (weekend)" if weekend else "three jobs"])


func test_validator_catches_errors() -> void:
	var bad := ActivityDefinition.from_dict({"id": "bad", "steps": [{"id": "a", "primitive": "juggle"}, {"id": "a", "primitive": "story_figures"}], "replay": "sometimes"})
	var errors := bad.validate()
	check(errors.size() >= 3, "unknown primitive, duplicate step id and bad replay are reported (%s)" % [errors])


func test_first_farm_trip() -> void:
	await _in_a_garden("res://tests/first_farm_trip.gd")


func test_my_garden() -> void:
	for book in ["bed_reach", "plot_feedback", "garden_window"]:
		await _in_a_garden("res://tests/%s.gd" % book)


func test_wider_world_opens_in_time() -> void:
	Days.current_day = 1
	var coast: Dictionary = Content.get_world("regions")["regions"].filter(func(e: Dictionary) -> bool: return e["id"] == "coast")[0]
	check(not World.is_open(coast), "the coast is not open on day 1")
	Days.current_day = 64
	check(World.is_open(coast), "the coast opens in week 10")
	check(Terrain.height(Terrain.SEA_X + 30.0, 0.0) < Terrain.SEA_LEVEL, "beyond the shore is the sea")
	check(absf(Terrain.height(Terrain.SITES["coast"][0].x, Terrain.SITES["coast"][0].y) - Terrain.site_level("coast")) < 0.01, "the harbour stands on level ground")
	const Route := preload("res://scripts/world/parade_route.gd")
	check(Route.prize(5).is_empty(), "the very first Friday parade leaves the farm for Monday")
	check(Route.prize(33).is_empty(), "the farm is already open before market week")
	for day in [19, 40, 47, 54, 61, 68]:
		Days.current_day = day
		var prize := Route.prize(day)
		check(not prize.is_empty() and not World.is_open(prize), "Friday road is still locked before parade %d" % day)
		check(prize.id not in Route.open_roads(), "the parade respects locked roads")
		WorldState.set_fact("parade.road." + prize.id, day)
		check(prize.id in Route.open_roads(), "the next parade includes the early road")
		check(World.is_open(prize) and Discovery.map_unlocked(), "the early road is available on the map")
		for entry in Content.get_world("regions").regions:
			if entry.get("parade_road") == prize.id:
				check(World.is_open(entry), "open the indoor door with " + prize.id)
		WorldState.clear_fact("parade.road." + prize.id)
		Days.current_day += 3
		check(World.is_open(prize), "the road still opens on Monday without a parade")
	Days.current_day = 1
	# The chalk pictures spread round the fountain for every size of parade.
	const VillageRegion := preload("res://scripts/world/regions/village_region.gd")
	for festival: bool in [false, true]:
		var widest := 0.0
		for n in range(3, 9):
			var points := Route.pictures(n, festival)
			var gap := INF
			var ok := points.size() == n and points[0].is_equal_approx(Route.SUN)
			for i in n:
				var p: Vector3 = points[i]
				gap = minf(gap, p.distance_to(points[(i + 1) % n]))
				for j in n:
					if j != i:
						ok = ok and p.distance_to(points[j]) > 2.6
				# Clear of the fountain, the stall counters and the long table.
				ok = ok and p.distance_to(Vector3.ZERO) > 2.4 and absf(p.x) < absf(VillageRegion.STALLS[0][0].x) - 1.0
				ok = ok and p.z > VillageRegion.LONG_TABLE.z + 1.9 and Route.in_parade_area(p, festival)
			widest = maxf(widest, absf(points[min(2, n - 1)].x))
			check(ok and gap > (3.0 if n <= 6 else 2.6), "%d %s pictures stand apart round the fountain (%.2f m)" % [n, "festival" if festival else "parade", gap])
		check(widest > (4.0 if festival else 3.0), "the %s loop reaches out across the square" % ["festival" if festival else "parade"])
	check(Route.pictures(8, true)[2].distance_to(Route.pictures(8, true)[3]) > Route.pictures(8, false)[2].distance_to(Route.pictures(8, false)[3]), "the festival loop is the bigger one")


func test_conditions_and_tokens() -> void:
	Days.current_day = 3
	WorldState.set_fact("garden.bed_1", {"crop": "beans"})
	WorldState.set_fact("home.table_set_day", 3)
	check(WorldState.matches([{"fact": "garden.bed_1", "exists": true}]), "exists")
	check(WorldState.matches([{"fact": "home.table_set_day", "is_today": true}]), "is_today")
	check(not WorldState.matches([{"not": {"fact": "home.table_set_day", "is_today": true}}]), "not")
	check(WorldState.matches([{"any": [{"day": 1}, {"day_at_least": 2}]}]), "any/day_at_least")
	WorldState.apply_effects([{"op": "set", "fact": "x", "value": {"d": "$day", "n": "$s.count"}}, {"op": "increment", "fact": "y"}, {"op": "increment", "fact": "y"}], {"day": 3, "s.count": 4})
	eq(WorldState.get_fact("x"), {"d": 3, "n": 4}, "tokens resolve inside values")
	eq(WorldState.get_fact("y"), 2, "increment")


func test_save_round_trip_and_migration() -> void:
	Days.current_day = 2
	WorldState.set_fact("garden.bed_1", {"crop": "beans", "planted_day": 1})
	Journal.add("work", "I planted beans.", "garden_bean_row")
	Discovery.discover("garden")
	Invitations.deliver("inv_day_002")
	check(SaveService.save_game(), "save succeeds")
	SaveService.new_game()
	check(not WorldState.has_fact("garden.bed_1"), "new game clears facts")
	check(SaveService.load_game(), "load succeeds")
	eq(Days.current_day, 2, "day restored")
	eq(int(WorldState.get_fact("garden.bed_1")["planted_day"]), 1, "fact restored")
	eq(Journal.entries().size(), 1, "journal restored")
	check(Discovery.is_discovered("garden"), "discovery restored")
	Discovery.enter("home")
	Discovery.enter("river", false)
	eq(Discovery.current, "river", "a small place labels the HUD while inside it")
	check(not Discovery.is_discovered("river"), "small places are not map destinations")
	Discovery.leave("river")
	eq(Discovery.current, "home", "leaving a place falls back to the region around it")
	eq(Invitations.pending_id, "inv_day_002", "unread letter restored")
	var old := {"schema_version": 0, "flags": {"home.table_set_day": 1}, "days": {"current_day": 1}}
	var migrated := SaveService.migrate(old)
	eq(migrated.get("schema_version"), SaveService.SCHEMA_VERSION, "migrated to current schema")
	check(migrated.get("world", {}).has("home.table_set_day"), "v0 flags moved to world facts")
	check(SaveService.migrate({"schema_version": 99}).is_empty(), "saves from the future are refused, not corrupted")
	# A save from before the Monday-to-Sunday week resumes where the child really got to.
	var mid := SaveService.migrate({"schema_version": 1, "days": {"current_day": 8}, "invitations": {"pending_id": "inv_day_008"},
		"world": {"village.flour_day": 6, "village.baked_day": 7, "animals.lamb.stroked_day": 2}})
	eq(mid["days"]["current_day"], 10, "an old save resumes on the first unfinished week-2 day (the orchard)")
	eq(mid["invitations"]["pending_id"], "inv_day_010", "with that day's letter waiting")
	check(mid["world"].has("animals.lamb.petted_day") and not mid["world"].has("animals.lamb.stroked_day"), "stroking became petting")
	var early := SaveService.migrate({"schema_version": 1, "days": {"current_day": 3}, "invitations": {"pending_id": "inv_day_003"}, "world": {}})
	eq(early["days"]["current_day"], 3, "week-1 saves are unchanged")
	var all_done := SaveService.migrate({"schema_version": 1, "days": {"current_day": 14}, "world": {"village.flour_day": 6, "village.baked_day": 7, "orchard.planted": 8, "valley.pond_day": 9, "npc.ruth.card": "given"}})
	eq([all_done["days"]["current_day"], all_done["invitations"]["pending_id"]], [13, ""], "a finished week 2 resumes on the free Saturday")


func _make_step(primitive: String, cfg: Dictionary, ctx := {}) -> ActivityStep:
	var step := PrimitiveRegistry.create(primitive)
	step.reduced_motion = true
	add_child(step)
	step.begin(cfg, ctx)
	return step


func _drop(piece: DragPiece, center: Vector2) -> void:
	piece.set_center(center)
	piece.grabbed.emit(piece)
	piece.set_center(center)
	piece.dropped.emit(piece)


func test_space_along_line() -> void:
	var step := _make_step("space_along_line", {"id": "s", "markers": 3, "stick_length": 170, "tolerance": 20})
	var result := []
	step.completed.connect(func(r: Dictionary) -> void: result.append(r))
	var corrections := []
	step.observed.connect(func(k: String, _d: Dictionary) -> void: corrections.append(k))
	var targets: Array[float] = step.required_positions()
	_drop(step.markers[0], Vector2(targets[0], 300))
	_drop(step.markers[1], Vector2(targets[0] + 60, 300)) # crowded
	_drop(step.markers[2], Vector2(targets[2], 300))
	check(result.is_empty(), "crowded spacing does not complete")
	check(step._gap_state.has(-1), "crowded gap is detected")
	_drop(step.markers[1], Vector2(targets[1] + 8, 300)) # within tolerance
	eq(result.size(), 1, "correct spacing completes")
	check(corrections.has("self_correction"), "fixing a gap is observed as a self-correction")
	if result.size() > 0:
		eq(result[0]["count"], 3, "result count")
		eq(result[0]["positions"].size(), 3, "result positions")
	step.queue_free()


func test_count_into_slots() -> void:
	var step := _make_step("count_into_slots", {"id": "c", "slots": 2, "per_slot": 3, "spare": 2})
	var result := []
	step.completed.connect(func(r: Dictionary) -> void: result.append(r))
	eq(step.pieces.size(), 8, "supply is holes x per_slot + spare")
	var holes: Array[DropSlot] = step.holes
	for i in 3:
		_drop(step.pieces[i], holes[0].center())
	_drop(step.pieces[3], holes[0].center()) # overfill: rolls back
	eq(holes[0].contents.size(), 3, "a full hole refuses a fourth seed")
	check(step.pieces[3].placed_in == null, "the extra seed is not placed")
	for i in range(3, 6):
		_drop(step.pieces[i], holes[1].center())
	eq(result.size(), 1, "all holes filled completes the step")
	if result.size() > 0:
		eq(result[0], {"slots": 2, "per_slot": 3, "pieces": 6}, "result")
	step.queue_free()


func test_match_to_outline_self_correction() -> void:
	var step := _make_step("match_to_outline", {"id": "m", "slots": [{"kind": "plate", "pos": [200, 150]}, {"kind": "fork", "pos": [400, 150]}]})
	var events := []
	step.observed.connect(func(k: String, _d: Dictionary) -> void: events.append(k))
	var done := []
	step.completed.connect(func(r: Dictionary) -> void: done.append(r))
	var plate: DragPiece
	var fork: DragPiece
	for p in step.pieces:
		if p.kind == "plate":
			plate = p
		else:
			fork = p
	_drop(fork, step.slots[0].center())
	check(fork.placed_in == null, "a fork does not settle on a plate outline")
	check(events.has("mismatch"), "mismatch observed")
	_drop(fork, step.slots[1].center())
	check(events.has("self_correction"), "placing it correctly afterwards is a self-correction")
	check(not fork.draggable and plate.draggable, "only the fitted piece is safe from another drag")
	_drop(plate, step.slots[0].center())
	eq(done.size(), 1, "all pieces placed completes")
	step.queue_free()
	var tapped := _make_step("match_to_outline", {"primitive": "match_to_outline", "slots": [{"kind": "plate", "pos": [200, 140]}, {"kind": "fork", "pos": [420, 140]}]})
	var piece: DragPiece = tapped.pieces[0]
	var slot: DropSlot = tapped.slots[0] if tapped.slots[0].fits(piece) else tapped.slots[1]
	piece.tapped.emit(piece)
	check(piece.selected, "tap selects a piece without lifting it")
	piece.tapped.emit(piece)
	check(not piece.selected, "a second tap cancels the selection")
	piece.tapped.emit(piece)
	tapped._place_at(slot.center() + Vector2(4, 3))
	check(piece.placed_in == slot and not piece.selected, "a second tap places a piece using ordinary validation")
	tapped.reset_step()
	check(piece.draggable and piece.placed_in == null, "resetting the table frees each matching piece")
	piece.tapped.emit(piece)
	piece.grabbed.emit(piece)
	check(not piece.selected, "drag clears tap selection")
	tapped.queue_free()


func test_story_handoff_and_put_away() -> void:
	var def := Content.get_activity("good_samaritan")
	var story := _make_step("story_figures", def.steps[0])
	var finished := []
	story.completed.connect(func(r: Dictionary) -> void: finished.append(r))
	for i in def.steps[0]["segments"].size():
		story._next_segment()
	for i in def.steps[0]["wonderings"].size():
		story._wonder += 1
		story._show_wondering()
	check(story._phase == story.Phase.RETELL, "story reaches free retelling")
	story.put_away()
	eq(finished.size(), 1, "putting away ends the story step")
	var pieces := story.handoff()
	eq(pieces.size(), 6, "all six figures are handed to the put-away step")
	var put_away := _make_step("match_to_outline", def.steps[1], {"pieces": pieces})
	var done := []
	put_away.completed.connect(func(r: Dictionary) -> void: done.append(r))
	for slot in put_away.slots:
		for p in put_away.pieces:
			if p.kind == slot.accepts:
				_drop(p, slot.center())
	eq(done.size(), 1, "every figure returned to its compartment")
	story.queue_free()
	put_away.queue_free()


## The Mustard Seed: the seed gives way to the sprout and the grown plant,
## and figures the story set back in the box count as already put away.
func test_parable_growth_and_put_away() -> void:
	for id: String in ["mustard_seed", "leaven", "lost_sheep", "fishers", "five_thousand", "good_shepherd"]:
		check(Content.get_activity(id) != null, "%s is authored" % id)
	var def := Content.get_activity("mustard_seed")
	var opening := PrimitiveRegistry.create("story_figures")
	opening.reduced_motion = true
	add_child(opening)
	var seen := []
	opening.prompt_changed.connect(func(t: String) -> void: seen.append(t))
	opening.begin(def.steps[0], {})
	check(not seen.is_empty() and seen.back() == def.steps[0]["segments"][0]["text"], "a story opens with its first line showing, not an empty prompt")
	opening.queue_free()
	var story := _make_step("story_figures", def.steps[0])
	for i in def.steps[0]["segments"].size():
		story._next_segment()
	var seed: DragPiece = story.figures["seed"]
	check(seed.position.distance_to(seed.home) < 1.0, "the seed returns to the box when the sprout appears")
	check(story.figures["bush"].visible and story.figures["bird_a"].visible, "the grown plant and the birds are out")
	story.put_away()
	var put_away := _make_step("match_to_outline", def.steps[1], {"pieces": story.handoff()})
	var resting: Array = put_away.slots.filter(func(sl: DropSlot) -> bool: return not sl.contents.is_empty())
	eq(resting.size(), 2, "the seed and sprout are already in their places")
	var done := []
	put_away.completed.connect(func(r: Dictionary) -> void: done.append(r))
	for slot in put_away.slots:
		for p in put_away.pieces:
			if p.kind == slot.accepts and p.placed_in == null:
				_drop(p, slot.center())
	eq(done.size(), 1, "the rest go back and the material is put away")
	story.queue_free()
	put_away.queue_free()


## The Calling of the Fishermen and the Feeding of the Five Thousand: every
## figure the story brings out can be returned to its own place in the box.
func test_calling_of_the_fishermen() -> void:
	for id: String in ["fishers", "five_thousand", "good_shepherd"]:
		_story_round_trip(id)
	var def := Content.get_activity("five_thousand")
	var story := _make_step("story_figures", def.steps[0])
	for i in def.steps[0]["segments"].size():
		story._next_segment()
	check(story.figures["baskets"].visible, "the twelve baskets are out at the end")
	var loaves: DragPiece = story.figures["loaves"]
	check(loaves.position.distance_to(loaves.home) < 1.0, "the loaves go back to the box when the baskets come out")
	story.queue_free()


func _story_round_trip(id: String) -> void:
	var def := Content.get_activity(id)
	var story := _make_step("story_figures", def.steps[0])
	for i in def.steps[0]["segments"].size():
		story._next_segment()
	story.put_away()
	var put_away := _make_step("match_to_outline", def.steps[1], {"pieces": story.handoff()})
	var done := []
	put_away.completed.connect(func(r: Dictionary) -> void: done.append(r))
	for slot in put_away.slots:
		for p in put_away.pieces:
			if p.kind == slot.accepts and p.placed_in == null:
				_drop(p, slot.center())
	eq(done.size(), 1, "%s: the figures all go back in the box" % id)
	story.queue_free()
	put_away.queue_free()


## The Atrium shelves: stories of God's people and the life of Jesus along
## one wall, the parables along the other, and every story's figures go back
## in its box. A few moments happen as told: Noah's family goes into the ark
## and comes out where it came to rest, the stone is rolled away.
func test_atrium_stories() -> void:
	var shelf: Array = Content.get_world("atrium_shelf").get("items", [])
	eq(shelf.size(), 16, "sixteen materials on the Atrium shelves")
	var walls := {}
	for item: Dictionary in shelf:
		var wall := str(item.get("shelf", ""))
		walls[wall] = int(walls.get(wall, 0)) + 1
		var material := Content.get_activity(str(item["activity"]))
		check(material != null and material.is_reflection(), "%s is a reflection material" % item["activity"])
	eq(int(walls.get("east", 0)), 9, "God's people and the life of Jesus on the east wall")
	eq(int(walls.get("north", 0)), 7, "the parables on the north wall")
	for id: String in ["creation", "noah", "sower", "nativity", "jesus_and_children", "zacchaeus", "forgiving_father", "empty_tomb"]:
		_story_round_trip(id)
	# Noah: into the ark, out of sight, and out again from where it came to rest.
	var def := Content.get_activity("noah")
	var segs: Array = def.steps[0]["segments"]
	var into_at := -1
	var out_at := -1
	for i in segs.size():
		if (segs[i] as Dictionary).has("into") and into_at < 0:
			into_at = i
		elif into_at >= 0 and "noah" in segs[i].get("reveal", []):
			out_at = i
	check(into_at > 0 and out_at > into_at, "Noah's family goes into the ark, and later comes out")
	var story := _make_step("story_figures", def.steps[0])
	var noah: DragPiece = story.figures["noah"]
	var ark: DragPiece = story.figures["ark"]
	for i in into_at:
		story._next_segment()
	check(not noah.visible and not story.figures["wife"].visible and not story.figures["animals"].visible, "in the ark, the family is out of sight")
	check(noah.position.distance_to(ark.position) < 1.0, "they went into the ark, not back to the box")
	for i in out_at - into_at - 1:
		story._next_segment()
	check(not noah.visible, "still in the ark while the water goes down")
	check(ark.position.distance_to(noah.position) > 100.0, "the ark has come to rest somewhere else")
	story._bring_out(noah)
	check(noah.visible and noah.position.distance_to(ark.position) < 1.0, "the family comes out where the ark came to rest")
	for i in segs.size() - out_at:
		story._next_segment()
	check(story.figures["animals"].visible and story.figures["rainbow"].visible, "out of the ark with the animals, under the rainbow")
	var waves: DragPiece = story.figures["waves"]
	check(waves.position.distance_to(waves.home) < 1.0, "the flood goes back in the box when the water goes down")
	story.queue_free()
	var retold := _make_step("story_figures", def.steps[0])
	for i in into_at:
		retold._next_segment()
	retold._begin_retell()
	check(retold.figures["noah"].visible, "every figure is out for retelling, even one inside the ark")
	retold.queue_free()
	# The Sower: the plants on rocky ground and among thorns wither and lie down.
	def = Content.get_activity("sower")
	story = _make_step("story_figures", def.steps[0])
	for i in def.steps[0]["segments"].size() - 1:
		story._next_segment()
	check(story.figures["rocky"].lying and story.figures["thorny"].lying and not story.figures["wheat"].lying, "two plants wither; the harvest stands")
	story.queue_free()
	# The Empty Tomb: the stone is rolled away, and Jesus meets the women.
	def = Content.get_activity("empty_tomb")
	story = _make_step("story_figures", def.steps[0])
	story._next_segment()
	var stone: DragPiece = story.figures["stone"]
	var at_door := stone.position
	for i in def.steps[0]["segments"].size() - 2:
		story._next_segment()
	check(stone.position.distance_to(at_door) > 100.0, "the stone is rolled away from the door")
	check(story.figures["jesus"].visible and story.figures["angel"].visible, "the angel and the risen Jesus are out at the end")
	story.queue_free()
	# The Birth of Jesus: the angel goes back, and the shepherds go back to their sheep.
	def = Content.get_activity("nativity")
	story = _make_step("story_figures", def.steps[0])
	for i in def.steps[0]["segments"].size() - 1:
		story._next_segment()
	var angel: DragPiece = story.figures["angel"]
	check(angel.position.distance_to(angel.home) < 1.0, "the angel is back in the box when the angels have gone")
	var sheep: DragPiece = story.figures["sheep"]
	check(story.figures["shepherd_a"].position.distance_to(sheep.position) < 120.0, "the shepherds are back with their sheep")
	story.queue_free()
	# A grown-up is asked to listen to the story, never to test it.
	Journal.add("work", "I listened to the story of Zacchaeus.", "zacchaeus")
	var asks := ParentPanel.talk_questions()
	check(asks.size() > 0 and asks[0].contains("Zacchaeus") and asks[0].contains("listen"), "the grown-ups' page asks them to listen to the story retold")


## Fishing: the child sits and holds a rod whose float rests on the water,
## and standing up puts it away.
func test_sit_and_hold_rod() -> void:
	preload("res://tests/seated_pose.gd").run(self)
	var model := CharacterModel.new()
	add_child(model)
	model.build(Player.current_look())
	model.animate(0.1, 0.0)
	var standing := model._skeleton.get_bone_pose_position(BodyMesh.Bone.HIPS).y
	model.sit(0.44)
	var rod := FishingRod.create(-0.25)
	model.hold(rod)
	model.animate(0.1, 0.0)
	rod._process(0.1)
	var seated := model._skeleton.get_bone_pose_position(BodyMesh.Bone.HIPS).y
	check(seated < standing and is_equal_approx(seated * model._height, 0.44), "the child sits at the actual height of the crate")
	check(absf(rod._float.global_position.y - (-0.25 + 0.02)) < 0.02, "the float rests on the water")
	check(rod.global_position.distance_to(model._r_hand.global_position) < 0.01, "the rod is in the child's hand")
	model.hold(null)
	model.sit(0.0)
	model.animate(0.1, 0.0)
	check(absf(model._skeleton.get_bone_pose_position(BodyMesh.Bone.HIPS).y - standing) < 0.05, "standing up again")
	model.queue_free()


## Room games, sewing, the guide bird and the grown-ups' trial garden.
func test_free_time() -> void:
	await preload("res://tests/free_time.gd").run(self)
	await preload("res://tests/free_time.gd").in_game(self)


## In gardens of their own: they turn many days and hours.
func test_gentle_evening() -> void:
	await _in_a_garden("res://tests/evening.gd")


func test_small_finds() -> void:
	await _in_a_garden("res://tests/finds.gd")


## The record, the plan, practice and the letter's line for lessons.
func test_learning_contract() -> void:
	load("res://tests/learning.gd").run(self)
	await _in_a_garden("res://tests/learning.gd", "in_game")


func test_reaching_boards() -> void:
	await load("res://tests/reaching_boards.gd").run(self)


func test_year_of_work() -> void:
	await load("res://tests/year_of_work.gd").run(self)


func _in_a_garden(file: String, part := "run") -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(2)
	main.start_new_game()
	await frames(5)
	await load(file).call(part, self, main)
	main.quit_to_title()
	await frames(2)
	main.queue_free()
	await frames(2)
	SaveService.delete_save()
## The learning orchard's map, and what a garden can say about a child.
func test_curriculum() -> void:
	await preload("res://tests/curriculum.gd").run(self)


## A finished unit: one memory, a ribbon and a keepsake, never twice.
func test_milestones() -> void:
	await preload("res://tests/milestones.gd").run(self)


## The child's page of it, which only the trial garden opens.
func test_orchard() -> void:
	await load("res://tests/orchard.gd").run(self)


## Pictures travel with their own garden.
func test_scrapbook() -> void:
	await preload("res://tests/scrapbook.gd").run(self)


## Finishing work: the card names it, shows what's next and leaves a stamp.
func test_celebration() -> void:
	await preload("res://tests/celebration.gd").run(self)


## Help for a five-year-old who can't read yet: questions start on the safe
## answer and are read out with their choices, every button can be heard,
## small pieces are easy to pick up, and counting is spoken.
func test_young_child_access() -> void:
	await preload("res://tests/voice_choice.gd").run(self)
	await preload("res://tests/voice_picker.gd").run(self)
	await preload("res://tests/playtest_friction.gd").run(self)
	await preload("res://tests/glow_and_done.gd").run(self)
	var card := ConfirmCard.new()
	add_child(card)
	card.ask("Stop now?", "Yes, stop", "Keep going", func() -> void: pass)
	await frames(2)
	var focus := get_viewport().gui_get_focus_owner()
	check(focus is Button and (focus as Button).text == "Keep going", "a question starts on the safe answer")
	card.close()
	var box := DialogueBox.new()
	add_child(box)
	box._on_line({"name": "Miriam", "text": "Will you plant?", "choices": ["Yes, let's plant!", "Not yet."]})
	var spoken := box._spoken_line()
	check(spoken.contains("Yes, let's plant!") and spoken.contains("Not yet."), "the choices are read out with the question")
	box.queue_free()
	var voice: bool = Settings.get_value("read_aloud")
	Settings.set_value("read_aloud", true)
	var b := UiStyle.button("Show me", false, "hint")
	add_child(b)
	await frames(2)
	check(b.has_meta(&"spoken_button"), "every button can be heard")
	eq(SpokenButton.words(b), "Show me", "a button is heard by its words")
	var tile := Icon.Tile.new("map", "Map")
	eq(SpokenButton.words(tile), "Map", "a picture tile is heard by its caption")
	tile.free()
	var helper: SpokenButton = b.get_children(true).filter(func(n: Node) -> bool: return n is SpokenButton)[0]
	b.button_down.emit()
	helper._process(2.0) # one very slow frame, as on a busy tablet
	check(not b.disabled, "a quick tap is still a tap on a slow frame")
	b.button_up.emit()
	b.button_down.emit()
	helper._held_since -= 700
	helper._process(0.016)
	check(b.disabled, "a long hold listens instead of pressing")
	Settings.set_value("read_aloud", voice)
	b.queue_free()
	var seed := DragPiece.create("bean_seed", Vector2(30, 22))
	check(seed._has_point(Vector2(-14, 30)), "a small piece can be picked up from just beside it")
	check(not seed._has_point(Vector2(-40, 11)), "but not from far away")
	seed.free()
	var counter := PrimitiveRegistry.create("count_into_slots")
	eq(counter.count_word(4), "four", "counting is spoken in words")
	counter.free()
	# Manners: the child greets a grown-up, says goodbye, and answers politely.
	check(Dialogue.start("ruth"), "talk to Ruth")
	eq(Dialogue.current_line()["reply"], "Hello, Mrs. Ruth!", "the child greets Mrs. Ruth first")
	Dialogue.advance()
	eq(Dialogue.current_line()["reply"], "Goodbye, Mrs. Ruth!", "and says goodbye at the end")
	Dialogue.advance()
	check(Dialogue.start("ruth") and not Dialogue.is_active(), "coming back to Ruth the same day gets a wave, not the whole talk")
	WorldState.set_fact("talk.ruth.heard", "") # as if she had something new to say
	check(Dialogue.start("ruth"), "talk to Ruth again")
	check(Dialogue.current_line()["reply"] != "Hello, Mrs. Ruth!", "only one hello a day")
	Dialogue.end()
	for f in ["miriam", "tobias"]:
		for node: Dictionary in Content.get_dialogue(f).get("nodes", {}).values():
			for c: Dictionary in node.get("choices", []):
				var t := str(c.get("text", ""))
				check(t.contains("please") or t.contains("thank you") or t.contains("glad"), "a polite answer: %s" % t)


## The work level for older children: the same activities, with bigger
## numbers and fewer helps, and each can still be finished.
func test_older_work_level() -> void:
	var younger := Content.get_activity("sheepfold_hay")
	check(younger.at_level("younger") == younger, "the younger level is the activity as written")
	var older := younger.at_level("older")
	eq(int(older.steps[0]["slots"]), 4, "older children share between four troughs")
	check(not older.steps[0].has("older") and younger.steps[0].has("older"), "the older settings are laid over a copy")
	for id: String in ["garden_water", "bakery_baskets", "sheepfold_hay"]:
		var cfg: Dictionary = Content.get_activity(id).at_level("older").steps[0]
		check(cfg.get("show_dimples", true) == false, "%s: no counting dots for older children" % id)
		var step := _make_step("count_into_slots", cfg)
		var k := 0
		for h: DropSlot in step.holes:
			for i in h.capacity:
				_drop(step.pieces[k], h.center())
				k += 1
		check(step.is_done, "%s can be finished at the older level" % id)
		step.queue_free()
	var mill := Content.get_activity("mill_flour").at_level("older")
	var sorter := _make_step("sort_into_bins", mill.steps[0])
	eq(sorter.bins.size(), 3, "older children sort grain, chaff and stones")
	var first: DragPiece = sorter.pieces[0]
	for b: DropSlot in sorter.bins:
		if b.accepts != first.kind:
			_drop(first, b.center())
			break
	check(first.placed_in == null, "a piece in the wrong bin goes back to the pile")
	for p: DragPiece in sorter.pieces:
		for b: DropSlot in sorter.bins:
			if b.accepts == p.kind and p.placed_in == null:
				_drop(p, b.center())
	check(sorter.is_done, "everything sorted")
	sorter.queue_free()
	var scale := _make_step("balance_scale", mill.steps[1])
	var big: Array = scale.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "flour_scoop_big")
	var small: Array = scale.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "flour_scoop")
	for q in big:
		_drop(q, scale.pan.center())
	check(not scale.is_done and scale.load_weight() == 8, "four big scoops outweigh a seven-dot stone")
	_drop(big[0], Vector2(820, 470))
	_drop(small[0], scale.pan.center())
	check(scale.is_done and scale.load_weight() == 7, "three big and one small balance it")
	scale.queue_free()
	var oven := _make_step("match_to_outline", Content.get_activity("oven_bake").at_level("older").steps[0])
	eq(oven.slots.size(), 8, "more loaves to fit for older children")
	oven.queue_free()


## Sequence cards: when every place is filled, cards out of order go back
## to the table and the rest stay; the right order completes the step.
func test_build_word() -> void:
	var step := _make_step("build_word", {"id": "signs", "words": ["hen", "cat"], "extra_letters": 2, "show_letters": true, "hint": "Show me"})
	eq(step.current_word(), "hen", "the first word is on the board")
	eq(step.slots.size(), 3, "one place for each sound in hen")
	eq(step.tiles.size(), 5, "its three letters and two extra in the box")
	var by_letter := func(letter: String) -> DragPiece:
		for t: DragPiece in step.tiles:
			if str(t.data["letter"]) == letter and t.placed_in == null:
				return t
		return null
	var extra: DragPiece = step.tiles.filter(func(t: DragPiece) -> bool: return not str(t.data["letter"]) in "hen")[0]
	_drop(extra, step.slots[0].center())
	check(extra.placed_in == null, "a letter that doesn't make that sound goes back to the box")
	_drop(by_letter.call("e"), step.slots[0].center())
	check(step.slots[0].contents.is_empty(), "nor does a letter in the wrong place in the word")
	check(step.sound_out("hen").begins_with("hh, eh, nnn"), "the word is sounded out one sound at a time")
	step.show_hint()
	check(step._hint_tile != null and str(step._hint_tile.data["letter"]) == "h", "Show me points to the first sound's letter")
	for i in 3:
		_drop(by_letter.call("hen"[i]), step.slots[i].center())
	eq(step.finished, ["hen"] as Array[String], "hen is made and laid on the shelf")
	await wait(2.6)
	eq(step.current_word(), "cat", "then the next word")
	for i in 3:
		_drop(by_letter.call("cat"[i]), step.slots[i].center())
	await wait(2.6)
	check(step.is_done, "every word made completes the step")
	step.queue_free()


func test_label_pictures() -> void:
	# Older children read whole words; a card that names another picture slides back.
	var step := _make_step("label_pictures", {"id": "labels", "mode": "word", "items": ["bun", "jam", "egg"], "extra": ["fig"]})
	eq(step.places.size(), 3, "a label place under each picture")
	eq(step.labels.size(), 4, "its three labels and one extra in the tray")
	var card := func(word: String) -> DragPiece:
		for p: DragPiece in step.labels:
			if str(p.data["word"]) == word:
				return p
		return null
	var fig: DragPiece = card.call("fig")
	_drop(fig, step.places[0].center())
	check(fig.placed_in == null, "a word that names no picture here goes back to the tray")
	var jam: DragPiece = card.call("jam")
	_drop(jam, step.places[0].center())
	check(jam.placed_in == null, "a word under the wrong picture goes back too")
	for i in 3:
		_drop(card.call(step.items[i]), step.places[i].center())
	check(step.is_done, "every picture labelled completes the step")
	step.queue_free()
	# Younger children match first sounds with letter tiles.
	var young := _make_step("label_pictures", {"id": "labels", "mode": "first_sound", "items": ["bun", "jam"]})
	check(young.labels.all(func(p: DragPiece) -> bool: return p.kind.begins_with("letter:")), "younger labels are letters for the first sound")
	eq(young.places[0].accepts, "letter:b", "the bun takes the letter for its first sound")
	young.queue_free()


func test_measure_with_units() -> void:
	var step := _make_step("measure_with_units", {"id": "m", "heights": [2, 4, 3], "question": "tallest"})
	eq(step.columns.size(), 3, "a column beside each plant")
	eq(step.blocks.size(), 11, "enough blocks for every plant, and two spare")
	var pile: Array = step.blocks.duplicate()
	for k in 2:
		_drop(pile.pop_back(), step.columns[0].center())
	var extra: DragPiece = pile.pop_back()
	_drop(extra, step.columns[0].center())
	check(extra.placed_in == null, "a block that would make the stack taller than the plant won't stay")
	pile.push_back(extra)
	check(not step.measured, "not measured until every plant is")
	for c in [1, 2]:
		for k in step.columns[c].capacity:
			_drop(pile.pop_back(), step.columns[c].center())
	check(step.measured, "every plant measured")
	step.choose_tallest(2)
	check(not step.is_done, "the shorter plant isn't the tallest")
	step.choose_tallest(1)
	check(step.is_done, "the tallest plant found")
	step.queue_free()
	# Older children work out how much taller.
	var older := _make_step("measure_with_units", {"id": "m", "heights": [5, 8], "question": "difference"})
	var blocks: Array = older.blocks.duplicate()
	for col: DropSlot in older.columns:
		for k in col.capacity:
			_drop(blocks.pop_back(), col.center())
	older.answer_difference(2)
	check(not older.is_done, "a wrong difference asks again")
	older.answer_difference(3)
	check(older.is_done, "8 is 3 more than 5")
	older.queue_free()


func test_pour_to_line() -> void:
	preload("res://tests/pour_art.gd").run(self)
	var step := _make_step("pour_to_line", {"id": "p", "lines": [0.5, 0.5], "rate": 1.0, "tolerance": 0.06})
	eq(step.glasses.size(), 2, "a glass for each line")
	# Hold the jug over the first glass: the water rises while it pours.
	step.jug.dragging = true
	step.jug.position = step.glasses[0].position + Vector2(-5, -100)
	await wait(0.3)
	check(step.levels[0] > 0.1, "water rises while the jug is held over a glass")
	await wait(0.6)
	step.jug.dragging = false
	step.jug.dropped.emit(step.jug)
	check(step.levels[0] == .5 and not step.is_done, "a long pour stops at the line")
	step.jug.dragging = true
	step.jug.position = step.glasses[0].position + Vector2(-5, -100)
	step._process(1.5)
	check(step.levels[0] == .5 and step._pouring_into == -1 and step.jug.rotation == 0, "dragging back across a tick never reopens a glass")
	step.jug.position = step.glasses[1].position + Vector2(-5, -100)
	step._process(.15)
	step.jug.cancel_drag()
	step._process(.5)
	check(is_equal_approx(step.levels[1], .15) and step._pouring_into == -1, "a slide reaches the next glass and a canceled drag ends the stream")
	step.jug.tapped.emit(step.jug)
	step._glass_press(0, true)
	step._glass_press(0, false)
	check(step._picked == step.jug and step.pour_backs == 0, "tapping a tick keeps the jug ready")
	step._glass_press(1, true)
	step._process(1.2)
	step._process(.3)
	step._glass_press(1, false)
	check(step.is_done and step.levels == [.5, .5], "holding through a slow frame fills the last glass once")
	step.queue_free()
	step = _make_step("pour_to_line", {"lines": [.5, .5], "starts": [.8, .5]})
	step.pour_back(1)
	check(step.levels[1] == .5 and step.pour_backs == 0, "a glass given with a tick stays filled")
	step.pour_back(0)
	eq(step.levels[0], 0.0, "tapping a too-full glass pours it back")
	step.levels[0] = 0.5
	step.levels[1] = 0.52
	step._check()
	check(step.is_done, "every glass at its line finishes")
	eq(step.pour_backs, 1, "the pour-back is noted")
	step.queue_free()


func test_pay_with_coins() -> void:
	var step := _make_step("pay_with_coins", {"id": "b", "buy": [{"item": "bun", "price": 3}]})
	eq(step.coins.size(), 5, "enough 1-coins for the bun, and two spare")
	for k in 2:
		_drop(step.coins[k], step.dish.center())
	step.pay()
	eq(step.bought.size(), 0, "two coins aren't enough for a bun that costs three")
	_drop(step.coins[2], step.dish.center())
	step.pay()
	eq(step.bought, ["bun"] as Array[String], "three coins buy the bun")
	await wait(1.8)
	check(step.is_done, "everything bought")
	step.queue_free()
	# Older: pay with a 5 for something costing 4, get 1 back; then a
	# mistaken change to check honestly.
	var older := _make_step("pay_with_coins", {"id": "b", "buy": [{"item": "jam", "price": 4}, {"item": "bun", "price": 2}], "purse": [5, 2], "mistaken_change": true})
	var five: DragPiece = older.coins.filter(func(c: DragPiece) -> bool: return int(c.data["value"]) == 5)[0]
	_drop(five, older.dish.center())
	older.pay()
	check(older.coins.any(func(c: DragPiece) -> bool: return int(c.data["value"]) == 1), "paying 5 for 4 gives 1 back as change")
	await wait(1.8)
	var two: DragPiece = older.coins.filter(func(c: DragPiece) -> bool: return int(c.data["value"]) == 2)[0]
	_drop(two, older.dish.center())
	older.pay()
	check(older._awaiting_honesty, "on the last purchase the change is one too many, and the child is asked to check")
	older._check_change(true)
	check(older.honest, "saying so is thanked")
	await wait(2.6)
	check(older.is_done, "and the shopping is done")
	older.queue_free()


func test_look_closely() -> void:
	var step := _make_step("look_closely", {"id": "l", "spots": 7, "questions": [{"ask": "Spots?", "about": "spots", "choices": [6, 7]}, {"ask": "Legs?", "about": "legs", "choices": [6, 8]}]})
	step.choose(6)
	eq(step.notes.size(), 0, "a wrong count asks the child to look again")
	step.choose(7)
	eq(step.notes.size(), 1, "the right count goes in the notebook")
	await wait(1.8)
	step.choose(6)
	await wait(1.8)
	check(step.is_done, "the ant has six legs, and the page is done")
	eq(step.notes[1], {"about": "legs", "count": 6}, "what was seen is recorded")
	step.queue_free()


func test_continue_pattern() -> void:
	var step := _make_step("continue_pattern", {"id": "b", "unit": ["flower_red", "flower_yellow"], "length": 6, "given": 2, "names": {"flower_red": "red", "flower_yellow": "yellow"}})
	eq(step.places.size(), 6, "a place for each flower in the row")
	eq(step.places[0].contents.size() + step.places[1].contents.size(), 2, "the start of the pattern is already planted")
	eq(step.pieces.size(), 6, "enough flowers for the rest of the row, and one spare of each")
	check(step.say_pattern(2).begins_with("red, yellow"), "the pattern can be said aloud")
	# A yellow where a red comes next goes back to the basket.
	var yellow: DragPiece = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "flower_yellow")[0]
	_drop(yellow, step.places[2].center())
	check(step.places[2].contents.is_empty(), "a piece that breaks the pattern doesn't settle")
	for i in range(2, 6):
		var want: String = step.kind_at(i)
		var piece: DragPiece = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == want and q.placed_in == null)[0]
		_drop(piece, step.places[i].center())
	check(step.is_done, "the pattern carried to the end of the row finishes")
	step.queue_free()


## What was laid on the board hangs, stands or grows in the world afterwards.
func test_world_remembers() -> void:
	await preload("res://tests/world_remembers.gd").run(self)


func test_fit_shapes() -> void:
	var step := _make_step("fit_shapes", {"id": "w", "shapes": [{"kind": "shape_triangle", "pos": [300, 150], "turn": 0}, {"kind": "shape_triangle", "pos": [300, 150], "turn": 2}, {"kind": "shape_square", "pos": [500, 150]}]})
	eq(step.pieces.size(), 3, "a piece for each outline")
	var tri: DragPiece = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "shape_triangle")[0]
	while int(tri.data["turn"]) == 0 or int(tri.data["turn"]) == 2:
		step.turn(tri)
	_drop(tri, Vector2(300, 150))
	check(tri.placed_in == null, "a triangle turned the wrong way doesn't settle")
	step.turn(tri)
	_drop(tri, Vector2(300, 150))
	check(tri.placed_in != null, "turned to match, it fits (two triangles share the square)")
	var other: DragPiece = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "shape_triangle" and q != tri)[0]
	var empty: DropSlot = step.outlines[0] if step.outlines[0].contents.is_empty() else step.outlines[1]
	while not step.matches(other, empty):
		step.turn(other)
	_drop(other, Vector2(300, 150))
	var square: DragPiece = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "shape_square")[0]
	_drop(square, Vector2(500, 150))
	check(step.is_done, "a square fits whichever way round; every outline filled finishes")
	step.queue_free()


func test_give_change() -> void:
	var step := _make_step("give_change", {"id": "g", "sales": [{"item": "bun", "price": 3, "paid": [5]}], "cash": [1, 1, 1, 1]})
	eq(step.change_due(), 2, "paid 5 for 3: two back")
	_drop(step.cash[0], step.counter.center())
	step.give_change()
	check(not step.is_done and step.on_counter() == 1, "one coin isn't enough change")
	_drop(step.cash[1], step.counter.center())
	_drop(step.cash[2], step.counter.center())
	step.give_change()
	eq(step.on_counter(), 0, "too much change is handed back")
	_drop(step.cash[0], step.counter.center())
	_drop(step.cash[1], step.counter.center())
	step.give_change()
	await wait(1.8)
	check(step.is_done, "the right change finishes the sale")
	step.queue_free()
	var honest := _make_step("give_change", {"id": "g", "sales": [{"item": "bun", "price": 4, "paid": [5]}], "mistaken_pay": true})
	eq(honest.paid(), 6, "the customer pays one coin too many by mistake")
	honest._check_paid(true)
	check(honest.honest and honest.paid() == 5, "saying so gives it back, and is thanked")
	await wait(2.6)
	honest.queue_free()


func test_fill_order() -> void:
	var step := _make_step("fill_order", {"id": "o", "order": [{"item": "nail", "count": 2}, {"item": "hook", "count": 1}], "extra": ["screw"]})
	var nails: Array = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "nail")
	var hooks: Array = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "hook")
	var screws: Array = step.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "screw")
	eq(step.line_text(0), "2 nails", "the note reads like writing: a number and a word")
	_drop(nails[0], step.basket.center())
	_drop(screws[0], step.basket.center())
	step.check()
	check(not step.is_done, "something not on the note is noticed")
	_drop(screws[0], screws[0].home + Vector2(0, -1))
	step.check()
	check(not step.is_done, "a missing nail is noticed")
	_drop(nails[1], step.basket.center())
	_drop(hooks[0], step.basket.center())
	step.check()
	check(step.is_done, "everything on the note, and nothing else, finishes")
	step.queue_free()


func test_compose_letter() -> void:
	var step := _make_step("compose_letter", {"id": "l", "lines": ["Dear {to},", "Thank you for the {thing}."], "choices": {"to": ["Sam"], "thing": ["bread", "eggs"]}})
	eq(step.blanks.size(), 2, "a coloured space for each blank")
	var bread: DragPiece = step.cards.filter(func(c: DragPiece) -> bool: return c.kind == "word:bread")[0]
	var sam: DragPiece = step.cards.filter(func(c: DragPiece) -> bool: return c.kind == "word:Sam")[0]
	_drop(bread, step.blanks[0].center())
	check(bread.placed_in == null, "a word only goes in a space of its own colour")
	_drop(sam, step.blanks[0].center())
	_drop(bread, step.blanks[1].center())
	eq(step.letter_text(), "Dear Sam,\nThank you for the bread.", "the letter reads with the chosen words")
	var eggs: DragPiece = step.cards.filter(func(c: DragPiece) -> bool: return c.kind == "word:eggs")[0]
	_drop(eggs, step.blanks[1].center())
	check(bread.placed_in == null and step.letter_text().ends_with("eggs."), "a new choice replaces the old word")
	step.send()
	check(step.is_done, "a full letter can be sent")
	step.queue_free()


func test_follow_directions() -> void:
	var step := _make_step("follow_directions", {"id": "m", "grid": [6, 4], "start": [0, 3], "steps": [{"dir": "east", "n": 2}, {"dir": "north", "n": 3}], "places": [{"icon": "chapel", "at": [2, 0], "name": "chapel"}]})
	_drop(step.walker, step.cell_center(Vector2i(0, 1)))
	eq(step.at, Vector2i(0, 3), "the wrong way: the walker hops back")
	_drop(step.walker, step.cell_center(Vector2i(1, 3)))
	eq(step.at, Vector2i(0, 3), "one square short: count again")
	_drop(step.walker, step.cell_center(Vector2i(2, 3)))
	eq(step.at, Vector2i(2, 3), "two squares east")
	_drop(step.walker, step.cell_center(Vector2i(2, 0)))
	check(step.is_done and step.place_at(step.at) == "chapel", "three north reaches the chapel")
	step.queue_free()


func test_share_equally() -> void:
	var step := _make_step("share_equally", {"id": "s", "piece": "apple", "total": 7, "plates": 2, "leftover": true})
	for i in 6:
		_drop(step.pieces[i], step.plates[0 if i < 4 else 1].center())
	_drop(step.pieces[6], step.leftover.center())
	step.check()
	check(not step.is_done, "four and two aren't fair shares")
	_drop(step.pieces[0], step.plates[1].center())
	step.check()
	check(step.is_done, "three each, one left over")
	step.queue_free()


## A lesson with words to read notes whether the voice gave them away.
func test_words_heard() -> void:
	await preload("res://tests/words_heard.gd").run(self)


## Every activity from weeks 3 to 12 builds at both work levels.
func test_weeks_3_to_12_activities_build() -> void:
	var ids := ["home_eggs", "garden_weed", "village_pantry", "garden_flower_border", "garden_measure_again",
		"grove_leaves", "grove_trail_signs", "grove_acorns", "grove_stone_path", "grove_bird_feeders",
		"workshop_shapes", "workshop_window", "workshop_order", "workshop_planks", "workshop_birdhouse",
		"market_sell_eggs", "market_scales", "market_list", "market_count_coins", "market_stall_day",
		"community_map", "letter_to_sam", "share_rolls", "mend_signpost", "pack_cart", "cart_route", "share_seeds", "get_well_card", "tidy_workshop", "welcome_travellers",
		"mend_fence", "find_lamb", "sorry_note", "replant_border", "patch_roof", "plan_tables", "fetch_for_tables", "share_work", "paint_tables", "arrange_tables",
		"harvest_beans", "pick_apples", "harvest_invitations", "supper_list", "make_bunting", "feast_flour", "set_long_table", "feast_milk", "share_pies", "harvest_thanks",
		"wild_leaves", "wild_trail", "farm_sheaves", "farm_feed", "lake_fish", "lake_creatures", "city_coins", "city_change",
		"monastery_copy", "monastery_maps", "coast_supplies", "coast_catch", "mountain_cairn", "mountain_trail"]
	for id: String in ids:
		var def := Content.get_activity(id)
		check(def != null, "%s exists" % id)
		if def == null:
			continue
		for level: String in LearningRecord.LEVELS:
			var ctx := {"space_holes": {"count": 4, "positions": [0.2, 0.4, 0.6, 0.8]}, "space_posts": {"count": 4, "positions": [0.2, 0.4, 0.6, 0.8]}}
			for cfg: Dictionary in def.at_level(level).steps:
				var step := _make_step(str(cfg["primitive"]), cfg, ctx)
				# The garden bed and the clock are painted, without separate pieces.
				check(step != null and not step.is_done and (step.get_child_count() > 0 or cfg["primitive"] in ["plant_rows", "set_clock"]), "%s (%s): step %s builds" % [id, level, cfg["id"]])
				step.queue_free()


func test_sequence_cards() -> void:
	var step := _make_step("sequence_cards", {"id": "grow", "cards": ["card_seed", "card_sprout", "card_sapling", "card_blossom", "card_apples"]})
	eq(step.places.size(), 5, "five numbered places")
	var by_order := {}
	for c: DragPiece in step.cards:
		by_order[int(c.get_meta(&"order"))] = c
	check(step.cards.map(func(c: DragPiece) -> int: return int(c.get_meta(&"order"))) != [0, 1, 2, 3, 4], "the cards start shuffled")
	# Swap the first two.
	var order := [1, 0, 2, 3, 4]
	for i in 5:
		_drop(by_order[order[i]], step.places[i].center())
	check(not step.is_done, "the wrong order doesn't complete")
	check(by_order[0].placed_in == null and by_order[1].placed_in == null, "the two out of order go back to the table")
	check(by_order[2].placed_in == step.places[2], "the ones in the right place stay")
	_drop(by_order[0], step.places[0].center())
	_drop(by_order[1], step.places[1].center())
	check(step.is_done, "the right order completes")
	step.queue_free()


func test_story_moments() -> void:
	await preload("res://tests/story_moments.gd").run(self)


func test_scripture_review() -> void:
	await preload("res://tests/scripture_review.gd").run(self)
	await preload("res://tests/glass_selection.gd").run(self)
	await preload("res://tests/finger_pages.gd").run(self)
	await preload("res://tests/taken_fingers.gd").run(self)
	await preload("res://tests/small_fingers.gd").run(self)
	await preload("res://tests/rose_window_review.gd").run(self)


## The chapel library: every book has pages, and the reader turns them
## without running past either end.
func test_storybook_paint() -> void:
	const Paint := preload("res://scripts/activity/story_paint.gd")
	const Story := preload("res://scripts/ui/storybook.gd")
	var art := {}
	for item: Dictionary in Content.get_world("atrium_shelf").items:
		var id: String = item.activity
		var crop := Paint.illustration(id)
		check(crop != null and not art.has(crop.region), "unique picture for " + id)
		if crop:
			art[crop.region] = id
		for piece: Dictionary in Content.get_activity(id).steps[0].figures:
			if piece.get("shape", "") in ["", "child", "short", "angel", "donkey", "sheep", "manger", "dove"]:
				var cell := Paint.actor(piece.get("kind", piece.id), piece.color)
				check(cell >= 0 and cell < 36, "a painted figure for %s in %s" % [piece.id, id])
	for sheet: String in Icon.STAMPS:
		var cells := {}
		for kind: String in Icon.STAMPS[sheet]:
			var stamp := Icon.stamp(kind) as AtlasTexture
			check(stamp and stamp.atlas == Story.art(sheet) and not cells.has(stamp.region), "distinct stamp for " + kind)
			if stamp:
				cells[stamp.region] = true
	for seed: String in SeedGarden.KINDS:
		check(Icon.stamp(seed) != null, "a child can choose " + seed + " by picture")
	for piece: String in ["desk", "library", "welcome", "figures", "poses", "flock"]:
		check(Story.art(piece) != null, "page art for " + piece)
	for kind: String in ["cat", "bird", "bunny"]:
		var pet := PetModel.make(kind, {"marks": "tabby", "ribbon": "cloth_red", "extra": "cloth_blue"})
		var drawn := pet.find_children("*", "MeshInstance3D", true, false)
		check(drawn.size() == 1 and drawn[0].mesh.get_surface_count() == 1, "one surface for the dressed " + kind)
		pet.free()


func test_chapel_library_books() -> void:
	var books: Array = Content.get_world("library").get("books", [])
	check(books.size() >= 3, "the library has books")
	for b: Dictionary in books:
		check(not str(b.get("title", "")).is_empty() and b.get("pages", []).size() > 0, "%s has a title and pages" % b.get("id", "?"))
	var panel := BookPanel.new()
	add_child(panel)
	panel.show_shelf()
	panel.open_book(books[0])
	eq(panel.page(), 0, "a book opens at its first page")
	panel.turn(-1)
	eq(panel.page(), 0, "no page before the first")
	for i in 20:
		panel.turn(1)
	eq(panel.page(), panel.page_count() - 1, "no page after the last")
	panel.close()
	await frames(2)
	var names := {}
	for place: Dictionary in Content.get_world("regions").get("places", []):
		names[place["id"]] = place["name"]
	for id: String in ["chapel_hall", "atrium", "library"]:
		check(names.has(id), "the chapel's %s has a name for the HUD" % id)
	await preload("res://tests/bookmark_review.gd").run(self)


func test_observations_never_score_reflection() -> void:
	Observations.record("activity_started", "good_samaritan")
	Observations.record("retold", "good_samaritan", {"seconds": 150})
	Observations.record("activity_completed", "good_samaritan", {"seconds": 400})
	var text := "\n".join(Observations.summarize())
	check(text.contains("chosen 1 time"), "reports that the material was chosen")
	check(not text.contains("completed"), "does not report Scripture work as completion")
	check(not text.contains("%"), "no percentages")


## The pre-release review's fixes (docs/REVIEW.md): the game keeps only what
## the grown-ups' page shows, the gate doesn't read out how to pass it, one
## feedback line fits both levels' numbers, the honesty sale can be checked,
## and beans take weeks to hang from the plants.
func test_keeps_only_what_it_shows() -> void:
	Observations.reset()
	Observations.record("mismatch", "home_set_table", {"word": "hen"})
	Observations.record("place_discovered", "", {"region": "coast"})
	Observations.record("read_aloud_requested", "", {"dialogue": "miriam"})
	Observations.record("activity_completed", "home_set_table", {"seconds": 400})
	Observations.record("self_correction", "home_set_table", {"step": "a", "piece": "cup"})
	eq(Observations.entries().size(), 2, "mistakes, places found and readings outside the work are not kept")
	for e: Dictionary in Observations.entries():
		check(not e.has("time"), "no clock time is kept")
		check((e["data"] as Dictionary).is_empty(), "no details beyond what the page shows")
	Observations.from_save([
		{"time": 1765500000, "day": 3, "kind": "mismatch", "activity": "build_hen", "data": {"word": "hen"}},
		{"time": 1765500100, "day": 3, "kind": "retold", "activity": "good_samaritan", "data": {"seconds": 90, "extra": 1}},
	])
	eq(Observations.entries().size(), 1, "an older save's mistakes are dropped when it loads")
	Observations.record("activity_completed", "home_eggs", {"level": "oldest", "practice": true, "seconds": 9})
	Observations.record("activity_completed", "home_eggs", {"level": "genius", "practice": false})
	eq([Observations.entries()[1]["data"], Observations.entries()[2]["data"]], [{"level": "oldest", "practice": true}, {}], "finished work says at which level, and whether it was practice, and nothing else")
	Observations.record("activity_completed", "market_list", {"heard": false, "words": ["nail"]})
	Observations.record("activity_completed", "market_list", {"heard": "often"})
	eq([Observations.entries()[3]["data"], Observations.entries()[4]["data"]], [{"heard": false}, {}], "a yes or no about words read aloud, and never which words")
	check("\n".join(Observations.summarize()).contains("without the voice 1 time"), "and the grown-ups' page shows it")
	var kept: Dictionary = Observations.entries()[0]
	check(not kept.has("time") and kept["data"] == {"seconds": 90}, "only the minutes retold stay")
	check(not SaveService.snapshot().has("saved_at"), "the save carries no clock time")
	var gate := ParentPanel.new()
	add_child(gate)
	gate.show_gate()
	eq(SpokenButton.words(gate._hold), "", "the grown-ups' gate says nothing when held")
	gate.close()
	check(not WeekSummary.where_it_goes().is_empty(), "the weekly picture says where it will go before it is saved")
	# Number words, so one line fits both levels.
	eq(ActivityStep.number_word(24), "twenty-four", "numbers are written as words")
	eq(ActivityStep.put_number_words("{Places} crates of {each}.", {"places": 3, "each": 8}), "Three crates of eight.", "a capital starts the sentence")
	var crates := _make_step("count_into_slots", {"id": "c", "slots": 3, "per_slot": 2, "feedback": {"all_good": "{Skip}! {Places} crates of {each}: {total} apples."}})
	var said := [""]
	crates.prompt_changed.connect(func(t: String) -> void: said[0] = t)
	crates.say_count("all_good", "", 2)
	eq(said[0], "Two, four, six! Three crates of two: six apples.", "the count uses the step's own numbers")
	crates.queue_free()
	# The honesty sale: the customer says what they meant to give.
	var sale: ActivityStep = PrimitiveRegistry.create("give_change")
	sale.reduced_motion = true
	add_child(sale)
	var speakers: Array[String] = []
	sale.prompt_changed.connect(func(t: String) -> void: said[0] = t)
	sale.speaker_changed.connect(func(n: String) -> void: speakers.append(n))
	sale.begin({"id": "g", "sales": [{"item": "bun", "price": 4, "paid": [5]}], "mistaken_pay": true}, {})
	check(said[0].contains("Here's 5") and said[0].contains("Is it 5?"), "the customer says what they meant to pay (%s)" % said[0])
	sale._check_paid(true)
	check(speakers.has("The customer"), "the customer's thanks is shown under the customer, not the stall keeper")
	sale.queue_free()
	# Beans: quick to sprout, but the pods take weeks.
	WorldState.set_fact("garden.bed_1", {"holes": 4, "planted_day": 1})
	WorldState.set_fact("garden.watered", 4)
	Days.current_day = 4
	check(not GardenRegion.has_pods(WorldState.get_fact("garden.bed_1")), "no beans to pick four days after sowing")
	Days.current_day = 45
	check(GardenRegion.has_pods(WorldState.get_fact("garden.bed_1")), "beans hang down weeks later")
	# Bible stories and prayers end quietly and are never counted as work.
	check(Content.get_activity("calming_storm").ends_quietly(), "a chapel story ends quietly")
	check(ActivityDefinition.from_dict({"id": "grace", "prayer": true}).ends_quietly(), "a prayer ends quietly")
	check(not Content.get_activity("home_set_table").ends_quietly(), "practical work still gets its seal")
	Journal.reset()
	Days.current_day = 3
	Journal.add("work", "I listened.", "calming_storm")
	Journal.add("work", "I set the table.", "home_set_table")
	var week := ParentPanel.week_stats()
	check(int(week["work"]) == 1, "a story is not a piece of work (%d)" % int(week["work"]))
	check(Array(week["stories"]) == ["Jesus Calms the Storm"], "the story is listed as chosen")
	Observations.reset()
	Observations.record("activity_completed", "calming_storm")
	Observations.record("activity_completed", "home_set_table")
	var glance := "\n".join(ParentPanel.at_a_glance())
	check(glance.contains("Pieces of work finished: 1 (1 different kinds)"), "the story is not counted as work done")
	check(glance.contains("Bible stories chosen: Jesus Calms the Storm."), "the story is named as chosen")
	Journal.reset()
	Observations.reset()


## Real pointer events (as sent by mouse, touch emulation and the gamepad
## cursor) pick up a piece and drop it on its outline.
func test_pointer_events_drag_pieces() -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames()
	main.start_new_game()
	await frames(3)
	check(ActivityRunner.start("home_set_table"), "table setting starts")
	var ws := ActivityRunner.workspace
	await _play_intro(ws)
	await frames(2)
	var step := ws.current_step()
	var slot: DropSlot = step.slots[2]
	var piece: DragPiece
	for p: DragPiece in step.pieces:
		if p.kind == slot.accepts:
			piece = p
	var to_screen := func(c: CanvasItem, local: Vector2) -> Vector2: return c.get_global_transform_with_canvas() * local
	var cursor := ws.cursor
	cursor.move_to(to_screen.call(step, piece.center()))
	cursor.press()
	await frames()
	check(piece.dragging, "virtual cursor press grabs the piece")
	var dest: Vector2 = to_screen.call(step, slot.center())
	for i in 6:
		cursor.move_to(cursor.pointer.lerp(dest, 0.5 if i < 5 else 1.0))
		await frames(1)
	cursor.release()
	await frames()
	check(piece.placed_in == slot, "dropped on its outline through real input events")
	ActivityRunner.set_aside()
	main.quit_to_title()
	await frames(2)
	main.queue_free()
	await frames(2)


## Every catalogued third-party prop loads and lands at a sensible game size.
func test_props_catalog() -> void:
	var holder := Node3D.new()
	add_child(holder)
	for id: String in Props.catalog()["props"]:
		var prop := Props.place(holder, id, Vector3.ZERO)
		check(prop != null, "prop '%s' instantiates" % id)
		if prop:
			var size := Props.bounds(prop).size
			check(size.length() > 0.05 and maxf(size.x, maxf(size.y, size.z)) < 60.0, "prop '%s' has a sensible size %s" % [id, size])
	holder.queue_free()
	await frames()


# --- End to end -------------------------------------------------------------------

func test_recorded_sounds() -> void:
	for sound: String in AudioService.FILES:
		var files: Array = AudioService.FILES[sound]
		eq(AudioService._recorded(sound).size(), files.size(), "every recording for '%s' loads" % sound)
	for sound: String in AudioService.LANDSCAPES:
		eq(AudioService._recorded(sound).size(), 1, "one original ambience loads for " + sound)
	for sound: String in AudioService.LOOPS + AudioService.LANDSCAPES:
		var loops := AudioService._recorded(sound).all(func(st: AudioStream) -> bool: return st is AudioStreamOggVorbis and (st as AudioStreamOggVorbis).loop)
		check(loops, "'%s' repeats seamlessly" % sound)
	check(not AudioService.has_recording("complete") and "complete" in AudioService.KEPT, "the finishing chime stays the gentle one made for the game")
	check(not AudioService.has_recording("chapel"), "the Chapel keeps its quiet synthesized pad")
	for sound: String in AudioService.KEPT:
		var kept := AudioService._stream(sound) as AudioStreamOggVorbis
		check(kept != null and absf(kept.get_length() - AudioService._synthesize(sound).get_length()) < 0.05, "'%s' is kept ready, so nothing stops for it (tools/bake_sounds.tscn)" % sound)
	check((AudioService._stream("chapel") as AudioStreamOggVorbis).loop, "and the pad goes on and on")
	var answers := preload("res://scripts/activity/story_sounds.gd")
	for cue: String in answers.CUES:
		var length := 0.0
		for event: Array in answers.CUES[cue]:
			length = maxf(length, event[0] + event[2])
		if length > 0.0:
			var kept := load(answers.READY % cue) as AudioStreamOggVorbis
			check(kept != null and absf(kept.get_length() - length) < 0.05, "the stories' '%s' is kept ready too (tools/bake_sounds.tscn)" % cue)
	for midi: int in [76, 81, 72, 79, 84, 88]:
		check(ToyPiano._load_note("bells%d" % midi), "bell %d of the little chimes is ready too" % midi)
	var parent := Node3D.new()
	add_child(parent)
	var river := SoundSpot.looping(parent, "river", Vector3.ZERO, 14.0)
	var sheep := SoundSpot.calling(parent, "sheep", Vector3.ZERO, 30.0, Vector2(7, 16))
	await frames(2)
	check(river.player.playing and river.player.stream != null, "the river plays as soon as it is placed")
	check(not sheep.is_looping() and sheep._wait > 0.0, "sheep call now and then, not all the time")
	parent.queue_free()


func test_animal_moments() -> void:
	var parent := Node3D.new()
	add_child(parent)
	# A lamb is an animated model that walks when its wanderer moves it.
	var lamb := Wanderer.new().setup(AnimalModel.make("lamb"), 1)
	lamb.speed = 0.4
	parent.add_child(lamb)
	var model := lamb.model as FarmAnimal
	check(model != null and model.kind == "lamb", "lambs are animated farm animals")
	for k: String in FarmAnimal.KINDS:
		var a := FarmAnimal.make(k)
		check(a.anim.has_animation(FarmAnimal.IDLE) and a.anim.has_animation(FarmAnimal.WALK) and a.anim.has_animation(FarmAnimal.JUMP), "the %s can stand, walk and hop" % k)
		a.free()
	lamb._wait = 0.0
	lamb._target = lamb.position + Vector3(2, 0, 0)
	await frames(3)
	eq(model.anim.current_animation, FarmAnimal.WALK, "the lamb's legs walk as it moves")
	# Petting it: it stops, turns to the child, hops, and hearts float up.
	var pet := AnimalMoments.pettable(lamb, "Pet the lamb", ["The lamb hops."], "sheep")
	pet.trigger()
	check(not model.is_hopping(), "a child using less motion pets the lamb without a jump")
	Settings.set_value("reduced_motion", false)
	pet.action.call()
	await frames(2)
	check(lamb._face_player > 0.0 and model.is_hopping(), "a petted lamb stands still and hops for joy")
	eq(model.anim.current_animation, FarmAnimal.JUMP, "the hop is the model's own jump")
	HeartPuffs._prune()
	check(HeartPuffs._pool.any(func(h: MeshInstance3D) -> bool: return h.visible and Vector2(h.global_position.x - lamb.global_position.x, h.global_position.z - lamb.global_position.z).length() < 0.6), "hearts float up from the lamb")
	# A cat (no hop) gives a happy wriggle instead, and every animal has a voice but the horse.
	var cat := Wanderer.new().setup(AnimalModel.make("cat"), 2)
	parent.add_child(cat)
	var rest := cat.model.scale
	AnimalMoments.pettable(cat, "Pet the cat", ["Purr."], "purr").trigger()
	await wait(0.2)
	check(cat.model.scale != rest, "a petted cat wriggles with pleasure")
	await wait(1.2)
	check(cat.model.scale.is_equal_approx(rest), "and settles back to its own size")
	for voice: String in ["sheep", "cow", "pig", "dog", "purr", "meow", "hens"]:
		check(AudioService.has_recording(voice), "the %s sound is a real recording" % voice)
	check(not AudioService.has_recording("pet") and "pet" in AudioService.KEPT, "petting has its own soft sparkle")
	# Grain brings the hens to peck where it was scattered.
	var hens: Array[Wanderer] = []
	for i in 2:
		var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 10 + i)
		hen.position = Vector3(4 + i, 0, 4)
		parent.add_child(hen)
		hens.append(hen)
	var bin := AnimalMoments.grain_bin(parent, Vector3(-2, 0, 0), Vector3(-2, 0, 2), hens)
	bin.trigger()
	await frames(2)
	var grain := parent.get_node("Grain") as Node3D
	var scatter := grain.get_node("Batched") as MeshInstance3D
	check(grain.visible and grain.get_child_count() == 1 and scatter.mesh.surface_get_array_len(0) >= 26 * 8, "all 26 grains lie on the ground in one draw")
	bin.action.call()
	check(grain.get_child_count() == 1 and grain.get_child(0) == scatter, "feeding the hens again reuses the scatter")
	check(hens[0].model.get_child(0).mesh == hens[1].model.get_child(0).mesh, "the hens share their painted mesh")
	check(hens.all(func(h: Wanderer) -> bool: return h.is_visiting() and h.home.distance_to(grain.position) < 0.01), "the hens come to the grain")
	var gap: float = hens[0].position.distance_to(grain.position)
	for i in 30:
		hens[0]._process(0.1)
	check(gap - hens[0].position.distance_to(grain.position) > 2.5, "and they come running")
	check(AudioService.world_stream("purr") != null, "the cat can purr")
	parent.queue_free()


func test_animal_friends() -> void:
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	for book in ["pet_kindness", "cozy_kin", "farm_kin", "wild_kin",
			"pet_play", "pet_toys", "mirror_inward", "pet_play_card"]:
		await _in_a_garden("res://tests/%s.gd" % book)
	Settings.set_value("reduced_motion", still)


func test_large_text_fits() -> void:
	Settings.set_value("work_level", "younger")
	Settings.set_value("text_scale", 1.0)
	check(UiStyle.text_scale() > 1.0, "younger children start with larger text")
	Settings.set_value("text_scale", 1.6)
	eq(UiStyle.text_scale(), UiStyle.MAX_TEXT, "but never larger than the largest setting")
	var settings := SettingsPanel.new()
	add_child(settings)
	settings.show_settings()
	var slider := settings.find_children("*", "HSlider", true, false)[0] as HSlider
	slider.value = 1.3
	check(is_equal_approx(Settings.get_value("text_scale"), 1.3), "text size also changes without a pointer drag")
	settings.close()
	Settings.set_value("text_scale", 1.0)
	# A card taller than the screen scrolls, and its buttons stay in view.
	var panel := ModalPanel.new()
	add_child(panel)
	panel.open(600)
	for i in 30:
		panel.content.add_child(UiStyle.label("A long line of text, number %d." % i, "LetterLabel"))
	var ok := UiStyle.button("Close", true)
	panel.add_buttons([ok])
	await frames(3)
	var card := panel.content.get_parent() as Control
	check(panel.content.get_node_or_null("FitScroll") != null, "a tall card scrolls")
	check(card.get_combined_minimum_size().y <= panel.get_viewport_rect().size.y, "and fits on the screen")
	check(ok.get_parent().get_parent() == panel.content, "its buttons stay outside the scrolling part")
	await preload("res://tests/tablet_play.gd").pages(self, panel.content.get_node("FitScroll"), ok)
	panel.close()


func test_board_review() -> void:
	await preload("res://tests/board_review.gd").run(self)
	await preload("res://tests/garden_art_touch.gd").run(self)
	await preload("res://tests/scales_art.gd").run(self)
	await preload("res://tests/builder_touch.gd").run(self)
	await preload("res://tests/feed_table.gd").run(self)
	await preload("res://tests/flock_table.gd").run(self)
	await preload("res://tests/pattern_ends.gd").run(self)
	preload("res://tests/story_maps.gd").run(self)
	preload("res://tests/story_clock.gd").run(self)
	preload("res://tests/fresh_bread.gd").run(self)


func test_chores_review() -> void:
	preload("res://tests/chores_review.gd").run(self)


func test_character_poses() -> void:
	preload("res://tests/villager_personalities.gd").run(self)
	var child := CharacterModel.new().build(Player.current_look())
	var guide := CharacterModel.new().build(World.look_for("miriam"))
	add_child(child)
	add_child(guide)
	check(child.eye_height() < guide.eye_height(), "the child looks up to the guide")
	_breeze_poses(child)
	child.set_expression("joy")
	guide.set_expression("concern")
	child.animate(0.3, 0.0)
	guide.animate(0.3, 0.0)
	var smile: Vector4 = child._face_ink.get_shader_parameter("mood")
	var concern: Vector4 = guide._face_ink.get_shader_parameter("mood")
	check(smile.x > 1.0 and concern.x < 0.0, "each person has an independent expression")
	var carry := guide._skeleton.get_bone_pose_rotation(BodyMesh.Bone.R_ARM)
	guide.gesture(1.0)
	guide.animate(0.1, 0)
	eq(guide._skeleton.get_bone_pose_rotation(BodyMesh.Bone.R_ARM), carry, "the basket stays level during a wave")
	var wave := guide._skeleton.get_bone_pose_rotation(BodyMesh.Bone.L_ARM)
	guide.animate(0.1, 0, true)
	check(guide._skeleton.get_bone_pose_rotation(BodyMesh.Bone.L_ARM) != wave, "Less motion relaxes the free arm")
	guide.hold_gift(2)
	guide.hold_gift(0)
	check(guide.find_child("GiftFlowers", true, false) == null, "the next day clears the flowers")
	child.free()
	guide.free()
	preload("res://tests/friendship_gestures.gd").run(self)


func _breeze_poses(child: CharacterModel) -> void:
	child.animate(3., 0., false, true)
	check(is_zero_approx(child._head_pitch), "the new arrival has time to look around")
	child.animate(1.8, 0., false, true)
	check(child._head_pitch > .12, "a quiet child lifts their chin into the breeze")
	child.animate(9., 0., false, true)
	check(is_zero_approx(child._head_pitch), "a long wait does not loop the gesture")
	child.animate(.3, 1., false, true)
	eq(child._quiet_time, 0., "walking clears the quiet pause")
	child.animate(4.8, 0., true, true)
	check(is_zero_approx(child._head_pitch) and child._quiet_time == 0., "Less motion skips the gesture")
	child.animate(4.8, 0.)
	eq(child._quiet_time, 0., "portraits and indoor poses stay out of the wind")
	child.sit(.31)
	child.animate(4.8, 0., false, true)
	eq(child._quiet_time, 0., "the seated pose keeps the child's attention")
	child.sit(0.)
	child.set_talking(1.)
	child.animate(4.8, 0., false, true)
	eq(child._quiet_time, 0., "talking takes precedence")
	child.set_talking(0.)
	child.glance_at(Vector3.RIGHT, .5)
	child.animate(.1, 0., false, true)
	eq(child._quiet_time, 0., "the child can notice a discovery during a pause")
	child.animate(.6, 0.)


func test_interaction_review() -> void:
	await preload("res://tests/interaction_review.gd").run(self)


func test_activity_checkpoint() -> void:
	await preload("res://tests/activity_checkpoint.gd").run(self)


func test_scenery_quality_and_batching() -> void:
	preload("res://tests/tablet_review.gd").run(self)
	preload("res://tests/world_animation.gd").run(self)
	preload("res://tests/stable_walls.gd").run(self)
	Settings.set_value("scenery_quality", "auto")
	Settings.apply_stored({"lush_detail": false})
	eq(Settings.get_value("scenery_quality"), "low", "the old 'less detail' switch becomes the Light tier")
	eq(Quality.tier(), "low", "an explicit tier is used as chosen")
	Settings.set_value("scenery_quality", "auto")
	check(Quality.tier() in ["high", "medium"], "auto picks a tier for the device")
	for tier: String in Quality.TIERS:
		eq(Quality.TIERS[tier].keys(), Quality.TIERS["high"].keys(), "tier %s sets every option" % tier)
	# Two flat-coloured boxes merge into one mesh that keeps their colours;
	# a live container is left alone.
	var root := Node3D.new()
	add_child(root)
	MeshKit.box(root, Vector3.ONE, Vector3(0, 0, 0), "wood")
	MeshKit.box(root, Vector3.ONE, Vector3(2, 0, 0), "stone")
	var live := Node3D.new()
	StaticBatch.mark_live(live)
	root.add_child(live)
	var kept := MeshKit.box(live, Vector3.ONE, Vector3(4, 0, 0), "wood")
	var merged := StaticBatch.merge(root, INF)
	eq(merged, 2, "static boxes merged")
	check(kept.mesh != null, "live nodes are not merged")
	var batches: Array[MeshInstance3D] = []
	for c in root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			batches.append(c)
	var colors := {}
	for b in batches:
		var arrays := b.mesh.surface_get_arrays(0)
		for c: Color in arrays[Mesh.ARRAY_COLOR]:
			colors[c.to_html()] = true
	check(colors.size() >= 2, "merged mesh keeps each piece's colour")
	root.queue_free()


func test_personal_greetings() -> void:
	await preload("res://tests/personal_greetings.gd").run(self)


func test_camera_glide() -> void:
	await preload("res://tests/camera_glide.gd").run(self)


func test_loading_screen() -> void:
	preload("res://tests/loading_screen.gd").run(self)


func test_calendar() -> void:
	await preload("res://tests/calendar.gd").run(self)


## The six small discoveries of the seasons, out in the valley.
func test_valley_wonders() -> void:
	await preload("res://tests/valley_wonders.gd").run(self)


## Benches, chairs and tufts to sit on: never in the way of a tap to walk.
func test_seats() -> void:
	await preload("res://tests/seats.gd").run(self)


func test_parent_academy() -> void:
	await preload("res://tests/parent_academy.gd").run(self)


func test_family_controls() -> void:
	await preload("res://tests/family_controls.gd").run(self)


func test_family_gardens() -> void:
	preload("res://tests/family_gardens.gd").run(self)
	await preload("res://tests/family_tree.gd").run(self)


func test_lettering() -> void:
	preload("res://tests/lettering.gd").run(self)


func test_garden_safety() -> void:
	preload("res://tests/garden_safety.gd").run(self)


func _choose_starting_level(main: Main, id: String) -> void:
	var editor := main.creator
	(editor.find_child("LearningLevel", true, false) as Button).pressed.emit()
	var gate := editor.get_child(-1) as ParentPanel
	check(gate and gate._hold and not editor.has_node("StartingLevel"), "first garden level uses the parent gate")
	gate._hold.held.emit()
	await frames(3)
	var card := editor.get_node("StartingLevel")
	(card.find_child("Choose_" + id, true, false) as Button).pressed.emit()
	await frames(3)
	check(editor._level_button.text.contains(LearningRecord.LEVEL_NAMES[id][0]) and not editor.has_node("StartingLevel"), "the selected age range is visible before beginning")


func test_vertical_slice_end_to_end() -> void:
	Settings.set_value("reduced_motion", false) # everything moves, as for most children
	SaveService.delete_save()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames()
	var picture := _find(main.title, TextureRect) as TextureRect
	check(picture != null and picture.texture != null and picture.texture.get_width() > 0, "the title has its valley illustration before play")
	var prior_level := str(Settings.device_value("work_level"))
	Settings.set_value("work_level", "oldest")
	main._new_gardener(2, {}, true)
	await frames(3)
	var sibling := main.creator.get_node_or_null("StartingLevel")
	check(sibling and main.creator._level_button.text.contains("First steps (5–6)"), "adding a sibling after parent approval offers a separate starting level without a second gate")
	sibling.close()
	await frames(2)
	check(main.creator._starting_level.is_empty() and main.creator.visible, "Back leaves the sibling at the usual default and returns to the mirror")
	main.creator.close()
	await frames(2)
	check(Settings.device_value("work_level") == "oldest" and SaveService.path == SAVE_PATH and not SaveService.has_save(), "cancelling sibling setup leaves the previous slot and preferences untouched")
	Settings.set_value("work_level", prior_level)
	main.title.new_pressed.emit()
	await frames()
	check(main.creator and not main.world and not main.title.visible, "Begin a new garden opens the mirror before day one")
	main.creator._options.gender.boy.pressed.emit()
	check(main.creator.draft.gender == "boy" and main.creator.draft.outfit == "explorer", "the boy has a starting outfit")
	main.creator._options.name.Fern.pressed.emit()
	check(main.creator.draft.name == "Fern" and not SaveService.has_save(), "a suggested name is only a preview")
	await _choose_starting_level(main, "oldest")
	check(not SaveService.has_save() and not WorldState.has_fact("family.settings.work_level") and Settings.device_value("work_level") == prior_level, "a draft cannot write a level to a garden or the device")
	main.creator.close()
	await frames()
	check(main.title.visible and not SaveService.has_save() and GameState.mode() == GameState.Mode.TITLE, "backing out of the creator leaves the title intact")
	main.title.new_pressed.emit()
	check(main.creator.draft.name.is_empty() and main.creator.draft.gender == "girl", "a new visit starts fresh")
	check(main.creator._starting_level.is_empty(), "a cancelled garden left no level choice behind")
	await _choose_starting_level(main, "older")
	main.creator._tabs[1].pressed.emit()
	main.creator._options.hair.hair_dirty_blond.pressed.emit()
	main.creator._options.hair_style.long.pressed.emit()
	main.creator._options.gender.boy.pressed.emit()
	main.creator._options.gender.girl.pressed.emit()
	check(main.creator.draft.hair_style == "long", "choosing a starting outfit keeps the child's chosen hairstyle")
	var built: Array[float] = []
	var watch := func(n: Node) -> void:
		if n is World:
			(n as World).build_progress.connect(func(f: float) -> void: built.append(f))
	get_tree().node_added.connect(watch)
	(main.creator.find_child("Keep", true, false) as Button).pressed.emit()
	var cover := main._overlay_root.get_node_or_null("Loading") as LoadingCover
	check(cover != null and cover.get_node("Valley").texture != null, "the painted cover stays in front of the garden as it opens")
	await frames(23)
	get_tree().node_added.disconnect(watch)
	var rising: bool = built.size() == Content.get_world("regions").get("regions", []).size() + 4 and built[-1] == 1.0
	for i in range(1, built.size()):
		rising = rising and built[i] > built[i - 1]
	check(rising, "the world reports each step of its build, rising to 1 (%s)" % [built])
	check(not is_instance_valid(cover) and main._cover == null, "the cover goes once the garden is ready")
	check(not main.creator and SaveService.has_save() and not WorldState.has_fact("player.name"), "the child can begin without giving a name")
	eq(LearningRecord.level_for(), "older", "day one uses the parent's choice")
	check(Settings.device_value("work_level") == prior_level and SaveService.snapshot().world.get("family.settings.work_level") == "older", "the level belongs only to this new garden")
	WorldState.clear_fact("family.settings.work_level")
	check(Player.current_look().gender == "girl" and Player.current_look().hair == "hair_dirty_blond", "the chosen girl and color enter the world")
	var world := main.world
	check(world != null, "world built")
	preload("res://tests/path_clearance.gd").run(self, world)
	preload("res://tests/view_clearance.gd").run(self, world)
	check(world.has_node("ContactShade"), "permanent scenery casts contact shadows")
	eq(GameState.mode(), GameState.Mode.EXPLORE, "exploring after start")
	eq(Days.current_day, 1, "day 1")
	check(Invitations.has_unread(), "day 1 letter waiting")
	for i in 60: # the cat may walk past just then
		if Interaction.focused != null and Interaction.focused.prompt == "Read the letter":
			break
		await frames(1)
	check(Interaction.focused != null and Interaction.focused.prompt == "Read the letter", "the morning prompt leads to the letter, not back to bed")
	check(main.hud._prompt_panel.visible and not main.hud._invite.visible, "one invitation to read, never two")
	main.hud._pack.pressed.emit()
	check(not main.hud._map_tile.is_visible_in_tree() and not main.hud._prompt_panel.visible, "a new gardener can open the bag without revealing the locked map")
	for flap_name in ["map_flap", "tree_flap"]:
		var closed := main.hud._pocket.get_node(flap_name) as TextureRect
		check(closed.visible and closed.texture != null, "the painted cover hides the locked pocket: " + flap_name)
	main.hud._pack.pressed.emit()
	check(main.hud.caption_text().contains("Good morning"), "the welcome survives a missing system voice")
	check(not main.hud._caption.get_rect().intersects(main.hud._prompt_panel.get_rect()), "the greeting leaves the letter button clear")
	check(SpokenButton.words(main.hud._prompt_button) == "Read the letter", "the action button has words to read aloud")
	check(world.player.global_position.distance_to(world.anchor("home_spawn").global_position) < 0.5, "child begins at home")
	# Visiting the bench deliberately clears the morning focus and caption.
	await preload("res://tests/bloom_visits.gd").run(self, main)
	preload("res://tests/firefly_clearings.gd").run(self, main)
	await preload("res://tests/cottage_garden.gd").run(self, main)
	await frames()
	var sound_spots := world.find_children("*", "SoundSpot", true, false)
	check(sound_spots.size() >= 12, "the river, waterfall, fountain, sheep and hens can be heard (%d sound spots)" % sound_spots.size())
	check(sound_spots.any(func(sp: SoundSpot) -> bool: return sp.sound == "waterfall") and sound_spots.any(func(sp: SoundSpot) -> bool: return sp.sound == "hens"), "the waterfall and the hens have sounds")
	var kinds := {}
	for a in world.find_children("*", "FarmAnimal", true, false):
		kinds[(a as FarmAnimal).kind] = true
	eq(kinds.size(), FarmAnimal.KINDS.size(), "sheep, lambs, cows, the horse, pigs and the dog live across the village, valley and Farmlands")
	var pettable := world.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool: return it.get_parent() is Wanderer)
	check(pettable.size() >= 12, "the animals can be petted (%d)" % pettable.size())
	# The river winds, but the only ways over it are the bridge and the stepping stones.
	for route: Array in [[Vector3(-3, 0, -6), Vector3(-3, 0, -22)], [Vector3(-14, 0, -6), Vector3(-14, 0, -23)], [Vector3(20, 0, -7), Vector3(20, 0, -21)]]:
		var crossing := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, route[0], route[1], true)
		var wet := 0
		for p: Vector3 in crossing:
			var on_bridge := p.x > 3.5 and p.x < 7.5
			var on_stones := absf(p.x - ValleyRegion.FORD_X) < 1.5
			if Terrain.river_bank_distance(p.x, p.z) < -0.5 and not on_bridge and not on_stones:
				wet += 1
		check(crossing.size() > 1 and wet == 0, "the river is crossed only by the bridge or the stepping stones")
	var to_bridge := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, world.anchor("home_door").global_position, Vector3(5.5, 0, -10.8), true)
	check(to_bridge.size() > 1 and Array(to_bridge).all(func(p: Vector3) -> bool: return absf(p.z) > 3.0 or p.x > 5.0), "the way from the door to the bridge keeps to the path, clear of the cottage's eaves")
	var to_sheep := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, Vector3(6, 0, -20), Vector3(27.5, 0, -22.5), true)
	var sheep_end := to_sheep[to_sheep.size() - 1] if to_sheep.size() > 0 else Vector3.INF
	check(Vector2(sheep_end.x, sheep_end.z).distance_to(Vector2(27.5, -22.5)) < 0.5, "the child can walk through the open gate in among the sheep")
	# Walk over the stone bridge for real, both ways (its ends must not catch the feet).
	var start_pos := world.player.global_position
	await preload("res://tests/bellhaven_return.gd").run(self, world)
	await preload("res://tests/touch_routes.gd").run(self, world)
	await preload("res://tests/walking_ways.gd").run(self, world)
	await preload("res://tests/finger_taps.gd").run(self, world)
	await preload("res://tests/door_views.gd").run(self, world)
	var road_day := Days.current_day
	main.return_home()
	check(world.player.global_position.distance_to(world.anchor("home_spawn").global_position) < 0.1 and Days.current_day == road_day, "a child can go home without losing the day")
	for leg: Array in [[Vector3(5.5, 0.1, -8.5), Vector3(5.5, 0, -19.5)], [Vector3(5.5, 0.1, -19.5), Vector3(5.5, 0, -8.5)]]:
		world.player.teleport(leg[0], 0.0)
		await get_tree().physics_frame
		world.player.walk_to(leg[1])
		var walked := 0.0
		while world.player.walk_goal() != null and walked < 12.0:
			await get_tree().physics_frame
			walked += get_physics_process_delta_time()
		var end_at: Vector3 = world.player.global_position
		check(Vector2(end_at.x, end_at.z).distance_to(Vector2(leg[1].x, leg[1].z)) < 0.6, "the child walks right over the stone bridge (ended at %s)" % end_at)
	world.player.teleport(start_pos, 0.0)
	await get_tree().physics_frame
	await preload("res://tests/quiet_morning.gd").run(self, main)

	# The camera keeps the child in view: the see-through hole is aimed at them,
	# and while walking somewhere the view knows where they're going.
	await frames(2)
	var aimed: Vector3 = world.rig.see_through_target
	var child_at := world.player.global_position
	check(Vector2(aimed.x, aimed.z).distance_to(Vector2(child_at.x, child_at.z)) < 0.6 and aimed.y > child_at.y, "the see-through is aimed at the child")
	check(world.player.walk_goal() == null, "standing still, no destination")

	# 1-2. Read the invitation at home.
	var letter := _interactable("Read the letter")
	check(letter != null and letter.is_available(), "letter is available at home")
	await _walk_and_use(world, letter)
	var card := _find(main, InvitationCard) as InvitationCard
	check(card != null, "invitation card opened")
	if card:
		var first_words := " ".join(card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		check(first_words.contains("Plant beans") and not first_words.contains("Set the table") and not first_words.contains("Feed the hens"), "Miriam gives just one first step")
		card.close()
	await frames()
	check(not Invitations.has_unread(), "letter read")
	check(Journal.has_entry("invitation", "inv_day_001"), "letter kept in the journal")
	var after_letter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	check(after_letter.invitations.pending_id == "" and after_letter.journal.any(func(e: Dictionary) -> bool: return e.ref == "inv_day_001"), "a reload before the first job keeps the letter read")
	check(not main.hud.todays_work_done(), "before planting, the note still asks for help")
	check(main.hud._invite_heading.text == "Plant beans" and main.hud._invite_glyph.kind == "seedling" and main.hud._invite_text.text.contains("Miriam"), "one illustrated direction in the corner")
	check(not str(main.hud._invite.get_meta(&"spoken")).contains("table"), "narration follows the same step")
	main.hud._invite.pressed.emit()
	await frames(3)
	var again := _find(main, InvitationCard) as InvitationCard
	check(again != null, "the corner note opens today's letter again")
	if again:
		var help := again.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b.text == "Show the way")
		check(help.size() == 1, "the child can call the bird again")
		if help.size():
			help[0].pressed.emit()
			var bird := main.get_node("GuideBird") as GuideBird
			check(bird.is_leading() and bird._lead_point.z > world.player.global_position.z + 1, "the guide leads outside through the doorway")
		else:
			again.close()
	await frames(2)
	await preload("res://tests/guide_route.gd").run(self, main)
	preload("res://tests/landmark_guide.gd").run(self, main)
	await frames(2)

	# 3-5. Walk to the garden, talk to Miriam, accept.
	var miriam: NPC = world.npcs["miriam"]
	check(miriam.visible, "Miriam is in the garden today")
	await _walk_and_use(world, miriam.talk)
	check(Discovery.is_discovered("garden"), "garden discovered by walking there")
	check(Dialogue.is_active(), "conversation started")
	check(world.player.model._look_target != null and world.rig._focus.distance < 4.0, "the child looks up at Miriam in the close view")
	check(Dialogue.current_line()["choices"].size() == 2, "Miriam offers a choice")
	Dialogue.choose(0)
	await frames(3)
	check(ActivityRunner.is_running() and ActivityRunner.workspace.step_index == 0, "planting is playable right after yes")
	check(world.player.model._look_target == null and miriam.model._conversation_turn == 0, "the conversation releases both poses")
	eq(GameState.mode(), GameState.Mode.ACTIVITY, "activity mode")

	# 6. Tactile seed spacing and counting with self-correction.
	var ws := ActivityRunner.workspace
	await _play_intro(ws)
	var spacing := ws.current_step()
	var targets: Array[float] = spacing.required_positions()
	for i in spacing.markers.size():
		var x := targets[i] + (45.0 if i == 1 else 0.0) # one peg a little too far first
		_drop(spacing.markers[i], Vector2(x, 300))
	check(not spacing.is_done, "uneven spacing waits for the child")
	_drop(spacing.markers[1], Vector2(targets[1], 300))
	check(spacing.is_done, "spacing completes once corrected")
	await wait(1.6)
	var sowing := ws.current_step()
	check(sowing != null and sowing != spacing, "moved on to sowing")
	var k := 0
	for hole: DropSlot in sowing.holes:
		for n in 3:
			_drop(sowing.pieces[k], hole.center())
			k += 1
	check(sowing.is_done, "every hole has three seeds")
	await wait(1.3)
	check(sowing._cover >= .99, "soil covers the beans in the closing moment")
	await wait(.3)
	check(not ActivityRunner.is_running(), "the planted row returns to the garden without a press")
	await wait(0.2)
	check(not ActivityRunner.is_running(), "activity finished")
	check(_find(main, DoneSeal) != null, "a clear Done seal shows the work is finished")
	var jobs := TodaysWork.today()
	eq(jobs.size(), 3, "day 1 has three jobs")
	check(jobs[0]["done"] and not jobs[1]["done"] and not jobs[2]["done"], "planting ticks off the first job")
	check(not main.hud.todays_work_done() and main.hud._invite_heading.text == "Set the table", "the table appears after planting")
	eq(main.hud._invite_glyph.kind, "table", "one picture of the current step")
	eq(main.hud._invite_text.text, "at home", "the child can see where to go")

	# 7. The world shows the planted bed.
	var bed: Variant = WorldState.get_fact("garden.bed_1")
	check(bed is Dictionary, "garden.bed_1 fact written")
	if bed is Dictionary:
		eq(bed["holes"], 4, "four holes")
		eq(bed["seeds_per_hole"], 3, "three seeds each")
		eq(bed["planted_day"], 1, "planted on day 1")
	var garden: Node = world.regions["garden"]
	check(not garden._bed_1_ready.visible, "raked-and-ready look replaced")
	await frames()
	check(garden._bed_1_plants.get_child_count() > 0, "planted mounds visible")
	check(Journal.has_entry("real_world", "rw_seed_look"), "optional real-world invitation offered")
	await wait(2.6)
	eq(GameState.mode(), GameState.Mode.EXPLORE, "free exploration resumes")

	# Second activity: practical life at home, reusing the framework.
	var table := _interactable("Set the table")
	await _walk_and_use(world, table)
	eq(world.player.surface(), "wood", "footsteps on the wooden floor at home")
	check(ActivityRunner.is_running() and ActivityRunner.current.id == "home_set_table", "table setting started")
	ws = ActivityRunner.workspace
	await _play_intro(ws)
	var matching := ws.current_step()
	for slot: DropSlot in matching.slots:
		for p: DragPiece in matching.pieces:
			if p.placed_in == null and p.kind == slot.accepts:
				_drop(p, slot.center())
				break
	check(matching.is_done, "table set")
	await wait(1.6)
	await wait(2.8)
	check(world.regions["home"]._table_settings.visible, "table stays set in the world")
	check(not table.is_available(), "table cannot be set twice in a day")
	check(not main.hud.todays_work_done(), "two jobs done, one to go")
	check(main.hud._invite_heading.text == "Feed the hens" and GuideBird.next_job().icon == "hen", "after the table the note and bird both point to the hens")
	main.request_rest()
	await frames(2)
	var reminder := _find(main, ConfirmCard) as ConfirmCard
	var reminder_text := " ".join(reminder.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)) if reminder else ""
	check(reminder_text.contains("Feed the hens") and reminder_text.contains("Rest anyway"), "the bed reminds the child of the job still to do, and leaves the choice to them")
	if reminder:
		reminder.close()
	await frames(2)
	# The third job: grain for the hens, by the coop at home.
	var grain := _interactable("Scatter grain for the hens")
	world.player.walk_to(grain.approach_point(world.player.global_position), grain)
	var walked := 0.0
	while WorldState.get_fact("home.hens_fed_day") == null and walked < 30.0:
		await get_tree().physics_frame
		walked += get_physics_process_delta_time()
	eq(int(WorldState.get_fact("home.hens_fed_day", 0)), 1, "the child walked to the coop and fed the hens")
	await frames(2)
	check(main.hud.todays_work_done() and main.hud._invite_heading.text == "Done today", "the note turns to Done once all three jobs are finished")
	check(not main.hud._invite_text.visible and main.hud._invite_heading.get_line_count() == 1, "the recap stays tucked behind the finished badge")
	check(main.hud._invite_text.text.contains("beans are planted"), "and thanks the child for the work")
	check(main.hud.caption_text().contains("hens come running"), "the hens' moment is told first")
	check(_find_named(main.world, "RockC") == null or (_find_named(main.world, "RockC") as Node3D).global_position.distance_to(Vector3(-22, 0, -28)) > 8.0, "no boulder stands in the Chapel")
	var waited := 0.0
	while not main.hud.caption_text().contains("Today's work is done") and waited < 14.0:
		await wait(0.5)
		waited += 0.5
	check(main.hud.caption_text().contains("Today's work is done"), "then it says the day's work is done")
	main.request_rest()
	await frames(2)
	var bedtime := _find(main, ConfirmCard) as ConfirmCard
	check(bedtime != null, "with every job done, the bed offers rest")
	if bedtime:
		bedtime.close() # "Not yet": the day goes on
	await frames(2)

	# 9-11. Chapel/Atrium: choose the Good Samaritan, listen, retell, put away.
	await _walk_and_use(world, _interactable("Choose a story"))
	const StoryShelf := preload("res://scripts/ui/story_shelf.gd")
	var shelf := _find(main, StoryShelf) as StoryShelf
	var titles := {}
	for page in 4:
		shelf._turn(page)
		for pick in shelf._grid.get_children():
			titles[pick.get_meta(&"spoken")] = true
	check(titles.size() == 16, "all sixteen chapel stories have their own choice")
	shelf._turn(4)
	check(shelf._page == 0, "more stories loops back to the first covers")
	shelf._turn(2)
	shelf._grid.get_child(3).pressed.emit()
	await frames()
	check(Discovery.is_discovered("chapel"), "chapel discovered by walking there")
	eq(world.mood, "chapel", "chapel mood is active inside")
	eq(world.player.surface(), "stone", "footsteps on the Chapel's stone floor")
	eq(AudioService.current_ambience(), "chapel", "chapel has its own soundscape")
	check(ActivityRunner.is_running(), "presentation started")
	eq(GameState.mode(), GameState.Mode.REFLECTION, "reflection mode, not task mode")
	ws = ActivityRunner.workspace
	check(not ws._hint_button.visible and not ws._restart_button.visible, "no hints or restart in the presentation")
	await _play_intro(ws)
	# Story segments, wonderings, then free retelling: press the primary button through them.
	var story := ws.current_step()
	var guard := 0
	while story._phase != story.Phase.RETELL and guard < 40:
		ws.press_primary()
		await frames()
		guard += 1
	check(story._phase == story.Phase.RETELL, "reached retelling")
	_drop(story.figures.traveler, Vector2(460, 145))
	story.put_away()
	check(not WorldState.has_fact("chapel.keepsake"), "a retelling waits until the box is packed")
	await wait(1.6)
	var seal_before := _find(main, DoneSeal)
	var put_away := ws.current_step()
	for slot: DropSlot in put_away.slots:
		for p: DragPiece in put_away.pieces:
			if p.kind == slot.accepts:
				_drop(p, slot.center())
	check(put_away.is_done, "materials returned to the box")
	await wait(1.6)
	await _play_outro(ws)
	await wait(2.8)
	eq(WorldState.get_fact("chapel.good_samaritan.visits"), 1, "visit remembered without a score")
	var keepsake: Dictionary = WorldState.get_fact("chapel.keepsake", {})
	check(keepsake.get("story") == "good_samaritan" and keepsake.poses.traveler.slice(0, 2) == [460.0, 145.0], "the table remembers where the traveller was before packing")
	check(seal_before == null and _find(main, DoneSeal) == null, "a story is never marked Done")

	# 12. Save, quit, reload: world state remains.
	var player_pos := world.player.global_position
	main.quit_to_title()
	await frames(3)
	check(main.world == null, "back at the title")
	SaveService.new_game() # make sure nothing survives in memory
	check(main.continue_game(), "continue from save")
	await frames(3)
	world = main.world
	bed = WorldState.get_fact("garden.bed_1")
	check(bed is Dictionary and int(bed["holes"]) == 4, "bean row persisted across reload")
	check(world.regions["home"]._table_settings.visible, "set table persisted across reload")
	check(world.player.global_position.distance_to(player_pos) < 0.5, "child is where they left off")
	check(Journal.entries().size() >= 5, "journal persisted")
	check(Discovery.is_discovered("chapel"), "discoveries persisted")
	check(world.regions.chapel.has_node("StoryTable/WoodenFigures"), "the child's scene is back on the table")
	check(world.regions.chapel.has_node("Cutaway/PorchBell"), "the child can reach the little bell outside")
	var prayer_garden := world.get_node("PrayerGarden")
	prayer_garden._visit()
	await frames(3)
	var garden_page := main._overlay_root.get_node("PrayerGardenPanel") as ModalPanel
	check(not WorldState.has_fact("chapel.flowers"), "visiting the bench is private")
	prayer_garden._sit(garden_page, "flower_pink")
	await frames(2)
	check(WorldState.get_fact("chapel.flowers")[0] == "flower_pink" and prayer_garden._flowers[0] != null, "a flower stays beside the bench")
	(main._overlay_root.get_child(-1) as Button).pressed.emit()
	await frames(2)
	check(GameState.is_exploring() and world.player.model.visible, "standing returns the child to the village")
	await preload("res://tests/chapel_visibility.gd").run(self, main)

	# Rest until morning: the beans sprout on day 2. First, a short prayer
	# under the night sky with the lullaby; the day ends on "Amen".
	Settings.set_value("bedtime_prayer", true)
	WorldState.set_fact("play.hide_seek_day", Days.current_day)
	var prayer := BedtimePanel.prayer()
	check(prayer[0] == "Dear God," and prayer[prayer.size() - 1] == "Amen." and " ".join(prayer).contains("hide-and-seek"), "the bedtime prayer gives thanks for the child's own day")
	var night_seen := [false, false]
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		var night := _find(main, BedtimePanel) as BedtimePanel
		night_seen[0] = night != null and Days.current_day == 1
		night_seen[1] = main.music.playing == "lullaby"
		if night:
			night._amen())
	await main.rest_until_morning()
	check(night_seen[0], "resting brings the night sky and the prayer, and the day waits for Amen")
	check(night_seen[1], "with the lullaby")
	Settings.set_value("bedtime_prayer", false)
	await frames(3)
	eq(Days.current_day, 2, "day 2 after resting")
	eq(GardenRegion.growth_stage(WorldState.get_fact("garden.bed_1")), 1, "beans have sprouted")
	check(Invitations.has_unread(), "day 2 letter delivered")
	check(not world.regions["home"]._table_settings.visible and world.regions["home"]._vase.visible, "table cleared but a vase remembers the work")
	check(_interactable("Set the table").is_available(), "table can be set again on a new day")
	check(Dialogue.start("miriam") and Dialogue.current_line()["text"].contains("green loops"), "Miriam remembers and comments on the sprouts")
	Dialogue.end()
	# Reading: the name signs for the animals, at the bench by the door.
	var signs_ws := ActivityRunner.workspace if await _start_from("Make name signs for the animals") else null
	if signs_ws:
		var builder := signs_ws.current_step()
		eq(builder.words, ["hen", "cat", "pig"] as Array[String], "younger children make three name signs")
		for w in builder.words.size():
			for i in builder.slots.size():
				var sound: String = builder.current_word()[i]
				for t: DragPiece in builder.tiles:
					if str(t.data["letter"]) == sound and t.placed_in == null:
						_drop(t, builder.slots[i].center())
						break
			await wait(2.6)
		check(builder.is_done, "every name is built")
		await _finish_activity(signs_ws)
	eq(WorldState.get_fact("home.signs", []), ["hen", "cat", "pig"], "the signs are remembered")
	check(_find_named(main.world, "StitchedWord").visible, "the cat word is stitched into its bed")
	for pen: String in ["hen", "pig"]:
		check((_find_named(main.world, "PenSign_" + pen) as PenSign)._whole.visible and _find_named(main.world, "NameSign_" + pen) == null, "the %s's pen has its one new sign" % pen)
	check(not PenSign.mended("cow"), "the cows' sign, which wasn't made, is still to mend")
	check(not _interactable("Make name signs for the animals").is_available(), "the signs are made once")

	# Day 3: Tobias's letter, and filling the neighbors' bread baskets.
	await main.rest_until_morning()
	await frames(3)
	eq(Days.current_day, 3, "day 3 after resting")
	eq(Invitations.pending_id, "inv_day_003", "Tobias's letter delivered")
	check(Dialogue.start("miriam") and Dialogue.current_line()["text"].contains("first leaves"), "Miriam notices the beans have grown and points to Tobias")
	Dialogue.end()
	check(Dialogue.start("tobias"), "talk to Tobias")
	if Dialogue.current_line()["choices"].is_empty():
		Dialogue.advance()
	eq(Dialogue.current_line()["choices"].size(), 2, "Tobias asks for help with the bread")
	Dialogue.choose(0)
	await frames(3)
	check(ActivityRunner.is_running(), "bread activity started from conversation")
	if ActivityRunner.is_running():
		ws = ActivityRunner.workspace
		await _play_intro(ws)
		var fill := ws.current_step()
		check(fill != null, "Tobias has the baskets ready")
		if fill == null:
			return
		var baskets: Array[DropSlot] = fill.holes
		eq(baskets.size(), 3, "three neighbors' baskets")
		var roll := 0
		for b in baskets.size():
			for i in [2, 4, 3][b]:
				_drop(fill.pieces[roll], baskets[b].center())
				roll += 1
			if b == 0:
				_drop(fill.pieces[roll], baskets[0].center()) # one too many: it goes back
				check(fill.pieces[roll].placed_in == null, "a full basket refuses an extra roll")
		check(fill.is_done, "every basket has its number of rolls")
		await wait(1.6)
		await wait(0.2)
	check(not ActivityRunner.is_running(), "bread activity finished")
	eq(int(WorldState.get_fact("village.bread_day", 0)), 3, "the bread was delivered today")
	check(Dialogue.start("ruth") and Dialogue.current_line()["text"].contains("bread basket"), "Ruth thanks the child for the bread")
	Dialogue.end()

	# Days 4 and 5: water the beans, label the stall, come back to shop.
	await main.rest_until_morning()
	await frames(3)
	eq(Invitations.pending_id, "inv_day_004", "day 4: Miriam's letter about thirsty beans")
	var water := ActivityRunner.workspace if await _start_from("Water the beans") else null
	if water:
		var cups := water.current_step()
		for h in cups.holes.size():
			for i in 2:
				_drop(cups.pieces[h * 2 + i], cups.holes[h].center())
		check(cups.is_done, "every bean plant has two drops")
		await _finish_activity(water)
	eq(int(WorldState.get_fact("garden.watered", 0)), 4, "the beans were watered today")
	# Reading: labels for Mr. Tobias's stall (younger children match first sounds).
	var labels_ws := ActivityRunner.workspace if await _start_from("Label the market stall") else null
	if labels_ws:
		var board := labels_ws.current_step()
		check(board.first_sound_mode(), "younger children match each picture's first sound")
		for i in board.places.size():
			for p: DragPiece in board.labels:
				if p.kind == board.places[i].accepts and p.placed_in == null:
					_drop(p, board.places[i].center())
					break
		check(board.is_done, "every picture has its label")
		await _finish_activity(labels_ws)
	eq(WorldState.get_fact("village.stall_labels", []), ["bun", "jam", "egg"], "the stall labels are remembered")
	check(_find_named(main.world, "Label_jam") != null, "the labels hang on Mr. Tobias's stall")

	await main.rest_until_morning()
	await frames(3)
	eq(Invitations.pending_id, "inv_day_005", "day 5: Ruth asks for supper from the village")
	var ruth := _find_named(main.world, "Ruth") as Node3D
	var fold_spot := _find_named(main.world, "Anchor_sheepfold_ruth") as Node3D
	check(ruth != null and fold_spot != null and ruth.global_position.distance_to(fold_spot.global_position) > 5.0, "Ruth stays in the village on the first Friday")
	eq(TodaysWork.jobs(Content.get_invitation("inv_day_002"))[2].fact, "animals.cat.petted_day", "the first animal visit is at home")
	var friday := Content.get_invitation(Invitations.pending_id)
	check(friday.body.contains("Monday") and friday.suggests == "market_buy", "Friday previews Monday without asking for a journey")
	# Money: buying food for supper at Mr. Tobias's stall.
	var shop_ws := ActivityRunner.workspace if await _start_from("Buy food for supper") else null
	if shop_ws:
		var shop := shop_ws.current_step()
		for item in shop.buy.size():
			for coin_n in shop.price():
				var coin: DragPiece = shop.coins.filter(func(c: DragPiece) -> bool: return c.placed_in == null and not c.is_queued_for_deletion())[0]
				_drop(coin, shop.dish.center())
			shop.pay()
			await wait(1.8)
		check(shop.is_done, "the bun and the egg are bought with counted coins")
		await _finish_activity(shop_ws)
	check(_find_named(main.world, "Shopping") != null and (_find_named(main.world, "Shopping") as Node3D).visible, "the shopping waits on the table at home")

	# Day 6 is Saturday: a free day, with no letter and no jobs.
	await main.rest_until_morning()
	await frames(3)
	eq(Days.weekday(), "saturday", "the sixth day is a Saturday")
	eq(Invitations.pending_id, "", "no letter on a free day")
	eq(TodaysWork.today().size(), 0, "Saturday has no jobs")
	await preload("res://tests/saturday_review.gd").run(self, main)

	# Day 7 is Sunday: a day of rest, with the neighbours at the Chapel.
	await main.rest_until_morning()
	await frames(3)
	eq(Days.weekday(), "sunday", "the seventh day is a Sunday")
	check(main.hud._day.text.begins_with("Sunday"), "the corner says it is Sunday")
	check(main.hud.caption_text().contains("day of rest"), "the morning greeting says it is a day of rest")
	eq(Invitations.pending_id, "inv_day_007", "day 7: a letter about the day of rest")
	main.open_invitation(Invitations.pending_id)
	await frames(2)
	var sunday_letter := _find(main, InvitationCard) as InvitationCard
	if sunday_letter:
		sunday_letter.close()
	await frames(2)
	eq(TodaysWork.today().size(), 0, "Sunday has no jobs")
	check(main.hud._step.is_empty() and main.hud._invite_text.text.contains("day of rest"), "the corner note says Sunday is for rest")
	for npc: String in ["miriam", "tobias", "ruth"]:
		var at := _find_named(main.world, "Anchor_chapel_" + npc) as Node3D
		var who := (main.world.npcs[npc] if main.world.npcs.has(npc) else _find_named(main.world, npc.capitalize())) as Node3D
		check(at != null and who != null and who.global_position.distance_to(at.global_position) < 1.0, "%s is with the neighbours at the Chapel" % npc)
	check(Dialogue.start("miriam") and str(Dialogue.current_line()["text"]).contains("Sunday"), "Miss Miriam rests too")
	Dialogue.end()
	check(Dialogue.start("tobias") and str(Dialogue.current_line()["text"]).contains("No baking today"), "so does Mr. Tobias")
	Dialogue.end()
	check(AudioService.world_stream("bells") != null, "the chapel bells ring")

	# Week 2. Monday, day 8: a visit to the farm before the mill.
	await main.rest_until_morning()
	await frames(3)
	eq(Days.weekday(), "monday", "a new week begins on Monday")
	eq(Days.week(), 2, "week 2")
	eq(Invitations.pending_id, "inv_day_008", "day 8: Mrs. Hannah opens the farm")
	var farm_jobs := TodaysWork.jobs(Content.get_invitation(Invitations.pending_id))
	eq([farm_jobs[0].activity, farm_jobs[1].fact, farm_jobs[2].activity], ["farm_feed", "animals.horse.petted_day", "mill_flour"], "feed the cows and meet the horse before heading home by the mill")
	check(GuideBird.find_spot(farm_jobs[0], main.world.player.global_position) != null, "the guide can lead to the cow feed on Monday")
	var cows_ws := ActivityRunner.workspace if await _start_by_talking("hannah") else null
	if cows_ws:
		var cow_hay := cows_ws.current_step()
		eq([cow_hay.pieces.size(), cow_hay.plates.size()], [12, 3], "one round of fair shares at the farm")
		for i in cow_hay.pieces.size():
			_drop(cow_hay.pieces[i], cow_hay.plates[i % cow_hay.plates.size()].center())
		cow_hay.check()
		check(cow_hay.is_done, "every cow has four bundles")
		await _finish_activity(cows_ws)
	eq(int(WorldState.get_fact("places.farm_feed_day", 0)), 8, "the farm remembers today's hay")
	check(Dialogue.start("hannah") and Dialogue.current_line()["choices"].is_empty() and Dialogue.current_line()["text"].contains("horse"), "after the cows, Hannah points to the horse without offering another lesson")
	Dialogue.end()
	var tobias := _find_named(main.world, "Tobias") as Node3D
	var mill_spot := _find_named(main.world, "Anchor_mill_tobias") as Node3D
	check(tobias != null and mill_spot != null and tobias.global_position.distance_to(mill_spot.global_position) < 1.0, "Mr. Tobias waits at the mill")
	var mill := ActivityRunner.workspace if await _start_by_talking("tobias") else null
	if mill:
		var sorter := mill.current_step()
		for p: DragPiece in sorter.pieces:
			for b: DropSlot in sorter.bins:
				if b.accepts == p.kind:
					_drop(p, b.center())
		check(sorter.is_done, "the grain is sorted from the chaff")
		await wait(1.8)
		var scale := mill.current_step()
		check(scale != null and scale != sorter, "then the flour is weighed")
		if scale:
			var big: Array = scale.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "flour_scoop_big")
			var small: Array = scale.pieces.filter(func(q: DragPiece) -> bool: return q.kind == "flour_scoop")
			for q in big:
				_drop(q, scale.pan.center())
			check(not scale.is_done and scale.load_weight() == 6, "three big scoops are too heavy")
			_drop(big[0], Vector2(820, 470)) # take one out
			check(scale.load_weight() == 4, "taking a scoop out makes it lighter")
			_drop(small[0], scale.pan.center())
			check(scale.is_done, "a little scoop makes the beam level")
		await _finish_activity(mill)
	eq(int(WorldState.get_fact("village.flour_day", 0)), 8, "there is flour for tomorrow")
	check(9 in WorldState.get_fact("discovery.flour.deliveries", []), "the full mill job sends a sack to the bakery before saving")
	# Day 9: baking the bread with yesterday's flour.
	await main.rest_until_morning()
	await frames(3)
	eq(Invitations.pending_id, "inv_day_009", "day 9: baking day")
	check(Dialogue.start("hannah") and Dialogue.current_line()["choices"].size() == 3, "the next farm visit offers a choice of wheat or hay")
	Dialogue.end()
	var oven := ActivityRunner.workspace if await _start_from("Bake bread with Mr. Tobias") else null
	if oven:
		var load := oven.current_step()
		for slot: DropSlot in load.slots:
			for p: DragPiece in load.pieces:
				if p.kind == slot.accepts and p.placed_in == null:
					_drop(p, slot.center())
					break
		check(load.is_done, "every loaf is in its place in the oven")
		await _finish_activity(oven)
	eq(int(WorldState.get_fact("village.baked_day", 0)), 9, "the bread was baked today")
	var baking := _find_named(main.world, "BakingDay") as Node3D
	check(baking != null and baking.visible, "the oven glows and fresh loaves cool beside it")
	# Measuring: the bean plants, block by block, in Miss Miriam's garden.
	var measure_ws := ActivityRunner.workspace if await _start_from("Measure the bean plants") else null
	if measure_ws:
		var ruler := measure_ws.current_step()
		var free_blocks: Array = ruler.blocks.duplicate()
		for col: DropSlot in ruler.columns:
			for n in col.capacity:
				_drop(free_blocks.pop_back(), col.center())
		check(ruler.measured, "every plant is measured")
		ruler.choose_tallest(ruler.heights.find(ruler.tallest_height()))
		check(ruler.is_done, "and the tallest is found")
		await _finish_activity(measure_ws)
	var measured: Variant = WorldState.get_fact("garden.measured")
	check(measured is Dictionary and measured["day"] == 9 and measured["heights"] == [3, 5, 4, 6], "the measuring is remembered")

	# Day 10: planting the orchard with Miss Miriam in the meadow.
	await main.rest_until_morning()
	await frames(3)
	eq(Invitations.pending_id, "inv_day_010", "day 10: Miss Miriam's letter about the apple trees")
	var miriam_now := main.world.npcs["miriam"] as Node3D
	var orchard_spot := _find_named(main.world, "Anchor_orchard_miriam") as Node3D
	check(orchard_spot != null and miriam_now.global_position.distance_to(orchard_spot.global_position) < 0.5, "Miss Miriam waits in the meadow")
	var orchard := ActivityRunner.workspace if await _start_by_talking("miriam") else null
	if orchard:
		var rope := orchard.current_step()
		var spots: Array[float] = rope.required_positions()
		for i in rope.markers.size():
			_drop(rope.markers[i], Vector2(spots[i], 300))
		check(rope.is_done, "three trees, one long stick apart")
		await wait(1.8)
		var seq := orchard.current_step()
		check(seq != null and seq != rope, "then the pictures of how a tree grows")
		if seq:
			for i in seq.places.size():
				for c: DragPiece in seq.cards:
					if int(c.get_meta(&"order")) == i:
						_drop(c, seq.places[i].center())
			check(seq.is_done, "the pictures are in order")
		await _finish_activity(orchard)
	eq(int(WorldState.get_fact("orchard.planted", 0)), 10, "the orchard is planted")
	var trees := _find_named(main.world, "Orchard") as Node3D
	check(trees != null and trees.get_child_count() > 0, "young apple trees stand in the meadow")

	# The lambs live near the village. Their first job follows the new farm visit.
	check(ruth != null and fold_spot != null and ruth.global_position.distance_to(fold_spot.global_position) < 1.0, "Mrs. Ruth waits at the sheepfold, as the letter says")
	var hay_ws := ActivityRunner.workspace if await _start_by_talking("ruth") else null
	if hay_ws:
		var hay := hay_ws.current_step()
		eq(hay.holes.size(), 3, "three troughs")
		for h in 3:
			for i in 3:
				_drop(hay.pieces[h * 3 + i], hay.holes[h].center())
		check(hay.is_done, "every trough has the same")
		await _finish_activity(hay_ws)
		# Let the post-activity camera give control back before asking for bed.
		# At a fixed frame rate the two transitions can otherwise overlap.
		if GameState.mode() == GameState.Mode.TRANSITION:
			await wait(2.3)
	eq(int(WorldState.get_fact("valley.lambs_fed", 0)), 10, "the lambs were fed today")
	var fed := _find_named(main.world, "FedLambs") as Node3D
	check(fed != null and fed.visible, "hay is in the troughs and the lambs are eating")

	# Day 11: the pond with Mrs. Ruth.
	await main.rest_until_morning()
	await frames(3)
	check(fed != null and not fed.visible, "the next day the troughs are empty again")
	check(ruth.global_position.distance_to(fold_spot.global_position) > 5.0, "and Ruth has left the fold")

	var pond_spot := _find_named(main.world, "Anchor_pond_ruth") as Node3D
	check(pond_spot != null and ruth.global_position.distance_to(pond_spot.global_position) < 1.0, "Mrs. Ruth waits by the pond")
	var pond := ActivityRunner.workspace if await _start_by_talking("ruth") else null
	if pond:
		var sorter2 := pond.current_step()
		for p: DragPiece in sorter2.pieces:
			for b: DropSlot in sorter2.bins:
				if b.accepts == sorter2.belongs_in(p):
					_drop(p, b.center())
		check(sorter2.is_done, "every creature sorted into its home")
		await _finish_activity(pond)
	eq(int(WorldState.get_fact("valley.pond_day", 0)), 11, "the pond creatures were sorted today")
	# Pouring water for supper at home.
	var pour_ws := ActivityRunner.workspace if await _start_from("Pour water for supper") else null
	if pour_ws:
		var pouring := pour_ws.current_step()
		for i in pouring.glasses.size():
			pouring.levels[i] = pouring.lines[i]
		pouring._check()
		check(pouring.is_done, "every glass filled to its line")
		await _finish_activity(pour_ws)
	check((_find_named(main.world, "PouredGlasses") as Node3D).visible, "glasses of water stand on the table")

	# Day 12 (Friday): a thank-you card for Mrs. Ruth, given by the child.
	await main.rest_until_morning()
	await frames(3)
	main.open_invitation(Invitations.pending_id) # read Miss Miriam's letter first
	await frames(2)
	var day10_letter := _find(main, InvitationCard) as InvitationCard
	if day10_letter:
		day10_letter.close()
	await frames(2)
	check(not main.hud.todays_work_done(), "day 12 starts with the letter's request")
	var card_ws := ActivityRunner.workspace if await _start_by_talking("miriam") else null
	if card_ws:
		var deco := card_ws.current_step()
		for slot: DropSlot in deco.slots:
			for p: DragPiece in deco.pieces:
				if p.kind == slot.accepts and p.placed_in == null:
					_drop(p, slot.center())
					break
		check(deco.is_done, "every pressed flower in its place")
		await _finish_activity(card_ws)
	eq(str(WorldState.get_fact("npc.ruth.card", "")), "made", "the card is made")
	check(not main.hud.todays_work_done(), "making the card isn't the end: it still has to be given")
	WorldState.set_fact("home.hens_fed_day", Days.current_day)
	WorldState.set_fact("activity.garden_look_closely.last_day", Days.current_day)
	check(not main.hud.todays_work_done(), "with the small jobs done, the card still has to be given")
	check(Dialogue.start("ruth"), "take the card to Mrs. Ruth")
	check(str(Dialogue.current_line()["reply"]).contains("This card is for you, Mrs. Ruth"), "the child gives the card with a kind word")
	Dialogue.advance()
	check(str(Dialogue.current_line()["text"]).contains("For me?"), "Mrs. Ruth is delighted")
	Dialogue.advance()
	eq(str(WorldState.get_fact("npc.ruth.card", "")), "given", "the card was given")
	check(main.hud.todays_work_done(), "once given, day 12 is done")

	# Saturday free, then Sunday again; after the written days the week keeps
	# its shape, and Sundays still rest with the neighbours at the Chapel.
	await main.rest_until_morning()
	await frames(3)
	eq([Days.weekday(), Invitations.pending_id], ["saturday", ""], "day 13 is a free Saturday")
	var next_saturday := SaturdayPlan.ideas()
	check(next_saturday.has("play.fished_day") and next_saturday.has("animals.lamb.petted_day") and next_saturday.has(SaturdayPlan.FRIENDS), "the second Saturday brings the river, lambs and a game with friends")
	await main.rest_until_morning()
	await frames(3)
	eq([Days.weekday(), Invitations.pending_id], ["sunday", "inv_day_014"], "day 14 is a Sunday of rest")
	for i in 7:
		await main.rest_until_morning()
		if Days.current_day == 18:
			var wheat_trip := TodaysWork.jobs(Content.get_invitation(Invitations.pending_id))
			eq([wheat_trip[0].activity, wheat_trip[1].activity, wheat_trip[2].fact], ["garden_flower_border", "farm_sheaves", "animals.pig.petted_day"], "patterns in the garden lead to groups of wheat and a visit to the pigs")
			check(GuideBird.find_spot(wheat_trip[1], main.world.player.global_position) != null and GuideBird.find_spot(wheat_trip[2], main.world.player.global_position) != null, "the wheat and the pigs each have a guide destination")
	await frames(3)
	eq([Days.current_day, Invitations.pending_id], [21, "inv_day_021"], "day 21 is the third Sunday")
	# Week 4 opens the Grove behind the chapel.
	await main.rest_until_morning()
	await frames(3)
	eq(Days.npc_anchor("miriam"), "grove_miriam", "on day 22 Miss Miriam waits in the Grove")
	check(world.anchor("grove_miriam") != null, "the Grove is built")
	var leaves := _interactable("Sort the fallen leaves")
	check(leaves != null and leaves.is_available(), "the fallen leaves can be sorted")
	var to_grove := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, world.anchor("chapel_door").global_position, ValleyRegion.GROVE, true)
	var grove_end := to_grove[to_grove.size() - 1] if to_grove.size() > 0 else Vector3.INF
	check(Vector2(grove_end.x, grove_end.z).distance_to(Vector2(ValleyRegion.GROVE.x, ValleyRegion.GROVE.z)) < 0.6, "the child can walk from the chapel into the Grove")
	# Week 5 opens Mr. Amos's workshop, week 6 the market stalls.
	for i in 7:
		await main.rest_until_morning()
	await frames(3)
	eq(Days.current_day, 29, "day 29: the workshop week")
	var amos := _interactable("Work with Mr. Amos")
	check(amos != null and amos.is_available(), "Mr. Amos has work at his bench")
	check(_interactable("Talk to Mr. Amos") != null, "Mr. Amos is in the village to talk to")
	for i in 7:
		await main.rest_until_morning()
	await frames(3)
	eq(Days.npc_anchor("ruth"), "egg_stall_ruth", "day 36: Mrs. Ruth minds her egg stall")
	var eggs := _interactable("Help Mrs. Ruth sell eggs")
	check(eggs != null and eggs.is_available(), "the eggs can be sold")
	# Weeks 7 to 12 lead to the Harvest Supper, with everyone at the long table.
	for i in 46:
		await main.rest_until_morning()
	await frames(3)
	eq(Days.current_day, 82, "day 82: the Harvest Supper")
	eq(Days.npc_anchor("tobias"), "supper_tobias", "everyone gathers at the long table")
	check(world.anchor("supper_amos") != null, "there's a place at the table for Mr. Amos")
	var thanks := _interactable("Give thanks")
	check(thanks != null and thanks.is_available(), "the child can give thanks at the supper")
	for i in 9:
		await main.rest_until_morning()
	await frames(3)
	eq(Days.current_day, 91, "a Sunday past the written days")
	eq(Days.npc_anchor("amos"), "chapel_amos", "on every Sunday the neighbours gather at the Chapel")

	# The map: the real valley with a card for each place, travel from the
	# places the child has been, and a marker where the child is.
	var bag := main.hud._pack
	var pocket := main.hud._pocket
	check(not pocket.visible and bag.visible and main.hud._tiles.get_child_count() == 2, "only Backpack and Pause take room on the walk")
	bag.pressed.emit()
	await frames(2)
	check(GameState.mode() == GameState.Mode.MENU and get_viewport().disable_3d, "the opaque bag stops walking and skips the hidden world draw")
	check(pocket.visible and main.hud._map_tile.is_visible_in_tree() and not main.hud._prompt_panel.visible, "opening the backpack reveals the unlocked map")
	check(pocket.get_child(0).get_child_count() == 6, "all six backpack actions have a pocket")
	var last_right := 0.0
	for tile: Button in pocket.get_child(0).get_children():
		var caption := tile.get_child(0) as Label
		var points := caption.get_theme_font_size("font_size")
		var width := caption.get_theme_font("font").get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		check(width <= 102, "the backpack studs leave the whole name visible for " + tile.name)
		if tile.visible:
			check(tile.position.x >= last_right and tile.size.x >= 100, "large separate pocket for " + tile.name)
			last_right = tile.position.x + tile.size.x
	var tap_pack := InputEventMouseButton.new()
	tap_pack.button_index = MOUSE_BUTTON_LEFT
	tap_pack.pressed = true
	tap_pack.position = main.hud._map_tile.get_global_rect().get_center()
	main.hud._input(tap_pack)
	check(pocket.visible, "tapping inside the pocket still lets the button receive the tap")
	tap_pack.position = Vector2(53, 220)
	main.hud._input(tap_pack)
	check(not pocket.visible and GameState.is_exploring(), "a tap on the leather closes the pocket")
	check(not get_viewport().disable_3d and pocket.texture == null, "closing the bag restores the village and releases the painting")
	bag.pressed.emit()
	var close_pack := InputEventAction.new()
	close_pack.action = &"pause"
	close_pack.pressed = true
	main.hud._input(close_pack)
	check(not pocket.visible and GameState.is_exploring(), "back closes the backpack without pausing")
	for button: Button in pocket.get_child(0).get_children():
		if button == main.hud._map_tile:
			continue
		if button == main.hud._family:
			check(not button.visible, "the family pocket stays tucked away until a parent opts in")
			preload("res://scripts/family.gd").share_tree(true)
		bag.pressed.emit()
		button.pressed.emit()
		await frames(2)
		var page := main._overlay_root.get_child(-1) as ModalPanel
		if button == main.hud._family:
			check(button.visible and not pocket.visible and page != null and page.get_script() == preload("res://scripts/ui/family_post.gd"), "the family pocket opens after opt-in")
			preload("res://scripts/family.gd").share_tree(false)
		else:
			var opened := page is ToyKeyboardPanel
			if button.name == "journal":
				opened = page is JournalPanel
			elif button.name == "pets":
				opened = page is PetCard
			elif button.name == "calendar":
				opened = page is CalendarPanel
			check(not pocket.visible and opened, "the backpack opens " + button.name)
		if page:
			page.close()
		await frames(2)
	bag.pressed.emit()
	main.hud._map_tile.pressed.emit()
	await frames(3)
	var map := _find(main, MapPanel) as MapPanel
	check(map != null, "the map opens")
	check(not CameraRig.see_through_on, "seen from above, nothing is cut away")
	if map:
		var home_at := map.map_point(Vector3.ZERO)
		var village_at := map.map_point(Vector3(6, 0, -27))
		check(village_at.y < home_at.y, "the village is drawn north of home, across the river")
		var travel := map.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text in ["Home", "Miss Miriam's Garden", "The Village", "The Chapel"])
		eq(travel.size(), Discovery.discovered_ids().filter(func(id: Variant) -> bool: return id in ["home", "garden", "village", "chapel"]).size(), "a travel card for each place the child has been")
		check(_find(map, MapPanel.YouAreHere) != null, "the map shows where the child is")
		# By now the wider world has opened: Bellhaven, the coast and the rest.
		map.show_wide(true)
		await frames(2)
		var far := map.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
		check("Bellhaven" in far and "The Coast" in far and "The Mountains" in far, "the wider world map offers travel to the places that have opened (%s)" % [far])
		map.close()
		await frames(2)
		check(CameraRig.see_through_on, "and the see-through returns after the map")
	await preload("res://tests/indoor_map.gd").run(self, main)
	# Every place beyond the valley stands on its level site: the land drawn
	# under its walkable area is where the child actually walks (no floating
	# or buried ground).
	for far: Node in world.find_children("*", "FarRegion", true, false):
		var region := far as FarRegion
		if region is RoomRegion:
			# Rooms stand on their own floor far off the map, away from the land.
			check(region.global_position.x > 900.0, "%s stands off the map, where no land or snow reaches" % region.region_id)
			continue
		var worst := 0.0
		var inner := region.area.grow(-1.0)
		for gx in range(int(inner.position.x), int(inner.end.x) + 1, 3):
			for gz in range(int(inner.position.y), int(inner.end.y) + 1, 3):
				var p := region.to_global(Vector3(gx, 0, gz))
				worst = maxf(worst, absf(Terrain.height(p.x, p.z) - p.y))
		check(worst < 0.3, "%s's ground lies level under its walkable area (off by up to %.2f m)" % [region.region_id, worst])
	# Travel out into the wider world and stand on its ground.
	check(world.travel_to("coast"), "the child can travel to the coast")
	for i in 20:
		await get_tree().physics_frame
	var at_coast := world.player.global_position
	check(at_coast.distance_to(Terrain.site_center("coast")) < 22.0 and absf(at_coast.y - Terrain.site_level("coast")) < 0.3, "the child stands on the harbour's ground (at %s)" % at_coast)
	var to_mara := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, at_coast, world.anchor("coast_mara").global_position, true)
	check(to_mara.size() > 1 and to_mara[to_mara.size() - 1].distance_to(world.anchor("coast_mara").global_position) < 1.0, "and can walk over to Captain Mara")
	# Every road out of the valley climbs gently, and the walking ground leads
	# along it from the valley (or the road it leaves) into its place.
	var nav_map := world.get_world_3d().navigation_map
	for i in Terrain.ROADS.size():
		var line := Roads.walk_line(i)
		var steepest := 0.0
		for seg in range(1, line.size()):
			var n := int(ceil(line[seg - 1].distance_to(line[seg])))
			for s in n:
				var a := line[seg - 1].lerp(line[seg], float(s) / n)
				var b := line[seg - 1].lerp(line[seg], float(s + 1) / n)
				if Terrain.river_bank_distance(a.x, a.y) > 3.0:
					steepest = maxf(steepest, absf(Terrain.height(b.x, b.y) - Terrain.height(a.x, a.y)) / a.distance_to(b))
		check(steepest < 0.6, "the %s road climbs gently (steepest %.2f)" % [Roads.PLACES[i], steepest])
		var from := Vector3(32, 0, -4) if Roads.is_branch(i) else Vector3(line[0].x, Terrain.height(line[0].x, line[0].y), line[0].y)
		var end := line[line.size() - 1]
		var goal := Vector3(end.x, Terrain.height(end.x, end.y), end.y)
		var way := NavigationServer3D.map_get_path(nav_map, from, goal, true)
		check(way.size() > 1 and way[way.size() - 1].distance_to(goal) < 1.0, "the child can walk the %s road from the valley" % Roads.PLACES[i])
	# Along the roads: a traveller on each road, wayside wonders, benches with
	# a view and a signpost per road. Finding a wonder notes it in the journal,
	# once.
	var roadside: Node = world.get_node_or_null("Roadside")
	check(roadside != null, "the roads have life along them")
	if roadside:
		eq(roadside.find_children("Traveller_*", "", false, false).size(), Roadside.TRAVELLERS.size(), "a traveller on each road")
		eq(roadside.find_children("Wonder_*", "", false, false).size(), Roadside.WONDERS.size(), "the wayside wonders are all there")
		eq(roadside.find_children("Signpost_*", "", false, false).size(), Terrain.ROADS.size() - 1, "a signpost for every road (the Bellhaven road has the village's own)")
		eq(roadside.find_children("Bench_*", "", false, false).size(), Roadside.BENCHES.size(), "benches with a view")
		var nest: Node = roadside.get_node("Wonder_nest")
		var look: Interactable = nest.find_children("*", "Interactable", false, false)[0]
		var before := Journal.entries().size()
		look.trigger()
		look.trigger()
		check(WorldState.has_fact("roads.found.nest") and Journal.entries().size() == before + 1, "finding the bird's nest notes it in the journal, once")
		var spot: Dictionary = Roadside.spot(Roadside.FARM, 20.0, 1.0 * Roadside.BESIDE)
		check(absf((spot["pos"] as Vector3).y - Terrain.height((spot["pos"] as Vector3).x, (spot["pos"] as Vector3).z)) < 0.01, "and the wonders stand on the ground")
		# A letter's errand down a road: on day 171 the pedlar on the coast
		# road takes Mr. Tobias's loaf, which ticks the letter's job.
		var day_was := Days.current_day
		Days.start_day(171)
		await frames(2)
		var pedlar: Node = roadside.get_node("Traveller_coast")
		var hello: Interactable = pedlar.find_children("*", "Interactable", false, false)[0]
		eq(hello.prompt, "Give the loaf", "on an errand day the traveller asks for what the letter sent")
		hello.trigger()
		check(int(WorldState.get_fact("roads.errand.coast_day", -1)) == 171 and hello.prompt == "Say hello", "handing it over does the letter's errand, once")
		var job: Dictionary = Content.get_invitation("inv_day_171")["tasks"][2]
		check(WorldState.matches(job["done_when"]), "and the letter's road job is ticked")
		Days.start_day(day_was)
		await frames(2)
	# Fun around the valley: flowers to pick and give, the little dog that
	# comes along after a pat, rainy days, the toy piano and the home garden.
	check(Days.raining(27) and not Days.raining(28) and not Days.raining(2), "some days are rainy (never the first few)")
	check(Weather.sun_factor() == (0.42 if Days.raining() else 1.0), "the sun is dimmer on a rainy day")
	check(world.get_node_or_null("Wildflowers") != null and world.get_node_or_null("FloorPiano") != null and world.get_node_or_null("SeedGarden") != null, "meadow flowers, the floor piano and the home garden are built")
	check(world.player.floor_piano == world.get_node("FloorPiano"), "the child tests the actual meadow keys on each move")
	WorldState.set_fact(Gifts.FACT, 0)
	for i in Gifts.MAX + 2:
		Gifts.pick(get_tree())
	eq(Gifts.count(), Gifts.MAX, "the child carries at most a small bunch of flowers")
	var friend: Interactable = roadside.get_node("Traveller_coast").find_children("*", "Interactable", false, false)[0] if roadside else null
	check(friend != null and not friend.gift_name.is_empty() and friend.shown_prompt() == Gifts.PROMPT, "carrying flowers, a friend's prompt offers them")
	if friend:
		Gifts.give(friend)
		check(Gifts.count() == 0 and Journal.has_entry("work", "gift_%s_%d" % [friend.gift_name.to_snake_case(), Days.current_day]), "giving the flowers empties the hands and notes it in the journal")
		check(friend.shown_prompt() != Gifts.PROMPT, "and the prompt goes back to normal")
		preload("res://tests/neighbour_reactions.gd").run(self, friend)
	var dog_pat: Interactable = null
	for it: Node in world.find_children("*", "Interactable", true, false):
		if (it as Interactable).prompt == "Pet the dog" and it.get_parent() is Wanderer and it.get_parent().get_parent().get_script() == load("res://scripts/world/regions/village_region.gd"):
			dog_pat = it
	check(dog_pat != null, "the village's little dog can be petted")
	if dog_pat:
		var dog := dog_pat.get_parent() as Wanderer
		dog_pat.action.call()
		check(dog.is_following(), "after a pat the little dog comes along")
		Days.start_day(Days.current_day)
		await frames(2)
		check(not dog.is_following(), "and goes home at the start of a new day")
	for voice: String in ["piano", "bells"]:
		var ready := true
		for note in range(60, 73):
			ready = ready and ToyPiano._load_note("%s%d" % [voice, note])
		check(ready, "all 13 keys play without runtime synthesis for " + voice)
	var c4 := ToyPiano._note(60, "piano")
	check(c4 is AudioStreamWAV and c4.data.size() > 1000 and ToyPiano._note(60, "bells") != c4, "the toy piano has notes in two voices")
	check(ToyPiano.FUN.keys().all(func(f: String) -> bool: return ToyPiano._load_note(f) and absf(ToyPiano._fun(f).get_length() - ToyPiano.FUN[f]) < 0.05), "and fun sounds, ready made (tools/bake_sounds.tscn)")
	var home_patch := world.get_node("SeedGarden") as SeedGarden
	WorldState.set_fact("seeds.poppy", 1)
	check("poppy" in SeedGarden.found_kinds(), "found seeds can be planted")
	WorldState.set_fact("garden.plot0.kind", "poppy")
	WorldState.set_fact("garden.plot0.waters", 0)
	WorldState.set_fact("garden.plot0.watered_day", -1)
	var garden_day := Days.current_day
	for d in 3:
		home_patch._use(0)
		home_patch._use(0) # once a day is enough
		Days.start_day(garden_day + d + 1)
		await frames(1)
	eq(home_patch.stage(0), 3, "watered three days, the poppies bloom")
	WorldState.set_fact(Gifts.FACT, 0)
	home_patch._use(0)
	check(Gifts.count() == 3 and str(WorldState.get_fact("garden.plot0.kind", "")) == "" and Journal.has_entry("found", "grew_poppy"), "picking them gives a bunch of flowers and empties the bed")
	eq(WorldState.get_fact("discovery.potting.flower"), "poppy", "the potting shed remembers a real harvest")
	WorldState.clear_fact("discovery.potting.flower")
	eq(SeedGarden.last_flower(), "poppy", "a journal from an older garden can seed the pot")
	WorldState.set_fact(Gifts.FACT, 0)
	Days.start_day(garden_day)
	await frames(2)
	await preload("res://tests/neighbour_visits.gd").run(self, main)
	await preload("res://tests/playmates_review.gd").run(self, main)
	# Hide-and-seek with the village children: everyone hides in a different
	# place, each can be found once, and finding the last notes the game.
	var seek: HideAndSeek = world.find_children("HideAndSeek", "", true, false)[0] if not world.find_children("HideAndSeek", "", true, false).is_empty() else null
	check(seek != null and seek.friends.size() == 3, "three village children play hide-and-seek")
	if seek:
		seek.start()
		seek.hide_all([0, 4, 7])
		check(seek.hidden.size() == 3 and seek.friends[1].global_position.distance_to(seek.to_global(HideAndSeek.SPOTS[4][0])) < 0.01, "they hide in the village's hiding places")
		var rosie: Interactable = seek._found_prompts[1]
		var given_away := false
		for side in 8:
			Interaction._update_nearby(rosie.global_position + Vector3(3.0, 0, 0).rotated(Vector3.UP, TAU * side / 8.0))
			given_away = given_away or rosie.is_marked()
		check(not given_away, "no glow gives a hiding place away")
		Interaction.update_focus(rosie.global_position + Vector3(0.6, 0, 0), Vector3.LEFT)
		check(Interaction.focused == rosie and rosie.is_marked(), "right beside a friend, the light and 'Found you!' show")
		Interaction.clear_focus()
		seek.giggle()
		seek._found(0)
		seek._found(0)
		eq(seek.hidden.size(), 2, "finding a friend once counts once")
		seek._found(1)
		seek._found(2)
		check(not Interaction.playing() and Interaction.can_choose(seek._ask), "finding the last friend hands the square back")
		check(not seek.playing and Journal.has_entry("work", "hide_seek_%d" % Days.current_day) and int(WorldState.get_fact("play.hide_seek_day", -1)) == Days.current_day, "finding everyone ends the game and notes it")
		seek.start()
		seek.hide_all([1, 2, 3])
		seek.stop()
		check(seek.hidden.is_empty() and not seek.playing, "and a game can be left part-way")
		check(seek._hellos.size() == 2 and seek._hellos.all(func(h: Interactable) -> bool: return h.visible), "Pip and Tom say hello when nobody is hiding")
	# Fishing: a nibble can be pulled in; the catch is noted once, and pulling
	# with no nibble catches nothing.
	var rod := FishingRod.create(Terrain.RIVER_LEVEL)
	world.add_child(rod)
	var angler := Fishing.begin(world, rod)
	eq(angler.pull(), "", "pulling with no nibble catches nothing")
	angler.bite()
	check(rod.biting, "a nibble bobs the float")
	var caught_kind := angler.pull()
	check(Fishing.FISH.has(caught_kind) and Fishing.caught(caught_kind) and Journal.has_entry("found", "fish_" + caught_kind) and not rod.biting, "pulling it in catches a fish and notes it")
	var fish_notes := Journal.entries().size()
	angler.bite()
	angler.pull()
	check(Journal.entries().size() <= fish_notes + 1, "each kind is noted only once")
	check(Fishing.make_fish("trout").get_child_count() > 0 and Fishing.make_fish("boot").get_child_count() > 0, "the catch has a shape to show")
	var catch_card := angler.show_card("perch", true)
	check(catch_card is PictureCard and catch_card.find_children("*", "Label", true, false).size() == 2, "a picture card shows the catch (and \"New!\" the first time)")
	catch_card.queue_free()
	angler.stop()
	rod.queue_free()
	await frames(1)
	check(Fishing.buddy_today(2) and not Fishing.buddy_today(1), "Tom comes fishing on some days")
	preload("res://tests/river_fishing.gd").run(self, world)
	# Skipping stones by the village river.
	var skipping_spots := world.find_children("StoneSkipping", "", true, false)
	check(not skipping_spots.is_empty(), "a pile of flat stones waits by the village river")
	if not skipping_spots.is_empty():
		var skips: int = (skipping_spots[0] as StoneSkipping).throw_stone()
		check(skips >= 1 and skips <= 7 and int(WorldState.get_fact("play.best_skips", 0)) >= skips, "a skipped stone bounces one to seven times, and the best is kept")
		check(TodaysWork.is_done({"done_when": [{"fact": "play.skipped_day", "is_today": true}]}), "skipping stones ticks a letter's play job")
	check(TodaysWork.is_done({"done_when": [{"fact": "play.fished_day", "is_today": true}]}), "catching a fish ticks a letter's \"go fishing\" job")
	var play_jobs := 0
	for inv_day in range(1, 260):
		for job: Dictionary in Content.get_invitation("inv_day_%03d" % inv_day).get("tasks", []):
			if str(job.get("done_when", "")).contains("play."):
				play_jobs += 1
	check(play_jobs > 40, "some letters ask the child to play, not only to do chores")
	# Saturday fun by the pond: a picnic or kites by week, a snowman in the snow.
	check(SaturdayFun.event_for(1) == "" and SaturdayFun.event_for(6) == "picnic" and SaturdayFun.event_for(13) == "kites" and SaturdayFun.event_for(97) == "snowman", "each Saturday has its own happening, and weekdays none")
	check(not SaturdayFun.morning_line(6).is_empty(), "a Saturday morning says what the friends are doing")
	var saturday: SaturdayFun = world.find_children("SaturdayFun", "", true, false)[0]
	saturday._on_day(6)
	check(saturday.event == "picnic" and saturday._models.size() == 3 and seek != null and seek.away, "the friends picnic by the pond (and are not in the square meanwhile)")
	saturday._join_picnic()
	for stand_button in main.find_children("*", "Button", true, false):
		if (stand_button as Button).text == "Stand up":
			(stand_button as Button).pressed.emit()
	await frames(2)
	check(GameState.is_exploring(), "and the child can stand up from the picnic again")
	check(int(WorldState.get_fact("play.saturday_day", -1)) == Days.current_day and Journal.has_entry("work", "saturday_%d" % Days.current_day), "joining the picnic is noted in the journal")
	saturday._on_day(97)
	var snow_steps := 0
	for snow_try in 5:
		snow_steps = saturday._snow_next()
	check(saturday.event == "snowman" and snow_steps == 4, "the snowman is built in four steps, and no more")
	saturday._on_day(13)
	saturday._fly_kite()
	check(saturday.event == "kites" and saturday._kites.size() == 3 and saturday._child_kite != null, "on kite day the child can fly one too")
	saturday._on_day(Days.current_day)
	check(saturday.event == SaturdayFun.event_for(Days.current_day) and (not seek.away or not saturday.event.is_empty()), "the next day the friends are back where they belong")
	# Sunday lunch: after chapel, everyone gathers at the long table.
	var lunch: SundayLunch = world.find_children("SundayLunch", "", true, false)[0]
	check(SundayLunch.MEALS.size() >= 4 and not SundayLunch.on_now() or Days.is_sunday(), "lunch is laid only on a Sunday")
	var lunch_day := Days.current_day
	Days.current_day = 14 # a dry Sunday
	Days.day_started.emit(14)
	Discovery.enter("chapel")
	Discovery.enter("village")
	await frames(2)
	check(SundayLunch.on_now() and Days.npc_anchor("miriam") == "supper_miriam" and seek.at_lunch, "coming out of chapel on a Sunday, the neighbours and friends gather for lunch")
	var quiet_lunch: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	lunch.sit_down()
	for i in 3:
		lunch._process(15.0)
	check(lunch._caption.begins_with("Tom:") and seek.friends[2].model._talk > 0, "Tom asks the cook for the crunchy end of the loaf")
	lunch._process(15.0)
	check(lunch._caption.begins_with("Mr. Tobias:") and main.hud.caption_text().contains("Tom"), "the baker answers Tom across the lunch table")
	for stand_button in main.find_children("*", "Button", true, false):
		if (stand_button as Button).text == "Stand up":
			(stand_button as Button).pressed.emit()
	await frames(2)
	check(Journal.has_entry("work", "sunday_lunch_14") and GameState.is_exploring(), "sitting down to lunch is noted, and the child can get up again")
	check(not lunch.is_processing() and lunch._company.is_empty() and seek.friends[2].is_processing(), "standing up releases the speakers and cancels further table talk")
	Settings.set_value("reduced_motion", quiet_lunch)
	Days.current_day = lunch_day
	Days.day_started.emit(lunch_day)
	await frames(2)
	check(not seek.at_lunch and Days.npc_anchor("miriam") != "supper_miriam", "the next day everyone is back in their places")
	# The grown-ups' page sums things up in a few lines.
	var glance := ParentPanel.at_a_glance()
	check(glance.size() >= 4 and " ".join(glance).contains("Letters read"), "the grown-ups' page sums up the child's time in a few lines")
	# The grown-ups' gate: a short press does nothing; holding it opens the page.
	var open_garden := {"slot": 1, "open": true, "data": SaveService.snapshot()}
	AcademyFamily.roster = func() -> Array: return [open_garden]
	Settings.set_value("parents_intro_seen", false) # whatever ran before, this is a first visit
	main.open_parents()
	await frames(2)
	var parents: ParentPanel = main.find_children("*", "ParentPanel", true, false)[0]
	parents._hold.button_down.emit()
	await frames(3)
	parents._hold.button_up.emit()
	await frames(2)
	check(parents.academy == null, "a quick tap doesn't open the grown-ups' page")
	eq(parents._hold.progress, 0.0, "a second press cannot inherit time from a first")
	parents._hold.button_down.emit()
	parents._hold._started_ms -= 3000
	parents._hold.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(2)
	check(parents.academy == null and parents._hold.progress == 0.0, "leaving the game cancels the hold")
	parents._hold.button_down.emit()
	parents._hold._started_ms -= 3000
	await frames(3)
	check(parents.academy != null and parents.academy._at.id == "home" and parents.academy.find_child("About", true, false) != null, "holding the button opens the overview, with a way to what the game is the first time")
	for section: Array in parents.academy.SECTIONS:
		for tab: String in [section[0]] + section[3].map(func(t: Array) -> String: return t[0]):
			parents.academy.go(tab)
			await frames(1)
			check(parents.academy.page.get_child_count() > 0, "the grown-ups' %s page fills in" % tab)
	parents.academy.close()
	AcademyFamily.roster = Callable()
	await frames(2)
	var questions := ParentPanel.talk_questions()
	check(questions.size() >= 1 and questions.size() <= 3, "a few questions to talk about tonight, from what the child did")
	var week := ParentPanel.week_stats()
	check(int(week["days"]) >= 1 and int(week["of_days"]) <= 7, "this week's numbers count this week's days")
	var summary := WeekSummary.build()
	check(summary.get_child_count() > 0, "the week's picture page is made from the journal")
	summary.free()
	# Speech bubbles: a "Name: words" line shows over that person's head.
	eq(str(SpeechBubbles.split_line("Pip: hi there")), str(["Pip", "hi there"]), "a line is split into who speaks and what they say")
	check(SpeechBubbles.split_line("Tom caught one! \"Look at it!\"").is_empty(), "a plain sentence has no speaker")
	eq(PromptIcons.for_prompt("Say hello to Pip"), "talk", "a hello prompt shows a talking picture")
	eq(PromptIcons.for_prompt("Sit and fish"), "fish", "a fishing prompt shows a fish")
	eq(PromptIcons.for_prompt("Sit at the table"), "sit", "a child sitting down is distinct from going to bed")
	eq(PromptIcons.for_prompt("Rest until morning"), "moon", "the moon still marks bedtime")
	eq(PromptIcons.for_prompt("Wobble the thing"), "hand", "an unknown prompt shows a hand")
	eq(PromptIcons.for_prompt("Go into the workshop"), "door", "going in shows a door, whatever the place is called")
	eq(PromptIcons.for_prompt("Sort the fallen leaves"), "leaf", "fallen leaves show a leaf, not a door to leave by")
	eq(PromptIcons.for_prompt("Pour water for supper"), "mug", "pouring water shows a mug, not the bread of supper")
	eq(PromptIcons.for_prompt("Sit down for lunch"), "bread", "Sunday lunch is a meal to join, not one more seat (seats don't glow)")
	eq(PromptIcons.for_prompt("I heard how Jesus fed the crowd and the pieces left over filled twelve baskets."), "book", "a story in the journal has a book for its stamp, not a pie for its pieces")
	var bubble_cam := get_viewport().get_camera_3d()
	var bubble_friend := Node3D.new()
	world.add_child(bubble_friend)
	bubble_friend.global_position = bubble_cam.global_position - bubble_cam.global_basis.z * 6.0 - Vector3(0, 1.5, 0)
	SpeechBubbles.register(bubble_friend, "Bubble Friend", 1.0)
	main.hud.show_caption("Good morning!")
	var one_line := main.hud._caption.size.y
	main.hud.show_caption("A longer line, still on one row!")
	eq(main.hud._caption.size.y, one_line, "a caption is only as tall as its own words, whatever was there before")
	main.hud._caption.hide()
	# The stone thrown further up hops one to seven times, then its count takes the place of any words.
	while skipping_spots.any(func(spot: StoneSkipping) -> bool: return spot._busy):
		await frames(1)
	main.hud.show_caption("Bubble Friend: The beans are nearly ready.")
	await frames(2)
	check(main.hud._bubbles.texts().size() == 1 and main.hud.caption_text().contains("nearly ready"), "a friend's words show in a bubble over their head")
	check(not main.hud._right.visible and not main.hud._prompt_panel.visible and main.hud._tiles.visible, "a speaker gets the view while the controls stay available")
	bubble_friend.queue_free()
	await frames(2)
	check(main.hud._bubbles.texts().is_empty(), "a bubble goes away quietly when its speaker leaves")
	check(main.hud._right.visible, "the day returns when the friend finishes")
	# The guide bird matches each job to the place that does it.
	check(GuideBird.match_score({"text": "Feed the hens", "icon": "hen"}, "Scatter grain for the hens") >= 5, "the bird knows feeding the hens means scattering their grain")
	eq(GuideBird.match_score({"text": "Plant beans", "icon": "seedling"}, "Read the letter"), 0, "the bird doesn't send the child to the wrong thing")
	check(main.get_node_or_null("GuideBird") is GuideBird and Settings.get_value("guide_bird"), "the little guide bird is ready, on unless a grown-up turns it off")
	var bean_spot := GuideBird.find_spot({"text": "Plant beans", "icon": "seedling", "where": "in Miss Miriam's garden", "activity": "garden_bean_row"}, world.player.global_position)
	check(bean_spot != null and bean_spot.get_meta(&"activity", "") == "garden_bean_row", "the bird leads to the bean row for planting beans")
	preload("res://tests/interaction_review.gd").check_guide_coverage(self)
	# Something happening today shows a little picture until the child has been there.
	var happening := Interactable.create(world, world.player.global_position + Vector3(20, 0, 0), "Look", func() -> void: pass)
	HappeningHints.register(happening, "kite")
	await frames(2)
	check(main.hud._hints.shown().is_empty(), "an unread Sunday letter takes priority over outing arrows")
	Invitations.open(Invitations.pending_id)
	await frames(2)
	check(main.hud._hints.shown().has("kite"), "something happening shows a little picture pointing the way")
	world.player.teleport(happening.global_position + Vector3(1, 0, 0), 0.0)
	await frames(2)
	check(not main.hud._hints.shown().has("kite"), "once the child has been there, its hint goes")
	happening.queue_free()
	# Journal postcards get a picture from their words.
	eq(JournalPanel.postcard_icon({"kind": "work", "text": "I flew a kite with Rosie."}), "kite", "a kite day gets a kite postcard")
	eq(JournalPanel.postcard_icon({"kind": "found", "text": "Something odd."}), "wonder", "a find without a picture gets a sparkle")
	Celebrate.burst(main.hud, Vector2(200, 200))
	Celebrate.burst(main.hud, Vector2.ZERO, true)
	await frames(2)
	check(main.hud.find_children("*", "CPUParticles2D", false, false).size() > 0, "ticking off a job throws a little confetti")
	# Music notes are made a little at a time, ready before a tune plays.
	await ToyPiano.prepare_note(get_tree(), 97, "bells")
	check(ToyPiano.has_note(97, "bells"), "a note can be made ahead of time, a little each frame")
	# Evening: once the day's work is done the light turns golden; morning brings daylight back.
	var less_motion: bool = Settings.get_value("reduced_motion")
	var quality: String = Settings.get_value("scenery_quality")
	var mood := world.mood
	var today := Days.current_day
	Days.current_day = 1
	Settings.set_value("reduced_motion", false)
	world.set_mood("outdoor")
	world._start_morning(1)
	check(world.air.visible, "spring petals appear outside")
	Settings.set_value("scenery_quality", "low")
	var light_count := world.air.multimesh.visible_instance_count
	Settings.set_value("scenery_quality", "high")
	check(light_count > 0 and light_count < world.air.multimesh.visible_instance_count, "lighter tiers draw fewer petals")
	Settings.set_value("scenery_quality", quality)
	var day_direction := world.sun.rotation
	world.set_evening(1.0)
	Settings.set_value("reduced_motion", true)
	check(not world.air.visible and world.evening == 1.0, "Less motion hides petals and leaves the sunset")
	check(not day_direction.is_equal_approx(world.sun.rotation), "the sun moves over the valley")
	for chimney in world.find_children("ChimneySmoke*", "CPUParticles3D", true, false):
		check(not chimney.visible and not chimney.emitting, "Less motion stops the smoke")
	Settings.set_value("reduced_motion", false)
	world.set_mood("chapel")
	check(not world.air.visible, "no fireflies in the chapel")
	world.set_mood("outdoor")
	Days.current_day = 7
	world._start_morning(7)
	check(world.weather._rain.emitting and not world.air.visible, "rain takes the place of petals")
	Days.current_day = 110
	world._start_morning(110)
	check(world._snowfall.visible and not world.air.visible and not world.weather._rain.visible, "snow replaces leaves and rain")
	world.set_mood("home")
	check(not world._snowfall.visible, "snow stays outside")
	Days.current_day = today
	Settings.set_value("reduced_motion", less_motion)
	world.set_mood(mood)
	world._start_morning(today)
	world.set_evening(1.0)
	check(world.sun.light_color.is_equal_approx(World.SUN_EVENING) and world.weather.evening == 1.0, "the evening light turns golden")
	world.set_evening(0.6)
	Days.day_started.emit(Days.current_day)
	await frames(3)
	check(world.evening == 0.0 and world.weather.evening == 0.0, "the new morning cancels yesterday's sunset")
	# Music: every tune's melody fills its bass bars exactly.
	for tune: String in MusicBox.TUNES:
		var tune_beats := MusicBox.beats(tune)
		eq(float(tune_beats[0]), float(tune_beats[1]), "the %s tune's melody fits its bars" % tune)
	preload("res://tests/music_places.gd").run(self)
	preload("res://tests/carols.gd").run(self)
	# Surprises at home: about one chore day in three, something extra happens.
	var surprise_count := range(1, 85).filter(func(dd: int) -> bool: return HomeSurprises.surprise_day(dd, "eggs")).size()
	check(surprise_count > 15 and surprise_count < 45, "chore surprises come now and then, not every day")
	var home_place: Node3D = world.regions["home"]
	var extras: HomeSurprises = home_place.surprises
	WorldState.set_fact("home.hidden_egg_day", Days.current_day)
	extras.sync()
	check(extras._egg.visible, "an extra egg hides in the yard")
	var kept_before: int = home_place.keepsakes.shown()
	extras._found_egg()
	await frames(1)
	check(not extras._egg.visible and HomeSurprises.egg_found(HomeSurprises.egg_today(Days.current_day)), "finding the hidden egg puts it in the basket")
	check(home_place.keepsakes.shown() > kept_before, "and the found egg is kept in the bowl at home")
	WorldState.set_fact("home.guest_day", Days.current_day)
	extras.sync()
	check(world.household.guests.is_empty(), "a saved supper day cannot invite a stranger")
	# Collections: a whole section found earns a star, once.
	for egg_kind: String in HomeSurprises.EGGS:
		WorldState.set_fact("eggs.found." + egg_kind, Days.current_day)
	var stars_node := main.get_node("CollectionStars") as CollectionStars
	stars_node.check()
	check(CollectionStars.has_star("eggs") and Journal.has_entry("found", "star_eggs"), "finding every hidden egg earns a star")
	eq(stars_node.check().size(), 0, "each star is given only once")
	world.travel_to("home")
	await frames(2)
	# A skipped first harvest doesn't leave the later feasts without a table.
	var square: Node = world.regions["village"]
	Days.start_day(165)
	WorldState.set_fact("season2.festival_table_day", 165)
	check(square._tables.visible and square._place_settings.visible, "spring festival places are on the long table")
	Days.start_day(243)
	WorldState.apply_effects(Content.get_activity("harvest_garland").world_effects, {"garland.unit": ["flower_yellow", "flower_red"], "day": 243})
	var garland: Node = world.regions["chapel"]._garland
	check(garland.visible and garland.get_child_count() > 0, "the child's pattern hangs at the chapel")
	var shrub := world.get_node("MustardShrub")
	check(not shrub.visible, "the sheltering bush waits for the story")
	WorldState.apply_effects(Content.get_activity("mustard_seed").world_effects, {"day": Days.current_day})
	check(shrub.visible and shrub.spot.enabled, "the two birds settle beside the chapel")
	WorldState.set_fact("chapel.creation.visits", 1)
	Days.start_day(247)
	WorldState.set_fact("season3.harvest_pies_day", 247)
	check(square._tables.visible and square._pies.visible and not square._jugs.visible, "the pies arrive before the milk")
	WorldState.set_fact("season3.harvest_loaves_day", 248)
	WorldState.set_fact("season3.harvest_jugs_day", 249)
	Days.start_day(250)
	check(square._guests.visible and square._loaves.visible and square._jugs.visible, "the guests find the feast the child prepared")
	await preload("res://tests/tablet_review.gd").checkpoints(self, main)
	await preload("res://tests/draw_ahead.gd").run(self, main)
	await preload("res://tests/head_start.gd").run(self, main)
	await preload("res://tests/saving.gd").run(self, main)
	await preload("res://tests/save_review.gd").run(self, main)
	# Save and stop through the real buttons, as a child or parent would.
	var day_before := Days.current_day
	main.sit_quietly(world.player.global_position)
	main.open_pause()
	await frames(2)
	var pause := _find(main, PauseMenu) as PauseMenu
	check(pause != null, "the Pause tile opens the menu")
	if pause:
		var labels := pause.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
		check("Save and close the game" in labels, "on a computer the game can be closed from the pause menu")
		var stop: Button = pause.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Save and go to the main menu")[0]
		stop.pressed.emit()
		await frames(2)
		var ask := _find(main, ConfirmCard) as ConfirmCard
		check(ask != null, "stopping asks first")
		if ask:
			var yes: Button = ask.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Yes, save and go")[0]
			yes.pressed.emit()
			await frames(3)
	check(main.world == null, "Yes saves and goes back to the main menu")
	check(main._overlay_root.get_child_count() == 1, "returning to the title clears the old stand-up button")
	check(SaveService.has_save(), "the garden was saved")
	check(main.continue_game() and Days.current_day == day_before, "and continues on the same day")
	await frames(3)
	if main.world:
		check(main.world.regions["chapel"]._garland.visible and main.world.regions["village"]._pies.visible, "the harvest work survives a reload")
		check(main.world.get_node("MustardShrub").visible, "the birds and their shelter persist")
		await preload("res://tests/friendship_review.gd").run(self, main)
		await preload("res://tests/kindness_review.gd").run(self, main)
		await preload("res://tests/guest_presence.gd").run(self, main)
		await preload("res://tests/rest_and_sounds.gd").run(self, main)
		Days.start_day(2)
		await frames(3)
		await preload("res://tests/ladybird_review.gd").run(self, main)
		await preload("res://tests/nesting_birds_review.gd").run(self, main)
		await preload("res://tests/story_discoveries.gd").run(self, main)
		await preload("res://tests/blue_flowers.gd").run(self, main)
		preload("res://tests/meadow_friends_review.gd").run(self, main)
		await preload("res://tests/village_life_review.gd").run(self, main)
		await preload("res://tests/village_soul.gd").run(self, main)
		await preload("res://tests/animal_lives.gd").run(self, main)
		await preload("res://tests/neighbour_lives.gd").run(self, main)
		await preload("res://tests/little_touches.gd").run(self, main)
		await preload("res://tests/child_profile.gd").run(self, main)
		await preload("res://tests/shared_work.gd").run(self, main)
		await preload("res://tests/pets.gd").run(self, main)
		await preload("res://tests/pets_pen.gd").run(self, main)
		await preload("res://tests/pets_page.gd").run(self, main)
		await preload("res://tests/pen_signs.gd").run(self, main)
		preload("res://tests/activity_art.gd").run(self)
		await preload("res://tests/calendar.gd").run_world(self, main)
		await preload("res://tests/quiet_edges.gd").run(self, main)
		await preload("res://tests/christmas.gd").run(self, main)
		await preload("res://tests/tablet_play.gd").homes(self, main.world)
	main.quit_to_title()
	await frames(2)
	main.queue_free()
	await frames(2)


# --- Helpers -------------------------------------------------------------------

## Uses the interactable with this prompt and waits for its activity's first
## step, past the introduction. Returns false if it didn't start.
func _start_from(prompt: String) -> bool:
	var target := _interactable(prompt)
	check(target != null and target.is_available(), "\"%s\" is offered" % prompt)
	if target == null:
		return false
	target.trigger()
	await frames(3)
	check(ActivityRunner.is_running(), "\"%s\" starts its work" % prompt)
	if not ActivityRunner.is_running():
		return false
	await _play_intro(ActivityRunner.workspace)
	return ActivityRunner.workspace.current_step() != null


## Talks to a grown-up who offers work, says yes, and waits for the work's first step.
func _start_by_talking(dialogue_id: String) -> bool:
	check(Dialogue.start(dialogue_id), "talk to %s" % dialogue_id)
	var guard := 0
	while Dialogue.is_active() and Dialogue.current_line()["choices"].is_empty() and guard < 4:
		Dialogue.advance()
		guard += 1
	check(Dialogue.is_active() and Dialogue.current_line()["choices"].size() == 2, "%s politely asks for help" % dialogue_id)
	if guard == 0:
		check(Dialogue.current_line().greeting and not Dialogue.current_line().icons[0].is_empty(), "%s greets the child and offers pictured work" % dialogue_id)
	Dialogue.choose(0)
	check(not Dialogue.is_active() and ActivityRunner.workspace != null and ActivityRunner.workspace.step_index == 0, "one yes opens the first board without a confirmation")
	await frames(3)
	check(ActivityRunner.is_running(), "the work starts after saying yes")
	if not ActivityRunner.is_running():
		return false
	await _play_intro(ActivityRunner.workspace)
	return ActivityRunner.workspace.current_step() != null


func _finish_activity(_ws: ActivityWorkspace) -> void:
	await wait(1.8)
	await wait(0.2)
	check(not ActivityRunner.is_running(), "the work is finished")


func _find_named(node: Node, node_name: String) -> Node:
	return node.find_child(node_name, true, false)


func _interactable(prompt: String) -> Interactable:
	return _search(get_tree().root, prompt)


func _search(node: Node, prompt: String) -> Interactable:
	if node is Interactable and (node as Interactable).prompt == prompt:
		return node
	for c in node.get_children():
		var found := _search(c, prompt)
		if found:
			return found
	return null


func _find(node: Node, type: Variant) -> Node:
	for c in node.get_children():
		if is_instance_of(c, type):
			return c
		var found := _find(c, type)
		if found:
			return found
	return null


## Uses tap-to-walk, like a child tapping the object, and waits to arrive.
## The avatar walks the whole route on the navigation mesh (doors, gates, bridge).
func _walk_and_use(world: World, target: Interactable) -> void:
	if target == null:
		check(false, "interactable exists")
		return
	world.player.walk_to(target.approach_point(world.player.global_position), target)
	check(world.player.walk_goal() != null, "walking to '%s', the camera knows where to" % target.prompt)
	var t := 0.0
	while GameState.is_exploring() and t < 30.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	check(not GameState.is_exploring(), "walked to and used '%s' (%.1fs)" % [target.prompt, t])


func _play_intro(ws: ActivityWorkspace) -> void:
	var guard := 0
	while ws.current_step() == null and guard < 10:
		ws.press_primary()
		await frames()
		guard += 1


func _play_outro(ws: ActivityWorkspace) -> void:
	var guard := 0
	while ActivityRunner.is_running() and guard < 10:
		ws.press_primary()
		await frames()
		guard += 1


func test_songbook() -> void:
	await preload("res://tests/tablet_play.gd").keys(self)
	var panel := ToyKeyboardPanel.new()
	add_child(panel)
	panel.show_keyboard()
	check(ToyPiano.available() == 4, "four tunes open a new songbook")
	panel._start_song("Twinkle, Twinkle")
	panel._demo()
	panel._stop_demo()
	panel._played(62)
	check(panel._step == 0 and ToyPiano.available() == 4, "listening and experimenting never finish a song")
	for i in ToyPiano.SONGS.size():
		var song: String = ToyPiano.SONGS.keys()[i]
		check(ToyPiano.RHYTHMS[song].length() == ToyPiano.SONGS[song].size(), "every note has a duration in " + song)
		for repeat in 2:
			panel._start_song(ToyPiano.SONGS.keys()[i])
			for note in panel._song:
				panel._played(note)
			check(ToyPiano.learned(i) and ToyPiano.available() == mini(12, 5 + i), "song %d unlocks only once" % i)
	panel.theme = UiStyle.build_theme(UiStyle.MAX_TEXT)
	panel._christmas = false
	panel._show_book()
	await frames(6)
	check(not panel._book_scroll.get_v_scroll_bar().visible and panel._book.find_children("*", "Button", true, false).size() >= 13, "all twelve unlocked songs and the return button fit together")
	panel.close()
	await frames(2)
