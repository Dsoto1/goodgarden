extends RefCounted


static func run(suite: Node, main: Main) -> void:
	var leaves: Interactable = suite._interactable("Look closely at the bean leaves")
	var day := "garden.looked_closely_day"
	var before: Variant = WorldState.get_fact(day)
	var activity := "garden_look_closely"
	WorldState.set_fact(day, Days.current_day - 1)
	suite.check(leaves != null and leaves.is_available() and ActivityRunner.can_start(activity), "yesterday's ladybug can be discovered again")
	WorldState.set_fact(day, Days.current_day)
	suite.check(leaves != null and not leaves.is_available() and not ActivityRunner.can_start(activity), "today's finished ladybug leaves the garden clear for other work")
	if before != null:
		WorldState.set_fact(day, before)
	else:
		WorldState.clear_fact(day)

	suite.check(main.hud._invite_heading.text == "Plan Saturday" and main.hud.caption_text().contains("free day"), "the morning offers a plan without assigning work")
	suite.check(not main.hud._hints.visible, "the picnic arrow stays out of the way of nearby actions")
	main.hud._invite.pressed.emit()
	await suite.frames(3)
	var panel := suite._find(main, SaturdayPanel) as SaturdayPanel
	suite.check(panel != null and suite._find(main, InvitationCard) == null, "the badge offers pictures instead of reopening Friday's letter")
	if panel == null:
		return
	for key: String in panel._cards:
		if key != SaturdayPlan.MUSIC:
			suite.check(GuideBird.find_spot({"fact": key}, main.world.player.global_position) != null, "a guide destination exists for " + key)
	var first := "animals.dog.petted_day"
	var second := "animals.cat.petted_day"
	suite.check(panel._cards.size() == 6 and panel._cards.has("npc.miriam.greeted_day") and not panel._cards.has(SaturdayPlan.FRIENDS) and not panel._cards.has("play.fished_day") and not panel._cards.has("animals.lamb.petted_day"), "the first Saturday offers the cottage, garden and village")
	SaturdayPlan.choose(["play.fished_day"], "play.fished_day")
	suite.check(SaturdayPlan.picks().is_empty() and SaturdayPlan.current().is_empty(), "old first Saturday plans do not send the guide outside the village")
	var butterfly := panel._roam.get_global_rect()
	suite.check(not panel._stops[0].visible and not panel._stops[1].visible and panel._roam.visible and panel._go.disabled, "free play needs no choices")
	panel._cards[first].pressed.emit()
	suite.check(panel._stops[0].visible and panel._stops[0].kind == panel._cards[first].kind and not panel._stops[1].visible, "a single choice ends at the butterfly")
	panel._cards[SaturdayPlan.MUSIC].pressed.emit()
	panel._stops[1].pressed.emit()
	suite.check(panel._picks == [first] and not panel._stops[1].arrow.visible, "remove a planned stop with a tap on its little picture")
	panel._cards[second].pressed.emit()
	await suite.frames(2)
	suite.check(not panel.content.has_node("FitScroll") and panel._roam.get_global_rect() == butterfly and panel._stops[0].get_global_rect().end.x < butterfly.position.x and butterfly.end.x < panel._stops[1].get_global_rect().position.x, "the two pictures flank a stationary Free time button on one page")
	panel._cards[SaturdayPlan.MUSIC].pressed.emit()
	suite.check(panel._picks == [first, second], "two pictures keep their order and leave room for free time")
	panel._roam.pressed.emit()
	await suite.frames(3)
	suite.check(GameState.is_exploring() and SaturdayPlan.picks() == [first, second] and SaturdayPlan.current().is_empty(), "the butterfly keeps both pictures without starting either")
	main.hud._invite.pressed.emit()
	await suite.frames(3)
	panel = suite._find(main, SaturdayPanel) as SaturdayPanel
	if panel:
		panel._go.pressed.emit()
	await suite.frames(3)
	suite.check(GameState.is_exploring() and GuideBird.next_job().get("fact") == first, "the bird helps only with the first choice")
	WorldState.set_fact(first, Days.current_day)
	await suite.frames(3)
	suite.check(GuideBird.next_job().is_empty() and main.hud._invite_heading.text == "Free time" and SaturdayPlan.picks() == [first, second], "a break with no directions keeps the second idea")
	main.hud._invite.pressed.emit()
	await suite.frames(3)
	panel = suite._find(main, SaturdayPanel) as SaturdayPanel
	suite.check(panel != null and panel._stops[0].finished and not panel._stops[1].finished and panel._go.kind == panel._stops[1].kind, "the finished stop keeps its check and the next picture is on Let's go")
	if panel:
		panel._go.pressed.emit()
	await suite.frames(3)
	suite.check(GuideBird.next_job().get("fact") == second and TodaysWork.today().is_empty(), "the child starts the second choice when ready")
	SaturdayPlan.choose([SaturdayPlan.MUSIC], SaturdayPlan.MUSIC)
	suite.check(GuideBird.next_job().is_empty(), "music needs no route")
	var keys := ToyKeyboardPanel.new()
	main.add_child(keys)
	keys.show_keyboard()
	keys._free_play()
	suite.check(not SaturdayPlan.done(SaturdayPlan.MUSIC), "opening the keyboard leaves room to play")
	keys._keys[60].button_down.emit()
	suite.check(SaturdayPlan.done(SaturdayPlan.MUSIC) and SaturdayPlan.current().is_empty(), "a child's own note starts free time")
	keys.close()
	WorldState.clear_fact(SaturdayPlan.MUSIC)
	WorldState.clear_fact(first)
	WorldState.clear_fact(SaturdayPlan.KEY)
