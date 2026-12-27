extends RefCounted
## The animals' own lives (scripts/world/lives): only while a child is near,
## always giving way to a pat, a call or scattered grain, and never saying or
## asking anything.

const Life := preload("res://scripts/world/lives/life.gd")
const Hen := preload("res://scripts/world/lives/hen_life.gd")
const Cat := preload("res://scripts/world/lives/cat_life.gd")
const Farm := preload("res://scripts/world/lives/farm_life.gd")
const Bath := preload("res://scripts/world/lives/bird_bath.gd")
const DayLight := preload("res://scripts/world/day_light.gd")
const STEP := 1.0 / 30.0


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var lives := world.lives
	var before := child.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var day := Days.current_day
	var letter := Invitations.pending_id
	var played := world.free_play
	var kept := {}
	for fact: String in [AnimalLives.FRIENDS, "animals.lamb.petted_day", "animals.cat.petted_day", "animals.hen.petted_day", "home.hens_fed_day", DayLight.PLAYED]:
		kept[fact] = WorldState.get_fact(fact)
		WorldState.clear_fact(fact)
	Interaction.clear_focus()
	Settings.set_value("reduced_motion", false)
	Days.start_day(60)
	Invitations.pending_id = ""
	world.free_play = -1.0
	world.mood = "outdoor"
	lives.set_process(false)
	await suite.frames()
	_only_nearby(suite, world)
	_hens(suite, world)
	_lambs(suite, world)
	_cats(suite, world)
	_handed_over(suite, world)
	_evening(suite, world)
	_after_rain(suite, world)
	_less_motion(suite, world)
	_loved_flower(suite, world)
	for fact: String in kept:
		if kept[fact] == null:
			WorldState.clear_fact(fact)
		else:
			WorldState.set_fact(fact, kept[fact])
	world.free_play = played
	Settings.set_value("reduced_motion", still)
	Days.start_day(day)
	Invitations.pending_id = letter
	child.teleport(before.origin, before.basis.get_euler().y)
	lives.set_process(true)
	await suite.frames()


static func _stand(world: World, at: Vector3) -> void:
	world.player.teleport(at, 0.0)
	world.rig.arrive()
	world.lives.look_round()


## `seconds` of one animal's day.
static func _live(who: Wanderer, seconds: float, until := Callable()) -> bool:
	for i in int(seconds / STEP):
		who._process(STEP)
		if until.is_valid() and until.call():
			return true
	return not until.is_valid()


static func _hen(world: World, name: String) -> Wanderer:
	return world.regions.home.get_node(name)


static func _only_nearby(suite: Node, world: World) -> void:
	var lives := world.lives
	_stand(world, Vector3(300, 0, 300))
	var busy := func() -> Array: return lives._flock.filter(func(one: Dictionary) -> bool: return one.who.routine is Life)
	suite.check(lives._flock.size() > 15 and busy.call().is_empty(), "with nobody near, no animal has more to do than potter about")
	var hen := _hen(world, "Hetty")
	var plain: Mesh = hen.model.get_child(0).mesh
	var gadgets := world.find_children("*", "Interactable", true, false).size()
	var lights := world.find_children("*", "Light3D", true, false).size()
	_stand(world, hen.global_position + Vector3(0, 0, 3))
	suite.check(hen.routine is Hen and hen.posed and hen.model.get_child(0).mesh != plain, "a hen near the child has her own life, and joints")
	suite.check(busy.call().size() <= 6, "only the yard the child stands in is awake (%d)" % busy.call().size())
	suite.eq(world.find_children("*", "Interactable", true, false).size(), gadgets, "nothing new asks to be touched")
	suite.eq(world.find_children("*", "Light3D", true, false).size(), lights, "and no light is added")
	_stand(world, Vector3(300, 0, 300))
	suite.check(hen.routine == null and not hen.posed and hen.model.get_child(0).mesh == plain, "she has her plain shape back when the child has gone")
	suite.check(hen.model.get_child(0).skin == null, "without any joints left behind")


