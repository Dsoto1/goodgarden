extends RefCounted
## The villagers' own habits and stories (scripts/world/soul): each goes on
## by the calendar whether or not a child is watching, never takes a
## neighbour from the work they are known by, and remembers only what the
## child's own garden has saved.

const Round := preload("res://scripts/world/neighbour_day.gd")
const Room := preload("res://scripts/world/soul/treehouse_room.gd")
const Treehouse := preload("res://scripts/world/soul/amos_treehouse.gd")
const Bread := preload("res://scripts/world/bread_delivery.gd")
const STEP := 0.05
## One morning from each chapter of the year.
const MORNINGS := [1, 10, 30, 45, 52, 60, 66, 72, 78, 100, 140, 190]


## A place that counts how often it is asked to look at the world again.
class Probe extends Region:
	var synced := 0

	func build() -> void:
		region_id = "story_probe"

	func sync_with_world() -> void:
		synced += 1


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var before := child.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var day := Days.current_day
	var letter := Invitations.pending_id
	var kept := {}
	for fact: String in ["garden.weeded_day", "garden.border", "discovery.flour.deliveries", "village.flour_day", "workshop.birdhouse", "stories.said.miriam.weeding", "stories.said.miriam.border", "stories.said.tobias.flour", "stories.said.tobias.harvest_loaf", "stories.said.amos.birdhouse"]:
		kept[fact] = WorldState.get_fact(fact)
		WorldState.clear_fact(fact)
	Interaction.clear_focus()
	Settings.set_value("reduced_motion", false)
	var stories := world.stories
	var village: Region = world.regions.village
	var rounds := {
		"miriam": world.npcs.miriam.routine as Round,
		"tobias": village._villagers.tobias[0].routine as Round,
		"amos": village._villagers.amos[0].routine as Round,
		"ruth": village._villagers.ruth[0].routine as Round,
	}
	_framework(suite, world, rounds)
	_calendar(suite, stories)
	await _seasons(suite, world, rounds)
	await _habits(suite, world, rounds)
	await _evening(suite, world, rounds)
	_memories(suite, stories)
	await _treehouse(suite, main)
	await _less_motion(suite, world, rounds)
	for fact: String in kept:
		if kept[fact] == null:
			WorldState.clear_fact(fact)
		else:
			WorldState.set_fact(fact, kept[fact])
	child.teleport(before.origin, before.basis.get_euler().y)
	Settings.set_value("reduced_motion", still)
	Days.start_day(day)
	Invitations.pending_id = letter
	await suite.frames()


## One small framework for all of them, and nothing that runs by itself.
static func _framework(suite: Node, world: World, rounds: Dictionary) -> void:
	var stories := world.stories
	suite.eq(stories.all.size(), 6, "six stories go on in the village, each somebody's own")
	suite.check(not stories.is_processing() and not stories.is_physics_processing(), "the stories wait for the morning and take no time between")
	var habits := {}
	for story in stories.all:
		var chief := stories.of(story.who)
		if story.small:
			suite.check(chief != null and not story.habits().is_empty(), "%s's small chapter belongs to somebody who is there already" % story.who)
		else:
			suite.check(rounds.has(story.who) and chief == story and not story.friend.is_empty(), "%s's story belongs to a neighbour with a round" % story.who)
			suite.check(story.habits().size() >= 3, "%s has at least three habits" % story.who)
		for habit in story.habits():
			suite.check(not habits.has(habit), "the habit '%s' is one neighbour's alone" % habit)
			habits[habit] = true
	var lights := world.find_children("*", "Light3D", true, false).filter(func(light: Node) -> bool:
		return stories.all.any(func(story: VillageStory) -> bool:
			return story.sites.values().any(func(site: Node) -> bool: return site.is_ancestor_of(light))))
	suite.check(lights.is_empty() and world.find_children("*", "SubViewport", true, false).filter(func(v: Node) -> bool: return "Tree" in v.name or "Soul" in v.name).is_empty(), "no story adds a light or a view of its own")


