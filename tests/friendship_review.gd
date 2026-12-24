extends RefCounted
## The last part of the playthrough. Exercise the two gifts through the
## same interactions and note buttons as a child, including across Continue.


static func run(suite: Node, main: Main) -> void:
	Journal.reset()
	for key: String in [Gifts.FACT, Gifts.STEMS, Gifts.GIVEN, "play.gift_day", "friendship.watered", "friendship.shared_day"]:
		WorldState.clear_fact(key)
	var friends := main.world.friendships
	Days.start_day(6)
	suite.check(friends.MEMORIES.has_all(Gifts.THANKS.keys()) and friends.MEMORIES.size() == 20, "all twenty friends have memories")
	suite.check(friends.stage == 0 and not is_instance_valid(friends.flowers) and not is_instance_valid(friends.bread), "no gift means no reply")

	# Old saves have only a journal reference, with no bunch size.
	Journal.add("work", "I gave a flower to Miss Miriam.", Gifts.journal_key("Miss Miriam") + "_6")
	Days.end_day()
	suite.check(friends.count == 1 and friends.stage == 1 and not is_instance_valid(friends.bread)
			and friends._blooms[Gifts.journal_key("Miss Miriam")] == ["wild_pink"], "a legacy gift grows one pink flower without a loaf")
	if not await _open(suite, main, friends.flowers):
		return
	suite.check(Days.raining() and not friends.note._later.visible and friends.note._action.text == "Done", "rain waters the flowers without asking the child")
	friends.note._action.pressed.emit()
	await suite.frames()
	suite.check(GameState.is_exploring() and not WorldState.has_fact("friendship.watered"), "looking at the wet garden counts as no work")
	Days.end_day()
	suite.eq(friends.stage, 2, "the plants grow with rest alone")
	WorldState.set_fact("play.gift_day", 6)
	WorldState.set_fact(Gifts.GIVEN, {"Miss Miriam": 4.0})
	Gifts.restore_sizes()
	WorldState.clear_fact(Gifts.GIVEN)
	suite.eq(Gifts.bunch_size(Journal.entries_for_day(6)[0]), 4, "a known bunch size survives a change of days on an older save")
	suite.eq(Gifts.bunch_size({"details": {"flowers": "invalid"}}), 1, "an unreadable bunch size keeps the memory")

	# Start again on the last Saturday, with a dry Sunday still ahead.
	Journal.reset()
	Days.start_day(251)
	var ordinary := friends._windows.mesh
	var gift := ["rose", "rose", "lavender"]
	var key := Gifts.journal_key("Miss Miriam")
	_give(suite, "Miss Miriam", 2, "rose")
	_give(suite, "Miss Miriam", 1, "lavender")
	_give(suite, "Mr. Tobias", 1, "sunflower")
	var gift_ref := Gifts.journal_key("Miss Miriam") + "_251"
	var entries := Journal.entries_for_day(251).filter(func(e: Dictionary) -> bool: return e.ref == gift_ref)
	suite.check(entries.size() == 1 and Gifts.bunch_size(entries[0]) == 3 and Gifts.blooms(entries[0]) == gift,
			"two bunches make one memory with the three stems in picking order")
	var baker := Journal.find_entry("work", Gifts.journal_key("Mr. Tobias") + "_251")
	suite.check(Gifts.received("Miss Miriam") == 1 and Gifts.worn("Miss Miriam", 1) == ["lavender"]
			and baker.text.contains("sunflowers"), "Miriam wears only her latest bunch and the baker's entry names his own flowers")
	friends._morning(Days.current_day)
	suite.check(friends.stage == 0 and not is_instance_valid(friends.bread) and friends._windows.mesh == ordinary,
			"the neighbours wait until morning, even after rebuilding on the day of the gift")
	Days.end_day()
	suite.check(Days.is_sunday() and Invitations.pending_id == "inv_day_252" and TodaysWork.today().is_empty(), "the Sunday letter is still waiting with no jobs")
	suite.check(friends.count == 3 and friends.stage == 1 and is_instance_valid(friends.bread)
			and friends._blooms[key] == gift and friends._blooms[Gifts.journal_key("Mr. Tobias")] == ["sunflower"]
			and friends._windows.mesh != ordinary and friends._windows.mesh.get_surface_count() == 1,
			"the two gifts grow separately, all the windows draw together and Tobias sends bread")

	var room := preload("res://scripts/world/regions/cottage_room.gd")
	var home: Region = main.world.regions.home
	var cat := home.get_node("CatBasket") as Node3D
	suite.check(cat.position.distance_to(room.DELIVERY) > 2.0 and cat.position.distance_to(room.LETTER) > 1.4,
			"the cat has a separate nook clear of both deliveries")
	var scale: float = Settings.get_value("text_scale")
	Settings.set_value("text_scale", 1.6)
	var opened := await _open(suite, main, friends.bread)
	Settings.set_value("text_scale", scale)
	if not opened:
		return
	main.open_pause()
	var pause := main._overlay_root.get_child(-1) as PauseMenu
	suite.check(pause != null and GameState.mode() == GameState.Mode.MENU, "the note can be paused")
	if pause:
		friends.note._action.pressed.emit()
		suite.check(not WorldState.has_fact("friendship.shared_day"), "pause blocks the note action")
		pause.close()
	friends.note._later.pressed.emit()
	await suite.frames()
	suite.check(GameState.is_exploring() and is_instance_valid(friends.bread) and not is_instance_valid(friends.plate), "Later leaves the basket by the door")
	await _accept(suite, main, friends.flowers, "Water the flowers")
	suite.check(friends.stage == 2 and WorldState.get_fact("friendship.watered", false) and Journal.has_entry("found", "friendship_flowers", 252), "watering opens the next flowers and leaves a memory")
	suite.eq(Invitations.pending_id, "inv_day_252", "the neighbours' notes never consume Sunday's letter")

	Days.end_day()
	suite.check(Days.current_day == 253 and not Invitations.has_unread() and friends.stage == 3, "growth continues beyond the last authored day")
	suite.check(friends.flowers.find_child("Bumblebee", true, false) != null, "a bee visits the dry garden in free play")
	await _accept(suite, main, friends.bread, "Share the bread")
	suite.check(WorldState.get_fact("friendship.shared_day") == 253 and Journal.has_entry("found", "friendship_bread", 253), "the postponed basket can be shared on a free day")
	suite.check(is_instance_valid(friends.plate) and not is_instance_valid(friends.bread), "the bread moves from the door to the table")

	var offset: Vector3 = friends.plate.position - room.TABLE
	suite.check(absf(offset.x) < .02 and offset.z > .3 and offset.z < .59 and is_equal_approx(offset.y, .766),
			"the whole bread saucer rests on the front of the runner between the place settings")
	main.quit_to_title()
	await suite.frames()
	suite.check(main.world == null and main.continue_game(), "the friendship garden reopens")
	await suite.frames()
	if main.world == null:
		return
	friends = main.world.friendships
	suite.check(friends.stage == 3 and friends.count == 3 and friends._blooms[key] == gift
			and WorldState.get_fact("friendship.watered", false), "Continue restores the gift varieties and watering")
	suite.check(is_instance_valid(friends.plate) and not is_instance_valid(friends.bread), "Continue restores today's plate without another basket")
	suite.eq(friends.plate.position - room.TABLE, offset, "the restored loaf still sits on the runner")
	_give(suite, "Miss Miriam", 4, "poppy")
	_give(suite, "Mr. Tobias", 1)
	_give(suite, "Mr. Tobias", 1)
	Days.end_day()
	suite.check(friends.count == Gifts.MAX and friends.stage == 3
			and friends._blooms[key] == ["lavender", "poppy", "poppy", "poppy", "poppy"],
			"another bunch fills the five spaces with the latest flowers without restarting growth")
	suite.check(not is_instance_valid(friends.plate) and is_instance_valid(friends.bread), "a gift on sharing day earns fresh bread the next morning")
	if is_instance_valid(friends.bread):
		var baskets := Interaction._all.filter(func(it: Interactable) -> bool: return it.prompt == friends.bread.prompt)
		suite.eq(baskets.size(), 1, "two gifts to Tobias leave exactly one basket")
	await _accept(suite, main, friends.bread, "Share the bread")
	Days.end_day()
	suite.check(not is_instance_valid(friends.plate) and not is_instance_valid(friends.bread), "without another gift the table clears and no duplicate basket arrives")
	# On a real approach the memory waits for a quiet moment and never
	# replaces the action for the neighbour.
	var miriam := main.world.npcs.miriam as NPC
	var heard := "friendship.heard.miss_miriam"
	WorldState.clear_fact(heard)
	main.hud._bubbles._process(15.0) # let any earlier gift thanks finish
	main.world.player.teleport(miriam.global_position + Vector3(0, 0, -0.85), PI)
	await suite.wait(1.2)
	suite.check(Interaction.focused == miriam.talk and WorldState.has_fact(heard) and main.hud.caption_text().contains("gardeners together"), "Miriam remembers watering on a later visit")
	Interaction.interact_focused()
	suite.check(Dialogue.active_id == "miriam" and not main.hud.caption_text().contains("gardeners together"), "tapping Miriam still starts her own conversation")
	Dialogue.end()


