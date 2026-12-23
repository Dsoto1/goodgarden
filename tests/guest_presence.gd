extends RefCounted
## A garden controls who is at the table. Old supper facts may still
## contribute to yesterday's memories but never summon a villager.
const Family := preload("res://scripts/family.gd")


static func run(suite: Node, main: Main) -> void:
	var tree: Array = Settings.device_value("family_tree")
	var places: Dictionary = Settings.device_value("households")
	var readers: Dictionary = Settings.device_value("tree_readers")
	var before := SaveService.snapshot()
	var path := SaveService.path
	SaveService.path += ".household"
	var family := main.world.household
	var player := main.world.player
	var start := player.global_transform
	main.world.move_player_to_anchor("home_spawn")
	Settings.set_value("family_tree",[])
	Settings.set_value("households",{})
	WorldState.clear_fact("home.table_set_day")
	WorldState.set_fact("home.guest_day", Days.current_day)
	suite.check(family.guests.is_empty(), "an old supper save never adds a stranger")
	Family.store_person("", "Nana", "Grandparent", "", "", false)
	Family.store_person("", "Pop", "Guardian", "", "", false)
	Family.store_person("", "Nan", "Grandparent", "", "", true)
	Family.store_person("", "Pip", "Sibling", "", "", false)
	var people := Family.tree()
	Family.share_tree(true)
	suite.check(family.guests.is_empty(), "reading the family album is independent of living in the village")
	suite.check(not Family.place(people[2].id, {"place":"home"}), "someone remembered stays in the album")
	Family.place(people[0].id, {"hair":"hair_grey","glasses":true,"place":"home"})
	Family.place(people[1].id, {"place":"bakery"})
	Family.place(people[3].id, {"place":"market"})
	await suite.frames(5)
	suite.check(family.guests.size()==3 and family.guests.has("home") and family.guests.has("bakery"), "a family member at home, another at work and a sibling at the market")
	suite.check(family.guests.market.get_child(0)._is_child(), "siblings can have child proportions")
	suite.check(family.guests.home.get_child(0)._seat > 0 and family.guests.home.get_child(0)._look.hair == "hair_grey", "Nana sits at the far stool with her chosen look")
	for spot in ["home","bakery","market"]:
		var actor: Node3D = family.guests[spot]
		if spot=="bakery":
			main.world.move_player_to_anchor("village_bakery_arrive")
		if spot=="market":
			player.teleport(actor.global_position + Vector3.BACK*2.6,0)
		await suite.frames(8)
		main.world.rig.snap()
		player._pointer_at(player.camera.unproject_position(actor.global_position+Vector3.UP*.96),true)
		await preload("res://tests/tablet_play.gd")._walk(player)
		suite.check(family._last.get(spot)==1, "tap to greet a relative at "+spot)
	WorldState.set_fact("home.table_set_day",Days.current_day)
	suite.check(family.guests.has("hearth") and not family.guests.has("bakery") and family.guests.size()==3, "one Pop, now home for supper")
	Family.store_person(people[0].id,"Nana","Grandparent","","",true)
	suite.check(Family.household().size()==2 and not family.guests.has("hearth"), "changing a relative to a memory removes their visits")
	Family.place(people[1].id,{})
	suite.check(family.guests.size()==1 and family.guests.has("market"), "returning to album only takes effect immediately")
	# Both test paths map to test slot 0. A new garden also changes the
	# branch token, even when the same slot is reused.
	WorldState.set_fact("family.branch","replacement-garden")
	family.sync()
	suite.check(family.guests.is_empty(),"a different branch has separate permissions")
	SaveService.path = path
	if before.world.has("family.branch"):
		WorldState.set_fact("family.branch",before.world["family.branch"])
	else:
		WorldState.clear_fact("family.branch")
	Settings.set_value("family_tree",tree)
	Settings.set_value("tree_readers",readers)
	Settings.set_value("households",places)
	for key: String in ["home.guest_day","home.table_set_day"]:
		if before.world.has(key):
			WorldState.set_fact(key,before.world[key])
		else:
			WorldState.clear_fact(key)
	player.teleport(start.origin,start.basis.get_euler().y)
	await suite.frames(3)
