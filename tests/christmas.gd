extends RefCounted
## Christmas Mode: one switch for the grown-ups that dresses the whole valley
## and changes nothing else. The days, letters, jobs, paths and views are the
## same with it on, and switching it off takes every bit of it down.

const Profile := preload("res://scripts/child_profile.gd")
const Hellos := preload("res://scripts/world/hide_and_seek.gd")
const Route := preload("res://scripts/world/parade_route.gd")
const Round := preload("res://scripts/world/neighbour_day.gd")
const Views := preload("res://tests/view_clearance.gd")
const Title := preload("res://scripts/ui/title_christmas.gd")
const Stories := preload("res://scripts/world/story_discoveries.gd")
const StoryScene := preload("res://scripts/world/story_discovery.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var town := world.christmas
	var facts: Dictionary = WorldState._facts.duplicate(true)
	var still: bool = Settings.get_value("reduced_motion")
	suite.check(Settings.DEFAULTS[Christmas.KEY] == false, "Christmas Mode is off until a grown-up turns it on")
	Settings.set_value(Christmas.KEY, false)
	await suite.frames(3)
	suite.check(not town.is_up() and _found(world).is_empty() and world.regions.village.flour_cart.position == Vector3.ZERO, "an ordinary valley has none of it")
	var plain := _day(main)
	var bare := _clothes(world)
	await _bit_by_bit(suite, town)
	await _switch(suite, main)
	await _hung(suite, town)
	suite.check(town.is_up() and _found(world).size() >= 12, "the switch in Parent Garden dresses the valley (%d pieces)" % _found(world).size())
	suite.eq(_day(main), plain, "the day, its letter, the jobs and the child's garden stay as they were")
	_garden_ties(suite, world.regions.garden)
	_weather(suite)
	await _wardrobe(suite, world, bare)
	var keepsakes := await _keepsakes(suite)
	WorldState.set_fact(SaturdayFun.BUILT, Days.current_day)
	_saturday_fun(world)._on_day(Days.current_day) # last Saturday's snowman still stands
	_room_to_walk(suite, world)
	_room_beside(suite, town, keepsakes)
	_clear_views(suite, world)
	for key: String in WorldState._facts.keys():
		if key.begins_with("chapel.") or key == StoryScene.SHARED_FIGS:
			WorldState.set_fact(key, facts.get(key, false if key == StoryScene.SHARED_FIGS else 0))
	_guide(suite, town)
	await _big_tree(suite, town)
	await _presents(suite, main)
	await _manger(suite, main)
	await _snowmen(suite, town)
	await _saturday(suite, main)
	_words(suite)

	Settings.set_value("reduced_motion", still)
	var hung := town._up.duplicate()
	Settings.set_value(Christmas.KEY, false)
	await _hung(suite, town)
	suite.check(hung.all(func(n: Variant) -> bool: return not is_instance_valid(n)) and _found(world).is_empty() and world.regions.village.flour_cart.position == Vector3.ZERO, "switched off, everything comes down and the flour cart is back")
	suite.eq(_clothes(world), bare, "and everyone is in their own clothes again")
	WorldState._facts = facts
	world.player.refresh_look()


## Every piece of Christmas in the world, however deep it hangs.
static func _found(world: World) -> Array:
	return world.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return (n is FairyLights and not n.get_parent() is FloorPiano) or n is Snowman or n is Crib or n is ChristmasTree or n is ChristmasHome)


## What the day asks and what the garden remembers.
static func _day(main: Main) -> Array:
	return [Days.current_day, Days.definition(), Days.season(), TodaysWork.letter(), TodaysWork.today(), WorldState._facts.duplicate(true), main.world.player.global_position.snapped(Vector3.ONE * 0.1)]


static func _switch(suite: Node, main: Main) -> void:
	var panel := preload("res://tests/grown_ups.gd").open(main, "device")
	var found := panel.find_children("Christmas", "CheckButton", true, false)
	suite.check(found.size() == 1 and not (found[0] as CheckButton).button_pressed, "the grown-ups' settings have the switch, showing it off")
	if not found.is_empty():
		(found[0] as CheckButton).button_pressed = true
	await suite.frames(2)
	panel.academy.close()
	suite.check(Christmas.on(), "and it works")


