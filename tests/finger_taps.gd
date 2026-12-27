extends RefCounted
## What a finger means: which of the things close together, a house rather than
## the meadow far behind it, and an answer the moment it lands.


static func run(suite: Node, world: World) -> void:
	await _choosing(suite)
	await _sheep_path(suite, world)
	await _sign(suite, world)
	await _crate(suite, world)
	await _walls(suite, world)
	await _answer(suite, world)


## A small stage seen as in the game, with things close together on it.
static func _choosing(suite: Node) -> void:
	var stage := Node3D.new()
	stage.position = Vector3(400, 300, 400)
	suite.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov = 55.0
	camera.position = Vector3(0, 4.2, 8.0)
	camera.look_at(stage.global_position + Vector3.UP * 1.2)
	var make := func(at: Vector3, prompt: String, size := Vector2.ZERO) -> Interactable:
		var it := Interactable.create(stage, at + Vector3(0, 0, 0.8 if size else 0.0), prompt, func() -> void: pass, 0.7, 1.6)
		if size:
			it.round_thing(at + Vector3(0, size.y / 2.0, 0), size)
		return it
	var choose := func(at: Vector3) -> Interactable:
		return Interaction.near_tap(camera, camera.unproject_position(stage.to_global(at)), stage.to_global(Vector3(at.x, 0, at.z - 4.0)))
	var bread: Interactable = make.call(Vector3(-0.5, 0, 0), "Help at the bread stall", Vector2(0.8, 0.5))
	var shop: Interactable = make.call(Vector3(0.5, 0, 0), "Buy food for supper", Vector2(0.8, 0.5))
	var table: Interactable = make.call(Vector3(-3.2, 0, 0), "Set the table", Vector2(1.7, 0.9))
	var basket: Interactable = make.call(Vector3(-3.5, 0, 0.5), "Pick up the basket", Vector2(0.4, 0.3))
	var friend := Interactable.create(stage, Vector3(3.0, 0, 0), "Say hello", func() -> void: pass, 0.7, 1.95)
	var hen: Interactable = make.call(Vector3(3.2, 0, 1.2), "Pet the hen", Vector2(0.4, 0.4))
	await suite.frames()
	suite.check(choose.call(Vector3(-0.5, 0.3, 0)) == bread and choose.call(Vector3(0.5, 0.3, 0)) == shop, "two jobs at one stall are told apart")
	suite.check(choose.call(Vector3(-3.5, 0.15, 0.5)) == basket and choose.call(Vector3(-2.6, 0.7, 0)) == table, "so are a basket and the table behind it")
	suite.check(choose.call(Vector3(3.0, 1.1, 0)) == friend and choose.call(Vector3(3.2, 0.2, 1.2)) == hen, "and a friend and the hen at their feet")
	suite.eq(choose.call(Vector3(3.0, 1.6, 0)), friend, "a tap by a friend's head is for them, not for the hill behind")
	bread.mark_used()
	suite.eq(choose.call(Vector3(-0.04, 0.3, 0)), shop, "between two, the one still to do")
	bread.set_meta(&"activity", "test_step")
	Interactable._step = {"activity": "test_step"}
	Interactable._step_frame = Engine.get_process_frames()
	suite.eq(choose.call(Vector3(0.04, 0.3, 0)), bread, "or the one today's letter asks for")
	Interactable._step_frame = -1
	MeshKit.solid(stage, Vector3(3.0, 3.0, 0.2), Vector3(2.5, 1.5, 2.0))
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	suite.eq(choose.call(Vector3(3.0, 1.1, 0)), null, "nobody is called from behind a wall")
	stage.free()


## Keep both ends of the path visible as the child passes the cottage.
static func _sheep_path(suite: Node, world: World) -> void:
	var squeezed := []
	for at: Vector3 in [Vector3(15.8, 0, -25.1), Vector3(17.6, 0, -25.04), Vector3(19.8, 0, -24.72)]:
		world.player.teleport(at, 0)
		await suite.frames(5)
		world.rig.arrive()
		if world.rig._clear < .9:
			squeezed.append(at)
	suite.check(squeezed.is_empty(), "the camera can see over Wool Cottage on the sheepfold path %s" % [squeezed])