## Each story is told by the day alone, so it can be found at any point.
static func _calendar(suite: Node, stories: VillageStories) -> void:
	for story in stories.all:
		if story.small:
			continue # (see neighbour_lives.gd)
		var last := -1
		var steps := 0
		var forward := true
		for d in range(1, 85):
			var now: int = story.stage(d)
			forward = forward and now >= last
			if now != last:
				steps += 1
			last = now
		suite.check(forward and steps >= 6, "%s's story moves forward through the first year in %d steps" % [story.who, steps])
		if story.who in ["miriam", "tobias"]:
			suite.eq(story.stage(60), story.stage(200), "%s's summer comes round again in the second year" % story.who)
			suite.check(story.stage(100) != story.stage(60) and story.stage(140) != story.stage(100), "%s's winter and second spring look different again" % story.who)
	var amos := stories.of("amos")
	suite.check(not amos.open(70) and amos.open(71) and amos.open(100) and amos.open(252), "the treehouse is finished on the first day of autumn and stays")
	suite.check(amos.stage(2) == 0 and amos.stage(20) == 1 and amos.stage(42) == 2 and amos.stage(43) == 3, "Mr. Amos looks, measures and pegs in spring; the timber comes with summer")


## What stands at each place is one drawing, made again only when it changes.
static func _seasons(suite: Node, world: World, rounds: Dictionary) -> void:
	var stories := world.stories
	var looks := {}
	var most := 0
	var jobs := {"miriam": ["water", "admire"], "tobias": ["knead", "oven", "bread", "serve", "supply", "flour", "empty"], "amos": ["plane", "admire"], "ruth": ["bucket", "admire"]}
	var space := world.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.2
	body.height = 1.2
	query.shape = body
	query.collision_mask = MeshKit.LAYER_OBSTACLE
	for d: int in MORNINGS:
		Days.start_day(d)
		await suite.frames(1)
		for story in stories.all:
			var drawn: Array = story._drawn.filter(func(n: Variant) -> bool: return is_instance_valid(n))
			var meshes := drawn.filter(func(n: Node) -> bool: return n is MeshInstance3D)
			var one := true
			var triangles := 0
			for mesh: MeshInstance3D in meshes:
				one = one and mesh.material_override == Trimmings.paint()
				if mesh.mesh: # (a shelf with nothing on it yet has no shape)
					one = one and mesh.mesh.get_surface_count() == 1
					triangles += mesh.mesh.surface_get_array_len(0) / 3
			most = maxi(most, triangles)
			var bare: bool = story.who == "amos" and d < 3 # only the oak, and him looking at it
			suite.check(one and meshes.size() <= 4 and ((bare or story.small) and meshes.is_empty() or (not meshes.is_empty() and meshes[0].visibility_range_end > 0.0)), "day %d: %s's story is drawn in a few shapes of the shared paint, put away at a distance" % [d, story.who])
			looks["%s %s" % [story.who, story.look(d)]] = true
			var same := drawn.duplicate()
			story.refresh()
			suite.check(story._drawn.filter(func(n: Variant) -> bool: return is_instance_valid(n)) == same, "day %d: nothing of %s's is drawn again while it looks the same" % [d, story.who])
		# Everyone still does the work they are known by, in the same order,
		# and every stop of their own is only made on some turns.
		for who: String in rounds:
			var round: Round = rounds[who]
			if round.route.is_empty() or round._rain or round._special:
				continue
			var known := []
			var extras := true
			for stop in round.route:
				if stop.often <= 1:
					if not stop.work.is_empty():
						known.append(stop.work)
				else:
					extras = extras and stop.often >= 2
			var kept := true
			var at := 0
			for job: String in jobs[who]:
				at = known.find(job, at)
				kept = kept and at >= 0
			suite.check(kept and extras and round.route[0].often <= 1, "day %d: %s keeps the day's work, with the story fitted between" % [d, who])
			# And nothing stands in the way of the walk to a stop of their own.
			var clear := true
			var where := ""
			for i in round.route.size():
				var a: Vector3 = round.route[i - 1].at
				var b: Vector3 = round.route[i].at
				if round.route[i].often <= 1 and round.route[i - 1].often <= 1:
					continue
				if round.route[i].often != round.route[i - 1].often and i > 0 and round.route[i].often > 1 and round.route[i - 1].often > 1:
					continue # different turns: never walked one after the other
				var steps := maxi(1, ceili(a.distance_to(b) / 0.3))
				for k in range(1, steps):
					var p := a.lerp(b, float(k) / steps)
					if p.distance_to(a) < 0.45 or p.distance_to(b) < 0.45:
						continue
					query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.75)
					if not space.intersect_shape(query, 1).is_empty():
						clear = false
						where = "%s -> %s at %s" % [round.route[i - 1].work, round.route[i].work, p]
			suite.check(clear, "day %d: %s's walk is clear (%s)" % [d, who, where])
	suite.check(looks.size() >= 30, "the stories show %d different chapters through the year" % looks.size())
	suite.check(most > 0 and most < 30000, "the fullest chapter is %d triangles" % most)


