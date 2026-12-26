extends RefCounted
## The small discoveries out in the valley (docs/review/VALLEY_WONDERS.md),
## each by itself: a finger's touch through the player's own code, what answers
## it, and that it goes to sleep again and leaves everything else alone.

const STEP := 1.0 / 60.0


static func run(suite: Node) -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames()
	main.start_new_game()
	await suite.frames(3)
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	for discovery: Callable in [ladybug_boat, blossom_shower, fountain_fish, lake_stones, flour_board, window_pictures, all_six]:
		await discovery.call(suite, main)
	randomize()
	Settings.set_value("reduced_motion", still)
	main.quit_to_title()
	await suite.frames(2)
	main.queue_free()
	await suite.frames(2)


# --- Spring: the ladybug's little boat ------------------------------------------

static func ladybug_boat(suite: Node, main: Main) -> void:
	const Boat := preload("res://scripts/world/wonders/ladybug_boat.gd")
	var world := main.world
	var child := world.player
	var home: Region = world.regions.home
	var boat: Boat = home.get_node("LadybugBoat")
	var middle := boat.global_position
	var stand := boat.to_global(boat.use.stand)
	await _day(suite, 50)
	await _stand(suite, world, home, -5.62, 3.98)
	suite.check(not boat.visible and child._thing_at(_seen_at(child, middle)) != boat.use, "in summer the rain tub is only a rain tub")
	await _day(suite, 5)
	var saved := _memory()
	suite.check(boat.visible and _asleep(boat) and boat.aboard == 0.0 and _drawn(boat) == 4, "on a spring morning a ladybug sits on its rim beside a floating leaf, and nothing works (%d draws)" % _drawn(boat))

	# The first tap: the child walks up beside the tub, and she climbs aboard.
	await _stand(suite, world, home, -3.0, 6.2)
	boat.settle()
	_tap(child, middle + Vector3(.2, 0, .1))
	suite.check(child.walk_goal() != null and not boat.rings.is_still() and boat.touches == 0, "the water answers at once, while the child walks over")
	for i in 400:
		if boat.touches > 0:
			break
		await suite.get_tree().physics_frame
	suite.check(boat.touches == 1 and child.global_position.distance_to(stand) < .35, "beside the tub, not in front of it, the child stops (%.2f m)" % child.global_position.distance_to(stand))
	suite.check(boat.lean.is_over() and boat.mood == Boat.BOARDS, "the view leans over the water, and she sets out for the leaf")
	seed(3)
	var trip := _sail(boat, 3.0)
	suite.check(trip.aboard < 1.6 and trip.apart < .03 and trip.jolt < .02, "she climbs aboard in %.1f s and stays aboard, without a jump (%.3f m)" % [trip.aboard, trip.jolt])
	suite.check(boat.mood == Boat.SAILS and trip.far > .1, "and the leaf sails off across the water")

	# A finger in the water sends it the other way. On the leaf, it turns it.
	var worst := INF
	for i in 8:
		_afloat(boat, Vector2.ZERO, i * 2.1)
		var from := Vector2.from_angle(TAU * i / 8.0) * .34
		_tap(child, boat.to_global(Vector3(from.x, 0, from.y)))
		_sail(boat, 1.5)
		worst = minf(worst, boat.at.dot(-from.normalized()))
	suite.check(worst > .09, "a ring from any side carries it away from the finger (%.2f m)" % worst)
	var turns := []
	for side: float in [-1.0, 1.0]:
		_afloat(boat, Vector2(0, .05), .3)
		var near := boat.at + Vector2.from_angle(.3).orthogonal() * -.09 * side
		_tap(child, boat.to_global(Vector3(near.x, 0, near.y)))
		_sail(boat, 1.2)
		turns.append(snappedf(angle_difference(.3, boat.way), .01))
	suite.check(turns[0] * turns[1] < 0.0 and absf(turns[0]) > .6 and absf(turns[1]) > .6, "a finger on either side of the leaf turns it round (%s)" % [turns])
	var where := []
	for i in 3:
		_afloat(boat, Vector2.ZERO, .4)
		_tap(child, boat.to_global(Vector3(.25, 0, .2)))
		_sail(boat, 4.0)
		where.append(boat.at)
	suite.check(boat.at.length() > .05 and boat.rings.get_child_count() == 2, "it goes on by itself for a while %s" % [where])

	# Drumming fingers, a slow tablet, and a finger that only slides past.
	var here := child.global_position
	var touches := boat.touches
	var wild := {"outside": 0, "jolt": 0.0, "apart": 0.0}
	for i in 60:
		_tap(child, boat.to_global(Vector3(randf_range(-.4, .4), 0, randf_range(-.4, .4))))
		var some := _sail(boat, .15)
		wild.outside += some.outside
		wild.jolt = maxf(wild.jolt, some.jolt)
		wild.apart = maxf(wild.apart, some.apart)
	suite.check(boat.touches == touches + 60 and wild.outside == 0 and wild.jolt < .03 and wild.apart < .03, "sixty quick taps leave her afloat, inside the rim and on her leaf %s" % wild)
	suite.check(child.global_position.distance_to(here) < .1 and boat._waves.size() <= 6, "and the child where they were")
	var ends := []
	for fps: float in [60.0, 15.0]:
		_afloat(boat, Vector2(.1, 0), 1.0)
		_tap(child, boat.to_global(Vector3(-.2, 0, .1)))
		for i in int(fps * 3.0):
			boat._process(1.0 / fps)
		ends.append(boat.at)
	suite.check(ends[0].distance_to(ends[1]) < .005, "a slow tablet sees the same voyage (%s)" % [ends])
	boat.settle()
	touches = boat.touches
	suite.check(_slide(child, middle) and boat.touches == touches and boat.mood == Boat.ASHORE, "a finger that slides past still leads the child")

	# Left alone, she comes in.
	child.teleport(stand + Vector3.UP * .05, -.7)
	world.rig.snap()
	_tap(child, middle)
	trip = _sail(boat, 60.0)
	suite.check(trip.slept > 9.0 and trip.slept < 40.0 and boat.mood == Boat.ASHORE and trip.jolt < .02, "left alone she comes in to the rim after a while, steps ashore, and the game rests (%.0f s)" % trip.slept)
	suite.check(boat._bug.position.y > .09 and Vector2(boat._bug.position.x, boat._bug.position.z).length() > .57 and boat._leaf.position.y < .03, "she is back on the wood, and her leaf lies beside her")
	_tap(child, middle)
	_sail(boat, 4.0)
	suite.check(boat.mood == Boat.SAILS and boat.aboard == 1.0, "another tap, and she is off again from there")
	boat._patience = 0.0
	_sail(boat, 1.0)
	suite.check(boat.mood == Boat.COMES_IN, "on her way in")
	_tap(child, middle)
	suite.check(boat.mood == Boat.SAILS, "a tap calls her out again")

	# Whatever else is there keeps its touches.
	boat.settle()
	suite.check(not boat.use.is_marked() and not boat.use in Interaction.nearby() and boat.use.finished_today(), "no light, picture or button points at it")
	var lost := []
	var most := 0.0
	for from: Vector2 in [Vector2(-5.62, 3.98), Vector2(-3.0, 6.2), Vector2(-6.7, 5.4), Vector2(-1.4, 4.4), Vector2(-5.4, .4)]:
		await _stand(suite, world, home, from.x, from.y)
		var kept := _keeps_touches(child, boat.use)
		lost.append_array(kept.lost)
		most = maxf(most, kept.share)
	suite.check(lost.is_empty() and most < .08, "bench, flowers, eggs and door keep their touches; the tub takes %d%% of the view for a child right behind it, and less from anywhere else %s" % [roundi(most * 100), lost.slice(0, 4)])
	await _stand(suite, world, home, -5.62, 3.98)
	boat.call_her()
	suite.check(boat.mood == Boat.BOARDS and not boat.rings.is_still(), "a key works too")

	# Rain, snow and Less motion; a day that ends; a tablet put away.
	boat.settle()
	await _day(suite, 7)
	suite.check(_asleep(boat), "in the rain it sleeps like any other day")
	_tap(child, middle)
	boat.rings.clear()
	for i in 90:
		boat._process(STEP)
	suite.check(Days.raining() and not boat.rings.is_still(), "and while somebody plays, drops ring on the water")
	Settings.set_value(Christmas.KEY, true)
	suite.check(not boat.visible and _asleep(boat) and not boat.use.enabled, "no ladybug sails in the snow")
	Settings.set_value(Christmas.KEY, false)
	suite.check(boat.visible and boat.mood == Boat.ASHORE, "and she is back with the spring")
	_tap(child, middle)
	boat._process(9.0)
	suite.check(_asleep(boat) and boat.mood == Boat.ASHORE and not boat.lean.is_over(), "a tablet put away in mid-voyage wakes to a ladybug on the rim")
	_tap(child, middle)
	boat._process(STEP)
	Days.day_started.emit(5)
	suite.check(_asleep(boat) and boat.aboard == 0.0, "so does a new morning")
	_tap(child, middle)
	child.teleport(Vector3(60, 0, 60), 0)
	world.rig.snap()
	boat._process(STEP)
	suite.check(_asleep(boat), "nothing sails behind the child's back")
	await _day(suite, 5)
	await _stand(suite, world, home, -5.62, 3.98)
	Settings.set_value("reduced_motion", true)
	_tap(child, middle)
	var first := boat.at
	suite.check(boat.aboard == 1.0 and not boat.is_processing() and boat.rings._look.get_shader_parameter("still"), "with Less motion she is simply aboard, and nothing moves")
	_tap(child, boat.to_global(Vector3(-.3, 0, -.2)))
	suite.check(boat.at.distance_to(first) > .1 and not boat.is_processing(), "and after the next touch the leaf lies somewhere else")
	Settings.set_value("reduced_motion", false)
	suite.check(boat.aboard == 0.0 and _memory() == saved, "a voyage leaves nothing in the save or the journal")


## Out on the water, pointing that way, as if she had been sailing for a while.
static func _afloat(boat: Node3D, at: Vector2, way: float) -> void:
	boat.settle()
	boat.mood = boat.SAILS
	boat.aboard = 1.0
	boat.at = at
	boat.way = way
	boat._facing = way
	boat._clock = 0.0