## From beside the wilderness road the two ends of its sign are well outside
## the pole. Show this one sign without opening the road in the day-one save.
static func _sign(suite: Node, world: World) -> void:
	var post := world.get_node("Roadside/Signpost_wilderness") as Node3D
	var read := post.find_children("*", "Interactable", false, false)[0] as Interactable
	var shown := post.visible
	post.show()
	var from: Vector3 = Roadside.spot(Roadside.WILD, 4.0, -1.2).pos
	world.player.teleport(from + Vector3.UP * 0.05, 0)
	await suite.frames(4)
	world.rig.arrive()
	var tap := func(at: Vector3) -> Interactable:
		return world.player._thing_at(world.rig.camera.unproject_position(post.to_global(at)))
	suite.check(tap.call(Vector3(-1.05, 1.64, 0.27)) == read and tap.call(Vector3(0.95, 1.64, 0.27)) == read, "the arrow and the far end of the painted road sign both read it")
	suite.check(tap.call(Vector3.UP * 0.8) == read and tap.call(Vector3(-1.05, 0, 0.27)) == null, "the post still answers and the ground under the arrow is for walking")
	post.visible = shown


## The crate for the coop's roof stands clear of the hens, who are petted all
## day long: a finger anywhere on it means the crate.
static func _crate(suite: Node, world: World) -> void:
	var home := world.regions.home as Region
	var crate: Interactable
	for jobs: Array in home._job_spots.values():
		for job: Dictionary in jobs:
			if job.use.get_meta(&"activity", "") == "patch_roof":
				crate = job.use
	var conditions := crate.conditions
	crate.conditions = []
	crate.enabled = true
	for i in 3:
		(home.get_node(str(HomeSurprises.HENS[i])) as Node3D).position = HomeSurprises.COOP + Vector3(-1.0 + i, 0, 1.6)
	var missed := PackedStringArray()
	for from: Vector3 in [Vector3(-1.5, 0, 3.0), Vector3(0, 0, 3.0), Vector3(2.0, 0, 3.5)]:
		var foot := crate.middle() * Vector3(1, 0, 1)
		world.player.teleport(foot + from + Vector3.UP * 0.05, PI)
		await suite.get_tree().physics_frame
		world.rig.arrive()
		var camera: Camera3D = world.rig.camera
		for x: float in [-0.25, 0.0, 0.25]:
			for y: float in [0.05, 0.2, 0.4]:
				var at := foot + Vector3(x, y, 0.2)
				var found := world.player._thing_at(camera.unproject_position(at))
				if found != crate and (found == null or found.get_parent() is Wanderer):
					missed.append("%s from %s: %s" % [Vector2(x, y), from, found.prompt if found else "nothing"])
	suite.check(missed.is_empty(), "a finger on the coop roof's crate doesn't mean a hen (%s)" % ", ".join(missed))
	crate.conditions = conditions
	home._sync_job_spots()


## Points a finger at `at`, as the child stands now, and tells where the walk ends.
static func _tap(suite: Node, world: World, from: Vector3, at: Vector3) -> Vector3:
	var child := world.player
	child.teleport(from, 0)
	for i in 4:
		await child.get_tree().physics_frame
	world.rig.snap()
	child._pointer_at(child.camera.unproject_position(at))
	var goal: Variant = child.walk_goal()
	var end: Vector3 = goal if goal != null else child.global_position
	var length := child._way_length(child._path)
	child.stop()
	suite.check(length < 25.0, "a tap at %s makes no long way round (%.1f m)" % [at, length])
	return end


static func _walls(suite: Node, world: World) -> void:
	var home := world.regions.home as Node3D
	var end := await _tap(suite, world, home.to_global(Vector3(1.0, 0.05, 0.5)), home.to_global(Vector3(0.7, 0.5, -2.85)))
	suite.check(home.to_local(end).z > -2.9 and home.to_local(end).z < 0.5, "a tap on the cottage's back wall stays in the cottage (%s)" % home.to_local(end))
	var chapel := world.regions.chapel as Node3D
	var from := chapel.to_global(Vector3(4.0, 0.05, 14.0))
	end = await _tap(suite, world, from, chapel.to_global(Vector3(2.5, 3.2, 3.4)))
	suite.check(end.distance_to(from) < 14.0 and chapel.to_local(end).z > 1.0, "a tap on the chapel's front walks up to it, not round to the meadow behind (%s)" % chapel.to_local(end))