static func _give(suite: Node, who: String, amount: int, kind := "") -> void:
	for it: Interactable in Interaction._all:
		if it.gift_name == who and it.is_available():
			Gifts.pick(suite.get_tree(), kind, amount)
			Interaction.interact(it)
			suite.eq(Gifts.count(), 0, "%s receives the bunch" % who)
			return
	suite.check(false, "%s is available for a gift" % who)


static func _open(suite: Node, main: Main, target: Interactable) -> bool:
	if not is_instance_valid(target) or not target.is_available():
		suite.check(false, "the friendship reply can be used")
		return false
	Interaction.interact(target)
	await suite.frames(3)
	var note := main.world.friendships.note
	if not is_instance_valid(note) or GameState.mode() != GameState.Mode.REFLECTION:
		suite.check(false, "the friendship note opens")
		return false
	for part: Control in [note._words, note._hear, note._later, note._action]:
		if part.visible:
			suite.check(note.get_viewport_rect().grow(1).encloses(part.get_global_rect()), "the note's words and buttons fit on screen")
	return true


static func _accept(suite: Node, main: Main, target: Interactable, action: String) -> void:
	if not await _open(suite, main, target):
		return
	var note := main.world.friendships.note
	suite.eq(note._action.text, action, "the note offers the right choice")
	note._action.pressed.emit()
	await suite.frames()
	suite.check(is_instance_valid(note) and not note._later.visible and note._action.text == "Done", "the action can only be used once")
	if is_instance_valid(note):
		note._action.pressed.emit()
	await suite.frames()
	suite.check(GameState.is_exploring() and main.world.player.model.visible, "Done returns the child to play")