## Runs the boat on by itself for up to `seconds`, until it sleeps.
static func _sail(boat: Node3D, seconds: float) -> Dictionary:
	var out := {"aboard": INF, "apart": 0.0, "jolt": 0.0, "far": 0.0, "outside": 0, "slept": INF}
	var from: Vector2 = boat.at
	var before: Vector3 = boat._bug.position
	var tip := Vector3(0, 0, .19)
	for i in int(seconds / STEP):
		if not boat.is_processing():
			out.slept = i * STEP
			break
		boat._process(STEP)
		out.jolt = maxf(out.jolt, boat._bug.position.distance_to(before))
		before = boat._bug.position
		out.far = maxf(out.far, boat.at.distance_to(from))
		if boat.aboard >= 1.0:
			out.aboard = minf(out.aboard, i * STEP)
			if boat._hop <= 0.0:
				out.apart = maxf(out.apart, boat._bug.position.distance_to(boat._leaf.transform * boat.CREW))
		for end: Vector3 in [tip, -tip]:
			var p: Vector3 = boat._leaf.transform * end
			if Vector2(p.x, p.z).length() > .58:
				out.outside += 1
	return out


# --- Spring: a shower of blossoms -----------------------------------------------

static func blossom_shower(suite: Node, main: Main) -> void:
	const Shower := preload("res://scripts/world/wonders/blossom_shower.gd")
	var world := main.world
	var child := world.player
	var valley: Region = world.regions.valley
	var tree: Shower = valley.get_node("BlossomShower")
	var bough := tree.to_global(Vector3(-0.85, 1.45, 0.4))
	var stand := tree.to_global(Shower.STAND)
	var trees := valley.get_children().filter(func(c: Node) -> bool: return c is Node3D and c.get_meta(&"prop", "") == Shower.Art.KIND and c.position.distance_to(tree.position) < .1)
	suite.check(trees.size() == 1 and is_equal_approx(trees[0].rotation.y, tree.tree_turn), "the blossom sits on the old tree by the pond, turned as it is turned")
	await _day(suite, 50)
	await _stand(suite, world, valley, -23.78, 3.12)
	suite.check(tree._limb.visible and not tree._blossom.visible and child._thing_at(_seen_at(child, bough)) != tree.use and _asleep(tree), "in summer its low bough has only leaves")
	await _day(suite, 5)
	var saved := _memory()
	suite.check(WorldState.get_fact("orchard.planted") == null and tree._blossom.visible and _asleep(tree) and _drawn(tree) == 3, "it blossoms before any tree is planted, and lies still (%d draws)" % _drawn(tree))
	var quality: String = Settings.get_value("scenery_quality")
	var crown := {}
	for tier: String in ["high", "low"]:
		Settings.set_value("scenery_quality", tier)
		crown[tier] = tree._blossom.multimesh.visible_instance_count
	Settings.set_value("scenery_quality", quality)
	suite.check(crown.high == 73 and crown.low == 41, "a tablet on Low has fewer sprays in the crown and just as many on the bough %s" % [crown])
	suite.check(valley.get_node("BlossomShower").find_children("*", "StaticBody3D", true, false).is_empty() and Shower.Art.TWIG[2].y > 1.25, "the bough stands in nobody's way")

	# The first tap: the child walks up, reaches, and the petals come down.
	await _stand(suite, world, valley, -20.0, 5.6)
	tree.settle()
	_tap(child, bough)
	suite.check(child.walk_goal() != null and tree.touches == 0, "from the path the child walks up to it first")
	for i in 500:
		if tree.touches > 0:
			break
		await suite.get_tree().physics_frame
	suite.check(tree.touches == 1 and child.global_position.distance_to(stand) < .35, "and stops under the end of the bough (%.2f m)" % child.global_position.distance_to(stand))
	await suite.frames(2)
	world.rig.snap()
	await suite.frames(1)
	var means := []
	for at: Vector3 in [Vector3(-.3, 1.4, .2), Vector3(-.6, 1.5, .4), Vector3(-.85, 1.45, .4), Vector3(-1.1, 1.4, .5), Vector3(-1.35, 1.3, .55)]:
		_finger(child, _seen_at(child, tree.to_global(at)), true)
		means.append(child._under == tree.use)
		child._release_pointer()
	suite.check(tree.lean.is_over() and not means.has(false), "in the close view a finger anywhere on the bough means the bough, not the mill behind it %s" % [means])
	seed(4)
	var fall := _flutter(tree, 30.0)
	suite.check(fall.most >= 11 and fall.most <= 18 and tree.lean.is_over(), "a handful of petals, %d of them" % fall.most)
	suite.check(fall.dip > .12 and fall.up > .03 and fall.dip < .3, "the bough dips under the hand and swings back up (%.2f, %.2f)" % [fall.dip, fall.up])
	suite.check(fall.down > 3.0 and fall.down < 11.0 and fall.jolt < .09, "they rock down for %.1f s, without a jump (%.3f m)" % [fall.down, fall.jolt])
	suite.check(fall.under == 0 and fall.slept < 20.0 and not tree._petals.visible, "none sinks into the ground, and the game rests after %.0f s" % fall.slept)

	# One comes to rest on the child's hair, and stays only a moment.
	child.teleport(stand + Vector3.UP * .05, -PI / 2.0)
	world.rig.snap()
	await suite.frames(2)
	var stays := []
	var close := 0.0
	for round in 12:
		await _afresh(suite, world, tree)
		tree._hair_due = 1
		_tap(child, bough)
		var on := 0.0
		for i in 900:
			tree._process(STEP)
			var k: int = tree._state.find(Shower.ON_HAIR)
			if k >= 0:
				on += STEP
				close = maxf(close, tree.to_global(tree._at[k]).distance_to(child.model.perch_position()))
		stays.append(snappedf(on, .1))
	suite.check(stays.min() > 2.0 and stays.max() < 3.6 and close < .16, "a petal rests on the child's hair for a moment, and the wind takes it (%s s, %.2f m)" % [stays, close])
	await _afresh(suite, world, tree)
	tree._hair_due = 1
	_tap(child, bough)
	for i in 600:
		tree._process(STEP)
		if tree._state.has(Shower.ON_HAIR):
			break
	child.velocity = Vector3(2, 0, 0)
	tree._process(STEP)
	child.velocity = Vector3.ZERO
	suite.check(not tree._state.has(Shower.ON_HAIR) and tree._state.has(Shower.FALLS), "a child who walks on leaves it behind")
	var counts := {}
	var hairs := 0
	for round in 9:
		await _afresh(suite, world, tree)
		_tap(child, bough)
		counts[tree._state.count(Shower.HANGS)] = true
		hairs += tree._state.count(Shower.TO_HAIR)
	suite.check(counts.size() > 2 and hairs >= 2 and hairs < 9, "no two showers are quite the same (%s petals, %d of 9 on the hair)" % [counts.keys(), hairs])

	# Drumming fingers, a slow tablet, a finger that slides past.
	var here := child.global_position
	var touches := tree.touches
	var bent := 0.0
	await _afresh(suite, world, tree)
	for i in 60:
		_tap(child, bough)
		bent = maxf(bent, _flutter(tree, .15).dip)
	suite.check(tree.touches == touches + 60 and bent < .3 and tree._petals.multimesh.instance_count == Shower.PETALS and tree._state.count(Shower.ON_HAIR) + tree._state.count(Shower.TO_HAIR) <= 1, "sixty quick taps never bend it further or make more than %d petals" % Shower.PETALS)
	suite.check(child.global_position.distance_to(here) < .1 and _flutter(tree, 30.0).slept < 25.0, "the child stays, and then it rests")
	var ends := []
	for fps: float in [60.0, 15.0]:
		await _afresh(suite, world, tree)
		tree._clock = 0.0
		tree._heard = 0
		tree._next = 0
		seed(8)
		_tap(child, bough)
		for i in int(fps * 3.0):
			tree._process(1.0 / fps)
		ends.append(tree._at[2])
	suite.check(ends[0].distance_to(ends[1]) < .01, "a slow tablet sees the same shower %s" % [ends])
	await _afresh(suite, world, tree)
	touches = tree.touches
	suite.check(_slide(child, bough) and tree.touches == touches and tree._state.count(Shower.NONE) == Shower.PETALS, "a finger that slides past still leads the child, and no petal falls")
	_flutter(tree, 20.0)

	# What else is there keeps its touches.
	child.teleport(stand + Vector3.UP * .05, -PI / 2.0)
	suite.check(not tree.use.is_marked() and not tree.use in Interaction.nearby() and tree.use.finished_today(), "no light, picture or button points at it")
	var lost := []
	var most := 0.0
	for from: Vector2 in [Vector2(-23.78, 3.12), Vector2(-20.0, 5.6), Vector2(-21.2, 4.4), Vector2(-17.0, 4.6), Vector2(-23.0, -1.0), Vector2(-18.0, 2.0)]:
		await _stand(suite, world, valley, from.x, from.y)
		var kept := _keeps_touches(child, tree.use)
		lost.append_array(kept.lost)
		most = maxf(most, kept.share)
	suite.check(lost.is_empty() and most < .12, "daffodils, pond, pens and the mill keep their touches; the bough takes %d%% of the view for a child right behind it, and less from anywhere else %s" % [roundi(most * 100), lost.slice(0, 4)])

	# Rain and snow, walking off, a new day, a tablet put away, Less motion.
	await _stand(suite, world, valley, -23.78, 3.12, -PI / 2.0)
	tree.settle()
	tree._rest_until = 0
	tree.stir()
	suite.check(tree._state.count(Shower.HANGS) == 1, "as the child comes near, one petal lets go by itself")
	tree.settle()
	Settings.set_value(Christmas.KEY, true)
	suite.check(not tree._blossom.visible and tree._limb.visible and not tree.use.enabled, "no blossom in the snow")
	Settings.set_value(Christmas.KEY, false)
	suite.check(tree._blossom.visible and tree.use.enabled, "it is back with the spring")
	await _afresh(suite, world, tree)
	_tap(child, bough)
	tree._process(9.0)
	suite.check(_asleep(tree) and not tree._petals.visible and tree.bend == 0.0, "a tablet put away under the shower wakes to a quiet tree")
	await _afresh(suite, world, tree)
	_tap(child, bough)
	tree._process(STEP)
	Days.day_started.emit(5)
	suite.check(_asleep(tree) and not tree._petals.visible and child.model._gesture == 0.0, "so does a new morning, and the child's arm is down")
	await _afresh(suite, world, tree)
	_tap(child, bough)
	child.teleport(Vector3(60, 0, 60), 0)
	world.rig.snap()
	tree._process(STEP)
	suite.check(_asleep(tree), "nothing falls behind the child's back")
	await _stand(suite, world, valley, -23.78, 3.12, -PI / 2.0)
	Settings.set_value("reduced_motion", true)
	tree._hair_due = 1
	_tap(child, bough)
	suite.check(tree._state.count(Shower.LIES_DOWN) == 12 and tree._state.count(Shower.ON_HAIR) == 1 and not tree.is_processing() and tree._petals.visible, "with Less motion the petals already lie on the grass, one of them on the hair")
	Settings.set_value("reduced_motion", false)
	suite.check(not tree._petals.visible and _memory() == saved, "a shower leaves nothing in the save or the journal")


