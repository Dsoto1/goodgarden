extends RefCounted
## From a playtest with a five-year-old: talks that replay, taps that miss,
## things she couldn't see were on offer, and fishing words hidden under a button.


static func run(suite: Node) -> void:
	# --- Talks: once heard today, a wave ------------------------------------
	var miriam := Content.get_dialogue("miriam")
	suite.check(Dialogue._leads_to_work(miriam, "greet") and Dialogue._leads_to_work(miriam, "orchard_offer"), "an offer to work together can be heard again")
	suite.check(not Dialogue._leads_to_work(miriam, "after_planting") and not Dialogue._leads_to_work(miriam, "growing"), "after planting, nothing waits on hearing it again")
	var waves := []
	var on_wave := func(speaker: String, words: String) -> void: waves.append([speaker, words])
	Dialogue.waved.connect(on_wave)
	Dialogue._wave(miriam, "after_planting")
	suite.eq(waves.back(), ["miriam", "Our beans are tucked in. Now they need sun and time!"], "Miriam answers a second visit with one short line of her own")
	Dialogue._wave(miriam, "rest_day")
	suite.check(waves.back()[1] in Dialogue.AGAIN, "others say a friendly hello again")

	var day := Days.current_day
	var keep_heard: Variant = WorldState.get_fact("talk.ruth.heard", "")
	var keep_greeted: Variant = WorldState.get_fact("npc.ruth.greeted_day", null)
	WorldState.set_fact("talk.ruth.heard", "")
	suite.check(Dialogue.start("ruth") and Dialogue.is_active(), "the first talk of the day is the whole talk")
	var guard := 0
	while Dialogue.is_active() and guard < 20:
		guard += 1
		if Dialogue.current_line().get("choices", []).is_empty():
			Dialogue.advance()
		else:
			Dialogue.choose(0)
	suite.check(Dialogue.heard_today("ruth", str(WorldState.get_fact("talk.ruth.heard", "")).get_slice(":", 1)), "hearing it to the end is remembered for today")
	var before := waves.size()
	suite.check(Dialogue.start("ruth") and not Dialogue.is_active() and waves.size() == before + 1, "coming back is a wave, with no box to click through")
	WorldState.set_fact("talk.ruth.heard", "%d:%s" % [day - 1, "anything"])
	suite.check(Dialogue.start("ruth") and Dialogue.is_active(), "a new day is a new talk")
	Dialogue.end()
	suite.check(not str(WorldState.get_fact("talk.ruth.heard", "")).begins_with("%d:" % day), "a talk cut short is not counted as heard")
	WorldState.set_fact("talk.ruth.heard", keep_heard)
	if keep_greeted == null:
		WorldState.clear_fact("npc.ruth.greeted_day")
	else:
		WorldState.set_fact("npc.ruth.greeted_day", keep_greeted)
	Dialogue.waved.disconnect(on_wave)

	# --- Taps near things count ---------------------------------------------
	var room := Node3D.new()
	room.position = Vector3(400, 300, 400)
	suite.add_child(room)
	var camera := Camera3D.new()
	room.add_child(camera)
	camera.position = Vector3(0, 6, 9)
	camera.look_at(room.global_position, Vector3.UP)
	camera.current = true
	var hens := Interactable.create(room, Vector3.ZERO, "Feed the hens", func() -> void: pass, 0.6, 1.2)
	var door := Interactable.create(room, Vector3(3, 0, 0), "Go in", func() -> void: pass, 0.6, 1.8)
	await suite.frames()
	var foot := room.global_position
	var at_hens := camera.unproject_position(foot + Vector3(0, 0.6, 0))
	var slack := Interaction.TAP_SLACK * camera.get_viewport().get_visible_rect().size.y
	suite.eq(Interaction.near_tap(camera, at_hens + Vector2(slack * 0.6, 0), foot + Vector3(0.5, 0, 0)), hens, "a tap just beside the hens counts as a tap on them")
	suite.eq(Interaction.near_tap(camera, at_hens - Vector2(slack * 3.0, 0), foot - Vector3(3.5, 0, 0)), null, "a tap well away walks instead")
	var at_door := camera.unproject_position(door.global_position + Vector3(0, 0.6, 0))
	suite.eq(Interaction.near_tap(camera, at_door + Vector2(slack * 0.7, 0), door.global_position + Vector3(0.8, 0, 0)), null, "walking past a door never goes in by surprise")
	suite.eq(Interaction.near_tap(camera, camera.unproject_position(door.global_position + Vector3(0.1, 1.8, 0)), door.global_position + Vector3(0, 0, -3)), door, "a tap high up on the door itself does")
	var leaves := Interactable.create(room, Vector3(-3, 0, 0), "Sort the fallen leaves", func() -> void: pass, 0.6, 1.2)
	suite.check(door.is_door() and not leaves.is_door(), "a pile of leaves is no door to leave by (it once was, and needed an exact tap)")
	leaves.prompt = "Go back out to the street"
	suite.check(PromptIcons.for_prompt(leaves.prompt) == "door" and not leaves.is_door(), "the way out of a room shows a door, and a tap near it is enough")
	leaves.free()
	hens.enabled = false
	suite.eq(Interaction.near_tap(camera, at_hens, foot), null, "something not on offer is left alone")
	hens.enabled = true
	suite.eq(Interaction.near_tap(camera, at_hens + Vector2(slack * 0.9, 0), foot + Vector3(1.0, 0, 0), foot + Vector3(0.8, 0, 0.8)), null, "standing beside it already, a tap on the grass walks on")
	suite.eq(Interaction.near_tap(camera, at_hens + Vector2(slack * 0.4, 0), foot + Vector3(0.4, 0, 0), foot + Vector3(0.8, 0, 0.8)), hens, "but one that just misses them still counts")

	# --- A friend's hello once a day ----------------------------------------
	var hellos := []
	var pip := Interactable.create(room, Vector3(-3, 0, 0), "Say hello to Pip", func() -> void: hellos.append(1), 0.6, 1.5)
	pip.gift_name = "Pip"
	pip.once_a_day = "play.hello.test_pip"
	WorldState.clear_fact(pip.once_a_day)
	suite.check(pip.is_available(), "a friend can be greeted")
	pip.trigger()
	suite.check(hellos.size() == 1 and not pip.is_available(), "after one hello, the friend isn't offered again today")
	suite.check(Interaction.near_tap(camera, camera.unproject_position(pip.global_position + Vector3(0, 0.6, 0)), pip.global_position) == null, "so a tap near them walks instead of saying hello again")
	WorldState.set_fact(pip.once_a_day, Days.current_day - 1)
	suite.check(pip.is_available(), "tomorrow they say hello again")
	WorldState.clear_fact(pip.once_a_day)

	# --- Markers on things a few steps away ---------------------------------
	var spots: Array[Interactable] = []
	for i in 8:
		spots.append(Interactable.create(room, Vector3(-2.0 + i * 0.6, 0, -2), "Look at the flowers", func() -> void: pass, 0.4, 1.0))
	var bench := Interactable.create(room, Vector3(0, 0, 1.5), "Sit on the bench", func() -> void: pass, 0.4, 1.0)
	var far := Interactable.create(room, Vector3(0, 0, -20), "Look at the view", func() -> void: pass, 0.4, 1.0)
	await suite.frames()
	Interaction._update_nearby(room.global_position)
	var marked := Interaction.nearby()
	suite.eq(marked.size(), Interaction.NEARBY_MAX, "only a few nearby things glow at once")
	suite.check(marked.all(func(t: Interactable) -> bool: return t.is_marked()), "and they glow")
	suite.check(not bench.is_marked() and not far.is_marked(), "benches and faraway things don't glow")
	Interaction.update_focus(room.global_position + Vector3(-2, 0, -2), Vector3.FORWARD)
	suite.eq(Interaction.focused, spots[0], "the thing in reach is focused")
	suite.check(spots[0].is_marked(), "and it glows too (its picture is FocusBadge's)")
	Interaction.clear_focus()
	suite.check(Interaction.nearby().is_empty() and not spots[3].is_marked(), "leaving clears the glow")
	room.queue_free()
	await suite.frames()

	# Every pictured invitation has one real choice. No hidden "next"
	# directing a child to a thank-you screen after already accepting.
	var detours: Array[String] = []
	for who: String in Content.dialogue:
		var nodes: Dictionary = Content.dialogue[who].nodes
		for id: String in nodes:
			var node: Dictionary = nodes[id]
			for reply: Dictionary in node.get("choices", []):
				for action: Dictionary in reply.get("actions", []):
					if action.op == "start_activity" and (reply.has("next") or str(reply.get("icon", "")).is_empty()):
						detours.append(who + "/" + id)
	suite.eq(detours, [], "pictured job choices start the work")
	# The very first touch can be on the measuring stick. Returning to the
	# lesson works the same way, with no synthetic completion or hint.
	var def := Content.get_activity("garden_bean_row")
	var key := "activity.garden_bean_row.last_day"
	var had: Variant = WorldState.get_fact(key, null)
	WorldState.clear_fact(key)
	for visit in 2:
		if visit:
			WorldState.set_fact(key, 1)
		var board := ActivityWorkspace.new()
		suite.add_child(board)
		board.run(def)
		suite.check(board.step_index == 0 and board.current_step() != null, "the bean row opens ready on visit %d" % (visit + 1))
		suite.check(board.prompt_text() == TranslationServer.translate(def.steps[0].prompt) and board._hint_button.visible, "instruction and Show me are already available")
		suite.check(board.results.is_empty() and not board.current_step().is_done, "the child still does the work")
		board.queue_free()
		await suite.frames()
	if had == null:
		WorldState.clear_fact(key)
	else:
		WorldState.set_fact(key, had)