## The light, the friend who waits, and the one who has walked on meanwhile.
static func _answer(suite: Node, world: World) -> void:
	var child := world.player
	var tree := child.get_tree()
	var here := world.open_spot(Vector3(-15.0, 0, 9.0))
	child.teleport(here, 0)
	var spot := Interactable.create(world, here + Vector3(0.5, 0, -5.0), "Look at the test", func() -> void: pass, 0.6, 1.4)
	var uses := [0]
	spot.action = func() -> void: uses[0] += 1
	spot.reach = 1.2
	spot.mark_used()
	for i in 4:
		await tree.physics_frame
	world.rig.snap()
	Interaction.update_focus(child.global_position, child.facing())
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = child.camera.unproject_position(spot.middle())
	suite.check(not spot.is_marked(), "what was done today is quiet")
	child._unhandled_input(press)
	suite.check(spot.is_marked() and spot._halo.visible and spot._bright, "the moment a finger lands, the thing lights up")
	var drag := InputEventMouseMotion.new()
	drag.position = press.position + Vector2.DOWN * 60
	child._input(drag)
	suite.check(not spot.is_marked() and child._steering, "steering away lets it go")
	press.pressed = false
	child._input(press)
	press.pressed = true
	child._unhandled_input(press)
	press.pressed = false
	child._input(press)
	suite.check(child._pending_use == spot and spot.is_marked(), "it stays lit while the child is on the way")
	suite.check(child._spots[0].visible and child._spots[0].global_position.distance_to(child.walk_goal() as Vector3) < 0.3, "and a light shows where the child will stand")
	child.walk_to(here + Vector3(2, 0, 0))
	suite.check(not spot.is_marked(), "until they turn to something else")
	# It moves on while the child is coming.
	child._pointer_at(press.position)
	spot.position += Vector3(-2.6, 0, 0.6)
	for i in 300:
		await tree.physics_frame
		if uses[0] > 0:
			break
	suite.check(uses[0] == 1 and Vector2(spot.global_position.x - child.global_position.x, spot.global_position.z - child.global_position.z).length() <= spot.reach + 0.1, "whatever has walked on meanwhile is followed")
	suite.check(not spot.is_marked(), "and the light goes once the child is there")
	spot.free()
	var picture := Interactable.create(world, here + Vector3(0.5, 0, -5.0), "Look at the test", func() -> void: pass, 0.6, 1.4)
	picture.on_wall(picture.position + Vector3.UP, Vector2.ONE)
	picture.mark_used()
	picture.answer(true)
	var felt: float = picture._wall_light.get_shader_parameter("strength")
	picture.answer(false)
	picture._used.clear()
	picture.set_nearby(true)
	var quiet: float = picture._wall_light.get_shader_parameter("strength")
	suite.check(picture.is_marked() and felt > quiet and is_equal_approx(quiet, 0.6), "a picture on the wall glows quietly again after a touch")
	picture.free()
	# An animal looks up and waits.
	var sheep := Wanderer.new().setup(FarmAnimal.make("sheep"), 3)
	sheep.position = here + Vector3(-1.0, 0, -6.0)
	world.add_child(sheep)
	var pat := Interactable.create(sheep, Vector3.ZERO, "Pet the sheep", func() -> void: uses[0] += 1, 0.6, 1.3)
	pat.reach = 1.6
	child.teleport(here, 0)
	world.rig.snap()
	await tree.physics_frame
	var body := pat._body_box(sheep.model)
	suite.check(body.position.y > -0.1 and body.end.y > 0.6 and body.end.y < 1.3, "a finger finds a sheep where one sees it (%s)" % body)
	child.walk_to(pat.approach_point(child.global_position), pat)
	suite.check(not pat._glow_meshes.is_empty() and pat._halo.visible, "chosen, it shines along its outline and from behind")
	pat.set_nearby(true)
	pat.answer(false)
	suite.check(pat.is_marked() and not pat._halo.visible, "and only along its outline when it is just near")
	pat.set_nearby(false)
	pat.answer(true)
	var stood := sheep.position
	for i in 200:
		await tree.physics_frame
		if uses[0] > 1:
			break
	suite.check(uses[0] == 2 and sheep.position.distance_to(stood) < 0.05, "a sheep waits for the child who chose it")
	child.stop()
	sheep.free()
