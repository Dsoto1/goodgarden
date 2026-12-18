extends RefCounted
## Follow the gift from the fig tree to the child's garden, then to two
## neighbours. Use a separate save for the real buttons and conversation.

const VISITS := "chapel.zacchaeus.visits"
const SHARED := "village.zacchaeus.shared"
const FIGS := "kindness.figs_day"
const BLOOM := "kindness.bloom_day"
const CUTTING := "kindness.cutting_day"


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var path := SaveService.path
	var facts := WorldState.to_save()
	var today := Days.current_day
	var pending := Invitations.pending_id
	var journal := Journal.to_save()
	var origin := world.player.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	SaveService.path = path + ".blue_flowers"
	Settings.set_value("reduced_motion", true)
	WorldState.clear_fact(SHARED)
	for key: String in facts:
		if key.begins_with("kindness.") or key.ends_with(".blue_bloom"):
			WorldState.clear_fact(key)
	# A child with four planted beds still has room for the bird's seed.
	for i in 4:
		WorldState.set_fact("garden.plot%d.kind" % i, "bean")
		WorldState.set_fact("garden.plot%d.waters" % i, i)
	Days.start_day(1)
	WorldState.set_fact(VISITS, 1)
	var tree := world.get_node("StoryDiscoveries/zacchaeus")
	Interaction.interact(tree.spot)
	for i in 5:
		tree._primary.pressed.emit()
	suite.check(not world.has_node("BlueFlowers") and not WorldState.has_fact(FIGS), "gathering figs alone leaves the garden unchanged")
	tree._primary.pressed.emit()
	tree._leave()
	var blue := world.get_node_or_null("BlueFlowers")
	suite.check(blue and WorldState.get_fact(FIGS) == 1, "sharing the figs remembers the day")
	if blue:
		_grow(suite, world, blue)
		_older_garden(suite, world)
	for i in 4:
		suite.check(WorldState.get_fact("garden.plot%d.kind" % i) == "bean" and WorldState.get_fact("garden.plot%d.waters" % i) == i, "bed %d keeps its crop and water" % i)
	for key: String in WorldState.to_save():
		if not facts.has(key):
			WorldState.clear_fact(key)
	for key: String in facts:
		WorldState.set_fact(key, facts[key])
	Journal.from_save(journal)
	Days.start_day(today)
	Invitations.pending_id = pending
	Settings.set_value("reduced_motion", still)
	world.player.teleport(origin.origin, origin.basis.get_euler().y)
	SaveService.delete_save()
	SaveService.path = path
	await suite.frames()