static func _hens(suite: Node, world: World) -> void:
	var hetty := _hen(world, "Hetty")
	var dot := _hen(world, "Dot")
	var pearl := _hen(world, "Pearl")
	_stand(world, hetty.global_position + Vector3(0, 0, 4))
	var life: Hen = pearl.routine
	suite.check(life.scratcher > (hetty.routine as Hen).scratcher and (dot.routine as Hen).friend == hetty and life.friend == null, "each has her own ways: Dot goes after Hetty, Pearl would sooner scratch")
	var leg := life.joints.JOINTS.find(&"leg_l")
	life.start("scratch", 3.6)
	life._side = -1.0
	var most := [0.0] # (a lambda only shares what is in a box)
	var from := pearl.position
	_live(pearl, 1.6, func() -> bool:
		most[0] = maxf(most[0], life.joints.bones.get_bone_pose_rotation(leg).get_angle())
		return false)
	suite.check(most[0] > 0.6, "scratching throws a foot back")
	_live(pearl, 2.2)
	suite.check(pearl.position.distance_to(from) > 0.05 and pearl.position.distance_to(from) < 0.4, "and she steps back to see what turned up")
	# A friend goes after a friend.
	var after: Hen = dot.routine
	hetty.position = dot.position + Vector3(1.2, 0, 0.2)
	after.start("follow", 8.0)
	_live(dot, 6.0)
	suite.check(dot.position.distance_to(hetty.position) < Hen.BESIDE + 0.2, "Dot goes after Hetty and keeps just behind her")
	# Whatever she is about, a pat comes first, and grain.
	after.start("scratch", 3.6)
	dot.pause_for(2.0)
	_live(dot, 0.2)
	suite.check(after.doing.is_empty() and dot._face_player > 0.0, "a pat comes first")
	dot._face_player = 0.0
	after.start("follow", 8.0)
	dot.visit(dot.global_position + Vector3(1.4, 0, 0), 6.0, 0.1, 2.0)
	_live(dot, 3.0)
	suite.check(after.doing.is_empty() and dot.position.distance_to(dot.home) < 0.4, "and so does grain")
	dot._visit_until = 0.0
	_live(dot, 0.2)


static func _lambs(suite: Node, world: World) -> void:
	var lives := world.lives
	var lambs: Array = lives._of("valley", "lamb").map(func(one: Dictionary) -> Wanderer: return one.who)
	var known := Journal.has_entry("found", "pet_lamb")
	var gate := Vector3(24.9, 0, -22.4)
	_stand(world, gate + Vector3(-9, 0, 0))
	_stand(world, gate)
	if not known:
		_live(lambs[0], 3.0)
		suite.check(lambs.all(func(l: Wanderer) -> bool: return str(l.routine.doing) == ""), "lambs that don't know the child go on grazing")
	_stand(world, Vector3(300, 0, 300))
	# Which lamb it was is remembered, not only that there was one.
	AnimalLives.befriend(lambs[1])
	suite.check(WorldState.get_fact(AnimalLives.FRIENDS) == {"lamb_1": Days.current_day} and lives.knows(lambs[1]) and not lives.knows(lambs[0]), "the lamb that was stroked is the one that remembers")
	AnimalLives.befriend(lambs[1])
	Days.start_day(61)
	suite.eq(WorldState.get_fact(AnimalLives.FRIENDS), {"lamb_1": 60}, "since the first time, however often")
	for i in 2:
		lambs[i].position = lambs[i].home
	_stand(world, gate)
	var friend: Farm = lambs[1].routine
	var shy: Farm = lambs[0].routine
	suite.check(shy.elder == lambs[1] and friend.elder == null, "the other one goes after it")
	for i in 300:
		lambs[1]._process(STEP)
		lambs[0]._process(STEP)
	suite.check(friend.away() < 1.6 and friend.doing in ["stay", ""], "it comes across the fold to its friend (%.1f m)" % friend.away())
	suite.check(shy.away() < 3.2 and shy.away() > friend.away(), "the shy one not quite so near (%.1f m)" % shy.away())
	suite.check(lambs.all(func(l: Wanderer) -> bool: return AnimalLives.FOLD.grow(0.3).has_point(Vector2(l.position.x, l.position.z))), "both inside their fold, clear of the troughs")
	for i in 500:
		lambs[1]._process(STEP)
	suite.check(friend.doing == "" and friend._met, "after a while it goes back to grazing, and doesn't come again and again")
	# From outside the fence it comes as far as the fence.
	friend._met = false
	lambs[1].position = Vector3(28, 0, -22)
	_stand(world, Vector3(27.5, 0, -17.2))
	_live(lambs[1], 8.0)
	suite.check(absf(lambs[1].position.z - AnimalLives.FOLD.end.y) < 0.2, "and to a child outside the fence as far as the fence")