## Deep snow every day of the year, never rain; the days' own weather is kept
## for everything that goes by it.
static func _weather(suite: Node) -> void:
	var today := Days.current_day
	var snowy := true
	var dry := true
	var own := []
	for day in range(1, 253):
		Days.current_day = day
		snowy = snowy and Days.snow() == 1.0 and Days.snowing()
		dry = dry and not Days.raining()
		own.append(Days.winter_snow())
	Settings._values[Christmas.KEY] = false # without redressing the valley
	var same := true
	var wet := 0
	for day in range(1, 253):
		Days.current_day = day
		wet += 1 if Days.raining() else 0
		same = same and Days.snow() == own[day - 1]
	Settings._values[Christmas.KEY] = true
	Days.current_day = today
	suite.check(snowy and dry and wet > 5, "snow lies every day of the year and it never rains (%d days have rain of their own)" % wet)
	suite.check(same and own.max() == 1.0 and own.min() == 0.0, "and the days keep their own weather underneath")


static func _clothes(world: World) -> Array:
	var out := []
	for person in _neighbours(world):
		out.append([person._warm, person.find_children("*", "MeshInstance3D", true, false).size()])
	return out


## Everybody but the child, who chooses their own.
static func _neighbours(world: World) -> Array:
	return world.get_tree().get_nodes_in_group(&"wardrobe").filter(func(p: CharacterModel) -> bool: return not p._look.get("own_clothes", false))


## Inspect the actual batched lights, including the space above the beds
## that used to have an entire floating fence of decorations.
static func _garden_ties(suite: Node, garden: GardenRegion) -> void:
	var lights := garden.get_node("FairyLights") as FairyLights
	var fence := 0
	var shed := 0
	var cottage := 0
	var coils := 0
	var loose := 0
	for bulb: Array in lights._bulbs:
		var pos: Vector3 = bulb[0]
		var relative := pos - GardenRegion.SHED
		var wall := pos - GardenRegion.COTTAGE
		var arch := Vector3(-.67, 1.52, 1.636)
		var candle := Vector3(.893, 1.38, 1.81)
		if absf(wall.z - 2.01) < .04 and absf(wall.y - (4.6 - absf(wall.x) * 1.9 / 2.26)) < .05:
			cottage += 1
			continue
		if wall.distance_to(candle) < .04 or (absf(wall.z - arch.z) < .04 and absf(wall.distance_to(arch) - .65) < .05):
			cottage += 1
			continue
		if absf(pos.z - GardenRegion.NORTH) < .16 and pos.y < .65:
			fence += 1
		elif absf(relative.x) < 1.06 and absf(relative.z - 1.31) < .05 and relative.y > 1.45:
			shed += 1
		elif absf(pos.x - GardenRegion.GATE_X) < .19:
			if pos.y < 1.8:
				if absf(absf(pos.z) - GardenRegion.GATE_POST) < .16:
					coils += 1
				else:
					loose += 1
		else:
			loose += 1
	suite.check(cottage >= 20, "the cottage lights trace the gable and door arch and leave a candle at the window")
	suite.check(fence > 12 and shed > 6, "lights hang from the pickets and the turned shed roof")
	suite.check(coils >= 10 and loose == 0, "both gate posts carry lights and none float over the beds")
	var mesh := garden.get_node("Trimmings") as MeshInstance3D
	var wood := GardenRegion.SHED + Vector3(-.4, 1.22, 1.04)
	var touches := false
	for v: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.z - wood.z) < .035 and v.distance_to(wood) < .29:
			touches = true
			break
	suite.check(touches, "the wreath rests against the green boards")


## Until all of it hangs, or is gone, and everybody has changed.
static func _hung(suite: Node, town: ChristmasTown) -> void:
	for i in 300:
		if town.is_done():
			break
		await suite.frames(1)
	await suite.frames(2)