## Runs the shower on by itself for up to `seconds`, until it rests.
static func _flutter(tree: Node3D, seconds: float) -> Dictionary:
	var out := {"most": 0, "dip": 0.0, "up": 0.0, "down": 0.0, "jolt": 0.0, "under": 0, "slept": INF}
	var before: PackedVector3Array = tree._at.duplicate()
	var states: PackedInt32Array = tree._state.duplicate()
	for i in int(seconds / STEP):
		if not tree.is_processing():
			out.slept = i * STEP
			break
		tree._process(STEP)
		out.dip = maxf(out.dip, tree.bend)
		out.up = maxf(out.up, -tree.bend)
		out.most = maxi(out.most, tree.PETALS - tree._state.count(tree.NONE))
		for k in tree.PETALS:
			if tree._state[k] == tree.FALLS and states[k] == tree.FALLS:
				out.jolt = maxf(out.jolt, tree._at[k].distance_to(before[k]))
			if tree._state[k] == tree.LIES_DOWN and states[k] == tree.FALLS:
				out.down = maxf(out.down, i * STEP)
			if tree._state[k] >= tree.FALLS and tree._at[k].y < 0.01:
				out.under += 1
		before = tree._at.duplicate()
		states = tree._state.duplicate()
	return out


# --- Summer: the fountain fish --------------------------------------------------

static func fountain_fish(suite: Node, main: Main) -> void:
	const Pool := preload("res://scripts/world/wonders/fountain_fish.gd")
	var world := main.world
	var child := world.player
	var village: Region = world.regions.village
	var pool: Pool = village.get_node("FountainFish")
	await _day(suite, 10)
	await _stand(suite, world, village, 0, 2.6)
	var front := pool.to_global(Vector3(.7, 0, .8))
	suite.check(not pool.visible and child._thing_at(_seen_at(child, front)) != pool.use, "in spring the fountain is a fountain, to walk round")
	await _day(suite, 50)
	await _stand(suite, world, village, 0, 2.6)
	var saved := _memory()
	pool.settle()
	suite.check(pool.visible and _at_rest(pool), "a summer fountain draws nothing more and does no work until it is touched")

	# A finger on the water.
	seed(11)
	var here := child.global_position
	_finger(child, _seen_at(child, front), true)
	suite.check(pool.rings._rings.visible and pool.touches == 0 and pool.mood == Pool.AWAY, "a ring spreads as the finger lands, and the fish waits for it to lift")
	_finger(child, _seen_at(child, front), false)
	suite.check(pool.touches == 1 and pool.mood == Pool.COMES and child.walk_goal() == null and pool.use.reach == pool.use.beside, "a tap calls the fish at once, with nobody sent walking")
	suite.check(pool._spot.distance_to(Vector2(.7, .8)) < .03, "the ring is where the finger was (%s)" % pool._spot)
	var visit := _swim(pool, 14.0)
	suite.check(visit.nearest < .3 and visit.arrived < 2.5, "the fish comes to the ring in %.1f s and noses round it (%.2f m)" % [visit.arrived, visit.nearest])
	suite.check(visit.outside.is_empty(), "it keeps to the water, clear of the stone and the rim %s" % [visit.outside])
	suite.check(visit.jolt < .16, "it never jumps from place to place (%.2f m)" % visit.jolt)
	suite.check(visit.slept > 3.0 and visit.slept < 11.0 and not pool._bodies.visible, "it dives, and the game rests again after %.1f s" % visit.slept)
	suite.check(child.global_position.distance_to(here) < .1, "the child stays where they were")

	# The same visit on a slow tablet.
	var ends := []
	for fps: float in [60.0, 15.0]:
		pool.settle()
		pool._clock = 0.0
		pool._alone = 0
		pool.fish[0].way = 0.0
		pool.fish[0].beat = 0.0
		seed(5)
		_tap(child, front)
		for i in int(fps * 3.0):
			pool._process(1.0 / fps)
		ends.append(pool.fish[0].at)
	suite.check(ends[0].distance_to(ends[1]) < .02, "a slow tablet sees the same swim (%s)" % [ends])

	# Another ring: it turns and follows. Drumming fingers make it hurry.
	pool.settle()
	_tap(child, front)
	_swim(pool, 1.6)
	var other := pool.to_global(Vector3(-.9, 0, .5))
	_tap(child, other)
	var follows := _swim(pool, 3.0)
	suite.check(follows.nearest < .3, "it follows the next ring across the pool (%.2f m)" % follows.nearest)
	var outside := []
	var leaps := 0
	for i in 60:
		_tap(child, pool.to_global(Vector3.BACK.rotated(Vector3.UP, sin(i * .7) * 1.1) * randf_range(.7, 1.4)))
		var were := pool.fish[0].leaping
		outside.append_array(_swim(pool, .15).outside)
		leaps += 1 if pool.fish[0].leaping and not were else 0
	suite.check(outside.is_empty() and leaps > 0 and leaps < 40, "sixty quick taps make it leap now and then (%d), and it always comes down in the pool %s" % [leaps, outside.slice(0, 3)])
	suite.check(pool.rings.get_child_count() == 2 and pool.rings._rings.multimesh.instance_count == 10 and child.global_position.distance_to(here) < .1, "no amount of splashing makes more rings or moves the child")
	suite.check(_swim(pool, 30.0).slept < 29.0, "and then it rests")

	# It may come back with a friend.
	pool.settle()
	_tap(child, front)
	pool._alone = 3
	var close := INF
	var both := 0.0
	for i in 1800:
		_run(pool)
		if pool.fish[0].shown() and pool.fish[1].shown():
			both += STEP
			if both > .8 and pool.mood == Pool.TOGETHER:
				close = minf(close, pool.fish[0].at.distance_to(pool.fish[1].at))
	suite.check(both > 4.0 and close > .14 and _at_rest(pool), "later it brings a friend for a lap, side by side (%.1f s, %.2f m), and both go down again" % [both, close])

	# A finger that slides past is steering.
	var touches := pool.touches
	var steering := _slide(child, front)
	suite.check(steering and pool.touches == touches and pool.mood == Pool.AWAY, "a finger that slides past still leads the child")
	await _day(suite, 50)
	await _stand(suite, world, village, 0, 2.6)
	suite.check(not pool.use.is_marked() and not pool.use in Interaction.nearby() and pool.use.finished_today(), "no light, picture or button points at it")
	var lost := []
	var most := 0.0
	for from: Vector2 in [Vector2(0, 2.6), Vector2(-3.4, 1.0), Vector2(3.2, -1.4), Vector2(.4, 6.5), Vector2(-.6, -3.2)]:
		await _stand(suite, world, village, from.x, from.y)
		var kept := _keeps_touches(child, pool.use)
		lost.append_array(kept.lost)
		most = maxf(most, kept.share)
	suite.check(lost.is_empty() and most < .21, "neighbours, stalls and doors keep their touches; the water takes at most %d%% of the view %s" % [roundi(most * 100), lost.slice(0, 4)])

	# From farther off the child walks up first. Keys and a gamepad work too.
	await _stand(suite, world, village, 1.5, 9.5)
	touches = pool.touches
	_tap(child, front)
	suite.check(pool.touches == touches and child.walk_goal() != null, "from across the square the child walks over first")
	for i in 400:
		if pool.touches > touches:
			break
		await suite.get_tree().physics_frame
	suite.check(pool.touches == touches + 1 and pool._spot.distance_to(Vector2(.7, .8)) < .05, "and then the ring is still where the finger was")
	pool.settle()
	child.stop()
	await _stand(suite, world, village, 0, 2.3)
	pool.call_fish()
	suite.check(pool.mood == Pool.COMES and absf(pool._spot.angle() - PI / 2.0) < .6, "a key touches the water in front of the child")

	# Everything ends it cleanly: walking off, a new day, the tablet put away.
	child.teleport(Vector3(60, 0, 60), 0)
	world.rig.snap()
	pool._process(STEP)
	suite.check(_at_rest(pool), "nothing swims behind the child's back")
	await _stand(suite, world, village, 0, 2.6)
	_tap(child, front)
	pool._process(9.0)
	suite.check(_at_rest(pool), "a tablet put away in mid-visit wakes to a quiet pool")
	_tap(child, front)
	pool._process(STEP)
	suite.check(pool.lean.is_over(), "the view leans in over the water")
	Days.day_started.emit(50)
	suite.check(_at_rest(pool) and not pool.lean.is_over(), "a new morning finds it asleep, and gives the view back")

	# Less motion.
	Settings.set_value("reduced_motion", true)
	_tap(child, front)
	suite.check(pool._bodies.visible and not pool.is_processing() and pool.rings._look.get_shader_parameter("still") and not pool.rings._drops.visible, "with Less motion the fish is simply there, beside a ring that keeps its size")
	for i in 170:
		await suite.get_tree().physics_frame
	suite.check(not pool._bodies.visible and pool.lean.is_over(), "and a little later it is not, while the view stays")
	Settings.set_value("reduced_motion", false)
	suite.check(_at_rest(pool), "the setting puts everything to rest")
	suite.check(_memory() == saved, "playing with the fish leaves nothing in the save or the journal")


## Runs the pool on by itself for up to `seconds`, until it sleeps.
static func _swim(pool: Node3D, seconds: float) -> Dictionary:
	var out := {"nearest": INF, "arrived": INF, "outside": [], "jolt": 0.0, "slept": INF}
	var one: RefCounted = pool.fish[0]
	var before: Vector2 = one.at
	for i in int(seconds / STEP):
		if not pool.is_processing():
			out.slept = i * STEP
			break
		pool._process(STEP)
		if not one.shown():
			before = one.at
			continue
		var gap: float = one.nose().distance_to(pool._spot)
		out.nearest = minf(out.nearest, gap)
		if gap < .3:
			out.arrived = minf(out.arrived, i * STEP)
		out.jolt = maxf(out.jolt, one.at.distance_to(before))
		before = one.at
		if one.at.length() < pool.STONE + .1 or one.nose().length() > pool.RIM or one.tail().length() > pool.RIM:
			out.outside.append(one.at)
	return out


# --- What they all have in common -----------------------------------------------

# --- Summer: stones that skip over the lake -------------------------------------

