extends RefCounted
## Run immediately after the child gives the pedlar a bunch of flowers.
static func run(suite: Node, friend: Interactable) -> void:
	var reaction := friend.get_node_or_null("NeighbourReaction")
	suite.check(reaction != null and reaction.is_processing(), "the recipient answers the child")
	if not reaction:
		return
	var model := (friend.get_parent() as Wanderer).model as CharacterModel
	suite.check(model.find_child("GiftFlowers", true, false) != null, "the pedlar wears the gift")
	reaction._process(0.5)
	if not Settings.get_value("reduced_motion"):
		suite.check(model._talk > 0 and model._gesture > 0, "the pedlar speaks and gestures in thanks")
	reaction._process(10.0)
	suite.check(model._talk == 0 and model._gesture == 0 and not reaction.is_processing(), "the pedlar relaxes after speaking")
	Gifts.give(friend)
	suite.check(not reaction.is_processing(), "an empty hand cannot give the same bunch twice")
	# Round-trip just this fact so the rest of the running world stays intact.
	var gifts: Dictionary = JSON.parse_string(JSON.stringify(WorldState.to_save()[Gifts.GIVEN]))
	WorldState.clear_fact(Gifts.GIVEN)
	suite.check(Gifts.received(friend.gift_name) == 1, "a journal-only save still restores one flower")
	model.hold_gift(0)
	WorldState.set_fact(Gifts.GIVEN, gifts)
	reaction._on_day(Days.current_day)
	suite.check(Gifts.received(friend.gift_name) == Gifts.MAX and model.find_child("GiftFlowers", true, false) != null, "the pedlar wears all five flowers after reloading")
