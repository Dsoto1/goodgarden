extends RefCounted
## Step just these neighbours' clocks. A whole walk to the garden and
## back takes a few seconds to test even without a renderer.

const Bread := preload("res://scripts/world/bread_delivery.gd")
const Market := preload("res://scripts/world/market_hellos.gd")
const Playmates := preload("res://scripts/world/playmates.gd")
const STEP := 0.05


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var before := world.player.global_transform
	var mood := world.mood
	var day := Days.current_day
	var letter := Invitations.pending_id
	var still: bool = Settings.get_value("reduced_motion")
	var bunch := Gifts.count()
	var loaf: Variant = WorldState.get_fact(Bread.DELIVERED)
	Interaction.clear_focus()
	world.set_mood("outdoor")
	Settings.set_value("reduced_motion", false)
	WorldState.set_fact(Gifts.FACT, 0)
	WorldState.clear_fact(Bread.DELIVERED)
	_bread(suite, world.get_node("BreadDelivery"))
	_helper(suite, world.get_node("BreadDelivery"))
	_market(suite, world.get_node("MarketHellos"))
	_catch(suite, world.get_node("Playmates"))
	world.player.teleport(before.origin, before.basis.get_euler().y)
	Settings.set_value("reduced_motion", still)
	world.set_mood(mood)
	WorldState.set_fact(Gifts.FACT, bunch)
	if loaf == null:
		WorldState.clear_fact(Bread.DELIVERED)
	else:
		WorldState.set_fact(Bread.DELIVERED, loaf)
	Days.start_day(day)
	Invitations.pending_id = letter
	await suite.frames()


static func _bread(suite: Node, visit: Bread) -> void:
	var baker := visit.baker
	var miriam := visit.miriam
	var child := baker.world.player
	child.teleport(Vector3(6, 0, 6.9), 0)
	Days.start_day(1)
	var bridge := false
	var paused := false
	var waiting := false
	var shared := false
	var returned := false
	for i in 3000:
		visit._process(STEP)
		baker.step(STEP)
		miriam.step(STEP)
		var p := baker.actor.global_position
		if absf(p.z + 14.0) < 0.1 and absf(p.x - 5.5) < 1.2 and absf(p.y - StoneBridge.DECK_PEAK) < 0.04:
			if visit.phase == Bread.Phase.OUT and not bridge:
				bridge = true
				GameState.push_mode(GameState.Mode.MENU)
				visit._process(0.5)
				GameState.pop_mode(GameState.Mode.MENU)
				paused = baker.actor.global_position == p and baker.visiting
				child._pending_use = baker.talk
				visit._process(STEP)
				waiting = baker.actor.global_position == p and baker.talk.is_available()
				child._pending_use = null
			if visit.phase == Bread.Phase.BACK:
				returned = true
		if visit.phase == Bread.Phase.GIVE:
			var distance := p.distance_to(miriam.actor.global_position)
			shared = baker.visiting and miriam.visiting and absf(distance - 1.08) < 0.04
		if visit.phase == Bread.Phase.DONE:
			break
	suite.check(bridge and returned, "Mr. Tobias walks over the arch in both directions")
	suite.check(paused, "pausing on the bridge keeps Mr. Tobias in place")
	suite.check(waiting, "Mr. Tobias stops for a tap as the child walks to him")
	suite.check(shared, "the two neighbours stand within reach of the same loaf")
	suite.eq(WorldState.get_fact(Bread.DELIVERED), 1, "the gift belongs to this morning")
	suite.check(miriam.model._r_hand.get_node_or_null("WarmLoaf") != null, "the loaf stays in Miss Miriam's basket after the baker leaves")
	suite.check(visit.phase == Bread.Phase.DONE and not baker.visiting and not miriam.visiting, "both neighbours return to their daily routines")
	suite.check(baker.actor.global_position.distance_to(baker.route[baker.station].at) < 0.1 and baker.can_watch() and miriam.can_watch(), "watching work is available again at the bakery and garden")
	suite.check(GameState.is_exploring() and child.global_position == Vector3(6, 0, 6.9) and Invitations.pending_id == "inv_day_001", "watching the delivery leaves the child and letter alone")
	Days.start_day(1)
	suite.check(not visit.is_processing() and miriam.model._r_hand.get_node_or_null("WarmLoaf") != null, "returning the same morning restores the loaf without another delivery")
	Days.start_day(8)
	suite.check(not visit.is_processing() and miriam.model._r_hand.get_node_or_null("WarmLoaf") == null, "a mill errand takes precedence and yesterday's bread is gone")
	Days.start_day(17)
	suite.check(not visit.is_processing(), "Mr. Tobias stays under shelter in the rain")