static func lake_stones(suite: Node, main: Main) -> void:
	const Stones := preload("res://scripts/world/wonders/lake_stones.gd")
	var world := main.world
	var child := world.player
	var lake: Region = world.regions.lake
	var game: Stones = lake.get_node("LakeStones")
	var heap := game.to_global(Stones.ROCK + Vector3.UP * (Stones.TOP + .06))
	var stand := game.to_global(Stones.STAND)
	await _day(suite, 100)
	await _stand(suite, world, lake, 7.6, 4.5, -PI / 2)
	suite.check(not game._stones.visible and child._thing_at(_seen_at(child, heap)) != game.use and _drawn(game) == 3 and _asleep(game), "in winter there is only the bare rock, and the drake on the lake (%d draws)" % _drawn(game))
	await _day(suite, 45)
	var saved := _memory()
	suite.check(game._stones.visible and _drawn(game) == 4 and _asleep(game), "on a summer day flat stones lie on it, and nothing works (%d draws)" % _drawn(game))

	# The first tap: the child walks over, takes a stone and throws it.
	await _stand(suite, world, lake, 5.0, 5.8)
	game.settle()
	_tap(child, heap)
	suite.check(child.walk_goal() != null and game.touches == 0, "from the bench the child walks over first")
	for i in 400:
		if game.touches > 0:
			break
		await suite.get_tree().physics_frame
	suite.check(game.touches == 1 and child.global_position.distance_to(stand) < .35 and game.lean.is_over(), "stops beside the rock, a good way from the water (%.2f m), and the view leans out over it" % child.global_position.distance_to(stand))
	seed(3)
	var one := _skim(game, 8.0)
	suite.check(one.rings.size() > 2 and one.rings.size() < 10 and one.jolt < .17, "the stone skips %d times, without a jump (%.2f m)" % [one.rings.size(), one.jolt])
	suite.check(one.from.distance_to(game.to_local(child.global_position)) < 1.35 and one.from.y > .45 and one.from.x > Stones.STAND.x, "it leaves from the child's hand, held out over the bank %s" % one.from)
	suite.check(one.times[0] < 1.6, "and first touches the water %.1f s after the tap" % one.times[0])
	child.teleport(stand + Vector3.UP * .05, -PI / 2)
	var counts := {}
	var ends: PackedVector3Array = []
	var middle := Vector2(Terrain.LAKE.x, Terrain.LAKE.y)
	var dry := 0.0
	var room := INF
	var shorter := 0
	var hops := 0
	for round in 16:
		await _afresh(suite, world, game)
		_tap(child, heap)
		var flight := _skim(game, 7.0)
		counts[flight.rings.size()] = true
		ends.append(flight.rings.back())
		for k in flight.rings.size():
			var at: Vector3 = game._lake.to_global(flight.rings[k])
			dry = maxf(dry, middle.distance_to(Vector2(at.x, at.z)))
			for pad: Vector3 in Stones.PADS:
				room = minf(room, Vector2(flight.rings[k].x - pad.x, flight.rings[k].z - pad.z).length() - pad.y)
			if k > 1:
				hops += 1
				shorter += int(flight.times[k] - flight.times[k - 1] < flight.times[k - 1] - flight.times[k - 2] + .02)
	suite.check(counts.size() > 3 and shorter == hops, "no two throws are alike: %s skips, each hop shorter than the one before" % [counts.keys()])
	suite.check(dry < Terrain.LAKE_RADIUS + 1.2 and room > 0.0, "every touch is on open water, clear of the beach, the boat and the lilies (%.1f m from the middle, %.2f m to spare)" % [dry, room])

	# With the view over the lake, a finger on the water says which way.
	var strays := []
	for aim: Vector3 in [Vector3(6.6, 0, 2.2), Vector3(4.6, 0, 0.1), Vector3(8.6, 0, -.4), Vector3(8.4, 0, 2.6)]:
		await _afresh(suite, world, game)
		game._drake_due = 99 # with him on his way the stone may go elsewhere
		_tap(child, heap)
		_skim(game, 5.0)
		world.rig.snap()
		await suite.frames(1)
		_tap(child, game._lake.to_global(aim))
		_skim(game, 5.0)
		strays.append(snappedf(game._spot.distance_to(aim), .1))
	suite.check(strays.max() < 1.8, "it goes where the finger points %s m off" % [strays])

	# The drake comes to see, dips, looks at the child, and goes home.
	await _afresh(suite, world, game)
	game._drake_due = 1
	_tap(child, heap)
	seed(6)
	var moods := [game.mood]
	var leap := 0.0
	var dip := 0.0
	var watched := 0
	var took := 0.0
	var was: Vector3 = game.drake.position
	for i in 60 * 50:
		_run(game)
		if moods.back() != game.mood:
			moods.append(game.mood)
		leap = maxf(leap, was.distance_to(game.drake.position))
		was = game.drake.position
		dip = maxf(dip, game.drake.under)
		watched += int(game.lean.is_over())
		took = i * STEP
		if not game.is_processing():
			break
	suite.check(moods.filter(func(m: int) -> bool: return m != Stones.LISTENS) == [Stones.AT_HOME, Stones.COMES, Stones.DABBLES, Stones.NEARER, Stones.WATCHES, Stones.GOES_HOME, Stones.AT_HOME], "the drake paddles over, dabbles, comes close, and swims home %s" % [moods])
	suite.check(leap < .05 and dip > .95 and took < 34.0 and _asleep(game), "in his own time (%.0f s), never with a leap (%.3f m), and then all is still" % [took, leap])
	suite.check(watched * STEP > 9.0 and not game.lean.is_over(), "the view waits for him, and goes back after")
	var near := INF
	for round in 4:
		await _afresh(suite, world, game)
		game._drake_due = 1
		for k in 9:
			_tap(child, heap)
			near = minf(near, _skim(game, 1.9).near)
	suite.check(near > 1.0, "whatever a child throws meanwhile, no stone comes near him (%.2f m)" % near)
	game.settle()
	_tap(child, heap)
	_skim(game, 5.0)
	game.drake.position = Stones.NEAR
	game._feel(Stones.WATCHES)
	world.rig.snap()
	await suite.frames(1)
	var before := game.throws.size()
	_tap(child, game._lake.to_global(game.drake.position + Vector3.UP * .1))
	suite.check(game.mood == Stones.DABBLES and game.throws.size() == before and game._arm < 0.0, "a finger on the drake throws nothing at him: he takes a dip")

	# Drumming fingers, a slow tablet, a finger that slides past.
	await _afresh(suite, world, game)
	var here := child.global_position
	var touches := game.touches
	var most := 0
	for i in 60:
		_tap(child, heap)
		most = maxi(most, _skim(game, .1).most)
	suite.check(game.touches == touches + 60 and most <= Stones.IN_AIR and game._heap >= Stones.STAYS and child.global_position.distance_to(here) < .1, "sixty quick taps keep at most %d stones in the air and leave %d on the rock" % [most, game._heap])
	suite.check(_skim(game, 45.0).slept < 45.0, "and then it rests")
	var spots := []
	for fps: float in [60.0, 12.0]:
		await _afresh(suite, world, game)
		game._drake_due = 99
		game._plain = 0
		seed(8)
		_tap(child, heap)
		for i in int(fps * 5.0):
			game._process(1.0 / fps)
		spots.append(game._spot)
	suite.check(spots[0].distance_to(spots[1]) < .05, "a slow tablet sees the same throw %s" % [spots])
	await _afresh(suite, world, game)
	touches = game.touches
	suite.check(_slide(child, heap) and game.touches == touches and game._arm < 0.0, "a finger that slides past still leads the child, and no stone flies")

	# What else is there keeps its touches, with the view leaning out or not.
	suite.check(not game.use.is_marked() and not game.use in Interaction.nearby() and game.use.finished_today(), "no light, picture or button points at them")
	var lost := []
	var share := 0.0
	for from: Vector2 in [Vector2(-8, 3), Vector2(5.0, 5.8), Vector2(6.8, 1.6), Vector2(6.6, -3.0), Vector2(7.6, 4.5)]:
		await _stand(suite, world, lake, from.x, from.y, -PI / 2)
		var kept := _keeps_touches(child, game.use)
		lost.append_array(kept.lost)
		share = maxf(share, kept.share)
	suite.check(lost.is_empty() and share < .05, "Mr. Finn, the bench and the jetty keep their touches; the stones take at most %d%% of the view %s" % [roundi(share * 100), lost.slice(0, 4)])
	await _afresh(suite, world, game)
	_tap(child, heap)
	world.rig.snap()
	await suite.frames(1)
	suite.check(game.lean.is_over() and _keeps_touches(child, game.use).lost.is_empty(), "nor does the water, while it is part of the game, take a touch from anything")
	var grass := child.global_position + Vector3(-1.6, 0, -1.4)
	suite.check(child._thing_at(_seen_at(child, grass)) == null, "and a tap on the grass still means: walk on")

	# Walking off, flowers in hand, Christmas, a new day, the tablet put away.
	await _afresh(suite, world, game)
	_tap(child, heap)
	for i in 20:
		game._process(STEP)
	var held: bool = game._held and game._heap == Stones.HEAP - 1
	child.velocity = Vector3(2, 0, 0)
	game._process(STEP)
	child.velocity = Vector3.ZERO
	suite.check(held and not game._held and game._arm < 0.0 and game._heap == Stones.HEAP and game.throws.is_empty(), "a child who walks on meanwhile leaves the stone on the rock")
	await _afresh(suite, world, game)
	child.model.hold_flowers(3)
	_tap(child, heap)
	var other := _skim(game, 1.0)
	suite.check(game._left_hand(child) and other.from != Vector3.INF and other.from.z < one.from.z - .1, "with flowers in the right hand it is the left one that throws (%.2f, %.2f m)" % [other.from.z, one.from.z])
	child.model.hold_flowers(0)
	await _afresh(suite, world, game)
	_tap(child, heap)
	_skim(game, 1.0)
	game._process(9.0)
	suite.check(_asleep(game) and game.throws.is_empty() and game.drake.position.distance_to(Stones.HOME) < .05, "a tablet put away in mid-throw wakes to a quiet lake")
	_tap(child, heap)
	_skim(game, 1.0)
	Days.day_started.emit(45)
	suite.check(_asleep(game) and game.throws.is_empty(), "so does a new morning")
	Settings.set_value(Christmas.KEY, true)
	suite.check(not game._stones.visible and not game.use.enabled, "no stones in the snow")
	Settings.set_value(Christmas.KEY, false)
	await _afresh(suite, world, game)
	_tap(child, heap)
	child.teleport(Vector3(0, 0, 60), 0)
	world.rig.snap()
	game._process(STEP)
	suite.check(_asleep(game), "nothing skips behind the child's back")
	await _stand(suite, world, lake, 7.6, 4.5, -PI / 2)
	Settings.set_value("reduced_motion", true)
	_tap(child, heap)
	suite.check(game.throws.is_empty() and game._arm < 0.0 and not game.is_processing() and game.rings._rings.visible and game.drake.looks != 0.0, "with Less motion the rings lie on the water at once, and the drake has turned his head")
	game.drake.looks = 0.0
	world.rig.snap()
	await suite.frames(1)
	_tap(child, game._lake.to_global(game.drake.position + Vector3.UP * .1))
	suite.check(game.throws.is_empty() and not game.is_processing() and game.drake.looks != 0.0, "and turns it for a finger, too")
	Settings.set_value("reduced_motion", false)
	suite.check(_asleep(game) and _memory() == saved, "skipping stones leaves nothing in the save or the journal")


