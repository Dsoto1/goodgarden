extends RefCounted
## "My pets" (docs/design/PLAYTEST_FUN.md, section 1): the cat is the child's
## own, with a name, a look and a walk; and later the pen, the invite and the
## mended sign. Uses the running garden; restores every fact it touches.
## (tests/pets_page.gd looks at the pages themselves, and
## tests/cottage_sunspot.gd at the cat's game with the light on the rug.)

const PetTiles := preload("res://scripts/ui/pet_tiles.gd")
const CottageSunspot := preload("res://tests/cottage_sunspot.gd")


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	var heard: Array[String] = []
	var listen := func(text: String) -> void: heard.append(text)
	AudioService.asked_to_narrate.connect(listen)
	_clear()
	_facts(suite)
	await _card(suite, main, heard)
	await _walking(suite, main)
	await _moments(suite, main)
	await CottageSunspot.run(suite, main)
	await _parent_switch(suite, main)
	# One check for them all: how many lines are read in this time depends on
	# the machine's speed, and the runner counts its checks.
	var told := heard.filter(func(text: String) -> bool: return text.contains("Mittens") or text.contains("Zuzu"))
	suite.check(not heard.is_empty() and told.is_empty(), "a typed pet name is never read aloud %s" % [told])
	AudioService.asked_to_narrate.disconnect(listen)
	main.world.player.rise()
	_clear()
	SaveService.restore(before)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)


static func _clear() -> void:
	for kind: String in Pets.KINDS:
		for part: String in ["name", "coat", "marks", "extra", "met", "since"]:
			WorldState.clear_fact("pets.%s.%s" % [kind, part])
	WorldState.clear_fact("pets.walking")
	WorldState.clear_fact("family.settings.pets_follow")


static func _facts(suite: Node) -> void:
	suite.eq(Pets.home_kinds(), ["cat"] as Array[String], "a garden without pet facts has the home cat only")
	suite.eq(Pets.display_name("cat"), "cat", "an unnamed cat's sign says what it is")
	suite.eq(Pets.walking(), "", "nobody walks along until the child chooses")
	suite.check(Pets.may_walk(), "a grown-up allows walking by default")
	Pets.set_picture_name("cat", "clover")
	suite.eq([Pets.display_name("cat"), Pets.spoken_name("cat")], ["Clover", "Clover"], "a picture name is shown and may be spoken")
	Pets.set_picture_name("cat", "nonsense")
	suite.eq(Pets.picture_name("cat"), "clover", "only the eight picture names can be picked")
	Pets.set_typed_name("cat", " Mit<b>tens!! 42\n")
	suite.eq(Pets.display_name("cat"), "Mitbtens", "a typed name keeps letters only")
	Pets.set_typed_name("cat", "Mittens")
	suite.eq([Pets.typed_name("cat"), Pets.spoken_name("cat")], ["Mittens", "your cat"], "a typed name is for the eyes; read-aloud says 'your cat'")
	Pets.set_typed_name("cat", "Abcdefghijklmnopq")
	suite.eq(Pets.typed_name("cat").length(), Pets.MAX_NAME, "a pet's name is at most twelve letters")
	Pets.set_typed_name("cat", "!!")
	suite.check(not Pets.is_named("cat"), "nothing usable leaves the pet unnamed")
	suite.eq(Pets.look("cat"), {"coat": "ginger", "marks": "none", "extra": ""}, "the cat starts ginger and plain, as before")
	Pets.set_look("cat", "coat", "purple_spots")
	suite.eq(Pets.look("cat").coat, "ginger", "only listed coats can be chosen")
	WorldState.set_fact("pets.cat.coat", "tartan")
	WorldState.set_fact("pets.cat.name", 42)
	WorldState.set_fact("pets.cat.since", "yesterday")
	WorldState.set_fact("pets.walking", "dragon")
	suite.eq(Pets.look("cat").coat, "ginger", "an unknown coat falls back to the cat's own")
	Pets.repair()
	suite.check(not WorldState.has_fact("pets.cat.coat") and not WorldState.has_fact("pets.cat.name") and not WorldState.has_fact("pets.cat.since"), "loading repairs damaged pet facts")
	suite.eq(WorldState.get_fact("pets.walking"), "", "an unknown walker is sent home")
	suite.check(not Pets.invite("cat") and not Pets.invite("dragon"), "the cat is already home and only the eight kinds can come")
	Pets.set_walking("lamb")
	suite.eq(Pets.walking(), "", "a pet that is not home cannot walk along")
	_clear()