static func _cats(suite: Node, world: World) -> void:
	var lives := world.lives
	var tabby: Wanderer = lives._of("village", "cat")[0].who
	_stand(world, tabby.global_position + Vector3(0, 0, 8))
	var life: Cat = tabby.routine
	suite.check(life.doing == "nap" and life._said == "doze", "the tabby is asleep when somebody comes by")
	_live(tabby, 3.0)
	suite.check(life.doing == "nap", "and sleeps on while they are not near")
	_stand(world, tabby.global_position + Vector3(0, 0, 3))
	_live(tabby, 0.5)
	suite.check(life.doing == "stretch", "she wakes and stretches as they come near")
	var poses := {}
	_live(tabby, 9.0, func() -> bool:
		poses[life._said] = true
		return false)
	suite.check(poses.has("bow") and poses.has("rock") and poses.has("lick") and (poses.has("wipe") or poses.has("wipe'")), "fore and aft, and then she washes behind her ears")
	# Somebody she knows gets a slow blink.
	lives.befriend(tabby)
	life.start("greet", 5.5)
	var shut := [0.0]
	_live(tabby, 9.0, func() -> bool:
		if life.doing == "greet" and life.joints._face.to.x == 0.0:
			shut[0] += STEP
		return life.doing != "greet")
	suite.check(shut[0] > 0.6 and life.away() < 1.2, "to a friend she comes, sits down and shuts her eyes slowly (%.1f s)" % shut[0])
	# The butterfly.
	life._let_fly()
	life.start("butterfly", 13.0)
	var landed := [false]
	_live(tabby, 14.0, func() -> bool:
		if is_instance_valid(life._butterfly) and life._fly > 8.0 and life._fly < 9.5:
			landed[0] = landed[0] or life._butterfly.position.distance_to(tabby.position) < 0.65
		return life.doing.is_empty())
	suite.check(landed[0] and life._butterfly == null, "a butterfly sits on her nose for a moment and is off again")
	life._let_fly()
	life.start("butterfly", 13.0)
	tabby.pause_for(2.0)
	_live(tabby, 0.1)
	suite.check(life.doing.is_empty() and life._butterfly == null, "a pat sends it off")
	tabby._face_player = 0.0
	for i in 12:
		life._choose()
		suite.check(life.doing in ["nap", "wash", "hark", "butterfly"], "she always finds something to do")
	life._send_off()
	_stand(world, Vector3(300, 0, 300))
	suite.check(tabby.position.distance_to(tabby.home) <= tabby.radius + 1.0, "she is back where she lives when nobody looks")