## Stepping only their clocks: each habit is acted out on its turn, with the
## child standing by, and the things they hold are put down again.
static func _habits(suite: Node, world: World, rounds: Dictionary) -> void:
	var child := world.player
	var stories := world.stories
	var bread := world.get_node_or_null("BreadDelivery")
	for d: int in [10, 64]:
		Days.start_day(d)
		await suite.frames(1)
		if bread:
			bread.phase = Bread.Phase.DONE # the loaf has been and gone
		for who: String in rounds:
			var round: Round = rounds[who]
			var story := stories.of(who)
			if round.route.is_empty() or round._rain or round._special:
				continue
			var wanted := {}
			for stop in round.route:
				if stop.often > 1 and stop.work in story.habits():
					wanted[stop.work] = true
			child.teleport(round.route[0].at + Vector3(6.0, 0, 6.0), 0)
			var seen := {}
			var job := false
			var far := 0.0
			for i in 9000:
				round.step(STEP)
				if round.working in story.habits():
					seen[round.working] = true
				job = job or round.working in ["water", "knead", "plane", "bucket"]
				far = maxf(far, round.actor.global_position.distance_to(round.route[0].at))
				if round.lap >= 6:
					break
			suite.check(seen.has_all(wanted.keys()) and wanted.size() >= (2 if who == "ruth" else 3), "day %d: %s acts out %s (saw %s)" % [d, who, ", ".join(wanted.keys()), ", ".join(seen.keys())])
			suite.check(job and round.lap >= 6 and far < 26.0, "day %d: %s goes round six times and never far from work" % [d, who])
			round._set_tool("")
			var down := true
			for thing: Variant in story._tools.values():
				down = down and (not is_instance_valid(thing) or not thing.visible)
			suite.check(down, "day %d: %s puts down what the habit needed" % [d, who])
	# Miss Miriam is never at her border while the bread is on its way to her.
	var miriam := stories.of("miriam")
	var delivery := world.get_node_or_null("BreadDelivery")
	Days.start_day(1)
	await suite.frames(1)
	var trip: Round.Stop = null
	for stop in (rounds.miriam as Round).route:
		if stop.free.is_valid():
			trip = stop
	suite.check(trip != null and delivery != null, "her walk to the border asks first whether she is expected")
	if trip and delivery:
		var phase: int = delivery.phase
		delivery.phase = Bread.Phase.WAIT
		var waits := not trip.due(trip.turn)
		delivery.phase = Bread.Phase.DONE
		suite.check(waits and trip.due(trip.turn) and not trip.due(trip.turn + 1), "she waits in for Mr. Tobias on a bread morning, and goes on her turn afterwards")
		delivery.phase = phase


## Called home in the middle of a habit (VillageEvening), a neighbour takes
## nothing of the story along, and is back at it the next morning.
static func _evening(suite: Node, world: World, rounds: Dictionary) -> void:
	var town := world.get_node_or_null("VillageEvening")
	var round: Round = rounds.tobias
	var story := world.stories.of("tobias")
	var day := 64
	while Days.raining(day):
		day += 1
	Days.start_day(day)
	await suite.frames(1)
	var at := -1
	for i in round.route.size():
		if round.route[i].work == "crooked":
			at = i
	suite.check(town != null and at >= 0, "the village has its evening, and the baker his crooked loaf")
	if town == null or at < 0:
		return
	world.player.teleport(round.route[at].at + Vector3(5.0, 0, 5.0), 0)
	round.station = at
	round.actor.global_position = round.route[at].at
	round._arrived = true
	round.elapsed = 0.0
	for i in 20:
		round.step(STEP)
	var loaf: Node3D = story._crooked
	suite.check(round.working == "crooked" and loaf.visible and loaf.get_parent() == round.actor, "the crooked loaf is in his hands")
	suite.check(round.go_home(town._door(town.PLAN.tobias[2])), "he can be called home in the middle of it")
	for i in 20:
		round.step(STEP)
	suite.check(round.homeward != null and round.working != "crooked" and not (loaf.visible and loaf.get_parent() == round.actor), "and he takes nothing of the story along")
	round.be_home()
	suite.check(round.gone and not round.talk.enabled, "at home he is not asked what he remembers")
	Days.start_day(day + 1)
	await suite.frames(1)
	suite.check(not round.gone and round.route.any(func(stop: Round.Stop) -> bool: return stop.work == "knock"), "and in the morning he is out again, with his habits")


