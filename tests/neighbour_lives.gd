extends RefCounted
## Neighbours with lives (docs/review/LIVING_VILLAGE.md): the quilt, the cart
## that is mended and stays mended, the girl in the treehouse, the ball that
## comes to a child who stands and watches, and the village getting ready for
## the night.

const Round := preload("res://scripts/world/neighbour_day.gd")
const Quilt := preload("res://scripts/world/soul/ruth_quilt.gd")
const Wheel := preload("res://scripts/world/soul/cart_wheel.gd")
const Lookout := preload("res://scripts/world/soul/treehouse_lookout.gd")
const Playmates := preload("res://scripts/world/playmates.gd")
const STEP := 0.05
const FACTS := ["village.pantry_labels", "workshop.window", "home.eggs_day", "home.hens_fed_day", "stories.said.ruth.labels", "stories.said.ruth.window", "stories.said.ruth.given"]


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var before := child.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var day := Days.current_day
	var letter := Invitations.pending_id
	var play := world.free_play
	var kept := {}
	for fact: String in FACTS:
		kept[fact] = WorldState.get_fact(fact)
		WorldState.clear_fact(fact)
	Interaction.clear_focus()
	Settings.set_value("reduced_motion", false)
	await _quilt(suite, world)
	await _wheel(suite, world)
	await _lookout(suite, world)
	await _catch(suite, world)
	await _washing(suite, world)
	await _night(suite, world)
	for fact: String in kept:
		if kept[fact] == null:
			WorldState.clear_fact(fact)
		else:
			WorldState.set_fact(fact, kept[fact])
	world.free_play = play
	child.teleport(before.origin, before.basis.get_euler().y)
	Settings.set_value("reduced_motion", still)
	Days.start_day(day)
	Invitations.pending_id = letter
	world.free_play = play
	await suite.frames()


static func _story(world: World, script: GDScript) -> VillageStory:
	return world.stories.all.filter(func(s: VillageStory) -> bool: return s.get_script() == script)[0]


static func _dry(from: int) -> int:
	while Days.raining(from):
		from += 1
	return from


static func _quilt(suite: Node, world: World) -> void:
	var quilt := _story(world, Quilt)
	var grows := true
	for d in range(2, 71):
		grows = grows and quilt.patches(d) >= quilt.patches(d - 1)
	suite.check(grows and quilt.patches(3) < 6 and quilt.patches(70) >= 28, "Mrs. Ruth's quilt grows from a few patches to a whole one (%d, %d)" % [quilt.patches(3), quilt.patches(70)])
	suite.check(quilt.kept_patches().is_empty(), "no patch claims something that was never done")
	Days.start_day(_dry(50))
	var plain := quilt.look(Days.current_day)
	WorldState.set_fact("village.pantry_labels", true)
	suite.check(quilt.kept_patches() == ["label"] and quilt.look(Days.current_day) != plain, "the pantry labels the child wrote have a patch of their own")
	suite.eq(world.stories.topic("Mrs. Ruth"), "story.ruth.labels", "and she remembers them")
	suite.check(world.stories.words("Mrs. Ruth", "story.ruth.labels").length() < 110 and world.stories.topic("Mrs. Ruth") == "", "in one sentence, once")
	WorldState.clear_fact("village.pantry_labels")
	# The basket for the musician, and the jug that comes back.
	var given := 0
	for d in range(1, 15):
		if quilt.basket_day(d) and not Days.raining(d):
			given += 1
	suite.check(given >= 2 and given <= 5, "a basket goes to the blue house now and then, not every day (%d in two weeks)" % given)


static func _wheel(suite: Node, world: World) -> void:
	var wheel := _story(world, Wheel)
	var looks := {}
	for d in [8, 11, 13, 15, 40, 100]:
		looks[d] = wheel.look(d)
	suite.check(looks[8] != looks[11] and looks[11] != looks[13] and looks[13] != looks[15], "the cart loses its wheel, it is worked on, and it is on again")
	var broken := 0
	for d in range(15, 130):
		broken += 1 if wheel.stage(d) in [wheel.stage(11), wheel.stage(13)] else 0
	suite.eq(broken, 0, "and it stays mended through spring, summer and autumn")
	suite.check(range(130, 253).filter(func(d: int) -> bool: return wheel.stage(d) in [wheel.stage(11), wheel.stage(13)]).size() <= 5, "much later the other one has its turn")
	var amos: Round = world.regions.village._villagers.amos[0].routine
	Days.start_day(13)
	await suite.frames(1)
	if not Days.raining():
		suite.check(amos.route.any(func(s: Round.Stop) -> bool: return s.work == "mallet"), "Mr. Amos has the wheel among his work while it is off")
	Days.start_day(_dry(20))
	await suite.frames(1)
	suite.check(not amos.route.any(func(s: Round.Stop) -> bool: return s.work == "mallet"), "and not once it is done")


