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
	for discovery: Callable in [fountain_fish]:
		await discovery.call(suite, main)
	randomize()
	Settings.set_value("reduced_motion", still)
	main.quit_to_title()
	await suite.frames(2)
	main.queue_free()
	await suite.frames(2)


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
	suite.check(pool.rings.get_child_count() == 2 and pool.rings._rings.multimesh.instance_count == pool.Rings.RINGS and child.global_position.distance_to(here) < .1, "no amount of splashing makes more rings or moves the child")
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


## What a play must never touch: the child's garden, and the pages of the journal.
static func _memory() -> Array:
	return [WorldState.to_save().hash(), Journal.entries().size()]