static func _card(suite: Node, main: Main, heard: Array[String]) -> void:
	var world := main.world
	var cat := _home_cat(world)
	suite.check(cat != null and cat.visible and cat.is_in_group("home_pets"), "the yard cat is the child's pet")
	var pat: Interactable = cat.find_children("*", "Interactable", false, false)[0] if cat else null
	suite.check(pat != null and pat.prompt == "Pet the cat", "the cat is still petted the same way")
	if pat == null:
		return
	pat.trigger()
	await suite.wait(1.3)
	var card := suite._find(main, PetCard) as PetCard
	suite.check(card != null and card.kind == "cat" and card.page == "name", "the first pat opens the cat's card at its name page")
	if card == null:
		return
	suite.check(Pets.has_met("cat"), "and is remembered")
	var tiles := card.find_children("*", "", true, false).filter(func(t: Node) -> bool: return t is Icon.Tile and (t as Icon.Tile).kind.begins_with("name_"))
	suite.eq(tiles.size(), 8, "eight picture names to choose from")
	(tiles[3] as Button).button_pressed = true
	(tiles[3] as Button).pressed.emit()
	suite.eq(Pets.picture_name("cat"), "pebble", "tapping a picture names the cat")
	suite.check(card._preview.name_picture != null, "the picture name pins its own symbol to the portrait")
	suite.eq(card._title.text, "Pebble", "and the card shows it at once")
	suite.check(card._tray == null, "the letters wait until asked for")
	card.go("letters")
	var letters := card._tray.find_children("*", "Button", true, false)
	suite.check(letters.size() == 27 and letters.all(func(b: Node) -> bool: return (b as Button).custom_minimum_size.x >= 64), "a tray of 26 big letters and a rub-out")
	for i in [25, 20, 25, 20]:
		(letters[i] as Button).pressed.emit()
	suite.eq(Pets.typed_name("cat"), "Zuzu", "letters typed on the tray make the name")
	(letters[26] as Button).pressed.emit()
	suite.eq(Pets.typed_name("cat"), "Zuz", "rub-out takes off the last letter")
	card._field.text = "Mittens"
	card._typed("Mittens")
	suite.check(card._preview.name_picture == null, "a typed name takes the picture pin away")
	suite.eq(card._title.text, "Mittens", "the device keyboard works too")
	card.go("name")
	var named := card._right.find_children("*", "", true, false).filter(func(t: Node) -> bool: return t is PetTiles.Choice and not t.is_queued_for_deletion() and ((t as PetTiles.Choice).chosen or (t as PetTiles.Choice).button_pressed))
	suite.eq(named.map(func(t: PetTiles.Choice) -> String: return t.caption), ["My own name"], "the picture name lets go")
	var home: Region = world.regions["home"]
	await suite.frames(2)
	var tag := home.find_child("CatName", true, false) as Label3D
	suite.check(tag != null and tag.text == "Mittens" and tag.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "the cat's basket shows its name")
	card.go("pet")
	suite.eq(_walk_buttons(card), 1, "the cat's page offers a walk")
	# Looks: every choice shows at once on the cat in the world.
	card.go("looks")
	var swatches := card._right.find_children("*", "", true, false).filter(func(b: Node) -> bool: return b is PetTiles.Choice)
	suite.eq(swatches.size(), 4 + 4 + 6, "coats, markings and collars")
	var grey := swatches.filter(func(b: PetTiles.Choice) -> bool: return b.caption == "Grey")
	(grey[0] as Button).pressed.emit()
	await suite.frames(2)
	suite.eq(Pets.look("cat").coat, "grey", "a coat is chosen in one tap")
	var drawn := cat.model.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).mesh != null)
	suite.check(drawn.size() <= 3, "the cat stays a few merged meshes in any look (%d)" % drawn.size())
	suite.check(swatches.any(func(b: PetTiles.Choice) -> bool: return b.kind == "mark_cat_tabby_grey"), "and on the little pictures of its markings")
	var grey_portrait := (grey[0] as PetTiles.Choice).portrait
	Pets.set_look("cat", "extra", "cloth_blue")
	card.go("all")
	var on_page := card._tiles["cat"] as PetTiles.PetTile
	suite.check(on_page.accessory != null and on_page.accessory.region.position.x > on_page.accessory.region.size.x, "the album has a pin for the cat's blue collar")
	Pets.set_look("cat", "extra", "")
	suite.check(on_page.picture.atlas == grey_portrait.atlas and on_page.picture.region == grey_portrait.region and on_page.picture.region.position.x > 0.0, "the grey coat follows the cat back into the album")
	suite.check(on_page.caption == "Mittens" and SpokenButton.words(on_page) == "your cat", "the button that shows the typed name speaks another word")
	card.close()
	await suite.frames(2)
	pat.trigger()
	await suite.wait(1.3)
	suite.check(suite._find(main, PetCard) == null, "after that, a pat is only a pat")
	await suite.wait(0.2)
	suite.check(heard.size() > 0, "the card speaks when read-aloud is on")


