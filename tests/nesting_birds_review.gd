extends RefCounted
## Exercise the bridge encounter without advancing the rest of the village.

const Nest := preload("res://scripts/world/nesting_birds.gd")


static func run(suite: Node, main: Main) -> void:
	var nest := main.world.get_node_or_null("NestingBirds") as Nest
	if not nest:
		suite.check(false, "the bluebirds live by the village bridge")
		return
	var player := main.world.player
	var origin := player.global_position
	var facing := player.rotation.y
	var today := Days.current_day
	var memories := Journal.to_save()
	var pending := Invitations.pending_id
	var still: bool = Settings.get_value("reduced_motion")
	player.teleport(nest.global_position + Vector3(-1.2, 0, 0.4), -PI / 2)
	await suite.frames(4)
	suite.check(Interaction.focused == nest.watch, "the birds are within reach from the bridge")
	Settings.set_value("reduced_motion", false)
	Interaction.interact(nest.watch)
	await suite.frames()
	suite.check(GameState.mode() == GameState.Mode.REFLECTION and not player.model.visible, "a quiet close-up of the bluebirds")
	(nest.view.get_child(1) as Button).pressed.emit()
	suite.check(nest._carrying and nest.sprig.visible and Journal.has_entry("found", Nest.OFFER), "the gift is saved even before the bird picks it up")
	Settings.set_value("reduced_motion", true)
	suite.check(not nest._carrying and nest.sprig.visible and nest.robin.position == Nest.LIP, "Less motion settles the twig into the nest")
	nest.view._close()
	await suite.frames()
	suite.check(GameState.is_exploring() and player.model.visible and main.world.rig._focus.is_empty(), "Back restores the child and camera")
	Days.current_day = today + 6
	nest._morning(Days.current_day)
	Interaction.interact(nest.watch)
	suite.check(nest.view.get_child_count() == 1 and nest.eggs.visible and not nest.chicks.visible, "the eggs wait for the child, even after a long absence")
	nest.view._close()
	await suite.frames()
	Days.current_day += 1
	nest._morning(Days.current_day)
	Interaction.interact(nest.watch)
	suite.check(nest.chicks.visible and nest.sprig.visible and not nest.eggs.visible, "the twig stays woven into the nest when the chicks hatch")
	suite.check(Journal.has_entry("found", Nest.EGGS) and Journal.has_entry("found", Nest.YOUNG) and Invitations.pending_id == pending, "both discoveries are remembered without changing the letter")
	nest.view._close()
	await suite.frames()
	Days.current_day = today
	Journal.from_save(memories)
	nest._morning(today)
	Settings.set_value("reduced_motion", still)
	player.teleport(origin, facing)
	SaveService.autosave()
