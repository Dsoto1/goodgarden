extends RefCounted
## Use real visit effects, the saved world and the same interaction as a
## child. Looking closely leaves no new task, diary entry or completion mark.

const Discoveries := preload("res://scripts/world/story_discoveries.gd")
const StoryScene := preload("res://scripts/world/story_discovery.gd")
const FieldScene := preload("res://scripts/world/discoveries/fields.gd")
const FigTree := preload("res://scripts/world/discoveries/fig_tree.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var places := world.get_node("StoryDiscoveries")
	var shrub := world.get_node("MustardShrub")
	var visits := {}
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
		visits[key] = WorldState.get_fact(key)
		WorldState.clear_fact(key)
		if id == "mustard_seed":
			suite.check(not shrub.visible and (not shrub.spot or not shrub.spot.enabled), "the birds wait for their story")
		else:
			suite.check(not places.has_node(id), id + " waits for its own story")
		WorldState.apply_effects(Content.get_activity(id).world_effects, {"day": Days.current_day})
		var clue := JournalPanel._story_clue({"kind": "work", "ref": id})
		suite.check(not clue.is_empty() and not clues.has(clue), id + " has a distinct journal clue")
		clues[clue] = true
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
		Interaction.update_focus(from, Vector3.FORWARD)
		suite.check(Interaction.focused == scene.spot, id + " can be approached on foot")
		Settings.set_value("reduced_motion", false)
		Interaction.interact(scene.spot)
		suite.check(GameState.mode() == GameState.Mode.REFLECTION and not player.model.visible and not world.rig._focus.is_empty(), id + " opens its close-up")
		await suite.frames()
		_button_and_pause(suite, scene)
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
	Settings.set_value("reduced_motion", false)
	_pet_and_gather(suite, places.get_node("lost_sheep"), places.get_node("zacchaeus"))
	suite.eq(Journal.to_save(), memories, "playing doesn't add work to the journal")
	for key: String in visits:
		if visits[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, visits[key])
	Settings.set_value("reduced_motion", still)
	player.teleport(origin, facing)
	await suite.frames()


static func _pet_and_gather(suite: Node, lamb: FieldScene, tree: FigTree) -> void:
	var rig := lamb.world.rig
	lamb._watch()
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
	tree._primary.pressed.emit()
	tree._process(1.36)
	suite.check(tree._guest.visible and tree._dish.visible and tree._targets().size() == 5, "a bird shares the fruit and the tree fills again")
	Settings.set_value("reduced_motion", true)
	tree._primary.pressed.emit()
	suite.check(tree._caught.size() == 1 and tree._falling < 0 and not tree._guest.visible, "Less motion gathers fruit in a single press")
	tree._leave()
	suite.check(tree._tip == null and tree._caught.is_empty(), "leaving puts the fruit back on the tree")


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