static func _walk_buttons(card: PetCard) -> int:
	return card.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b is PetTiles.WalkButton).size()


static func _walking(suite: Node, main: Main) -> void:
	var world := main.world
	var follower := world.get_node("PetFollower") as PetFollower
	var cat := _home_cat(world)
	var home: Region = world.regions["home"]
	var player := world.player
	player.teleport(home.to_global(Vector3(-2, 0, 6.5)), 0.0)
	Pets.set_walking("cat")
	await suite.frames(3)
	suite.check(follower.is_walking() and follower.kind == "cat" and follower.visible, "Walk with me: the cat walks along")
	suite.check(not cat.visible, "and is not also at home")
	suite.check(follower.global_position.distance_to(player.global_position) < 2.5, "it starts just behind the child")
	suite.check(follower._use != null and not follower._use.has_marker(), "a walking pet carries no marker")
	player.teleport(home.to_global(Vector3(-2, 0, 12.5)), 0.0)
	await suite.wait(1.0)
	var gap := follower.global_position.distance_to(player.global_position)
	suite.check(gap < 5.5, "it trots after her along the path (%.1f m)" % gap)
	await suite.wait(2.0)
	gap = follower.global_position.distance_to(player.global_position)
	suite.check(gap < 2.6 and gap > 0.8, "and keeps a step behind (%.1f m)" % gap)
	# Map travel: it arrives with her.
	main.world.move_player_to_anchor("village_plaza")
	await suite.frames(4)
	suite.check(follower.global_position.distance_to(player.global_position) < 3.0, "after travel it is right behind her")
	# Rooms and the chapel: it waits outside.
	var room: Region = null
	for r: Region in world.regions.values():
		if r is RoomRegion:
			room = r
			break
	if room:
		var outside := follower.global_position
		player.teleport(room.to_global(Vector3(0, 0, 1)), 0.0)
		await suite.wait(0.5)
		suite.check(follower.in_room(player.global_position) and follower.global_position.distance_to(outside) < 0.2, "it waits by the door of a room")
		player.teleport(outside + Vector3(1, 0, 1), 0.0)
		await suite.frames(3)
	# One pet at a time.
	WorldState.set_fact("pets.puppy.since", Days.current_day)
	Pets.set_walking("puppy")
	await suite.frames(3)
	suite.check(follower.kind == "puppy" and cat.visible, "choosing another sends the first one home")
	suite.check(follower.model is FarmAnimal, "the puppy is the young of the farm dog")
	Pets.set_walking("cat")
	WorldState.clear_fact("pets.puppy.since")
	await suite.frames(3)
	# During talks and jobs it sits still.
	GameState.push_mode(GameState.Mode.DIALOGUE)
	var at := follower.global_position
	player.teleport(player.global_position + Vector3(4, 0, 0), 0.0)
	await suite.wait(0.4)
	suite.check(follower.global_position.distance_to(at) < 0.05, "it sits still while she talks or works")
	GameState.pop_mode(GameState.Mode.DIALOGUE)
	await suite.frames(2)