## In a garden that is being played in it goes up a little in each frame, and
## a grown-up who thinks again halfway leaves nothing behind.
static func _bit_by_bit(suite: Node, town: ChristmasTown) -> void:
	Settings.set_value(Christmas.KEY, true)
	suite.check(town.is_up() and town._up.is_empty(), "the switch itself hangs nothing up")
	await suite.frames(2)
	var some := town._up.duplicate()
	suite.check(not some.is_empty() and not town.is_done(), "the first things hang a moment later, with more to come (%d)" % some.size())
	Settings.set_value(Christmas.KEY, false)
	await _hung(suite, town)
	suite.check(some.all(func(n: Variant) -> bool: return not is_instance_valid(n)) and _found(town.world).is_empty() and town.world.regions.village.flour_cart.position == Vector3.ZERO, "switched off again halfway, all of it is gone")


static func _wardrobe(suite: Node, world: World, bare: Array) -> void:
	var everyone := _neighbours(world)
	var child := world.player.model as CharacterModel
	suite.check(everyone.size() > 20 and everyone.all(func(p: CharacterModel) -> bool: return p._warm), "everybody in the valley puts on something warm (%d people)" % everyone.size())
	suite.eq(everyone.size(), bare.size(), "and nobody is missing")
	var miriam := (world.npcs.miriam as NPC).model as CharacterModel
	suite.eq(str(Christmas.dressed(miriam._look).get("hat", "")), "bobble", "Miriam has a woolly hat")
	suite.check(Christmas.dressed(child._look) == child._look, "the child's own clothes are the child's to choose")
	var baker := Christmas.dressed({"person": "tobias", "hat": "straw"})
	suite.check(baker.hat == "straw" and baker.has("scarf"), "Tobias keeps the hat he bakes in, and adds a scarf")
	suite.check(not Profile.offered("hat").has("bobble"), "the child's warm hat is a surprise until it is unwrapped")
	var ribbons := Pets.KINDS.all(func(kind: String) -> bool: return Pets.look(kind).get("ribbon", "") == "cloth_red")
	suite.check(ribbons, "every pet has a red ribbon")


# --- Room to walk, work and see ----------------------------------------------------------

static func _saturday_fun(world: World) -> SaturdayFun:
	return world.find_children("SaturdayFun", "", true, false)[0]


## The solid pieces, as [middle, half width, half depth] on the ground.
static func _solid(world: World) -> Array:
	var out := []
	for node: Node in world.christmas._up + [world.regions.village.flour_cart, _saturday_fun(world)._finished]: # the cart has moved
		var shapes := node.find_children("*", "CollisionShape3D", true, false)
		for shape: CollisionShape3D in shapes:
			if shape.shape is BoxShape3D and shape.get_parent() is StaticBody3D:
				var size: Vector3 = (shape.shape as BoxShape3D).size * shape.global_basis.get_scale()
				var turn := shape.global_basis.orthonormalized()
				out.append([shape.global_position, (absf(turn.x.x) * size.x + absf(turn.z.x) * size.z) / 2.0, (absf(turn.x.z) * size.x + absf(turn.z.z) * size.z) / 2.0])
	return out


## Everything the chapel's stories leave around the valley, out at once: they
## come one by one as the child hears them, so any of them may be there.
static func _keepsakes(suite: Node) -> Array:
	var out := []
	for place in Stories.PLACES:
		for id: String in place.SPOTS:
			WorldState.set_fact("chapel.%s.visits" % id, 1)
			out.append([place.SPOTS[id].prompt, place.SPOTS[id].pos])
	WorldState.set_fact("chapel.mustard_seed.visits", 1)
	WorldState.set_fact(StoryScene.SHARED_FIGS, true)
	await suite.frames(3)
	return out


## The child doesn't have to stand in the merry-go-round to trim the tree.
static func _room_beside(suite: Node, town: ChristmasTown, keepsakes: Array) -> void:
	var close := []
	for node: Node in town._up:
		for it: Interactable in node.find_children("*", "Interactable", true, false):
			for keepsake: Array in keepsakes:
				var gap := Vector2(it.global_position.x - keepsake[1].x, it.global_position.z - keepsake[1].z).length()
				if gap < 1.15:
					close.append([it.shown_prompt(), keepsake[0], snappedf(gap, 0.01)])
	suite.check(keepsakes.size() == 15 and close.is_empty(), "and to stand at each Christmas thing beside every story's keepsake %s" % [close])