static func _lookout(suite: Node, world: World) -> void:
	var village: Region = world.regions.village
	var round: Round = village.shoppers[4].routine
	Days.start_day(60)
	await suite.frames(1)
	suite.check(not round.route.any(func(s: Round.Stop) -> bool: return s.work == "climb_up"), "nobody climbs a treehouse that is not built yet")
	var day := 72
	while not round.route.any(func(s: Round.Stop) -> bool: return s.work == "climb_up") and day < 90:
		Days.start_day(day)
		await suite.frames(1)
		day += 1
	suite.check(day < 90, "in autumn the girl from the market has a climb in her day")
	var people := world.find_children("*", "CharacterModel", true, false).size()
	world.free_play = -1.0
	var high := 0.0
	var seen := {}
	var let_down := true
	world.player.teleport(village.to_global(Vector3(2, 0, 6)), 0)
	for i in 14000:
		round.step(STEP)
		high = maxf(high, round.actor.position.y)
		if round.aloft():
			seen[round.working] = true
			let_down = let_down and not round.can_go_home()
		elif seen.has("climb_down"):
			break
	suite.check(high > 1.2 and seen.has_all(["climb_up", "spyglass", "climb_down"]) and not round.aloft(), "she climbs up, looks out through a spyglass and comes down again (%.1f m, %s)" % [high, seen.keys()])
	suite.check(let_down, "nobody sends her home while she is up there")
	suite.eq(world.find_children("*", "CharacterModel", true, false).size(), people, "and it is she, not somebody new")
	# Late in the evening she does not set out any more.
	world.free_play = 100000.0
	var late := true
	for i in 6000:
		round.step(STEP)
		late = late and not round.aloft()
	suite.check(late, "in the evening she stays on the ground")
	world.free_play = -1.0
	Settings.set_value("reduced_motion", true)
	Days.start_day(day - 1)
	await suite.frames(1)
	var up_there := round.actor.position
	for i in 200:
		round.step(STEP)
	suite.check(round.aloft() and round.actor.position == up_there and round.can_go_home(), "with Less motion she is simply up there, looking out, and can go home from there")
	Settings.set_value("reduced_motion", false)


static func _catch(suite: Node, world: World) -> void:
	var child := world.player
	var village: Region = world.regions.village
	Days.start_day(_dry(60))
	await suite.frames(1)
	var games: Node = world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == Playmates)[0]
	var ball: Node3D = games.ball
	child.teleport(village.to_global(Vector3(-0.6, 0, 7.6)), 0)
	child.velocity = Vector3.ZERO
	var start := child.global_position
	ball.begin(games.square.friends)
	ball.guest = child
	var asked := 0
	var in_hand := false
	for i in 1200:
		if ball.asking:
			asked += 1
		if ball._holder == ball.GUEST and not ball.airborne:
			in_hand = in_hand or ball.global_position.distance_to(child.global_position + Vector3.UP * 0.9) < 0.75
		if ball.step(STEP) or ball.caught > 0 and ball._holder != ball.GUEST and not ball.airborne:
			break
	suite.check(asked > 20 and ball.caught == 1, "whoever has the ball holds it out to a child who stands and watches, and the child gets it")
	suite.check(in_hand and child.global_position.distance_to(start) < 0.01, "it lies in the child's hands, and nobody moves the child")
	suite.check(not child.in_hand.is_valid(), "and once it is thrown back the child's arms are their own")
	# Walks off while it is in the air.
	ball.begin(games.square.friends)
	ball.guest = child
	var thrown := false
	for i in 1200:
		if ball.airborne and ball._next == ball.GUEST and not thrown:
			thrown = true
			child.teleport(village.to_global(Vector3(3.5, 0, 9.5)), 0)
			ball.guest = null
		if ball.step(STEP) or thrown and not ball.airborne:
			break
	suite.check(thrown and ball.caught == 0 and ball._holder != ball.GUEST and ball.visible, "a child who walks away has missed nothing: a friend catches it")
	# Walks off while being asked.
	ball.begin(games.square.friends)
	ball.guest = child
	for i in 1200:
		if ball.asking:
			ball.guest = null
			ball.step(STEP)
			break
		ball.step(STEP)
	suite.check(not ball.asking and not child.in_hand.is_valid(), "or while the ball is held out")
	ball.finish()
	suite.check(not ball.visible and not child.in_hand.is_valid(), "and it all goes away together")


