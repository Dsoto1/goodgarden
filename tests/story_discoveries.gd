extends RefCounted
## Use real visit effects, the saved world and the same interaction as a
## child. Looking closely leaves no new task, diary entry or completion mark.

const Discoveries := preload("res://scripts/world/story_discoveries.gd")
const StoryScene := preload("res://scripts/world/story_discovery.gd")
const FieldScene := preload("res://scripts/world/discoveries/fields.gd")
const MarketScene := preload("res://scripts/world/discoveries/market.gd")
const FigTree := preload("res://scripts/world/discoveries/fig_tree.gd")
const GardenBluebird := preload("res://scripts/world/discoveries/garden_bluebird.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var places := world.get_node("StoryDiscoveries")
	var shrub := world.get_node("MustardShrub")
	var original_facts := {"kindness.figs_day": WorldState.get_fact("kindness.figs_day")}
	var original_path := SaveService.path
	SaveService.path = original_path + ".discoveries"
	var writes := []
	var record_save := func(path: String) -> void: writes.append(path)
	SaveService.saved.connect(record_save)
	var clues := {}
	var shelf: Array = Content.get_world("atrium_shelf").items
	var memories := Journal.to_save()
	var still: bool = Settings.get_value("reduced_motion")
	var player := world.player
	var origin := player.global_position
	var facing := player.rotation.y
	suite.check(places.has_node("creation"), "an old Creation visit grows a mobile on reload")
	for item: Dictionary in shelf:
		var id: String = item.activity
		var key := "chapel.%s.visits" % id
		var memory := "village.zacchaeus.shared" if id == "zacchaeus" else "village.%s.played" % id
		for fact: String in [key, memory]:
			original_facts[fact] = WorldState.get_fact(fact)
			WorldState.clear_fact(fact)
		if id == "mustard_seed":
			suite.check(not shrub.visible and (not shrub.spot or not shrub.spot.enabled), "the birds wait for their story")
		else:
			suite.check(not places.has_node(id), id + " waits for its own story")
		WorldState.apply_effects(Content.get_activity(id).world_effects, {"day": Days.current_day})
		var clue := JournalPanel._story_clue({"kind": "work", "ref": id})
		suite.check(not clue.is_empty() and not clues.has(clue), id + " has a distinct journal clue")
		clues[clue] = id
	suite.eq(places.get_child_count(), shelf.size() - 1, "one new scene per story alongside the original birdbath shrub")
	var entry := {"kind": "work", "ref": "creation", "text": "Creation."}
	var card := JournalPanel.postcard(entry, true)
	var labels := card.find_children("*", "Label", true, false)
	suite.check(labels.size() == 2 and labels[1].text == Discoveries.hint("creation"), "the journal shows the same clue it reads aloud")
	card.free()
	await suite.frames()
	for scene: StoryScene in places.get_children() + [shrub]:
		var id := scene.story
		var key := "chapel.%s.visits" % id
		var visit := WorldState.increment(key)
		var current := world.get_node("MustardShrub") if id == "mustard_seed" else places.get_node(id)
		suite.check(current == scene and scene.spot.enabled, id + " stays in place on a second telling")
		var target: Vector3 = scene.spot.global_position
		var from := target + Vector3.BACK * 0.95
		player.teleport(from, 0.0)
		scene._physics_process(0.016)
		suite.check(not scene.greeting, id + " does not greet the child on story visits alone")
		Interaction.update_focus(from, Vector3.FORWARD)
		suite.check(Interaction.focused == scene.spot, id + " can be approached on foot")
		Settings.set_value("reduced_motion", false)
		Interaction.interact(scene.spot)
		suite.check(GameState.mode() == GameState.Mode.REFLECTION and not player.model.visible and not world.rig._focus.is_empty(), id + " opens its close-up")
		await suite.frames()
		suite.check(not WorldState.has_fact(scene.memory_key()), id + " waits for an action before making a memory")
		var expected := writes.size() + (0 if id == "zacchaeus" else 1)
		_button_and_pause(suite, scene)
		suite.eq(writes.size(), expected, id + " saves the first meaningful action immediately")
		if scene._back:
			scene._back.pressed.emit()
		suite.check(GameState.is_exploring() and player.model.visible and world.rig._focus.is_empty(), id + " gives control back")
		await suite.frames(1)
		# A second visit starts in Less motion. Taps still change the scene.
		Interaction.interact(scene.spot)
		world.rig.snap()
		await suite.frames()
		_tap_and_cancel(suite, scene)
		suite.check(GameState.is_exploring() and player.model.visible and world.rig._focus.is_empty(), id + " can also be left with Cancel")
		suite.eq(WorldState.get_fact(key), visit, id + " play never counts as a story visit")
		await suite.frames(1)
		if id != "zacchaeus":
			_walk_back(suite, scene)
		suite.eq(writes.size(), expected, id + " doesn't write again for more taps or a walk past")
	Settings.set_value("reduced_motion", false)
	_pet_and_gather(suite, places.get_node("lost_sheep"), places.get_node("zacchaeus"), writes)
	_bell_visit(suite, places.get_node("good_shepherd"), places.get_node("lost_sheep"))
	_donkey_walk(suite, places.get_node("good_samaritan"))
	for id: String in ["lost_sheep", "zacchaeus", "good_shepherd", "good_samaritan"]:
		var clue := JournalPanel._story_clue({"kind": "work", "ref": id})
		suite.check(not clue.is_empty() and clue != clues.find_key(id), id + " updates the clue on the original postcard")
	suite.eq(Journal.to_save(), memories, "playing doesn't add work to the journal")
	SaveService.saved.disconnect(record_save)
	SaveService.delete_save()
	SaveService.path = original_path
	_restore_bird(suite, world)
	for key: String in original_facts:
		if original_facts[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, original_facts[key])
	Settings.set_value("reduced_motion", still)
	player.teleport(origin, facing)
	await suite.frames()


## Only advance this scene. In Less motion the geometry can change only
## because the child returns, never because an idle animation advanced.
static func _walk_back(suite: Node, scene: StoryScene) -> void:
	var id := scene.story
	var player := scene.world.player
	scene._physics_process(0.016)
	suite.check(WorldState.get_fact(scene.memory_key(), false) and not scene.greeting, id + " waits for the child to walk away")
	player.teleport(scene.to_global(Vector3.BACK * 8.0), 0)
	scene._physics_process(0.016)
	var resting := _pose(scene)
	player.teleport(scene.to_global(Vector3.BACK * 3.0), 0)
	GameState.push_mode(GameState.Mode.MENU)
	scene._physics_process(0.016)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(not scene.greeting, id + " waits while the game is paused")
	scene._physics_process(0.016)
	suite.check(scene.greeting and not scene.is_processing() and _pose(scene) != resting, id + " has a visible welcome even in Less motion")
	player.teleport(scene.to_global(Vector3.BACK * 8.0), 0)
	scene._physics_process(0.016)
	suite.check(not scene.greeting, id + " is ready for another walk")


static func _pet_and_gather(suite: Node, lamb: FieldScene, tree: FigTree, writes: Array) -> void:
	var rig := lamb.world.rig
	var player := lamb.world.player
	var child := lamb.to_global(Vector3.BACK * 3.0)
	player.teleport(child, 0)
	var resting := lamb._other.global_position
	for i in 32:
		lamb._physics_process(0.05)
		lamb._process(0.05)
	suite.check(lamb.greeting and lamb._other.global_position.distance_to(child) < resting.distance_to(child) - 0.5, "the same lamb runs towards the child")
	suite.check(lamb.spot.global_position.distance_to(lamb._other.global_position) < 0.5, "the petting target travels with the lamb")
	Interaction.update_focus(child, Vector3.FORWARD)
	suite.check(Interaction.focused == lamb.spot, "the child can pet the lamb where it greets them")
	Interaction.interact(lamb.spot)
	rig.snap()
	lamb._process(2.25)
	var wool := rig.camera.unproject_position(lamb.to_global(lamb._targets()[0]))
	lamb._tap(wool)
	lamb._process(0.65)
	suite.check(lamb._eyes.scale.y < 0.3 and lamb._hearts[0].visible, "the lamb closes its eyes and sends up a heart")
	lamb._drag(wool + Vector2(50, 0))
	suite.eq(lamb.play_count, 2, "a stroke across the wool earns a second nuzzle")
	lamb._leave()
	suite.check(not lamb._hearts[0].visible and lamb._eyes.scale.y == 1.0, "the lamb settles after a visit")

	player.teleport(tree.to_global(Vector3.BACK), 0)
	tree._watch()
	rig.snap()
	tree._tap(rig.camera.unproject_position(tree.to_global(tree._targets()[0])))
	tree._process(1.0)
	suite.check(tree._falling == 0 and tree._figs[0].position.y < FigTree.STEMS[0].y, "the chosen fig falls")
	tree._drag(rig.camera.unproject_position(tree.to_global(Vector3(FigTree.STEMS[0].x, 0.23, FigTree.BASKET_Z))))
	tree._process(1.2)
	suite.check(tree._caught == [0] and not tree._tip.visible, "sliding the basket underneath catches the fig")
	tree._tap(rig.camera.unproject_position(tree.to_global(Vector3(0.85, 0.23, FigTree.BASKET_Z))))
	tree._primary.pressed.emit()
	tree._process(3.6)
	tree._process(18.0)
	suite.check(tree._grounded and tree._falling == 1, "a missed fig waits on the grass")
	tree._tap(rig.camera.unproject_position(tree.to_global(tree._figs[1].position)))
	suite.check(tree._caught == [0, 1] and not tree._grounded, "a tap retrieves it without losing the first fig")
	for i in 3:
		tree._primary.pressed.emit()
		tree._process(0.8)
		tree._primary.pressed.emit()
	suite.check(tree._caught.size() == 5 and tree._gift.visible, "the action button alone can fill the basket")
	suite.check(not WorldState.has_fact(tree.memory_key()) and not tree.world.has_node("GardenBluebird"), "filling the basket alone doesn't invite the bluebird")
	var before := writes.size()
	tree._primary.pressed.emit()
	suite.check(writes.size() == before + 1 and WorldState.get_fact(tree.memory_key(), false), "sharing the basket saves the invitation")
	tree._process(1.36)
	suite.check(tree._guest.visible and tree._dish.visible and tree._targets().size() == 5, "a bird shares the fruit and the tree fills again")
	Settings.set_value("reduced_motion", true)
	tree._primary.pressed.emit()
	suite.check(tree._caught.size() == 1 and tree._falling < 0 and not tree._guest.visible, "Less motion gathers fruit in a single press")
	tree._leave()
	suite.check(tree._tip == null and tree._caught.is_empty(), "leaving puts the fruit back on the tree")
	var bird := tree.world.get_node_or_null("GardenBluebird") as GardenBluebird
	suite.check(bird != null, "the bluebird visits the garden after the child leaves the fig tree")
	tree._watch()
	for i in 6:
		tree._primary.pressed.emit()
	tree._leave()
	suite.check(tree.world.get_node_or_null("GardenBluebird") == bird and writes.size() == before + 1, "sharing again keeps one visitor and one save")
	if bird:
		_garden_visit(suite, bird)


static func _bell_visit(suite: Node, bell: FieldScene, lamb: FieldScene) -> void:
	var home := lamb._other.global_position
	bell.world.player.teleport(bell.to_global(Vector3.BACK), 0)
	bell._watch()
	bell.world.rig.snap()
	WorldState.clear_fact(lamb.memory_key())
	bell._primary.pressed.emit()
	suite.check(not bell._visitor, "the bell waits for the child to befriend the lamb")
	WorldState.set_fact(lamb.memory_key(), true)
	bell._primary.pressed.emit()
	bell._process(0.75)
	var halfway := lamb._other.global_position
	bell._primary.pressed.emit()
	suite.check(bell._visitor == lamb and halfway.distance_to(bell.global_position) < 3 and lamb._other.global_position == halfway, "ringing again lets the same lamb finish its run")
	bell._process(1.4)
	suite.check(lamb._other.global_position.distance_to(bell.global_position) < 1.1 and lamb._hearts[0].visible, "the lamb greets the child by the crook")
	bell._process(2.5)
	bell._tap(bell.world.rig.camera.unproject_position(lamb._head.global_position))
	bell._process(0.33)
	suite.check(lamb._hearts[0].visible and lamb._eyes.scale.y < 0.3, "the visiting lamb responds to a touch")
	Settings.set_value("reduced_motion", true)
	suite.check(not bell.is_processing() and lamb._other.global_position.distance_to(bell.global_position) < 1.1, "Less motion keeps the visitor beside the bell")
	bell._leave()
	suite.check(lamb._other.global_position.is_equal_approx(home) and not lamb._hearts[0].visible, "Back returns the visitor to its flowers")
	Settings.set_value("reduced_motion", false)


static func _donkey_walk(suite: Node, donkey: MarketScene) -> void:
	var player := donkey.world.player
	var today := Days.current_day
	var previous = WorldState.get_fact("kindness.cutting_day")
	WorldState.set_fact("kindness.cutting_day", today)
	# Advance just this visitor's morning without changing the day's letters.
	donkey._show_cutting(today + 1)
	player.teleport(donkey.to_global(MarketScene.TO_WELL * 3), 0)
	donkey._physics_process(0.05)
	donkey._process(0.5)
	suite.check(donkey.greeting and donkey._walker.position.is_zero_approx() and not donkey._sprig.visible, "the fed donkey waits for the child to come close")
	donkey._show_cutting(today + 2)
	for i in 26:
		player.teleport(donkey.to_global(MarketScene.TO_WELL * (1.7 + 0.12 * i)), 0)
		donkey._physics_process(0.05)
		donkey._process(0.05)
	var steps := donkey._walker.position.dot(MarketScene.TO_WELL)
	suite.check(steps > 1.4 and steps < 2.5 and donkey._sprig.visible, "after two mornings the donkey carries the cutting a few steps towards the well")
	suite.check(donkey.spot.position.distance_to(donkey._walker.position) < 0.1, "the carrot prompt travels with the donkey")
	donkey._watch()
	suite.check(donkey._walker.position.is_zero_approx() and donkey.spot.position.is_zero_approx(), "opening the close-up returns the donkey and its target to the stall")
	donkey._leave()
	if previous == null:
		WorldState.clear_fact("kindness.cutting_day")
	else:
		WorldState.set_fact("kindness.cutting_day", previous)
	donkey._show_cutting(today)


static func _garden_visit(suite: Node, guest: GardenBluebird) -> void:
	var beds := Vector3(SeedGarden.PATCH.x, 0, SeedGarden.PATCH.y)
	var perch := guest.bird.global_position
	suite.check(guest.bird.is_visible_in_tree() and perch.distance_to(beds) < 3.0 and not guest.is_processing(), "Less motion leaves the visitor perched beside the child's beds")
	Settings.set_value("reduced_motion", false)
	guest._process(2.0)
	var lookout := guest.bird.global_position
	guest.world.player.teleport(beds + Vector3.LEFT * 3, 0)
	GameState.push_mode(GameState.Mode.MENU)
	guest._process(0.75)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.eq(guest.bird.global_position, lookout, "the bluebird waits during a pause")
	guest._process(0.75)
	suite.check(guest.bird.global_position.y > lookout.y + 0.3, "the bluebird flies above the fence when the child returns")
	guest._process(1.0)
	suite.check(lookout.distance_to(perch) > 1.0 and guest.bird.global_position.is_equal_approx(perch), "the bluebird lands beside the figs")


## Facts can arrive in either order when loading the child's garden.
static func _restore_bird(suite: Node, world: World) -> void:
	var visits := "chapel.zacchaeus.visits"
	var shared := "village.zacchaeus.shared"
	WorldState.clear_fact(shared)
	suite.check(not world.has_node("GardenBluebird"), "an old garden with just the story has no visitor")
	WorldState.set_fact(shared, true)
	suite.check(world.has_node("GardenBluebird"), "a saved invitation works after the story")
	WorldState.clear_fact(visits)
	suite.check(not world.has_node("GardenBluebird"), "the invitation alone does not unlock the story")
	WorldState.set_fact(visits, 1)
	suite.check(world.has_node("GardenBluebird"), "a saved invitation also works before the story")


static func _button_and_pause(suite: Node, scene: StoryScene) -> void:
	var id := scene.story
	var button := scene._primary
	suite.check(button and button.has_focus() and not button.disabled and SpokenButton.words(button) == scene._view.action, id + " starts on a spoken action")
	if not button:
		return
	button.pressed.emit()
	suite.check(scene.play_count == 1 and GameState.mode() == GameState.Mode.REFLECTION, id + " plays once and leaves the close-up open")
	suite.check(scene._sound and scene._sound.stream != null, id + " answers the child with sound")
	scene._process(0.35)
	var elapsed := scene.play_age
	GameState.push_mode(GameState.Mode.MENU)
	scene._process(1.1)
	button.pressed.emit()
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(elapsed > 0 and scene.play_age == elapsed and scene.play_count == 1, id + " waits for the menu to close")
	Settings.set_value("reduced_motion", true)
	suite.check(scene._time == 0 and not scene.is_processing(), id + " settles immediately with Less motion")


static func _tap_and_cancel(suite: Node, scene: StoryScene) -> void:
	var id := scene.story
	var targets := scene._targets()
	suite.check(scene.play_count == 0 and not targets.is_empty(), id + " starts fresh with a touch target")
	if not targets.is_empty():
		# Aim at the hanging brass bell independently of the calculated hit area.
		var center := Vector3(0.19, 1.16, 0) if id == "good_shepherd" else targets[0]
		var point := scene.world.rig.camera.unproject_position(scene.to_global(center))
		var before := _pose(scene)
		suite.check(scene.get_viewport().get_visible_rect().has_point(point) and scene._tap(point), id + " responds on the object itself")
		suite.check(scene.play_count == 1 and not scene.is_processing() and before != _pose(scene), id + " has visible feedback even with Less motion")
		if id == "mustard_seed":
			# Exercise actual pointer routing and distinguish the two singers.
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.position = scene.world.rig.camera.unproject_position(scene.to_global(targets.back()))
			tap.pressed = true
			scene.get_viewport().push_input(tap, true)
			tap.pressed = false
			scene.get_viewport().push_input(tap, true)
			suite.check(scene.play_count == 2 and scene.played == 1, "the other bird answers its own tap exactly once")
	var count := scene.play_count
	_press(scene, "interact")
	suite.check(scene.play_count == count + 1 and GameState.mode() == GameState.Mode.REFLECTION, id + " plays again from the keyboard")
	_press(scene, "ui_cancel")


static func _press(scene: StoryScene, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	scene.get_viewport().push_input(event, true)
	event.pressed = false
	scene.get_viewport().push_input(event, true)


## Compare the geometry the child sees, independent of which moving part
## a story uses. In Less motion no idle animation can change it between taps.
static func _pose(scene: StoryScene) -> Array:
	var pose := []
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree():
			pose.append(mesh.global_transform)
	return pose