## The light in the cottage asks for the cat while it lives its own morning
## beside the child. One pair of hands holds its joints at a time.
static func _handed_over(suite: Node, world: World) -> void:
	const Rug := preload("res://tests/cottage_sunspot.gd")
	Rug._cat_in_yard(world)
	var cat := Rug._home_cat(world)
	_stand(world, cat.global_position + Vector3(0, 0, 2.5))
	suite.check(cat.routine is Cat, "the family's cat has a life of its own beside the child")
	var kitten := Rug._spot(world).kitten
	kitten._fit(cat)
	var body := cat.model.get_child(0) as MeshInstance3D
	var worn := cat.model.find_children("*", "Skeleton3D", false, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	suite.check(cat.routine == null and worn == [kitten.joints.bones], "the game with the light takes over its joints")
	world.lives.look_round()
	suite.check(body.get_node_or_null(body.skeleton) == kitten.joints.bones and body.skin != null, "and keeps them while it plays")
	kitten.drop()
	suite.check(Rug._is_itself(cat), "afterwards it is the plain cat again")


static func _evening(suite: Node, world: World) -> void:
	var lives := world.lives
	var hens: Array[Wanderer] = [_hen(world, "Hetty"), _hen(world, "Dot"), _hen(world, "Pearl")]
	_stand(world, hens[0].global_position + Vector3(0, 0, 4))
	world.free_play = DayLight.daylight(world._free_day()) + AnimalLives.TO_BED + 45.0
	suite.check(lives.resting(), "bedtime comes with the evening")
	for i in 1200:
		for hen in hens:
			hen._process(STEP)
	suite.check(hens.all(func(h: Wanderer) -> bool: return h.routine.doing == "sit"), "the hens walk home and sit down")
	suite.check(hens[0].position.distance_to(hens[1].position) < 0.6 and hens[1].position.distance_to(hens[2].position) < 0.6 and hens[0].position.distance_to(hens[1].position) > 0.3, "side by side")
	hens[0].pause_for(1.0)
	_live(hens[0], 0.3)
	suite.check(hens[0].routine.doing == "", "a pat still wakes one")
	_live(hens[0], 6.0)
	suite.check(hens[0].routine.doing == "sit", "and she sits down again")
	# Whoever comes late finds them asleep already.
	_stand(world, Vector3(300, 0, 300))
	world.free_play += 60.0
	var tabby: Wanderer = lives._of("village", "cat")[0].who
	var pug: Wanderer = lives._of("village", "dog")[0].who
	pug.stop_following()
	_stand(world, (world.regions.village as Region).to_global(Vector3(-2.6, 0, -2.4)))
	suite.check(tabby.routine.doing == "bed" and pug.routine.doing == "bed" and tabby.position.distance_to(pug.position) < 1.1, "the tabby and the little dog are asleep side by side under the lantern")
	var sheep: Wanderer = lives._of("valley", "sheep")[0].who
	_stand(world, sheep.global_position + Vector3(0, 0, 5))
	_live(sheep, 3.0)
	suite.check(sheep.routine.doing == "bed" and sheep.model.position.y < -0.2, "the sheep lie in the grass")
	Days.start_day(62)
	world.free_play = -1.0
	suite.check(tabby.routine == null and tabby.position.distance_to(tabby.home) < 0.1 and sheep.model.position.y == 0.0, "in the morning everybody is up and in their place")


static func _after_rain(suite: Node, world: World) -> void:
	var lives := world.lives
	var spot := (world.regions.village as Region).to_global(Vector3(2.0, 0, 7.4))
	Days.start_day(60)
	_stand(world, spot)
	suite.check(not Days.after_rain() and not lives._bathe(world.player.global_position), "no bath without a puddle")
	Days.start_day(58)
	world.free_play = -1.0
	_stand(world, spot)
	var bathing := lives._bathe(world.player.global_position)
	suite.check(Days.after_rain() and bathing, "the morning after rain a bird comes to a puddle")
	if not bathing:
		return
	var bird: Wanderer = lives._bathers.filter(func(b: Wanderer) -> bool: return b.routine is Bath)[0]
	var bath: Bath = bird.routine
	var home := bird.position
	suite.check(not lives._bathe(world.player.global_position), "one at a time")
	var did := {}
	_live(bird, 20.0, func() -> bool:
		if bird.routine:
			did[bath.doing] = true
		return bird.routine == null)
	suite.check(did.has("dip") and did.has("splash") and did.has("shake") and did.has("home"), "it dips, splashes, shakes itself and flies home (%s)" % str(did.keys()))
	suite.check(bird.routine == null and bird.position.distance_to(home) < 0.1 and not bird.posed, "and hops about as before")
	lives._bathe(world.player.global_position)
	bird = lives._bathers.filter(func(b: Wanderer) -> bool: return b.routine is Bath)[0]
	bath = bird.routine
	_live(bird, 2.0)
	world.player.teleport(bath.spot + Vector3(1.0, 0, 0), 0.0)
	_live(bird, 0.1)
	suite.check(bath.doing == "home", "somebody too near, and it is off")
	Days.start_day(60)
	suite.check(bird.routine == null, "a new morning ends it")


static func _less_motion(suite: Node, world: World) -> void:
	var lives := world.lives
	var tabby: Wanderer = lives._of("village", "cat")[0].who
	Settings.set_value("reduced_motion", true)
	Days.start_day(58)
	_stand(world, tabby.global_position + Vector3(0, 0, 3.6))
	var life: Cat = tabby.routine
	suite.check(life.still and life.joints.still and not lives._bathe(world.player.global_position), "less motion: poses only, and nobody splashes")
	var found := {}
	for i in 8:
		life._choose()
		found[life.doing] = true
	suite.check(not found.has("butterfly") and not found.has("hark"), "no butterfly and no stalking")
	Settings.set_value("reduced_motion", false)
	suite.check(tabby.routine == null, "the switch starts everybody afresh")
	Days.start_day(60)


static func _loved_flower(suite: Node, world: World) -> void:
	var visits := preload("res://scripts/world/bloom_visits.gd").new()
	world.add_child(visits)
	visits.visit([Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK] as Array[Vector3])
	visits.loved = 2
	visits._index = 2
	var way := []
	for i in 7:
		way.append(visits._index)
		visits._index = visits._after(visits._index)
	suite.eq(way, [2, 0, 2, 1, 2, 3, 2], "the butterfly looks into every flower and always comes back to the child's first")
	var evening := world.evening
	visits._index = 2
	visits.landed = true
	world.evening = 0.5
	suite.check(visits.is_asleep(), "in the last of the sun it folds its wings there")
	visits._index = 1
	suite.check(not visits.is_asleep(), "nowhere else")
	world.evening = evening
	visits.free()
