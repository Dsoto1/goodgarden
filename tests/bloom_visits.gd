extends RefCounted
## Exercise a real patch and the child's actual bouquet, with no waiting for
## the frame rate or giving the test garden a new journal entry.

static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var patch := world.get_node("SeedGarden") as SeedGarden
	var visitor := patch._visits
	var position := world.player.position
	var mood := world.mood
	var day := Days.current_day
	var still: bool = Settings.get_value("reduced_motion")
	var previous := WorldState.to_save()
	world.mood = "outdoor"
	world.player.position = Vector3(SeedGarden.PATCH.x, 0, SeedGarden.PATCH.y)
	Days.current_day = 4
	Settings.set_value("reduced_motion", true)
	WorldState.set_fact("garden.plot0.kind", "sunflower")
	WorldState.set_fact("garden.plot0.waters", 3)
	WorldState.set_fact("garden.plot0.watered_day", 4)
	WorldState.set_fact("garden.plot1.kind", "pumpkin")
	WorldState.set_fact("garden.plot1.waters", 3)
	patch.sync()
	suite.check(visitor.perches.is_empty() and not visitor.is_processing(), "the butterfly waits for an open flower, not a pumpkin or young stem")
	Days.current_day = 5
	patch.sync()
	suite.check(visitor.landed and visitor.visible and not visitor.is_processing(), "less motion puts the butterfly at rest on the new bloom")
	suite.check(visitor.butterfly.position.y > 1.5 and visitor.butterfly.position == visitor.perches[0], "the visitor rests on the sunflower head")
	var petals := patch.get_node("Plot0/Plant/Batched")
	WorldState.set_fact("garden.plot1.kind", "poppy")
	patch.sync()
	suite.check(visitor.perches.size() == 2 and patch.get_node("Plot0/Plant/Batched") == petals, "a second flower opens without rebuilding the first")
	Settings.set_value("reduced_motion", false)
	visitor._process(1.1)
	suite.check(not visitor.landed and visitor.butterfly.position.y > visitor.perches[0].y, "the butterfly circles down to a flower")
	visitor._process(1.4)
	suite.check(visitor.landed and visitor.butterfly.position == visitor.perches[0], "the butterfly settles instead of hovering")
	visitor._process(4.2)
	visitor._process(2.3)
	suite.check(visitor.landed and visitor.butterfly.position == visitor.perches[1], "the butterfly visits the poppies next")
	# The pinwheel's breeze, by the real way it comes.
	var breeze := patch.yard.pinwheel.breeze as Signal
	breeze.emit()
	visitor._process(1.1)
	suite.check(not visitor.landed and visitor.butterfly.position.y > visitor.perches[1].y, "the breeze lifts the butterfly from the poppies")
	var midway := visitor._time
	breeze.emit()
	suite.check(visitor._time == midway and not visitor.landed, "another breeze leaves it to fly on")
	# Its flower is picked while it is still on the way.
	WorldState.set_fact("garden.plot0.kind", "")
	patch.sync()
	visitor._process(2.3)
	suite.check(visitor.landed and visitor.perches.size() == 1 and visitor.butterfly.position == visitor.perches[0], "a flower picked in mid-flight sends it to one that is still there")
	breeze.emit()
	visitor._process(1.1)
	var above := visitor.butterfly.position.y - visitor.perches[0].y
	visitor._process(1.2)
	suite.check(above > .4 and visitor.landed and visitor.butterfly.position == visitor.perches[0], "over a single flower it goes up and comes down again")
	WorldState.set_fact("garden.plot0.kind", "sunflower")
	patch.sync()
	visitor._process(2.3)
	visitor._process(4.2)
	visitor._process(2.3)
	Gifts.pick(suite.get_tree())
	visitor.follow_bunch()
	WorldState.set_fact("garden.plot1.kind", "")
	patch.sync()
	visitor._process(2.3)
	suite.check(visitor.landed and visitor.butterfly.global_position.distance_to(world.player.model.hand_position()) < 0.38, "a picked flower brings the visitor to the child's hand")
	breeze.emit()
	suite.check(visitor._destination == visitor.Destination.BOUQUET and visitor.landed, "the breeze leaves it on the child's bouquet")
	world.player.model.hold_flowers(0)
	visitor._process(2.3)
	suite.check(visitor.butterfly.position == visitor.perches.front(), "giving away the bouquet frees the butterfly")
	world.evening = 1.0
	visitor._nearby()
	suite.check(not visitor.visible and not visitor.is_processing(), "the butterfly settles out of sight by dusk")
	world.evening = 0.0
	for date in [7, 110]:
		Days.current_day = date
		visitor._refresh()
		breeze.emit()
		suite.check(not visitor.visible and not visitor.is_processing() and visitor._check.is_stopped(), "rain or snow gives the visitor a day off")
	Days.current_day = day
	world.player.position = Vector3(25, 0, 25)
	visitor._refresh()
	suite.check(not visitor.visible and not visitor.is_processing(), "faraway flowers do no frame work")
	world.player.position = position
	world.mood = mood
	Settings.set_value("reduced_motion", still)
	WorldState.from_save(previous)
	world.player.model.hold_flowers(Gifts.count())
	patch.sync()
	await suite.frames()