## How close a walk from `a` to `b` comes to a solid piece's edge.
static func _gap(solid: Array, a: Vector2, b: Vector2) -> float:
	var least := INF
	var steps := maxi(1, ceili(a.distance_to(b) / 0.2))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var d := Vector2(maxf(absf(p.x - solid[0].x) - solid[1], 0.0), maxf(absf(p.y - solid[0].z) - solid[2], 0.0))
		least = minf(least, d.length())
	return least


static func _room_to_walk(suite: Node, world: World) -> void:
	var solids := _solid(world)
	suite.check(solids.size() >= 12, "the big pieces are solid (%d)" % solids.size())
	var walks := []
	for c in Roads.clearings():
		walks.append([c.a, c.b, "a road", 0.3])
	for region: Region in world.regions.values():
		for c in region.clearings:
			if c.has("a") and c.width < 10.0:
				walks.append([c.a, c.b, "a path at " + region.region_id, 0.3])
	var add := func(host: Node3D, points: Array, what: String) -> void:
		for i in points.size() - 1:
			var a := host.to_global(Vector3(points[i].x, 0, points[i].y))
			var b := host.to_global(Vector3(points[i + 1].x, 0, points[i + 1].y))
			walks.append([Vector2(a.x, a.z), Vector2(b.x, b.z), what, 0.45])
	var village: Region = world.regions.village
	for route: Array in [Route.WEST, Route.OVERLOOK, Route.EAST]:
		add.call(village, route, "the parade")
	for stroll: Array in Round.STROLLS:
		add.call(village, stroll, "a neighbour's round")
	for place: String in Route.WALKS:
		add.call(world.regions[place], Route.WALKS[place], "the parade to " + place)
	var tight := []
	for walk: Array in walks:
		for solid: Array in solids:
			var gap := _gap(solid, walk[0], walk[1])
			if gap < walk[3]:
				tight.append([walk[2], (solid[0] as Vector3).snapped(Vector3.ONE * 0.1), snappedf(gap, 0.01)])
	suite.check(tight.is_empty(), "every road, path, parade and neighbour's round is as open as before %s" % [tight])
	var crowded := []
	for it: Interactable in world.find_children("*", "Interactable", true, false):
		var at := Vector2(it.global_position.x, it.global_position.z)
		for solid: Array in solids:
			if absf(it.global_position.y - (solid[0] as Vector3).y) < 2.5 and _gap(solid, at, at) < 0.2:
				crowded.append([it.prompt, snappedf(_gap(solid, at, at), 0.01)])
	suite.check(crowded.is_empty(), "and there is room to stand at everything there is to do %s" % [crowded])


## Nothing tall stands between the play camera and a job, animal or neighbour.
static func _clear_views(suite: Node, world: World) -> void:
	var tall := []
	for node: Node in world.christmas._up + [_saturday_fun(world)._finished]:
		if node is ChristmasTree:
			tall.append([(node as Node3D).global_position, 1.3, 0.8, 5.6])
		elif node is Snowman:
			tall.append([(node as Node3D).global_position, 0.35, 0.0, (node as Snowman)._tall])
		elif node is Crib:
			tall.append([(node as Node3D).global_position, 1.3, 0.0, 2.1])
	for id: String in ChristmasTown.GREETING:
		tall.append([(world.regions[id] as Region).to_global(ChristmasTown.GREETING[id]), 0.65, 0.2, 2.4])
	var hidden := []
	for it: Interactable in world.find_children("*", "Interactable", true, false):
		var spot := it.global_position
		if spot.x > 900.0:
			continue
		var yaw: float = Views._view_yaw(world, spot)
		var look := spot + Vector3(0, Views.HEIGHT, 0)
		var camera := look + (Vector3(0, sin(deg_to_rad(Views.PITCH)), cos(deg_to_rad(Views.PITCH))) * Views.DISTANCE).rotated(Vector3.UP, yaw)
		for thing: Array in tall:
			var base: Vector3 = thing[0]
			if Views._through_crown(camera, [spot + Vector3.UP * 0.5, spot + Vector3.UP * 0.9], base + Vector3.UP * float(thing[3]) * 0.5, thing[1], base.y + float(thing[2]), base.y + float(thing[3])):
				hidden.append([it.prompt, base.snapped(Vector3.ONE * 0.1)])
	suite.check(tall.size() >= 10 and hidden.is_empty(), "nothing tall hides anything there is to do %s" % [hidden])