## Runs the throws on by themselves for up to `seconds`: where stones touched
## the water and when, how near the drake, and how they flew.
static func _skim(game: Node3D, seconds: float) -> Dictionary:
	var out := {"rings": [], "times": [], "from": Vector3.INF, "jolt": 0.0, "near": INF, "most": 0, "slept": INF}
	game._ring_at = Vector3.INF
	var ring := Vector3.INF
	for i in int(seconds / STEP):
		if not game.is_processing():
			out.slept = i * STEP
			break
		game._process(STEP)
		out.most = maxi(out.most, game.throws.size())
		for one: Dictionary in game.throws:
			var at: Vector3 = game._in_air(one).origin
			if one.has("seen"):
				out.jolt = maxf(out.jolt, at.distance_to(one.seen))
			elif out.from == Vector3.INF:
				out.from = at
			one.seen = at
			if at.y < game.water + .6:
				out.near = minf(out.near, Vector2(at.x - game.drake.position.x, at.z - game.drake.position.z).length())
		if game._ring_at != ring:
			ring = game._ring_at
			out.rings.append(ring)
			out.times.append(i * STEP)
	return out


# --- Autumn: flour-covered fingers ----------------------------------------------

static func flour_board(suite: Node, main: Main) -> void:
	const Flour := preload("res://scripts/world/wonders/flour_board.gd")
	const Slate := preload("res://scripts/world/wonders/slate.gd")
	var world := main.world
	var child := world.player
	var room: BakeryRoom = world.regions.village_bakery
	var board: Flour = room.get_node("FlourBoard")
	var stand := board.to_global(Flour.STAND)
	await _day(suite, 50)
	await _stand(suite, world, room, 0, 2.3)
	world.settle()
	suite.check(not board.visible and board.slate == null and _at_rest(board) and child._thing_at(_seen_at(child, _on(board, Vector2.ZERO))) != board.use, "in summer it is only a table, and keeps no picture")
	await _day(suite, 76)
	var saved := _memory()
	await suite.frames(4)
	suite.check(board.visible and board.slate.marks == 0 and board.slate.has_near(Flour.DRAWN, .2, Slate.LINE) and board.slate.has_near(Flour.DRAWN + Vector2(.31, 0), .1, Slate.HAND), "with the harvest it is white with flour, and somebody has drawn in it")
	suite.check(_asleep(board) and _drawn(board) == 2, "nothing works, and it is drawn in %d goes" % _drawn(board))

	# The first tap: the child walks round the table, and a hand is where it was touched.
	world.rig.snap()
	await suite.frames(1)
	var spot := Vector2(.23, -.25)
	_tap(child, _on(board, spot))
	suite.check(child.walk_goal() != null and board.slate.marks == 0, "from the door the child walks over first")
	for i in 500:
		if board.slate.marks > 0:
			break
		await suite.get_tree().physics_frame
	suite.check(board.slate.marks == 1 and child.global_position.distance_to(stand) < .35 and board.slate.has_near(spot, .06, Slate.HAND), "stands behind the table, and a hand is just where the finger was")
	for i in 200: # long enough to notice a view that lets go by itself
		await suite.get_tree().process_frame
	world.rig.snap()
	var close := world.rig.camera.global_position.distance_to(board.to_global(Vector3.UP * Flour.HIGH))
	suite.check(board.lean.is_over() and close < Flour.VIEW.distance + .3 and close > Flour.VIEW.distance - .4 and absf(wrapf(child.rotation.y - PI, -PI, PI)) < .1, "the view leans in over it (%.1f m), and the child faces us" % close)

	# A finger draws, and doesn't lead the child away.
	var here := child.global_position
	board._strew()
	var way := PackedVector2Array()
	for i in 41:
		way.append(Vector2.from_angle(PI * i / 40.0 + PI) * .15 + Vector2(-.3, -.12))
	await _draw(suite, board, child, way)
	suite.check(board.slate.marks == 1 and [0, 20, 40].all(func(i: int) -> bool: return board.slate.has_near(way[i], .05, Slate.LINE)) and not board.slate.has_near(Vector2(-.3, -.12), .07), "it leaves a line where it went, and nowhere else")
	suite.check(child.global_position.distance_to(here) < .02 and not child._steering and not child._pointer_held and not board.drawing, "and the child stays")
	var fine: PackedByteArray = board.slate._cells.duplicate()
	board._strew()
	var few := PackedVector2Array()
	for i in range(0, 41, 8):
		few.append(way[i])
	await _draw(suite, board, child, few)
	var other := 0
	var of_it := 0
	for i in fine.size():
		of_it += int(fine[i] == Slate.LINE)
		other += int(fine[i] != board.slate._cells[i])
	suite.check(other <= of_it / 5, "on a slow tablet, with six touches for the whole of it, it is as round (%d of %d places differ)" % [other, of_it])

	# Taps: hands, dots beside a line, and a hand where a finger rests.
	board._strew()
	var first: bool = board._right
	for at: Vector2 in [Vector2(-.45, -.25), Vector2(.40, .25)]:
		_tap_on(board, child, at)
		await suite.frames(1)
	suite.check(board.slate.marks >= 2 and board.slate.has_near(Vector2(-.45, -.25), .05, Slate.HAND) and board.slate.has_near(Vector2(.40, .25), .05, Slate.HAND) and board._right == first, "a tap leaves a hand, the left and the right by turns")
	await _draw(suite, board, child, [Vector2(-.1, -.3), Vector2(.1, -.3)])
	_tap_on(board, child, Vector2(0, -.2))
	suite.check(board.slate.has_near(Vector2(0, -.2), .05, Slate.LINE) and not board.slate.has_near(Vector2(0, -.2), .05, Slate.HAND), "close to a line it leaves a dot: two of them are eyes")
	board._strew()
	var rests := Vector2(.05, -.3)
	_touch(child, _seen_at(child, _on(board, rests)), true)
	for i in 40:
		board._process(STEP)
	var rested: bool = board.slate.has_near(rests, .05, Slate.HAND) and board.drawing
	var marks: int = board.slate.marks
	_touch(child, _seen_at(child, _on(board, rests)), false)
	suite.check(rested and board.slate.marks == marks and not board.drawing, "a finger that rests there leaves one, too, and no second when it is lifted")

	# Drumming fingers, and a finger that never stops: no more work than a tablet can do.
	await _afresh(suite, world, board)
	_tap_in(board, child)
	var painted := [0]
	var count := func() -> void: painted[0] += 1
	board.slate._ink.draw.connect(count)
	for i in 60:
		_tap_on(board, child, Vector2(.4 * sin(i * 1.7), .3 * cos(i * 2.3)))
		await suite.get_tree().process_frame
	suite.check(painted[0] > 10 and painted[0] <= 32 and child.global_position.distance_to(here) < .05, "sixty taps in a second are painted in %d goes, and lead nobody away" % painted[0])
	board.slate._ink.draw.disconnect(count)
	board._strew()
	var round := PackedVector2Array()
	for i in 240:
		round.append(Vector2.from_angle(i * .21) * (.1 + .0012 * i) * Vector2(1.6, 1))
	var before := OS.get_static_memory_usage()
	await _draw(suite, board, child, round)
	await suite.frames(6)
	suite.check(board.slate._points.is_empty() and board.slate._colors.is_empty() and OS.get_static_memory_usage() - before < 1500000, "a long scribble leaves nothing behind in memory")
	board._strew()
	_touch(child, _seen_at(child, _on(board, Vector2(.3, -.3))), true)
	for x in 12:
		_move(child, _seen_at(child, _on(board, Vector2(.3 + .06 * x, -.3))))
	var beyond: bool = board.drawing and board.slate.has_near(Vector2(.66, -.3), .05, Slate.LINE)
	board.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	suite.check(beyond and not board.drawing and not board.is_processing_input(), "a line runs out over the edge, and ends where the finger leaves the screen")
	_touch(child, _seen_at(child, _on(board, Vector2(.3, -.3))), true)
	var lifted := InputEventMouseMotion.new()
	lifted.position = _seen_at(child, _on(board, Vector2(0, -.3)))
	child.get_viewport().push_input(lifted, true)
	suite.check(not board.drawing and not board.slate.has_near(Vector2(0, -.3), .04), "a finger lifted somewhere else draws no further when it comes back")

	# The brush.
	for x in 6:
		board._print(Vector2(-.5 + .2 * x, .28 - .56 * (x % 2)))
	var full: float = board.slate.touched()
	await _afresh(suite, world, board)
	_tap_in(board, child)
	_tap_on(board, child, Flour.REST)
	var was: Vector2 = board.brush_at
	var jolt := 0.0
	var off := 0.0
	var took := 0.0
	for i in 60 * 5:
		_run(board)
		jolt = maxf(jolt, was.distance_to(board.brush_at))
		was = board.brush_at
		off = maxf(off, maxf(absf(was.x) - Flour.TABLE.x / 2.0, absf(was.y) + Flour.BRUSH.y - Flour.TABLE.y / 2.0))
		if board._round < 0.0:
			took = i * STEP
			break
	suite.check(took > 2.0 and took < 3.5 and jolt < .04 and off < .02 and board.brush_at.distance_to(Flour.REST) < .001, "a tap on the brush: once round the table in %.1f s, evenly (%.3f m) and never off it, and back to its place" % [took, jolt])
	suite.check(full > .2 and board.slate.touched() < full * .12, "and the flour is smooth again (%d%% touched, then %d%%)" % [roundi(full * 100), roundi(board.slate.touched() * 100)])
	board._strew()
	_touch(child, _seen_at(child, _on(board, Flour.REST)), true)
	for i in 50:
		_move(child, _seen_at(child, _on(board, Flour.REST - Vector2(.016 * i, 0))))
		_run(board)
	_touch(child, _seen_at(child, _on(board, Flour.REST - Vector2(.016 * 50, 0))), false)
	for i in 30:
		_run(board)
	suite.check(board._round < 0.0 and board.brush_at.distance_to(Flour.REST - Vector2(.8, 0)) < .05 and not board.slate.has_near(Flour.DRAWN + Vector2(.31, 0), .1, Slate.HAND), "it comes along with a finger, wipes what it passes over, and stays where it is put down")

	# Mr. Tobias.
	await _afresh(suite, world, board)
	_tap_in(board, child)
	board._strew()
	seed(4)
	for at: Vector2 in [Vector2(.35, -.2), Vector2(-.1, -.28), Vector2(.4, .2)]:
		_tap_on(board, child, at)
	here = child.global_position
	var baker: Wanderer = board._baker
	var home := baker.position
	var near := INF
	var stood := false
	var wrote := false
	took = 0.0
	for i in 60 * 25:
		await suite.get_tree().physics_frame
		near = minf(near, baker.global_position.distance_to(child.global_position))
		stood = stood or board.visit.is_there()
		if stood and not wrote:
			wrote = _draw_now(board, child, Vector2(.1, -.33))
		if stood and not board.visit.is_on():
			took = i * STEP
			break
	suite.check(stood and took > 6.0 and took < 18.0 and near > .5 and board.slate.has_near(Vector2(-.47, .10), .1, Slate.HAND), "Mr. Tobias comes to look, sets his big hand beside the small ones, and goes back to his work (%.0f s, %.1f m from the child)" % [took, near])
	suite.check(wrote and child.global_position.distance_to(here) < .1, "the child draws on meanwhile, and is in nobody's way")
	suite.check(baker.position.distance_to(home) < .9 and baker.routine == null, "he is back at his oven")

	# Leaving, at any point.
	await _afresh(suite, world, board)
	_tap_in(board, child)
	world.rig.snap()
	await suite.frames(1)
	suite.check(not CameraRig.see_through_on, "nothing in the picture is thinned out while the child draws")
	_touch(child, _seen_at(child, _on(board, Vector2(-.2, -.2))), true)
	var held: bool = board.drawing
	GameState.push_mode(GameState.Mode.MENU)
	var ended: bool = not board.drawing and not board.is_processing_input()
	await suite.frames(2)
	suite.check(held and ended and not board.lean.is_over() and CameraRig.see_through_on, "the pause ends the line, and the view goes back")
	GameState.pop_mode(GameState.Mode.MENU)
	await _afresh(suite, world, board)
	_tap_in(board, child)
	world.rig.snap()
	await suite.frames(1)
	var map := MapPanel.new() # straight from here, with its key
	main._overlay_root.add_child(map)
	map.show_map()
	await suite.frames(6)
	suite.check(not board.lean.is_over() and not CameraRig.see_through_on, "the map opened over the drawing shows the valley whole")
	map.close()
	await suite.frames(6)
	suite.check(CameraRig.see_through_on and GameState.is_exploring(), "and what stands in the way steps aside again after it")
	await _afresh(suite, world, board)
	_tap_in(board, child)
	world.rig.snap()
	await suite.frames(1)
	var floor_spot := board.to_global(Vector3(-1.5, 0, -.5))
	_tap(child, floor_spot)
	suite.check(child.walk_goal() != null and not board.drawing, "a tap on the floor beside it means: walk on")
	for i in 60:
		await suite.get_tree().physics_frame
	suite.check(not board.lean.is_over() and CameraRig.see_through_on, "and the view follows")
	child.stop()
	await _stand(suite, world, room, 2.2, 1.9)
	await _afresh(suite, world, board)
	marks = board.slate.marks
	suite.check(_slide(child, _on(board, Vector2.ZERO)) and board.slate.marks == marks and not board.drawing, "a finger that slides over the table from farther off still leads the child")
	await _stand(suite, world, room, 3.72, -1.25, PI)
	_tap_in(board, child)
	_touch(child, _seen_at(child, _on(board, Vector2.ZERO)), true)
	board._process(9.0)
	await suite.frames(6)
	suite.check(_asleep(board) and not board.drawing and CameraRig.see_through_on, "a tablet put away in the middle of a line wakes to a table at rest")
	_tap_in(board, child)
	_tap_on(board, child, Vector2(.3, -.3))
	Days.day_started.emit(76)
	await suite.frames(6)
	suite.check(_asleep(board) and board.slate.marks == 0 and not board.slate.has_near(Vector2(.3, -.3), .06), "a new morning brings fresh flour")

	# What else is there keeps its touches.
	suite.check(not board.use.is_marked() and not board.use in Interaction.nearby() and board.use.finished_today(), "no light, picture or button points at it")
	var lost := []
	var share := 0.0
	BakeryRoom.send_flour()
	await _day(suite, 77)
	for from: Vector2 in [Vector2(0, 2.3), Vector2(2.2, 1.9), Vector2(-2.3, 1.2), Vector2(2.6, 1.7)]:
		await _stand(suite, world, room, from.x, from.y)
		var kept := _keeps_touches(child, board.use)
		lost.append_array(kept.lost)
		share = maxf(share, kept.share)
	suite.check(room._delivery.visible and lost.is_empty() and share < .05, "the door, the stool and the morning's flour keep their touches; the table takes at most %d%% of the view %s" % [roundi(share * 100), lost.slice(0, 4)])
	WorldState.clear_fact("discovery.flour.deliveries")
	await _day(suite, 76)
	await _stand(suite, world, room, 3.72, -1.25, PI)

	# Less motion.
	Settings.set_value("reduced_motion", true)
	_tap_in(board, child)
	await suite.frames(4)
	close = world.rig.camera.global_position.distance_to(board.to_global(Vector3.UP * Flour.HIGH))
	suite.check(board.lean.is_over() and absf(close - Flour.VIEW.distance) < .3, "with Less motion the view is there at once, and as near (%.1f m)" % close)
	for at: Vector2 in [Vector2(.35, -.2), Vector2(-.1, -.28), Vector2(.4, .2)]:
		_tap_on(board, child, at)
	_run(board)
	suite.check(board.slate.marks >= 3 and not board._dust.visible and not board.visit.is_on(), "hands appear without a puff")
	await _afresh(suite, world, board)
	suite.check(board.slate.has_near(Vector2(-.47, .10), .1, Slate.HAND), "and when the child has gone, Mr. Tobias has been there")
	_tap_in(board, child)
	_tap_on(board, child, Flour.REST)
	suite.check(board._round < 0.0 and board.brush_at.distance_to(Flour.REST) < .001 and board.slate.touched() < .1, "the brush has done its work at once")
	Settings.set_value("reduced_motion", false)
	board.settle()
	await suite.frames(6)
	suite.check(_asleep(board) and _memory() == saved, "flour leaves nothing in the save or the journal")
	await _day(suite, 100)
	suite.check(not board.visible and board.slate == null and _at_rest(board), "and in winter the table is only a table again")