static func _helper(suite: Node, visit: Bread) -> void:
	# Visit the end of the baker's first batch before and after helping.
	var keep := {}
	for key: String in ["village.bread_day", "activity.bakery_baskets.last_day", "village.loaf_helper_day"]:
		keep[key] = WorldState.get_fact(key)
		WorldState.clear_fact(key)
	Days.start_day(3)
	var baker := visit.baker
	for i in 700:
		baker.step(STEP)
		if baker._arrived and baker.route[baker.station].work == "serve" and baker.elapsed > 1.33:
			break
	visit._process(STEP)
	suite.check(visit.phase == Bread.Phase.WAIT and not baker.visiting, "the baker stays by the baskets until the child's job is done")
	WorldState.set_fact("village.bread_day", 3)
	WorldState.set_fact("activity.bakery_baskets.last_day", 3)
	visit._process(STEP)
	suite.check(visit.phase == Bread.Phase.OUT and baker.visiting, "the extra roll goes out with the next batch")
	for i in 950:
		visit._process(STEP)
		if visit.phase == Bread.Phase.BACK:
			break
	suite.eq(WorldState.get_fact("village.loaf_helper_day"), 3, "Miriam remembers who helped fill her basket")
	Settings.set_value("reduced_motion", true)
	suite.check(not baker.visiting and not visit.miriam.visiting and baker.can_watch() and visit.miriam.can_watch(), "Less motion during the return restores both workplaces")
	suite.check(visit.miriam.model._r_hand.has_node("WarmLoaf"), "turning off motion keeps the roll in her basket")
	Settings.set_value("reduced_motion", false)
	for key: String in keep:
		if keep[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, keep[key])


static func _market(suite: Node, market: Market) -> void:
	Days.start_day(1)
	var child := market.world.player
	child.teleport(market.market.to_global(Vector3(-1, 0, -7)), 0)
	var first := false
	var reply := false
	for i in 300:
		market._process(STEP)
		for shopper: Wanderer in market.market.shoppers:
			shopper.routine.step(STEP)
		if market.pair.size() == 2:
			var a := market.pair[0]
			var b := market.pair[1]
			if a.visiting and b.visiting and a.model._gesture > 0.6 and b.model._gesture == 0.0:
				first = a.model._look_target != null and b.model._look_target != null
			if first and b.model._gesture > 0.6 and a.model._gesture == 0.0:
				reply = true
		elif reply:
			break
	suite.check(first, "shoppers turn to one another as their paths cross")
	suite.check(reply, "one shopper answers the other's greeting")
	suite.check(market.pair.is_empty() and market.market.shoppers.all(func(w: Wanderer) -> bool: return not w.routine.visiting), "both shoppers resume their own errands")


static func _catch(suite: Node, game: Playmates) -> void:
	Days.start_day(1)
	var child := game.world.player
	child.teleport(game.to_global(Vector3(-2.2, 0, 9.2)), 0)
	var apex := 0.0
	for i in 260: # (one throw in between is for the child, who stands there: neighbour_lives.gd)
		game._physics_process(STEP)
		if game.ball.airborne:
			apex = maxf(apex, game.ball.position.y)
	suite.check(game.ball.visible and apex > 1.2 and game.ball.passes >= 3, "Pip, Rosie and Tom toss and catch the ball as the child passes")
	suite.check(not game.leading and game.square._ask.is_available() and game.steps[0].is_available(), "a game of catch leaves the parade and hide-and-seek available")
	var at := game.ball.position
	GameState.push_mode(GameState.Mode.MENU)
	game._physics_process(0.5)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(game.ball.visible and game.ball.position == at, "pausing keeps the ball in place")
	WorldState.set_fact(Gifts.FACT, 1)
	game._physics_process(STEP)
	suite.check(not game.ball.visible and game.square._ask.shown_prompt() == Gifts.PROMPT, "a flower takes priority over catch")
	suite.check(child.get_collision_exceptions().is_empty() and game.square.friends.all(func(w: Wanderer) -> bool: return w.is_processing() and w.model.position.y == 0.0), "all three friends land and can greet the child")
	WorldState.set_fact(Gifts.FACT, 0)
	Settings.set_value("reduced_motion", true)
	Days.start_day(1)
	game._physics_process(STEP)
	suite.check(not game.ball.visible and game.steps[0].is_available(), "Less motion keeps the ball away without removing the chalk")