## The bird goes on leading to the day's work: nothing at Christmas looks
## like a job to it.
static func _guide(suite: Node, town: ChristmasTown) -> void:
	var extras: Array[Interactable] = []
	for node: Node in town._up:
		for it: Interactable in node.find_children("*", "Interactable", true, false):
			extras.append(it)
	suite.check(extras.size() >= 5, "there are presents, snowmen, a manger and a tree to visit (%d)" % extras.size())
	var led := []
	for day in range(1, 253):
		var letter := Content.get_invitation(str(Content.get_day(day).get("invitation", "")))
		for job: Dictionary in TodaysWork.jobs(letter):
			var key := str(job.get("activity", ""))
			if key.is_empty():
				key = str(job.get("fact", ""))
			for it in extras:
				if key.is_empty() and GuideBird.match_score(job, it.shown_prompt(), it.icon) >= 2:
					led.append([day, job.text, it.shown_prompt()])
				elif not key.is_empty() and (key == it.get_meta(&"activity", "") or key in it.guide_jobs):
					led.append([day, job.text, it.shown_prompt()])
	suite.check(led.is_empty(), "the guide bird is never drawn to them %s" % [led])


# --- What there is to do ------------------------------------------------------------------

static func _big_tree(suite: Node, town: ChristmasTown) -> void:
	WorldState._facts.erase(Christmas.HUNG)
	town.tree.sync()
	Settings.set_value("reduced_motion", true)
	suite.check(town.tree.use.is_available() and not town.tree._star.visible, "the big tree waits for its ornaments, its star not yet lit")
	var asked := {}
	town.tree.use.trigger()
	Settings.set_value(Christmas.KEY, false)
	Settings.set_value(Christmas.KEY, true)
	await _hung(suite, town)
	suite.check(ChristmasTree.hung().size() == 1 and town.tree.use.shown_prompt() == "Hang the bell" and town.tree._hung.get_child_count() == 1, "what the child hung is still there after a rest")
	WorldState._facts.erase(Christmas.HUNG)
	town.tree.sync()
	var button := []
	var hear := func(key: String, _value: Variant) -> void:
		if key == Christmas.HUNG:
			button.append(town.tree.use.shown_prompt()) # what the button reads as it is redrawn
	WorldState.fact_changed.connect(hear)
	for i in ChristmasTree.ORNAMENTS.size():
		asked[town.tree.use.shown_prompt()] = true
		town.tree.use.trigger()
		await suite.frames(1)
	WorldState.fact_changed.disconnect(hear)
	suite.check(asked.size() == 12 and ChristmasTree.finished(), "the child hangs twelve different ornaments")
	suite.eq(button.slice(0, 2) + button.slice(-1), ["Hang the bell", "Hang the gingerbread man", "Make the lights dance"], "and the button names the next one straight away")
	suite.check(town.tree._star.visible and town.tree.use.shown_prompt() == "Make the lights dance", "then the star shines and the lights can dance")
	town.tree.use.trigger()
	await suite.frames(2)
	suite.eq(ChristmasTree.hung().size(), 12, "dancing hangs nothing more")
	Settings.set_value("reduced_motion", false)