# --- Winter: pictures on the window ---------------------------------------------

static func window_pictures(suite: Node, main: Main) -> void:
	const Pane := preload("res://scripts/world/wonders/window_pictures.gd")
	const Slate := preload("res://scripts/world/wonders/slate.gd")
	var world := main.world
	var child := world.player
	var home: Region = world.regions.home
	var pane: Pane = home.get_node("WindowPictures")
	var stand := pane.to_global(Pane.STAND)
	await _day(suite, 50)
	await _stand(suite, world, home, .2, .6)
	world.settle()
	suite.check(not pane.visible and pane.slate == null and pane.outside == null and _at_rest(pane) and child._thing_at(_seen_at(child, _on(pane, Vector2(.29, 0)))) != pane.use, "in summer it is only a window, and keeps no picture")
	await _day(suite, 100)
	await _stand(suite, world, home, .2, .6)
	pane.settle()
	await suite.frames(6)
	var saved := _memory()
	var sight: float = child.camera.far
	suite.check(pane.visible and pane.slate.marks == 0 and pane.slate.has_near(Vector2(.29, .03), .12, Slate.LINE) and not pane.slate.has_near(Vector2(-.3, 0), .15), "in winter it has misted over, and somebody has drawn a little something")
	suite.check(_asleep(pane) and _drawn(pane) == 1 and pane.outside.render_target_update_mode == SubViewport.UPDATE_DISABLED, "nothing works, it is drawn in one go, and nobody draws the valley for it")

	# The first tap: the child walks over and rubs a round clear.
	var spot := Vector2(-.28, .33)
	_tap(child, _on(pane, spot))
	suite.check(child.walk_goal() != null and pane.slate.marks == 0 and pane.outside.render_target_update_mode == SubViewport.UPDATE_ONCE, "from the middle of the room the child walks over first, and the view outside is made once")
	for i in 500:
		if pane.slate.marks > 0 and pane._rub < 0.0:
			break
		await suite.get_tree().physics_frame
	suite.check(pane.slate.marks == 1 and child.global_position.distance_to(stand) < .4 and pane.slate.has_near(spot, .05, Slate.LINE) and pane.slate.has_near(spot + Vector2(.07, 0), .05, Slate.LINE), "and rubs a round clear just where the finger was")
	for i in 200:
		await suite.get_tree().process_frame
	world.rig.snap()
	_run(pane)
	var close := child.camera.global_position.distance_to(_on(pane, Vector2.ZERO))
	suite.check(pane.lean.is_over() and close < Pane.VIEW.distance + .35 and close > Pane.VIEW.distance - .35 and absf(wrapf(child.rotation.y, -PI, PI)) < .1, "the view leans in (%.1f m), and the child faces the window" % close)
	suite.check(pane._is_all_wall(child.camera) and child.camera.far <= 40.0 and sight > 100.0, "the wall fills the picture, so the village behind it is not drawn meanwhile (%.0f m instead of %.0f)" % [child.camera.far, sight])

	# A finger draws.
	var here := child.global_position
	pane._greet()
	var way := PackedVector2Array()
	for i in 41:
		way.append(Vector2.from_angle(PI * i / 40.0) * .13 + Vector2(-.28, -.06))
	await _draw(suite, pane, child, way)
	suite.check(pane.slate.marks == 1 and [0, 20, 40].all(func(i: int) -> bool: return pane.slate.has_near(way[i], .05, Slate.LINE)) and not pane.slate.has_near(Vector2(-.28, -.06), .06), "it leaves a line where it went, and nowhere else")
	suite.check(child.global_position.distance_to(here) < .02 and not child._steering and not child._pointer_held and not pane.drawing, "and the child stays")
	pane._greet()
	_touch(child, _seen_at(child, _on(pane, Vector2(.3, -.3))), true)
	for x in 14:
		_move(child, _seen_at(child, _on(pane, Vector2(.3 + .08 * x, -.3))))
	for x in 14:
		_move(child, _seen_at(child, _on(pane, Vector2(1.34 - .08 * x, -.38))))
	var again: bool = pane.drawing and pane.slate.has_near(Vector2(.34, -.38), .06, Slate.LINE)
	_touch(child, _seen_at(child, _on(pane, Vector2(.3, -.38))), false)
	suite.check(again and not pane.drawing and child.global_position.distance_to(here) < .02, "a line may run over the curtain and the wall, and come back")

	# Taps: a dot; on a clear place the child breathes, and there is mist again.
	pane._greet()
	var dot := Vector2(-.3, -.35)
	_tap_on(pane, child, dot)
	var there: bool = pane.slate.has_near(dot, .05, Slate.LINE)
	_tap_on(pane, child, dot)
	for i in 60:
		_run(pane)
	suite.check(there and not pane.slate.has_near(dot, .07), "a tap leaves a dot; another on the same place breathes on the glass, and the dot is gone")
	_tap_on(pane, child, dot)
	suite.check(pane.slate.has_near(dot, .05, Slate.LINE), "and there is room for a new one")
	pane._greet()
	var rests := Vector2(-.25, .02)
	_touch(child, _seen_at(child, _on(pane, rests)), true)
	for i in 40:
		_run(pane)
	var rested: bool = pane.slate.has_near(rests, .05, Slate.HAND) and pane.drawing
	_touch(child, _seen_at(child, _on(pane, rests)), false)
	suite.check(rested and pane.slate.has_near(rests, .05, Slate.HAND) and pane._breath < 0.0, "a finger that rests there leaves a whole hand")

	# Drumming fingers.
	await _afresh(suite, world, pane)
	_tap_in(pane, child)
	var painted := [0]
	var count := func() -> void: painted[0] += 1
	pane.slate._ink.draw.connect(count)
	for i in 60:
		_tap_on(pane, child, Vector2(.4 * sin(i * 1.7), .4 * cos(i * 2.3)))
		await suite.get_tree().process_frame
	pane.slate._ink.draw.disconnect(count)
	suite.check(painted[0] > 10 and painted[0] <= 32 and child.global_position.distance_to(here) < .05 and pane._drops.size() <= Pane.DROPS, "sixty taps in a second are painted in %d goes, and lead nobody away" % painted[0])

	# Drops run down to the foot of their pane, and stop.
	for from: Vector2 in [Vector2(.1, .4), Vector2(-.4, .1), Vector2(.4, -.22)]:
		pane._greet()
		pane._drops.clear()
		pane._drip(from, 2.0, .2)
		var lowest := from.y
		var ran := 0
		while not pane._drops.is_empty() and ran < 60 * 20:
			_run(pane)
			ran += 1
			if not pane._drops.is_empty():
				lowest = minf(lowest, pane._drops[0].at.y)
		var foot: float = pane._foot(from.y)
		suite.check(lowest < foot + .03 and lowest >= foot - .01 and ran > 60, "a drop from %.2f m runs down to %.2f, the foot of its pane, in %.0f s" % [from.y, lowest, ran * STEP])

	# The mist comes back, but not while somebody draws.
	await _afresh(suite, world, pane)
	_tap_in(pane, child)
	_touch(child, _seen_at(child, _on(pane, Vector2(-.3, 0))), true)
	_move(child, _seen_at(child, _on(pane, Vector2(-.1, .1))))
	for i in 60 * 12:
		_run(pane)
	var kept: bool = pane.drawing and pane._returned == 0
	_touch(child, _seen_at(child, _on(pane, Vector2(-.1, .1))), false)
	for i in 60 * 4:
		_run(pane)
	kept = kept and pane._returned == 0 and pane.slate.has_near(Vector2(-.2, .05), .05)
	var half := 0
	var gone := 0
	for i in 60 * 80:
		_run(pane)
		if half == 0 and not pane.slate.has_near(Vector2(-.2, .05), .05):
			half = i
		if pane.slate.marks == 0:
			gone = i
			break
	suite.check(kept and half > 60 * 12 and gone > half and gone < 60 * 60, "the mist waits while somebody draws and a little longer, and is all back %.0f s after the last touch" % (4 + gone * STEP))
	for i in 60 * 40:
		_run(pane)
	suite.check(_asleep(pane) and not pane.lean.is_over() and child.camera.far == sight, "then the view goes back, and the window rests")

	# The valley is drawn again only when its light has changed, or on a new visit.
	await _afresh(suite, world, pane)
	_tap_in(pane, child)
	pane._look_out()
	pane.outside.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in 4:
		_tap_on(pane, child, Vector2(-.4 + .2 * i, .3))
		_run(pane)
	var once: bool = pane.outside.render_target_update_mode == SubViewport.UPDATE_DISABLED
	var evening := world.evening
	world.set_evening(1.0)
	pane._look_out()
	suite.check(once and pane.outside.render_target_update_mode == SubViewport.UPDATE_ONCE, "one picture of the valley does for all of it; in the evening light there is a new one")
	var air: Environment = pane._eye.environment
	suite.check(air.adjustment_enabled == world.environment.adjustment_enabled and air.glow_enabled == world.environment.glow_enabled and air.adjustment_saturation == 1.0, "it is drawn the way the garden is, so that no material needs a second program for it")
	world.set_evening(evening)

	# Leaving, at any point.
	await _afresh(suite, world, pane)
	_tap_in(pane, child)
	world.rig.snap()
	await suite.frames(1)
	_touch(child, _seen_at(child, _on(pane, Vector2(-.2, -.2))), true)
	var held: bool = pane.drawing and not CameraRig.see_through_on and child.camera.far < sight
	GameState.push_mode(GameState.Mode.MENU)
	var ended: bool = not pane.drawing and not pane.is_processing_input()
	await suite.frames(3)
	suite.check(held and ended and not pane.lean.is_over() and CameraRig.see_through_on and child.camera.far == sight, "the pause ends the line, the view goes back, and one sees as far as ever")
	GameState.pop_mode(GameState.Mode.MENU)
	await _afresh(suite, world, pane)
	_tap_in(pane, child)
	world.rig.snap()
	await suite.frames(1)
	_tap(child, home.to_global(Vector3(.45, .1, -1.75)))
	suite.check(child.walk_goal() != null and not pane.drawing, "a tap on the floor beside it means: walk on")
	for i in 60:
		await suite.get_tree().physics_frame
	suite.check(not pane.lean.is_over() and child.camera.far == sight, "and the view follows")
	child.stop()
	await _stand(suite, world, home, .2, .6)
	await _afresh(suite, world, pane)
	suite.check(_slide(child, _on(pane, Vector2.ZERO)) and pane.slate.marks == 0 and not pane.drawing, "a finger that slides over the window from farther off still leads the child")
	_tap_in(pane, child)
	_touch(child, _seen_at(child, _on(pane, Vector2(-.2, 0))), true)
	pane._process(9.0)
	await suite.frames(6)
	suite.check(_asleep(pane) and not pane.drawing and pane.slate.marks == 0 and child.camera.far == sight, "a tablet put away in the middle of a line wakes to a misted window")
	_tap_in(pane, child)
	_tap_on(pane, child, Vector2(-.3, -.3))
	Days.day_started.emit(100)
	await suite.frames(6)
	suite.check(_asleep(pane) and pane.slate.marks == 0 and not pane.slate.has_near(Vector2(-.3, -.3), .06) and pane.slate.has_near(Vector2(.29, .03), .12), "a new morning brings new mist, and another little drawing")

	# By itself: a drop now and then.
	await _stand(suite, world, home, .2, .6)
	pane._rest_until = 0
	pane.stir()
	var first: int = pane._drops.size()
	pane.stir()
	suite.check(pane.is_in_group(&"wonders") and first == 1 and pane._drops.size() == 1 and pane._greeting, "when somebody comes in a drop runs down, but not one after another")
	for i in 60 * 14:
		_run(pane)
	suite.check(pane._drops.is_empty() and _asleep(pane) and pane.slate.marks == 0 and pane.slate.has_near(Vector2(.29, .03), .12), "and it rests again, with the little drawing still there")

	# What else is there keeps its touches.
	suite.check(not pane.use.is_marked() and not pane.use in Interaction.nearby() and pane.use.finished_today(), "no light, picture or button points at it")
	var lost := []
	var share := 0.0
	for from: Vector2 in [Vector2(.2, .6), Vector2(-2.9, -.5), Vector2(2.75, -1.6), Vector2(0, 2.0), Vector2(.9, -1.4), Vector2(-.75, -1.9)]:
		await _stand(suite, world, home, from.x, from.y)
		var got := _keeps_touches(child, pane.use)
		lost.append_array(got.lost)
		share = maxf(share, got.share)
	suite.check(lost.is_empty() and share < .06, "bed, calendar, supper and stove keep their touches; the window takes at most %d%% of the view %s" % [roundi(share * 100), lost.slice(0, 4)])

	# At Christmas the little tree stands before half of it.
	Settings.set_value(Christmas.KEY, true)
	for i in 300:
		if world.christmas.is_done():
			break
		await suite.frames(1)
	await suite.frames(6)
	await _stand(suite, world, home, .2, .6)
	pane.settle()
	_tap(child, _on(pane, Vector2(.40, .05)))
	for i in 600:
		if pane.slate.marks > 0:
			break
		await suite.get_tree().physics_frame
	suite.check(pane.slate.marks == 1 and child.global_position.distance_to(pane.to_global(Pane.BY_TREE)) < .4, "at Christmas the child stands beside the little tree")
	child.teleport(pane.to_global(pane.snug) + Vector3.UP * .05, 0.0)
	await suite.frames(2)
	world.rig.snap()
	_run(pane)
	var bells: Interactable = world.find_child("ChristmasHome", true, false).carol
	var on_tree := []
	for y: float in [.5, 1.0, 1.4]:
		child._pointer_held = true
		child._press_at = _seen_at(child, home.to_global(ChristmasHome.TREE + Vector3.UP * y))
		on_tree.append(child._thing_at(child._press_at) == bells)
	var on_glass := []
	for at: Vector2 in [Vector2(.3, .3), Vector2(.3, 0), Vector2(.3, -.3), Vector2(-.1, .3), Vector2(-.1, 0)]:
		child._press_at = _seen_at(child, _on(pane, at))
		on_glass.append(child._thing_at(child._press_at) == pane.use)
	child._pointer_held = false
	suite.check(pane.lean.is_over() and not on_tree.has(false) and not on_glass.has(false), "a finger on the tree still rings its bells, and one on the glass draws %s %s" % [on_tree, on_glass])
	pane.settle()
	Settings.set_value(Christmas.KEY, false)
	await suite.frames(6)

	# Less motion.
	await _stand(suite, world, home, 1.13, -2.28)
	Settings.set_value("reduced_motion", true)
	_tap_in(pane, child)
	await suite.frames(4)
	close = child.camera.global_position.distance_to(_on(pane, Vector2.ZERO))
	suite.check(pane.lean.is_over() and absf(close - Pane.VIEW.distance) < .35, "with Less motion the view is there at once, and as near (%.1f m)" % close)
	pane.arrived(Vector2(-.28, 0))
	suite.check(pane._rub < 0.0 and pane.slate.has_near(Vector2(-.21, 0), .05, Slate.LINE), "the round is clear at once")
	_tap_on(pane, child, Vector2(-.28, 0))
	pane.stir()
	pane._drip(Vector2(.1, .4), .3, .1)
	suite.check(pane._breath < 0.0 and not pane.slate.has_near(Vector2(-.28, 0), .06) and pane._drops.is_empty(), "so is the breath, and nothing runs down")
	Settings.set_value("reduced_motion", false)
	pane.settle()
	await suite.frames(6)
	suite.check(_asleep(pane) and child.camera.far == sight and _memory() == saved, "pictures on the window leave nothing in the save or the journal")
	await _day(suite, 130)
	suite.check(not pane.visible and pane.slate == null and pane.outside == null and pane.haze == null and _at_rest(pane), "and in spring it is only a window again")