static func _washing(suite: Node, world: World) -> void:
	var line: Node3D = world.regions.village.find_child("Washing", true, false)
	var home: Node3D = world.regions.home.find_child("Washing", true, false)
	suite.check(line != null and home != null and line.pieces.size() >= 4 and home.pieces.size() >= 4, "washing hangs behind the wool cottage and at home")
	suite.eq(line.find_children("*", "MeshInstance3D", true, false).size(), 1, "all of it in one drawing")
	var wet := 1
	while not Days.raining(wet):
		wet += 1
	Days.start_day(wet)
	await suite.frames(1)
	suite.check(line.hanging() == 0 and not line.use.is_available(), "not on a rainy day")
	Days.start_day(_dry(60))
	await suite.frames(1)
	suite.eq(line.hanging(), line.pieces.size(), "and on a dry one it is all out again")
	var child := world.player
	child.teleport(line.to_global(Vector3(line._length / 2.0, 0, 1.5)), 0)
	line.settle()
	var i: int = line.nearest(child.global_position.dot(Vector3.ZERO) + line._length / 2.0)
	line.touch()
	var far := 0.0
	for k in 40:
		line.step(1.0 / 60.0)
		far = maxf(far, absf(line.pieces[i].angle))
	suite.check(far > 0.6 and signf(line.pieces[i].angle) != 0.0, "a touch sends it flying (%.1f)" % far)
	for k in 1200:
		line.step(1.0 / 60.0)
	suite.check(line.pieces.all(func(p: Object) -> bool: return absf(p.angle) < 0.6), "and it calms down by itself")
	line._near = false
	for one in line.pieces:
		one.speed = 0.0
	suite.check(line.asleep() and not line.use.has_marker() and line.use.finished_today(), "with nobody by it takes no time, and it never asks to be touched")
	Settings.set_value("reduced_motion", true)
	suite.check(not line.is_processing() and line.pieces.all(func(p: Object) -> bool: return p.angle == 0.0), "with Less motion it hangs still")
	Settings.set_value("reduced_motion", false)


static func _night(suite: Node, world: World) -> void:
	var town := world.get_node("VillageEvening")
	var village: Region = world.regions.village
	var ruth: Round = village._villagers.ruth[0].routine
	Days.start_day(_dry(60))
	await suite.frames(1)
	suite.check(town.steps._lit.is_empty(), "by day no lantern burns on a doorstep")
	suite.eq(town.steps._at.size(), town.PLAN.size(), "every neighbour has one")
	# In sight, but not beside her way: for a child as near as that she stops.
	world.player.teleport(village.to_global(Vector3(17.5, 0, 10.5)), 0)
	var work: Dictionary = town._work(3)
	work.then = {"at": village.to_global(town.BY_THE_LINE), "yaw": 0.0, "pieces": town.washing.hanging()}
	var pieces: int = town.washing.hanging()
	ruth._wave_time = -1.0
	ruth.actor.global_position = work.at
	suite.check(ruth.go_home(town._door(town.PLAN.ruth[2]), work), "Mrs. Ruth sets out for home")
	ruth.homeward.taken_down.connect(town.washing.take_one)
	var left := {}
	var carried := false
	for i in 4000:
		ruth.step(STEP)
		left[town.washing.hanging()] = true
		if ruth.homeward and town.washing.hanging() == 0 and ruth.homeward.part == 2:
			carried = carried or ruth.working == "washing"
		if ruth.gone:
			break
	suite.check(left.size() == pieces + 1 and town.washing.hanging() == 0, "piece after piece she takes the washing off the line (%d)" % pieces)
	suite.check(carried and ruth.gone, "carries it home in the basket, and goes in")
	town.steps.burn("ruth")
	suite.check(town.steps.is_lit("ruth") and town.steps._panes.multimesh.visible_instance_count == 1 and town.steps.find_children("*", "Light3D", true, false).is_empty(), "then her lantern burns, without a light of its own")
	Days.start_day(_dry(Days.current_day + 1))
	await suite.frames(1)
	suite.check(town.steps._lit.is_empty() and town.washing.hanging() == pieces and not ruth.gone, "and in the morning everything is out again")
