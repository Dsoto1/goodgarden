extends RefCounted
## A single visit, from setting the last plate until the cottage door closes.


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	var path := SaveService.path
	SaveService.path += ".guest"
	var extras: HomeSurprises = main.world.regions.home.surprises
	var player := main.world.player
	var start := player.global_transform
	var miriam: NPC = main.world.npcs.miriam
	main.world.move_player_to_anchor("home_spawn")
	Days.start_day(2)
	await suite.frames(4)
	WorldState.set_fact("home.guest_day", 2)
	var guest := extras._guest_talk
	suite.check(guest and guest.is_available() and guest.gift_name == "Miss Miriam", "Miriam sits down for supper")
	suite.check(not miriam.visible and not miriam.talk.is_available() and not miriam.can_process(), "no second Miriam works in the garden")
	var who := extras._guest.get_child(0) as CharacterModel
	suite.check(who._seat > 0.0 and not who._carrying and who.rotation.y > 0.0, "Miriam sits facing the child without her basket")
	suite.eq(GuideBird.find_spot({"fact": "npc.miriam.greeted_day"}, player.global_position), guest, "the bird can find a guest at supper")
	guest.trigger()
	suite.eq(WorldState.get_fact("npc.miriam.greeted_day"), 2, "a greeting at home counts too")
	main.world.move_player_to_anchor("home_door")
	await suite.frames(5)
	suite.check(not extras._guest.visible and miriam.visible and miriam.talk.is_available() and miriam.can_process(), "leaving the cottage returns Miriam to her round")
	suite.check(WorldState.get_fact("home.guest_day") == 2 and WorldState.get_fact("home.guest_left_day") == 2, "the visit and goodbye survive separately")
	main.world.move_player_to_anchor("home_spawn")
	await suite.frames(4)
	extras.sync()
	suite.check(not extras._guest.visible, "walking through the door again does not summon a second guest")
	for day in [4, 6, 9, 12, 13, 42, 87, 157]:
		Days.start_day(day)
		await suite.frames()
		WorldState.set_fact("home.guest_day", day)
		var absent := extras._away
		suite.check(absent and not absent.is_visible_in_tree() and extras._guest_talk.is_available(), "%s leaves their other appointment" % HomeSurprises.guest_name(day))
		if day in [87, 157]:
			var next := {"fact": "play.hide_seek_day"} if day == 87 else {"activity": "bakery_baskets"}
			var spot := GuideBird.find_spot(next, player.global_position)
			suite.check(spot and spot.get_parent() == absent and not spot.is_available(), "the bird can show the way to an outdoor job during supper")
		extras.end_visit()
		suite.check(absent and absent.is_visible_in_tree() and absent.can_process(), "the original actor can return")
	Days.start_day(12)
	WorldState.set_fact("home.guest_day", 12)
	Days.start_day(13)
	var kids := suite.get_tree().get_first_node_in_group("hide_and_seek") as HideAndSeek
	suite.check(kids.away and not kids.friends[1].visible, "sleeping after supper preserves Rosie's Saturday outing")
	Days.start_day(before.days.current_day)
	for key: String in ["home.guest_day", "home.guest_left_day", "npc.miriam.greeted_day"]:
		if before.world.has(key):
			WorldState.set_fact(key, before.world[key])
		else:
			WorldState.clear_fact(key)
	Invitations.from_save(before.invitations)
	player.teleport(start.origin, start.basis.get_euler().y)
	main.hud._bubbles._process(15.0)
	await suite.frames(3)
	SaveService.delete_save()
	SaveService.path = path
