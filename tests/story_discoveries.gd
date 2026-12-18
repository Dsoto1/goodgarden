extends RefCounted
## Use real visit effects, the saved world and the same interaction as a
## child. Looking closely leaves no new task, diary entry or completion mark.

const Discoveries := preload("res://scripts/world/story_discoveries.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var places := world.get_node("StoryDiscoveries")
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
		if id != "mustard_seed":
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
	for scene in places.get_children():
		var id: String = scene.story
		WorldState.increment("chapel.%s.visits" % id)
		suite.check(places.get_node(id) == scene and scene.spot.enabled, id + " stays in place on a second telling")
		var target: Vector3 = scene.spot.global_position
		var from := target + Vector3.BACK * 0.95
		player.teleport(from, 0.0)
		Interaction.update_focus(from, Vector3.FORWARD)
		suite.check(Interaction.focused == scene.spot, id + " can be approached on foot")
		Settings.set_value("reduced_motion", false)
		Interaction.interact(scene.spot)
		suite.check(GameState.mode() == GameState.Mode.REFLECTION and not player.model.visible and not world.rig._focus.is_empty(), id + " opens its close-up")
		if scene.ECHO.has(id):
			suite.check(scene._sound and scene._sound.stream != null, id + " recalls its sound from the story")
		scene._process(1.1)
		Settings.set_value("reduced_motion", true)
		suite.check(scene._time == 0 and not scene.is_processing(), id + " settles immediately with Less motion")
		if scene._back:
			scene._back.pressed.emit()
		suite.check(GameState.is_exploring() and player.model.visible and world.rig._focus.is_empty(), id + " gives control back")
		await suite.frames(1)
	suite.eq(Journal.to_save(), memories, "watching doesn't add work to the journal")
	for key: String in visits:
		if visits[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, visits[key])
	Settings.set_value("reduced_motion", still)
	player.teleport(origin, facing)
	await suite.frames()