static func _grow(suite: Node, world: World, blue: Node) -> void:
	suite.check(blue.stage() == -1 and not blue.patch, "the bluebird waits until morning")
	Days.end_day()
	suite.check(blue.stage() == 0 and blue.patch and blue.patch.is_available(), "a seed waits in its own pot the next morning")
	suite.check(blue.patch.is_in_group(HappeningHints.GROUP), "the bluebird's pot gets a hint on its first morning")
	var letter := Invitations.pending_id
	Interaction.interact(blue.patch)
	blue.note._later.pressed.emit()
	suite.check(GameState.is_exploring() and not WorldState.has_fact(BLOOM), "Later leaves the seed safe")
	Interaction.interact(blue.patch)
	blue.note._action.pressed.emit()
	suite.check(blue.stage() == 1 and WorldState.get_fact(BLOOM) == 4, "the planted seed can grow on its own")
	blue.note._action.pressed.emit()
	suite.check(blue.stage() == 2 and WorldState.get_fact(BLOOM) == 3, "a drink brings the sprout a morning early")
	blue.note._close()
	suite.check(Invitations.pending_id == letter and world.player.model.visible and world.rig._focus.is_empty(), "tending the pot returns control and keeps today's letter")
	Days.end_day()
	suite.check(blue.stage() == 3 and not blue.cottage, "the first flowers belong to the child")
	Dialogue.start("miriam")
	suite.eq(Dialogue.current_line().choices.size(), 2, "Miriam asks permission to take a cutting")
	Dialogue.choose(1)
	Dialogue.end()
	suite.check(not WorldState.has_fact(CUTTING), "the child may keep the flowers")
	Dialogue.start("miriam")
	suite.check(Dialogue.current_line().text != TranslationServer.translate(Content.get_dialogue("miriam").nodes.blue_flower.text), "Miriam respects Later for the rest of the day")
	Dialogue.end()
	Days.end_day()
	Dialogue.start("miriam")
	Dialogue.choose(0)
	Dialogue.end()
	suite.check(WorldState.get_fact(CUTTING) == 4 and blue.stage() == 3, "a later yes shares just a cutting")
	suite.check(is_instance_valid(blue._pin) and blue._pin.is_inside_tree(), "Miriam wears the cutting on the day it is shared")
	var guest := world.get_node("GardenBluebird")
	Days.end_day()
	suite.check(blue.cottage and not blue.bakery and not guest.family.visible, "the cutting takes root by Miriam's door first")
	Days.end_day()
	suite.check(guest.family.visible and guest.chicks.size() == 2 and not blue.bakery, "two little bluebirds visit when Miriam's pot flowers")
	Days.start_day(19)
	suite.check(blue.cottage and blue.bakery and guest.chicks.size() == 2, "both neighbours keep their flowers through missed mornings")
	suite.check(blue.bakery.has_node("BlueFlowers/Bumblebee") and not blue.bakery.is_in_group(HappeningHints.GROUP) and not blue.cottage.is_in_group(HappeningHints.GROUP) and not blue.patch.is_in_group(HappeningHints.GROUP), "the bee stays after the three hints have faded")
	for pot: Interactable in [blue.patch, blue.cottage, blue.bakery]:
		var approach := Vector3.BACK.rotated(Vector3.UP, pot.get_node("BlueFlowers").rotation.y)
		Interaction.update_focus(pot.global_position + approach, -approach)
		suite.check(Interaction.focused == pot, "the child can reach the pot at %s without selecting a nearby door or bed" % pot.position)
	Interaction.clear_focus()
	for who in ["miriam", "tobias"]:
		Dialogue.start(who)
		var key: String = "npc.%s.blue_bloom" % who
		var greeting: String = Dialogue.current_line().text
		suite.check(WorldState.get_fact(key, false), who + " remembers the gift")
		Dialogue.end()
		Dialogue.start(who)
		suite.check(Dialogue.current_line().text != greeting, who + " returns to ordinary conversation")
		Dialogue.end()
	Interaction.interact(blue.patch)
	suite.check(not blue.note._later.visible and WorldState.get_fact(CUTTING) == 4, "the same pot never asks for another cutting")
	blue.note._close()


static func _older_garden(suite: Node, world: World) -> void:
	WorldState.clear_fact(SHARED)
	for key in [FIGS, BLOOM, CUTTING]:
		WorldState.clear_fact(key)
	suite.check(not world.has_node("BlueFlowers"), "clearing a garden removes the pots")
	Days.start_day(8)
	WorldState.set_fact(SHARED, true)
	var blue := world.get_node("BlueFlowers")
	suite.check(blue.stage() == 0 and blue.patch, "an older garden that shared figs already has a seed")
	Interaction.interact(blue.patch)
	blue.note._action.pressed.emit()
	blue.note._later.pressed.emit()
	Days.end_day()
	suite.eq(blue.stage(), 2, "a sprout grows even without watering")
	Days.end_day()
	WorldState.clear_fact("orchard.planted")
	Dialogue.start("miriam")
	suite.eq(Dialogue.current_line().text, TranslationServer.translate(Content.get_dialogue("miriam").nodes.orchard_offer.text), "scheduled orchard work still comes first")
	Dialogue.end()
	Interaction.interact(blue.patch)
	blue.note._action.pressed.emit()
	suite.check(blue.stage() == 3 and WorldState.get_fact(CUTTING) == 10, "the note also lets a child share the flowers")
	var stored = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.check(stored is Dictionary and stored.world.get(CUTTING) == 10, "the cutting is saved before leaving the flower pot")
	blue.note._close()
	WorldState.from_save(stored.world)
	var restored := world.get_node("BlueFlowers")
	suite.check(restored != blue and restored.stage() == 3 and restored._pin and not restored.cottage, "reopening on the day of the gift restores the flower on Miriam's apron")
	Days.start_day(13)
	suite.check(restored.cottage and restored.bakery and world.get_node("GardenBluebird").chicks.size() == 2, "the saved cutting reaches both neighbours and brings one bird family")
