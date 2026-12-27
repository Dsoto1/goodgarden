extends RefCounted
## The end of a day: free time first, then the sun goes down, the village goes
## home while the evening is golden, and the night comes. Nothing closes.

const DayLight := preload("res://scripts/world/day_light.gd")
const Family := preload("res://scripts/family.gd")
const Round := preload("res://scripts/world/neighbour_day.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	_clock(suite)
	_market(suite, world)
	_light(suite, world)
	_home(suite, world)
	await _village(suite, world)
	_quietly(suite, world)
	_nobody_is_sent_away(suite, world)
	await _family(suite, world)
	await _cat(suite, main)
	_notices(suite, main)
	Settings.set_value("reduced_motion", still)
	_morning(world, 2)


## Measure the art after the fixed scenery has been combined. The cloth
## needs a separate height for each arrangement, even on an empty day.
static func _market(suite: Node, world: World) -> void:
	var square: Region = world.regions.village
	var fruit: MeshInstance3D = square._shared_apples
	var old: Variant = WorldState.get_fact("harvest.apples")
	var day := Days.current_day
	var fits := true
	for groups: Array in square.goods:
		if groups.size() < 3:
			fits = false
		for item: Array in groups:
			var box: Rect2 = item[0]
			if not Rect2(-.9, -.35, 1.8, .7).encloses(box) or item[1] > 1.44:
				fits = false
	suite.check(fits and square.goods.size() == 4, "four stalls leave the hems of the night cloth clear")
	suite.check(fruit.mesh != null and fruit.mesh.get_surface_count() == 1, "the neighbours' apples can appear after static batching")
	Days.current_day = 71
	WorldState.set_fact("harvest.apples", 71)
	square.sync_with_world()
	suite.check(not fruit.visible, "the picking day itself still has the regular fruit display")
	for d in [72, 74, 75]:
		Days.current_day = d
		square.sync_with_world()
		suite.eq(fruit.visible, d <= 74, "the neighbours' share lasts three mornings (day %d)" % d)
	WorldState.clear_fact("harvest.apples")
	Days.current_day = 72
	square.sync_with_world()
	suite.check(not fruit.visible, "without picking, the stall has no gift")
	Days.current_day = day
	if old != null:
		WorldState.set_fact("harvest.apples", old)
	square.sync_with_world()
	var traces := square.get_node("TradeTraces") as MeshInstance3D
	_morning(world, 7)
	suite.check(not traces.visible, "rain washes the two doorsteps clean")
	_morning(world, 2)
	suite.check(traces.visible and not traces.is_processing(), "dry doorsteps share one still surface")


static func _clock(suite: Node) -> void:
	for free: bool in [false, true]:
		var day := DayLight.daylight(free)
		suite.check(DayLight.evening(day, free) == 0.0 and DayLight.evening(day + DayLight.SUNSET, free) == 1.0, "the sun takes its time to go down (free day %s)" % free)
		suite.check(DayLight.night(DayLight.golden_until(free), free) == 0.0 and DayLight.night(DayLight.over(free), free) == 1.0, "then the evening stays golden before the night comes")
		var last := -1.0
		var grows := true
		for t in range(0, 1200, 10):
			grows = grows and DayLight.lamps(t, free) >= last
			last = DayLight.lamps(t, free)
		suite.check(grows and DayLight.lamps(day, free) == 0.0 and last == 1.0, "and the lamps come on one by one in between")
	suite.check(DayLight.daylight(true) > DayLight.daylight(false) and DayLight.over(false) > 600.0, "a day without work is longer, and no evening is over in a hurry")


## The light follows the clock, is kept with the garden, and stops for menus.
static func _light(suite: Node, world: World) -> void:
	_morning(world, 2)
	suite.check(world.free_play < 0.0 and world.evening == 0.0 and world.night == 0.0, "with work left it stays day")
	for k in 40:
		world._process(1.0)
	suite.check(world.free_play < 0.0 and world.evening == 0.0, "however long the child plays")
	world.begin_free_play()
	_play(world, DayLight.AFTERNOON - 2.0)
	suite.check(world.evening == 0.0, "after the work there is a whole afternoon")
	_play(world, DayLight.SUNSET * 0.5)
	suite.check(world.evening > 0.3 and world.evening < 0.7 and world.night == 0.0, "then the sun goes down")
	var gold := world.sun.rotation
	_play(world, DayLight.SUNSET + 30.0)
	suite.check(world.evening == 1.0 and not world.sun.rotation.is_equal_approx(gold) and world.lamps > 0.1 and world.lamps < 0.9, "the shadows grow long and some of the windows are lit")
	GameState.push_mode(GameState.Mode.MENU)
	var was := world.free_play
	world._process(60.0)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(world.free_play == was, "menus do not use up the evening")
	var kept: Variant = WorldState.get_fact(DayLight.PLAYED)
	suite.check(kept is Dictionary and kept.day == Days.current_day and absf(float(kept.seconds) - world.free_play) < 1.1, "the hour is kept with the garden")
	world.free_play = -1.0
	world.evening = 0.0
	world._prepare_evening()
	suite.check(world.evening == 1.0 and absf(world.free_play - was) < 1.1, "a child who comes back finds the light they left")
	_play(world, DayLight.over(false))
	suite.check(world.night == 1.0 and world.sun.light_color.b > world.sun.light_color.r and world.sun.light_energy > 0.1, "the night has a moon to see by")
	suite.check(GameState.is_exploring() and world.free_play >= DayLight.over(false), "and nobody is sent to bed")
	Days.current_day += 1
	Days.day_started.emit(Days.current_day)
	suite.check(world.evening == 0.0 and world.night == 0.0 and world.lamps == 0.0, "a new day begins in the morning light")


## What asks a child to come home is a lamp by the bed and a small moon.
static func _home(suite: Node, world: World) -> void:
	var glow := world.regions.home.get_node("BedLight") as Node3D
	_morning(world, 2)
	suite.check(not glow.visible, "by day the bed is only a bed")
	world.begin_free_play()
	_at(world, DayLight.golden_until(false) + 20.0)
	suite.check(glow.visible, "at night the bedside lamp falls on the quilt")
	_morning(world, 3)
	suite.check(not glow.visible, "until the morning")


## The neighbours put their things away and walk home, one after another.
static func _village(suite: Node, world: World) -> void:
	var town := world.get_node("VillageEvening")
	var market: Region = world.regions.village
	_morning(world, 2)
	world.set_mood("outdoor")
	world.player.teleport(market.to_global(Vector3(0, 0, 7.0)), 0)
	await suite.frames(3)
	world.begin_free_play()
	_at(world, DayLight.AFTERNOON + 5.0)
	town._arrange(false)
	suite.check(town.covered.is_empty() and town._people.values().all(func(p: Round) -> bool: return p.homeward == null and not p.gone), "when the sun begins to sink everybody is still about")
	# Mrs. Ruth's visitor is the first to go.
	var first: Round = town._people["0"]
	_at(world, DayLight.AFTERNOON + 27.0)
	town._arrange(false)
	suite.check(first.homeward != null and town._people.values().filter(func(p: Round) -> bool: return p.homeward != null).size() == 1, "one neighbour sets out first")
	var from := first.actor.global_position
	var strides := 0.0
	var jumped := false
	var bagged := false
	for step in 1600:
		var was := first.actor.global_position
		first.actor._process(0.05)
		var on := was.distance_to(first.actor.global_position)
		strides += on
		jumped = jumped or on > 0.12
		bagged = bagged or first._prop != null
		if first.gone:
			break
	suite.check(first.gone and not first.actor.visible and strides > 4.0 and not jumped, "walks all the way, without a jump (%.1f m)" % strides)
	suite.check(town.covered.has(1) and (town.covers[1] as Node3D).visible and (bagged or first.model._carrying), "lays a cloth over the vegetables on the way and takes a sack along")
	var door: Dictionary = town._door(town.PLAN["0"][2])
	suite.check(first.actor.global_position.distance_to(door["in"]) < 0.4 and from.distance_to(door["in"]) > 3.0, "and is gone at the door of their own house")
	var cloth := (town.covers[1] as Node3D).get_node("Cloth") as MeshInstance3D
	var top := cloth.mesh.get_aabb().end.y
	var highest := 0.0
	for thing: Array in market.goods[1]:
		highest = maxf(highest, thing[1])
	suite.check(top > highest and top < highest + 0.1 and cloth.mesh.get_faces().size() / 3 < 1000, "the cloth lies on the goods and hides them")
	# The child wants something from the bread stall after all.
	town.cover(0, true)
	suite.check(town.covered.has(0), "the bread is covered as well")
	get_tree(suite).call_group("village_evening", "uncover", 0)
	suite.check(not town.covered.has(0), "and uncovered again for whoever still needs some")
	# Later, all of them.
	_at(world, DayLight.over(false))
	for step in 600:
		town._arrange(false)
		for p: Round in town._people.values():
			for k in 4:
				if not p.gone:
					p.actor._process(0.05)
	var about: Array = town._people.keys().filter(func(id: String) -> bool: return not town._people[id].gone)
	suite.eq(about, [], "when the night has come all of them are at home")
	suite.check(town._birds.all(func(b: Array) -> bool: return not b[0].is_processing()), "the birds have gone up to roost")
	var talks: Array = town._people.values().filter(func(p: Round) -> bool: return p.talk != null and p.talk.enabled)
	suite.check(talks.is_empty() and town._people.values().all(func(p: Round) -> bool: return p.actor.get_children().all(func(c: Node) -> bool: return not c is StaticBody3D or c.collision_layer == 0)), "nobody unseen stands in the way or answers a tap")
	world.place_npcs()
	suite.check(not world.npcs.miriam.visible, "Miss Miriam stays in, too")
	_morning(world, 3)
	town._morning()
	suite.check(town._people.values().all(func(p: Round) -> bool: return not p.gone and p.actor.visible and p.actor.process_mode == Node.PROCESS_MODE_INHERIT), "in the morning they are all up again")
	suite.check(town.covered.is_empty() and town.covers.values().all(func(c: Node3D) -> bool: return not c.visible) and town._birds.all(func(b: Array) -> bool: return b[0].is_processing()), "the stalls are open and the birds are down in the square")
	suite.check(world.npcs.miriam.visible and world.npcs.miriam.talk.enabled and town._people["tobias"].talk.enabled, "and glad to talk")


## Whoever comes late, is far away or likes Less motion sees no one hurry.
static func _quietly(suite: Node, world: World) -> void:
	var town := world.get_node("VillageEvening")
	_morning(world, 2)
	world.begin_free_play()
	world.free_play = DayLight.golden_until(false)
	town._morning()
	suite.check(town._people.values().all(func(p: Round) -> bool: return p.gone) and town.covered.size() == 4, "a garden opened late in the evening is already at rest")
	town._morning()
	suite.check([0, 1, 2, 3].all(func(i: int) -> bool: return town.covered.has(i) and town.covers[i].visible), "every stall lies under its cloth, however often it is looked at")
	_morning(world, 3)
	town._morning()
	Settings.set_value("reduced_motion", true)
	world.player.teleport(world.regions.village.to_global(Vector3(0, 0, 6)), 0)
	world.begin_free_play()
	world.free_play = DayLight.AFTERNOON + 100.0
	town._arrange(false)
	suite.check(town._people.values().all(func(p: Round) -> bool: return not p.gone and p.homeward == null), "with Less motion nobody walks about in front of the child")
	world.player.teleport(world.regions.home.to_global(Vector3(20, 0, 30)), 0)
	town._arrange(false)
	suite.check(town._people["tobias"].gone and not town._people["miriam"].gone, "they are gone when the child looks the next time, each at their hour")
	Settings.set_value("reduced_motion", false)


## Company comes first: a talk, a game, the friends in the square.
static func _nobody_is_sent_away(suite: Node, world: World) -> void:
	var town := world.get_node("VillageEvening")
	var square: HideAndSeek = town.square
	_morning(world, 2)
	town._morning()
	world.set_mood("outdoor")
	world.player.teleport(world.regions.village.to_global(Vector3(0, 0, 5)), 0)
	world.begin_free_play()
	world.free_play = DayLight.over(false)
	var tobias: Round = town._people["tobias"]
	tobias.visiting = true
	town._arrange(false)
	suite.check(tobias.homeward == null and not tobias.gone, "a neighbour with company stays")
	tobias.visiting = false
	suite.check(square.is_out(), "the friends play on while the child is in the square")
	square.start()
	world.player.teleport(world.regions.home.to_global(Vector3(20, 0, 30)), 0)
	town._arrange(false)
	suite.check(square.is_out() and square.playing, "a game is never broken off")
	square.stop()
	town._arrange(false)
	suite.check(not square.is_out() and square.friends.all(func(w: Node3D) -> bool: return not w.visible), "once the child has left they go home as well")
	suite.check(not world.get_node("Playmates")._free(), "and no parade starts without them")
	square.set_away(false)
	suite.check(not square.friends[0].visible, "Saturday's plan does not call them out again")
	town._morning()
	_morning(world, 3)
	suite.check(square.is_out() and square.friends[0].visible, "the next morning they are back")


## The child's own family, as the grown-ups have placed them.
static func _family(suite: Node, world: World) -> void:
	var town := world.get_node("VillageEvening")
	var house := world.household
	var before: Variant = Settings.device_value("households").duplicate(true)
	var people: Variant = Settings.get_value("family_tree")
	for p: Array in [["Nana", "market"], ["Papa", "shop"], ["Ben", "flowers"], ["Lou", "bakery"]]:
		Family.store_person("", p[0], Family.RELATIONS[0], "", "", false)
		Family.place(Family.tree()[-1].id, {"place": p[1]})
	_morning(world, 2)
	town._morning()
	house.sync()
	suite.eq(house.guests.keys().size(), 4, "by day the family is about, each in their own place")
	world.set_mood("home")
	world.begin_free_play()
	world.free_play = DayLight.golden_from(false) + 120.0
	town._arrange(false)
	suite.check(not house.evening, "nobody appears in the room before the child's eyes")
	world.set_mood("outdoor")
	world.player.teleport(world.regions.village.to_global(Vector3(-30, 0, -2)), 0)
	town._arrange(false)
	suite.check(house.evening and house.guests.keys().all(func(spot: String) -> bool: return spot in house.TOGETHER) and house.guests.size() == 3, "in the evening they gather at home: %s" % [house.guests.keys()])
	town._morning()
	_morning(world, 3)
	suite.check(not house.evening and house.guests.size() == 4, "and go their own ways the next day")
	Settings.set_value("family_tree", people)
	Settings.set_value("households", before)
	house.sync()
	await suite.frames(2)


static func _cat(suite: Node, main: Main) -> void:
	var world := main.world
	var follower := get_tree(suite).get_first_node_in_group("pet_follower") as PetFollower
	var home: Region = world.regions.home
	var cat := follower._home_cat() as Wanderer
	if cat == null:
		return
	var bed := home.to_global(PetFollower.BASKET)
	_morning(world, 2)
	follower._morning_pending = 0.0
	if follower._way_out:
		follower._way_out.kill()
	follower._abed = false
	home.sunspot.kitten.drop()
	cat.set_process(true)
	cat.global_position = home.to_global(Vector3(3, 0, 8))
	world.player.teleport(home.to_global(Vector3(0, 0, 9)), 0)
	follower.bedtime()
	suite.check(not follower._abed, "the cat stays out as long as the child does")
	world.player.teleport(home.to_global(Vector3(-0.4, 0.1, 1.1)), 0)
	await suite.frames(3)
	follower.bedtime()
	suite.check(follower._abed and cat.global_position.distance_to(bed) > 1.0, "when the child is at home it comes in")
	var jumped := false
	for step in 400:
		var was := cat.global_position
		follower._way_out.custom_step(0.05)
		jumped = jumped or was.distance_to(cat.global_position) > 0.2
		if home.sunspot.kitten._asleep:
			break
	suite.check(home.sunspot.kitten._asleep and not jumped and cat.global_position.distance_to(bed) < 0.5, "walks to its basket and curls up there")
	follower._glance(cat)
	world.player.teleport(home.to_global(Vector3(0, 0, 9)), 0)
	follower._glance(cat)
	suite.check(home.sunspot.kitten._asleep and cat.global_position.distance_to(bed) < 0.5, "it sleeps on, even if the child goes out once more")
	home.sunspot.kitten.drop()
	follower._abed = false
	if follower._way_out:
		follower._way_out.kill()


static func _notices(suite: Node, main: Main) -> void:
	var world := main.world
	var bird := main.get_node("GuideBird") as GuideBird
	_morning(world, 2)
	suite.check(not main.hud.is_night(), "by day the badge speaks of the work")
	world.begin_free_play()
	_at(world, DayLight.over(false))
	suite.check(main.hud.is_night(), "at night it shows a small moon")
	suite.check(bird.has_method("show_home"), "and the bird knows the way home")


# --- Helpers ---------------------------------------------------------------

static func get_tree(suite: Node) -> SceneTree:
	return suite.get_tree()


static func _morning(world: World, day: int) -> void:
	WorldState.clear_fact(DayLight.PLAYED)
	Days.current_day = day
	Days.day_started.emit(day)
	world.free_play = -1.0
	world.set_evening(0.0)
	world.set_night(0.0)
	if not GameState.is_exploring():
		GameState.reset(GameState.Mode.EXPLORE)


static func _play(world: World, seconds: float) -> void:
	world.set_process(true)
	var left := seconds
	while left > 0.0:
		world._process(minf(left, 0.5))
		left -= 0.5


static func _at(world: World, seconds: float) -> void:
	world.free_play = seconds - 0.2
	world._light_in = 0.0
	world.set_process(true)
	world._process(0.3)