## A neighbour only speaks of what this garden has really saved, and once.
static func _memories(suite: Node, stories: VillageStories) -> void:
	Days.start_day(30)
	for friend: String in ["Miss Miriam", "Mr. Tobias", "Mr. Amos"]:
		suite.eq(stories.topic(friend), "", "%s has nothing to recall in a garden where it never happened" % friend)
	WorldState.set_fact("garden.weeded_day", 12)
	suite.eq(stories.topic("Miss Miriam"), "story.miriam.weeding", "weeds really pulled are remembered at the border")
	var line := stories.words("Miss Miriam", "story.miriam.weeding")
	suite.check(line.length() > 20 and line.length() < 110 and WorldState.get_fact("stories.said.miriam.weeding") == 30, "she says so in a sentence, and the garden keeps the day")
	suite.eq(stories.topic("Miss Miriam"), "", "and she does not say it twice")
	var probe := Probe.new()
	stories.world.add_child(probe)
	var synced := probe.synced
	WorldState.set_fact(VillageStories.SAID + "test", 30)
	WorldState.clear_fact(VillageStories.SAID + "test")
	suite.eq(probe.synced, synced, "remembering it rebuilds no scenery")
	probe.free()
	WorldState.set_fact("garden.border", true)
	suite.eq(stories.topic("Miss Miriam"), "story.miriam.border", "a second kindness has its own words")
	WorldState.set_fact("discovery.flour.deliveries", [9])
	suite.eq(stories.topic("Mr. Tobias"), "story.tobias.flour", "flour really carried to the bakery is acknowledged")
	suite.check(stories.words("Mr. Tobias", "story.tobias.flour").length() > 20, "in the baker's own words")
	suite.eq(stories.topic("Mr. Tobias"), "", "once")
	WorldState.set_fact("workshop.birdhouse", true)
	suite.eq(stories.topic("Mr. Amos"), "", "Mr. Amos keeps his secret until the treehouse is built")
	Days.start_day(72)
	suite.eq(stories.topic("Mr. Amos"), "story.amos.birdhouse", "then the birdhouse they made together is remembered")
	suite.eq(stories.topic("Mr. Tobias"), "story.tobias.harvest_loaf", "and the harvest loaf remembers the flour")
	WorldState.clear_fact("workshop.birdhouse")
	suite.eq(stories.topic("Mr. Amos"), "", "without the birdhouse there is nothing to recall")