static func _moments(suite: Node, main: Main) -> void:
	var world := main.world
	var follower := world.get_node("PetFollower") as PetFollower
	var player := world.player
	var home: Region = world.regions["home"]
	# Moment 4: she sits, the cat curls up beside her.
	player.teleport(home.to_global(Vector3(-2, 0, 6.5)), 0.0)
	follower.appear_behind(true)
	player.settle_at(player.global_position + Vector3(0, 0.45, 0), 0.0, false)
	GameState.push_mode(GameState.Mode.REFLECTION)
	await suite.wait(1.5)
	suite.check(follower._curled, "when she sits, the cat lies down beside her")
	suite.check(follower.global_position.distance_to(player.model.global_position) < 1.2, "close by her seat")
	suite.check(follower.model.position.y == 0.0, "with Less motion it lies still")
	GameState.pop_mode(GameState.Mode.REFLECTION)
	player.rise()
	await suite.frames(3)
	suite.check(not follower._curled, "and gets up with her")
	# Moment 5: after a night's rest the cat sleeps on in its basket, and comes
	# along when she goes out.
	world.move_player_to_anchor("home_spawn")
	Days.day_started.emit(Days.current_day)
	await suite.wait(0.6)
	var basket := home.to_global(PetFollower.BASKET + Vector3.UP * 0.366)
	suite.check(follower.global_position.distance_to(basket) < 0.05, "in the morning the walking cat is asleep in its basket")
	var letter := Invitations.pending_id
	Invitations.pending_id = ""
	follower._stretch_in = 0.2
	await suite.wait(0.6)
	suite.check(follower.global_position.distance_to(basket) < 0.05, "with Less motion it doesn't vanish while she is looking")
	player.teleport(home.to_global(PetFollower.DOORSTEP + Vector3(-0.6, 0, 1.6)), 0.0)
	await suite.wait(0.4)
	suite.check(not follower._waiting_at_door and follower.is_processing() and follower.global_position.distance_to(player.global_position) < 3.0, "and comes along when she steps out")
	# Without a walker, the yard cat sleeps in the basket and goes back out.
	Pets.set_walking("")
	await suite.frames(2)
	var cat := _home_cat(world)
	world.move_player_to_anchor("home_spawn")
	Days.day_started.emit(Days.current_day)
	await suite.wait(0.6)
	suite.check(cat.global_position.distance_to(basket) < 0.05, "the yard cat sleeps there too")
	player.teleport(home.to_global(PetFollower.DOORSTEP + Vector3(-0.6, 0, 1.6)), 0.0)
	await suite.wait(0.6)
	suite.check(cat.is_processing() and cat.global_position.distance_to(home.to_global(PetFollower.DOORSTEP)) < 1.5, "and potters about the yard once she is out")
	Invitations.pending_id = letter


static func _parent_switch(suite: Node, main: Main) -> void:
	var follower := main.world.get_node("PetFollower") as PetFollower
	Pets.set_walking("cat")
	await suite.frames(2)
	suite.check(follower.is_walking(), "walking again")
	Settings.set_value("pets_follow", false)
	await suite.frames(2)
	suite.eq(WorldState.get_fact("family.settings.pets_follow"), false, "the switch is kept per child")
	suite.check(not follower.is_walking() and _home_cat(main.world).visible, "turning walking off sends the pet home")
	suite.eq(Pets.chosen_walker(), "cat", "the child's choice is kept for when it is on again")
	main.open_pets("cat")
	await suite.frames(2)
	var card := suite._find(main, PetCard) as PetCard
	if card:
		card.go("pet")
	suite.check(card != null and _walk_buttons(card) == 0, "and the cat's page shows no 'Walk with me'")
	if card:
		card.close()
	var panel := preload("res://tests/grown_ups.gd").open(main, "play")
	var switches := panel.find_children("pets_follow", "CheckButton", true, false)
	suite.check(switches.size() == 1 and not (switches[0] as CheckButton).button_pressed, "the grown-ups' pages have the switch, showing it off")
	panel.academy.close()
	Settings.set_value("pets_follow", true)
	await suite.frames(2)
	suite.check(follower.is_walking(), "on again, the cat walks along")
	Pets.set_walking("")
	await suite.frames(2)


static func _home_cat(world: World) -> Wanderer:
	for w in world.get_tree().get_nodes_in_group("home_pets"):
		if str(w.get_meta(&"pet_kind", "")) == "cat":
			return w
	return null