static func _presents(suite: Node, main: Main) -> void:
	var home := main.world.christmas.cottage
	for key: String in [Christmas.PRESENT, Christmas.PRESENTS]:
		WorldState._facts.erase(key)
	home._wrap()
	Settings.set_value("reduced_motion", true)
	var day := Days.current_day
	suite.check(home.present.is_available() and home.present.is_offered(), "a present waits under the child's own tree")
	var last := int(WorldState.get_fact("christmas.home_carol",0))
	home.carol.trigger()
	suite.check(home.present.is_offered() and WorldState.get_fact("christmas.home_carol") == (last+1)%3, "playing the little tree keeps the present wrapped")
	home.present.trigger()
	await suite.wait(1.1)
	suite.check(WorldState.get_fact("player.hat") == "bobble" and Profile.offered("hat").has("bobble"), "the first one is a warm red hat, and it stays in the wardrobe")
	suite.check(not Profile.offered("hat", true).has("bobble"), "though a new garden's child still has theirs to unwrap")
	suite.check(not home.present.is_offered(), "one present a day")
	Days.current_day = day + 1
	home._wrap()
	suite.check(home.present.is_offered(), "and another the next morning")
	home.present.trigger()
	await suite.wait(1.1)
	suite.check(ChristmasHome.given() == 1 and home._hung.get_child_count() == 1, "with an ornament for the little tree")
	WorldState.set_fact(Christmas.PRESENTS, 40)
	home._hang_all()
	Days.current_day = day + 2
	home.present.trigger()
	await suite.wait(1.1)
	Days.current_day = day
	suite.check(ChristmasHome.given() == ChristmasHome.GIVEN.size() and home._hung.get_child_count() == 1, "a full tree stays as it is, and there are still presents")
	Settings.set_value("reduced_motion", false)


static func _manger(suite: Node, main: Main) -> void:
	var crib := main.world.christmas.crib
	WorldState._facts.erase(Crib.SEEN)
	var pages := Journal.entries().size()
	for visit in 2:
		crib.use.trigger()
		await suite.frames(3)
		var notes := main.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == preload("res://scripts/ui/friendship_note.gd"))
		suite.check(notes.size() == 1 and not GameState.is_exploring() and not main.world.player.model.visible, "the manger opens a card to read (visit %d)" % (visit + 1))
		if not notes.is_empty():
			if visit == 0:
				notes[0]._later.pressed.emit()
			else:
				notes[0]._use()
				await suite.frames(3)
				suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "nativity", "the outdoor manger leads straight into the story")
				ActivityRunner.set_aside()
		await suite.frames(3)
		suite.check(GameState.is_exploring() and main.world.player.model.visible and main.world.rig._focus.is_empty(), "and closing it gives the garden back")
	suite.eq(Journal.entries().size() - pages, 1, "the journal remembers the first visit")


static func _snowmen(suite: Node, town: ChristmasTown) -> void:
	var man := town.snowmen
	man.use.trigger()
	await suite.wait(0.3)
	suite.check(man._hat.position.y > 0.05, "a snowman's hat hops when the child waves")
	for i in 3:
		man.use.trigger()
	await suite.wait(1.1)
	suite.check(man._hat.position.length() < 0.01 and man._body.scale.is_equal_approx(Vector3.ONE), "and lands back on his head, however often they wave")