## The ladder is only there to climb once it is built; the room is made
## when it is climbed, has no one waiting in it, and is put away after.
static func _treehouse(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var amos := world.stories.of("amos")
	Days.start_day(66)
	await suite.frames(1)
	suite.check(not amos.way_up.is_available() and amos.room == null, "in summer the ladder is not yet a way up")
	amos.enter()
	suite.check(amos.room == null and not Room.holds(child.global_position), "and nothing happens if it is tried")
	Days.start_day(72)
	await suite.frames(1)
	var foot := world.anchor(Treehouse.FOOT).global_position
	suite.check(amos.way_up.is_available() and amos.way_up.reach >= 1.8 and amos.way_up.shown_prompt() == "Climb up to the treehouse", "from autumn the ladder can be climbed, with a generous reach")
	suite.check(amos.way_up.guide_jobs.is_empty() and amos.way_up.once_a_day.is_empty(), "no job points to it and nothing is counted")
	suite.check(foot.distance_to(amos.way_up.global_position) < 0.6, "the child comes down where they went up")
	# A finger on the ladder or the porch means the way up, from where a
	# child would stand to look at it. The oak's own leaves do not take it.
	var oak: Vector3 = amos.sites.valley.global_position
	var missed: Array[String] = []
	for from: Vector3 in [Vector3(-2.5, 0, 6.0), Vector3(0.5, 0, 5.0), Vector3(3.5, 0, 6.5)]:
		child.teleport(oak + from + Vector3.UP * 0.05, PI)
		await suite.frames(3)
		world.rig.arrive()
		for at: Vector3 in [Vector3(Treehouse.LADDER_X, 0.5, Treehouse.Z1 + 0.6), Vector3(Treehouse.LADDER_X, 1.3, Treehouse.Z1 + 0.25), Vector3(Treehouse.LADDER_X, Treehouse.DECK + 0.6, Treehouse.Z1 - 0.3)]:
			var found := child._thing_at(world.rig.camera.unproject_position(oak + at))
			if found != amos.way_up:
				missed.append("%s from %s: %s" % [at, from, found.prompt if found else "nothing"])
	suite.check(missed.is_empty(), "a finger on the ladder or the porch means the way up (%s)" % ", ".join(missed))
	child.teleport(oak + Vector3(0.5, 0.05, 7.0), PI)
	await suite.frames(3)
	world.rig.arrive()
	child._pointer_at(world.rig.camera.unproject_position(oak + Vector3(Treehouse.LADDER_X, 1.0, Treehouse.Z1 + 0.4)))
	var goal: Variant = child.walk_goal()
	suite.check(goal != null and (goal as Vector3).distance_to(foot) < 1.2, "and the child walks to its foot (%s)" % [goal])
	child.stop()
	var maps := NavigationServer3D.get_maps().size()
	child.teleport(foot, PI)
	await suite.frames(2)
	Interaction.interact(amos.way_up)
	await suite.frames(3)
	var room: RoomRegion = amos.room
	suite.check(room != null and Room.holds(child.global_position) and world.regions.get(Room.ID) == room, "climbing it opens the room up in the oak")
	if room:
		suite.eq(NavigationServer3D.get_maps().size(), maps, "the room shares the walking map of the other rooms")
		suite.check(room.find_children("*", "CharacterModel", true, false).is_empty() and room.find_children("*", "Light3D", true, false).is_empty(), "nobody is waiting inside, and it has no lamp of its own")
		suite.check(room.find_children("*", "NavigationRegion3D", true, false).size() == 1 and world.mood == "home", "it has a floor to walk on and indoor light")
		suite.check(room.get_tree().get_nodes_in_group("seats").any(func(seat: Node) -> bool: return room.is_ancestor_of(seat)), "there is a stool to sit on")
		suite.eq(Discovery.current, Room.ID, "the place is named while the child is in it")
		# A garden saved up there opens up there.
		var saved := SaveService.loaded_player
		var here := child.global_position + Vector3(0.4, 0, -0.6)
		amos._put_away()
		suite.check(amos.room == room, "the room stays while the child is in it")
		SaveService.loaded_player = {"position": [here.x, here.y, here.z], "facing": 0.5}
		child.teleport(foot, 0)
		amos._put_away()
		await suite.frames(2)
		suite.check(amos.room == null, "and is put away once they have left")
		amos._restore()
		await suite.frames(3)
		suite.check(amos.room != null and child.global_position.distance_to(here) < 0.05, "a garden saved in the treehouse opens there again")
		SaveService.loaded_player = saved
		room = amos.room
		Interaction.interact(room.way_out)
		await suite.frames(4)
		suite.check(child.global_position.distance_to(foot) < 0.3 and world.mood == "outdoor", "the way out comes down at the foot of the ladder")
		suite.check(amos.room == null and not world.regions.has(Room.ID), "and the room is put away")
	Days.start_day(100)
	await suite.frames(1)
	suite.eq(amos.dress(), "Winter", "in winter it is dressed for the snow")
	amos.enter()
	await suite.frames(2)
	suite.check(amos.room != null and amos.room.dress == "Winter", "inside too")
	if amos.room:
		Interaction.interact(amos.room.way_out)
		await suite.frames(4)


## With Less motion they are found at their stories some mornings, and stay.
static func _less_motion(suite: Node, world: World, rounds: Dictionary) -> void:
	Settings.set_value("reduced_motion", true)
	var found := {}
	var tried := 0
	for d in range(22, 43):
		if found.size() == 3:
			break
		tried += 1
		Days.start_day(d)
		await suite.frames(1)
		for who: String in rounds:
			var round: Round = rounds[who]
			if round.route.is_empty() or round._rain or round._special:
				continue
			var stop: Round.Stop = round.route[round.station]
			if stop.often > 1:
				found[who] = true
			if tried > 3:
				continue
			world.player.teleport(stop.at + Vector3(5.0, 0, 5.0), 0)
			var at := round.actor.global_position
			for i in 120:
				round.step(0.1)
			suite.check(round.actor.global_position.distance_to(at) < 0.5 and round.station == round.route.find(stop), "day %d: with Less motion %s stays where they are found" % [d, who])
	suite.eq(found.size(), 3, "and on some mornings each of them is at their own story")
	Settings.set_value("reduced_motion", false)