# --- What holds for all of them -------------------------------------------------

static func all_six(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var free: Node = world.get_node("FreeTime")
	var saved := _memory()
	var all := {}
	for one: Array in [
		# Where, which, on what day; from where one sees it, and from where one plays.
		["home", "LadybugBoat", 5, Vector2(-3.0, 6.2), Vector2(-5.62, 3.98), 0.0],
		["valley", "BlossomShower", 5, Vector2(-20.0, 5.6), Vector2(-23.78, 3.12), -PI / 2.0],
		["village", "FountainFish", 50, Vector2(0, 5.0), Vector2(0, 2.6), 0.0],
		["lake", "LakeStones", 50, Vector2(5.0, 5.8), Vector2(7.6, 4.5), -PI / 2.0],
		["village_bakery", "FlourBoard", 76, Vector2(0, 2.3), Vector2(3.72, -1.25), PI],
		["home", "WindowPictures", 100, Vector2(.2, .6), Vector2(1.15, -2.28), 0.0],
	]:
		var place: Region = world.regions[one[0]]
		var toy: Node3D = place.get_node(one[1])
		all[toy] = one[2]
		await _day(suite, one[2])
		await _stand(suite, world, place, one[3].x, one[3].y)
		await _afresh(suite, world, toy)
		await suite.frames(6)
		free._last = null
		var first: Node3D = free.next_to_stir()
		free._last = first
		var in_turn: bool = toy in [first, free.next_to_stir()]
		toy._rest_until = 0
		toy.stir()
		var woke := not _asleep(toy)
		var seconds := 0.0
		while not _asleep(toy) and seconds < 40.0:
			_run(toy)
			seconds += STEP
		toy.stir()
		suite.check(in_turn and woke and _asleep(toy) and seconds < 20.0, "in free time the %s stirs in its turn, rests again after %.0f s, and leaves it at that %s" % [one[1], seconds, [in_turn, woke]])

		await _stand(suite, world, place, one[4].x, one[4].y, one[5])
		var room: bool = world.rig.indoors()
		Settings.set_value("reduced_motion", true)
		toy.use.set("_look", Vector3.ZERO)
		toy.use.action.call()
		await suite.frames(4)
		var frame: Dictionary = toy.lean._frame
		var at: Vector3 = frame.get("room_center", toy.lean._stood + frame.get("beyond", Vector3.ZERO))
		var near := child.camera.global_position.distance_to(at)
		var soon: bool = world.rig.soon_drawn()
		suite.check(toy.lean.is_over() and absf(near - frame.distance) < .35, "with Less motion the view of the %s is there at once, and as near as it should be (%.1f m)" % [one[1], near])
		Settings.set_value("reduced_motion", false)
		toy.settle()
		await suite.frames(2)
		suite.check(soon and world.rig.soon_drawn() == room, "and while it leans in, how soon it is drawn says nothing about the valley")
	for toy: Node3D in all:
		await _day(suite, all[toy] + (50 if all[toy] < 100 else -50))
		suite.check(not toy.is_in_group(&"wonders") and not toy.use.enabled, "out of its season the %s takes no turn" % toy.name)
	suite.check(_memory() == saved, "and nothing of it all is kept")


## A place on something to draw on, in the world.
static func _on(board: Node3D, at: Vector2) -> Vector3:
	return board.sheet.to_global(Vector3(at.x, at.y, 0))


## Beside it already, with the view leaning in, as after the first tap.
static func _tap_in(board: Node3D, child: Player) -> void:
	child.teleport(board.to_global(board.snug) + Vector3.UP * .05, board.facing)
	board.look_closely()
	board.set_process(true)
	(child.camera.get_parent() as CameraRig).snap()


## A finger or the mouse, all the way through the game's own input.
static func _touch(child: Player, at: Vector2, down: bool) -> void:
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = down
	touch.position = at
	touch.global_position = at
	touch.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	child.get_viewport().push_input(touch, true)


static func _move(child: Player, at: Vector2) -> void:
	var slide := InputEventMouseMotion.new()
	slide.position = at
	slide.global_position = at
	slide.button_mask = MOUSE_BUTTON_MASK_LEFT
	child.get_viewport().push_input(slide, true)


static func _tap_on(board: Node3D, child: Player, at: Vector2) -> void:
	_touch(child, _seen_at(child, _on(board, at)), true)
	_touch(child, _seen_at(child, _on(board, at)), false)


static func _draw(suite: Node, board: Node3D, child: Player, way: PackedVector2Array) -> void:
	_touch(child, _seen_at(child, _on(board, way[0])), true)
	for at in way:
		_move(child, _seen_at(child, _on(board, at)))
	_touch(child, _seen_at(child, _on(board, way[-1])), false)
	await suite.frames(1)


## A short line while something else goes on there. Says whether it is there.
static func _draw_now(board: Node3D, child: Player, at: Vector2) -> bool:
	_touch(child, _seen_at(child, _on(board, at)), true)
	_move(child, _seen_at(child, _on(board, at + Vector2(.1, 0))))
	_touch(child, _seen_at(child, _on(board, at + Vector2(.1, 0))), false)
	return board.slate.has_near(at + Vector2(.08, 0), .05, board.slate.LINE)


## One frame for a toy and whatever moves in it.
static func _run(toy: Node3D, delta := STEP) -> void:
	for part: Node in [toy] + toy.find_children("*", "", true, false):
		if part.is_processing() and part.get_script() != null and part.has_method("_process"):
			part._process(delta)


static func _day(suite: Node, n: int) -> void:
	Days.current_day = n
	Days.day_started.emit(n)
	await suite.frames(3)


static func _stand(suite: Node, world: World, place: Node3D, x: float, z: float, yaw := 0.0) -> void:
	var at := place.to_global(Vector3(x, 0, z))
	if at.x < 900.0: # out of doors
		at.y = Terrain.height(at.x, at.z)
	world.player.teleport(at + Vector3.UP * .05, yaw)
	await suite.frames(4)
	world.rig.snap()
	await suite.get_tree().physics_frame


## The toy at rest, and the view back where it was.
static func _afresh(suite: Node, world: World, toy: Node3D) -> void:
	toy.settle()
	await suite.frames(1)
	world.rig.snap()
	await suite.frames(1)


static func _seen_at(child: Player, at: Vector3) -> Vector2:
	return child.camera.unproject_position(at)


static func _finger(child: Player, at: Vector2, down: bool) -> void:
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = down
	touch.position = at
	if down:
		child._unhandled_input(touch)
	else:
		child._input(touch)


static func _tap(child: Player, at: Vector3) -> void:
	var where := _seen_at(child, at)
	_finger(child, where, true)
	_finger(child, where, false)


## A finger that lands on it and slides on. Says whether it led the child.
static func _slide(child: Player, at: Vector3) -> bool:
	var where := _seen_at(child, at)
	_finger(child, where, true)
	var slide := InputEventMouseMotion.new()
	slide.position = where + Vector2(70, 10)
	child._input(slide)
	var steering := child._steering
	_finger(child, where + Vector2(70, 10), false)
	child.stop()
	return steering


## Goes over the whole view with a finger, with the plaything and without. A
## finger on anything that was there before (and to a finger nothing is smaller
## than TAP_LEAST) must still mean that.
static func _keeps_touches(child: Player, use: Interactable, across := 32, down := 18) -> Dictionary:
	var view := child.camera.get_viewport().get_visible_rect().size
	var lost := []
	var mine := 0
	var was := use.enabled
	for i in across * down:
		var at := view * Vector2((i % across + .5) / across, (i / across + .5) / down)
		use.enabled = false
		var before := child._thing_at(at)
		use.enabled = true
		var after := child._thing_at(at)
		if after == use:
			mine += 1
			if before != null and before.patches(child.camera).any(func(p: Rect2) -> bool: return Interaction._at_least(p, Interaction.TAP_LEAST * view.y).has_point(at)):
				lost.append("%s at %s" % [before.prompt, Vector2i(at)])
	use.enabled = was
	return {"lost": lost, "share": float(mine) / (across * down)}


## Asleep: nothing of it is drawn, and nothing of it works.
static func _at_rest(toy: Node3D) -> bool:
	for part: Node in [toy] + toy.find_children("*", "", true, false):
		if part.is_processing() and not part is AudioStreamPlayer3D or part is GeometryInstance3D and (part as Node3D).is_visible_in_tree():
			return false
	return true


## Nothing of it works. What there is to see of it lies still.
static func _asleep(toy: Node3D) -> bool:
	for part: Node in [toy] + toy.find_children("*", "", true, false):
		if part.is_processing() and part.get_script() != null:
			return false
	return true


static func _drawn(toy: Node3D) -> int:
	return toy.find_children("*", "GeometryInstance3D", true, false).filter(func(part: GeometryInstance3D) -> bool: return part.is_visible_in_tree()).size()


## What a play must never touch: the child's garden, and the pages of the journal.
## (The clock of the free play before the evening runs on, whatever a child does.)
static func _memory() -> Array:
	var garden := WorldState.to_save().duplicate()
	garden.erase("valley.free_play")
	return [garden.hash(), Journal.entries().size()]