## Saturday's snowman: built by hand from one small snowball. He stays until
## the snow goes, or until the friends build the next one.
static func _saturday(suite: Node, main: Main) -> void:
	var world := main.world
	var fun := _saturday_fun(world)
	var today := Days.current_day
	var pages := Journal._entries.duplicate(true)
	WorldState.clear_fact(SaturdayFun.BUILT)
	var open := func(day: int) -> void:
		Days.current_day = day
		fun._on_day(day)
		await suite.frames(2)
	await open.call(6)
	var use := fun._snow_use
	suite.eq(_hidden_at_snowman(fun), [], "from the helper's place the snowman and all the friends are in view")
	var ball := fun._snowman.get_child(0) as Node3D
	var lit := (use.global_position + use._thing - ball.global_position) * Vector3(1, 0, 1)
	suite.check(fun.event == "snowman" and use.is_available() and fun._snowman.get_child_count() == 1 and lit.length() < 0.05, "on a Saturday the light stands behind a first small snowball")
	Settings.set_value("reduced_motion", false)
	var child := world.player
	var before := [child.global_position, child.rotation.y]
	child.teleport(fun.to_global(SaturdayFun.SNOWMAN + SaturdayFun.SNOW_SPOT + Vector3(0, 0.05, 0)), 0.0)
	# Interaction focus updates in physics. On a fast runner four rendered
	# frames can still show the letter stand from before the teleport.
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	main.hud._listening = true
	main.hud.refresh()
	var says := [main.hud._prompt_label.text]
	Interaction.interact_focused()
	await suite.frames(2)
	says.append(main.hud._prompt_label.text)
	suite.eq(says, ["Roll the big snowball", "Roll the middle"], "the button says what the next tap does")
	child.teleport(fun.to_global(SaturdayFun.SNOWMAN + Vector3(0.9, 0.05, -0.5)), 0.0) # behind him
	for k in 3: # faster than the snowballs roll
		fun._snow_next()
	await suite.wait(1.2)
	suite.check(child.global_position.distance_to(fun.to_global(SaturdayFun.SNOWMAN + SaturdayFun.SNOW_SPOT)) < 0.45, "the child steps round to the helper's place")
	child.teleport(before[0], before[1])
	var man := fun._finished
	var left := fun.get_children().filter(func(n: Node) -> bool: return n is StaticBody3D or n == fun._snowman)
	suite.check(man != null and man.use.is_available() and man.use.prompt == "Wave to the snowman" and not use.is_available() and left.is_empty(), "after three more quick taps he is finished, and can be waved to")
	await open.call(6)
	suite.check(is_instance_valid(fun._finished) and not is_instance_valid(use) and fun._models.size() == 3, "he is still there when the garden is opened again")
	await open.call(9)
	suite.check(fun.event.is_empty() and is_instance_valid(fun._finished) and fun._models.is_empty(), "and in the days after, when the friends are back in the square")
	Settings._values[Christmas.KEY] = false # without redressing the valley
	fun._on_setting_changed(Christmas.KEY)
	suite.check(fun._finished == null, "he goes with the snow")
	Settings._values[Christmas.KEY] = true
	await open.call(13)
	suite.check(fun.event == "snowman" and fun._finished == null and fun._snow_use.is_available(), "and next Saturday there is a new one to build")
	WorldState.clear_fact(SaturdayFun.BUILT)
	Journal._entries = pages
	await open.call(today)


## Who can't be seen past somebody else while the child helps.
static func _hidden_at_snowman(fun: SaturdayFun) -> Array:
	var view := SaturdayFun.SNOW_VIEW
	var tilt := deg_to_rad(view.pitch)
	var camera: Vector3 = SaturdayFun.SNOW_SPOT + Vector3(0, view.height, 0) + Vector3(0, sin(tilt), cos(tilt)) * float(view.distance)
	var folk := [["the child", SaturdayFun.SNOW_SPOT, 0.22, 1.1], ["the snowman", Vector3.ZERO, 0.4, 1.5]]
	for i in 3:
		folk.append([str(fun._models[i].name), SaturdayFun.SNOW_FRIENDS[i], 0.22, 1.0])
	var hidden := []
	for one: Array in folk:
		for other: Array in folk:
			if other == one:
				continue
			var middle: Vector3 = other[1] + Vector3.UP * float(other[3]) * 0.5
			if Views._through_crown(camera, [one[1] + Vector3.UP * 0.5, one[1] + Vector3.UP * 0.9], middle, other[2], 0.0, other[3]):
				hidden.append("%s behind %s" % [one[0], other[0]])
	return hidden


static func _words(suite: Node) -> void:
	var merry := true
	for who: String in ["Pip", "Rosie", "Tom"]:
		var says := Hellos.hello_words(who)
		merry = merry and says in Hellos.HELLOS_CHRISTMAS[who]
	suite.check(merry, "the children on the square have something to say about Christmas")
	var picture := Title.picture()
	suite.check(picture != null and picture.get_width() >= 1280 and picture.get_width() * 9 == picture.get_height() * 16 and picture.resource_path.ends_with("/noel.webp"), "the title screen has its snowy picture")
