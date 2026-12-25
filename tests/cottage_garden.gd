extends RefCounted
## Test the screen tap and the child's approach, not just the planting callback.

static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var before := child.global_transform
	var previous := WorldState.to_save()
	var path := SaveService.path
	SaveService.path += ".planting"
	var patch := world.get_node("SeedGarden") as SeedGarden
	suite.check(patch._plots.size() == 8 and patch.yard.title.text == "My garden", "eight cottage beds welcome even a gardener without a name")
	WorldState.set_fact("player.name", "Fern")
	suite.check(patch.yard.title.text == "Fern’s Garden", "changing the nickname repaints the sign")
	var corner: Vector3 = patch.yard.SIGN
	suite.check(corner.x > SeedGarden.PLOTS[-1].x + 1.7 and patch.yard.crest.position.y < 1.0, "the sign is outside the seed beds and below the child's eyes")
	suite.check(HomeSurprises.COOP.x < SeedGarden.PLOTS[0].x - 4.5 and HomeSurprises.WORKBENCH.z < 5., "give the hens and the sign bench separate spaces away from the beds")
	var eye := corner + Vector3(0,3.5,6.5)
	suite.check(patch.yard._through_board(eye, corner + Vector3(0,.91,-1.2)), "the name and crest clear with the board when walking behind it")
	suite.check(not patch.yard._through_board(eye, corner + Vector3(0,.91,1.5)) and not patch.yard._through_board(eye, corner + Vector3(-5.,.91,-1.2)), "keep the lettering when in front or beside the sign")
	var lawn := patch._plots[0].global_position
	lawn.y = 0.0
	suite.check(world.open_spot(lawn).distance_to(lawn) > 0.5, "a child saved on the old lawn resumes clear of the planter")
	for plot in patch._plots:
		var target := plot.find_children("*", "Interactable", false, false)[0] as Interactable
		var reached := []
		var record := func() -> void: reached.append(true)
		target.triggered.connect(record)
		await _tap(suite, world, plot.global_position + Vector3.UP * 0.075)
		target.triggered.disconnect(record)
		var picker := suite._find(main, SeedPickerPanel) as SeedPickerPanel
		suite.check(picker != null and not reached.is_empty(), "one tap from the garden path reaches %s" % plot.name)
		if picker:
			if plot == patch._plots.back():
				var choices := suite._find(picker, GridContainer) as GridContainer
				suite.check(choices.get_child_count() == 2, "two home flowers are ready before finding any pouches")
				choices.get_child(0).pressed.emit()
			else:
				picker.close()
		child.stop()
		await suite.frames()
	await _tap(suite, world, patch.yard.title.global_position)
	var tile := main._overlay_root.find_child("butterfly", true, false) as Button
	suite.check(tile != null, "tapping the nameboard reaches its picture choices")
	if tile:
		tile.pressed.emit()
		await suite.frames()
	if WorldState.get_fact("garden.plot7.kind", "") == "daisy":
		patch._use(7)
		patch._use(7)
		WorldState.set_fact("garden.plot0.kind", "bean")
		WorldState.set_fact("garden.plot0.waters", 2)
		var saved := SaveService.snapshot()
		WorldState.from_save(saved.world)
		patch.sync()
		suite.check(patch.stage(0) == 2 and patch.stage(7) == 0 and saved.world["garden.plot7.waters"] == 1, "older plot keys coexist with new ones and watering once a day")
		suite.check(patch.yard._design() == "butterfly" and SeedGarden.found_kinds().is_empty(), "trim persists and home flowers leave pouch discoveries intact")
	else:
		suite.check(false, "plant a daisy on the first morning")
	await _pinwheel(suite, main, patch)
	WorldState.clear_fact("player.name")
	WorldState.clear_fact("garden.sign_design")
	WorldState.from_save(previous)
	patch.sync()
	child.teleport(before.origin, before.basis.get_euler().y)
	world.rig.snap()
	await suite.frames(4)
	SaveService.path = path


static func _tap(suite: Node, world: World, spot: Vector3) -> void:
	world.travel_to("my_garden")
	await suite.frames(4)
	world.rig.snap()
	world.player._pointer_at(world.player.camera.unproject_position(spot))
	for i in 150:
		if not GameState.is_exploring():
			break
		await suite.get_tree().physics_frame
	await suite.frames()


## The paper pinwheel beside the beds: a finger's touch, the way it runs down,
## and that it leaves the garden's work, the saves and the frame alone.
static func _pinwheel(suite: Node, main: Main, patch: SeedGarden) -> void:
	const Pinwheel := preload("res://scripts/world/garden_pinwheel.gd")
	var world := main.world
	var child := world.player
	var toy: Pinwheel = patch.yard.pinwheel
	var day := Days.current_day
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	for k in 8:
		WorldState.set_fact("garden.plot%d.kind" % k, "")
	patch.sync()
	await _stand(suite, world, world.anchor("my_garden").global_position)
	toy.settle()
	var saved := WorldState.to_save().hash()
	var pages := Journal.entries().size()
	suite.check(not toy.is_processing() and not toy._shine.visible and not toy._petal.visible, "the pinwheel rests without any work")
	await _beside_the_bin(suite, world, toy)
	await _stand(suite, world, world.anchor("my_garden").global_position)

	# A finger on it, from the path between empty beds.
	var hub := toy.to_global(Pinwheel.HUB)
	var here := child.global_position
	var colour := toy.top()
	var screen := child.camera.unproject_position(hub)
	_finger(child, screen, true)
	suite.check(toy.use._touched and toy.pushes == 0, "the pinwheel answers a finger with the garden's light, and waits for it to lift")
	_finger(child, screen, false)
	suite.check(toy.pushes == 1 and child.walk_goal() == null and not toy.use._touched and toy.use.reach == Pinwheel.BESIDE, "a tap from the path spins it at once, with nobody sent walking")
	toy._process(.25)
	suite.check(toy.speed > 6.0 and child.global_position.distance_to(here) < .1, "an empty garden has something to play with on day one")

	# The daisies bow in turn. The wheel slows without a jolt.
	var peak := PackedFloat32Array()
	var when := PackedFloat32Array()
	peak.resize(Pinwheel.DAISIES.size())
	when.resize(Pinwheel.DAISIES.size())
	var jolt := 0.0
	var clock := .25
	var spins := toy.speed
	while toy.is_processing() and clock < 12.0:
		toy._process(1.0 / 60.0)
		clock += 1.0 / 60.0
		jolt = maxf(jolt, absf(toy.speed - spins))
		spins = toy.speed
		for i in peak.size():
			if toy._lean[i].x > peak[i]:
				peak[i] = toy._lean[i].x
				when[i] = clock
	var in_turn := true
	for i in peak.size():
		in_turn = in_turn and peak[i] > .2 and peak[i] < .8 and (i == 0 or when[i] > when[i - 1])
	suite.check(in_turn, "the daisies bow one after another (%s at %s)" % [peak, when])
	suite.check(jolt < .4, "the wheel runs down without a jolt (%.2f)" % jolt)
	suite.check(clock > 3.0 and clock < 8.0 and not toy.is_processing(), "and the game rests again after %.1f s" % clock)
	suite.check(toy.top() != colour and is_zero_approx(angle_difference(toy.angle, roundf(toy.angle / toy.Art.STEP) * toy.Art.STEP)), "another colour comes to rest on top")
	suite.check(range(peak.size()).all(func(i: int) -> bool: return toy._lean[i] == Vector2.ZERO and toy._nod[i] == Vector2.ZERO) and not toy._petal.visible, "every flower stands up straight again")

	# The same push on a slow tablet and a fast one.
	var ends := []
	for fps: float in [12.0, 60.0]:
		toy.angle = 0.0
		toy._rest = 0.0
		toy.push()
		for i in int(fps * 9.0):
			if toy.is_processing():
				toy._process(1.0 / fps)
		ends.append(toy.angle)
	suite.check(is_equal_approx(ends[0], ends[1]) and not toy.is_processing(), "a slow tablet sees the same turn")

	# Drumming fingers.
	var fastest := 0.0
	var slowest := INF
	for i in 14:
		toy.push()
		for j in 5:
			toy._process(.03)
			fastest = maxf(fastest, toy.speed)
			slowest = minf(slowest, toy.speed) if i > 0 else slowest
	suite.check(fastest <= Pinwheel.FASTEST + .01 and fastest > Pinwheel.PUSH + 1.0 and slowest > 5.0, "more taps push it on, up to a gentle limit (%.1f to %.1f)" % [slowest, fastest])
	suite.check(range(peak.size()).all(func(i: int) -> bool: return absf(toy._lean[i].x) < .8), "and never flatten the flowers")
	toy._process(9.0)
	suite.check(not toy.is_processing() and toy.speed == 0.0, "a tablet put away in mid-turn wakes to a wheel at rest")

	# New paint while it is turning.
	toy.push()
	toy._process(.4)
	for key: String in patch.yard.DESIGNS:
		WorldState.set_fact(patch.yard.THEME, key)
		var trim: String = patch.yard.DESIGNS[key][1]
		var dyes := {}
		for sheet: String in toy._sheets:
			dyes[sheet] = true
		suite.check(toy._sheets[1] == trim and dyes.size() == 4 and toy._wheel.get_child_count() == 1 and toy.speed > 5.0, "one sheet of paper matches the %s trim, in mid-turn" % key)

	# A finger that slides past is steering. The beds and flowers keep theirs.
	toy.settle()
	var count := toy.pushes
	_finger(child, screen, true)
	var slide := InputEventMouseMotion.new()
	slide.position = screen + Vector2(70, 10)
	child._input(slide)
	var steering := child._steering
	_finger(child, screen + Vector2(70, 10), false)
	child.stop()
	suite.check(steering and toy.pushes == count and toy.use.reach == Pinwheel.BESIDE, "a finger that slides past still leads the child")
	suite.check(not toy.use.is_marked() and toy.use not in Interaction.nearby(), "no light or picture points at it")
	var missed := []
	for at: Vector3 in [Vector3(-.4, 1.2, 0), Vector3(.4, .9, 0), Vector3(0, 1.5, 0), Vector3(0, .5, 0), Vector3(-.3, .5, .2)]:
		if child._thing_at(child.camera.unproject_position(toy.to_global(at))) != toy.use:
			missed.append(at)
	suite.check(missed.is_empty(), "small fingers find it, paper, stick or daisies %s" % [missed])
	var clump := world.get_node("Wildflowers")._clumps[0] as Node3D
	var picked: Interactable = child._thing_at(child.camera.unproject_position(clump.global_position + Vector3.UP * .3))
	suite.check(not clump.is_visible_in_tree() or picked != null and picked.get_parent() == clump, "the flowers to pick keep their own touch")
	suite.check(child._thing_at(child.camera.unproject_position(toy.to_global(Vector3(1.0, 0, 2.4)))) == null, "the grass in front of it is for walking")
	# It stands in a busy corner: whatever is plainly beside it keeps its own taps.
	var bin: Interactable
	var hen: Interactable
	for thing in Interaction._all:
		if thing.prompt == "Scatter grain for the hens" and thing.global_position.distance_to(toy.global_position) < 5.0:
			bin = thing
		elif thing.prompt == "Pet Pearl":
			hen = thing
	var body := hen.get_parent() as Node3D
	var roost := body.global_position
	for from: Vector3 in [world.anchor("my_garden").global_position, Vector3(-3.4, 0, 12.2)]:
		await _stand(suite, world, from)
		var lost := []
		for thing: Interactable in [bin, patch._plots[0].find_children("*", "Interactable", true, false)[0], patch._plots[2].find_children("*", "Interactable", true, false)[0]]:
			if child._thing_at(thing.patches(child.camera)[0].get_center()) != thing:
				lost.append(thing.prompt)
		for beside: Vector3 in [Vector3(-.9, 0, .2), Vector3(-.5, 0, .9), Vector3(.4, 0, 1)]:
			body.global_position = toy.to_global(beside)
			if child._thing_at(hen.patches(child.camera)[0].get_center()) != hen:
				lost.append(beside)
		body.global_position = roost
		suite.check(lost.is_empty(), "the grain, the nearest beds and a hen beside it keep their taps %s" % [lost])
	await _stand(suite, world, world.anchor("my_garden").global_position)
	var way := child._navigation_path(HomeSurprises.COOP + Vector3(1.9, 0, 1.3))
	suite.check(child._way_length(way) < child.global_position.distance_to(HomeSurprises.COOP + Vector3(1.9, 0, 1.3)) * 1.35, "the way to the hens stays open")
	suite.check(toy.use.global_position.distance_to(world.open_spot(toy.global_position)) > .25, "nobody stands inside the stick")

	# Out of sight, a new morning, the weather and Less motion.
	toy.push()
	toy._process(.3)
	child.teleport(Vector3(25, 0, 25), 0)
	world.rig.snap()
	toy._process(.02)
	suite.check(not toy.is_processing() and toy.speed == 0.0, "nothing turns behind the child's back")
	await _stand(suite, world, world.anchor("my_garden").global_position)
	for date in [7, 110, 5]:
		toy.push()
		toy._process(.3)
		Days.current_day = date
		toy._morning()
		var rests := not toy.is_processing()
		toy.push()
		toy._process(.3)
		suite.check(rests and toy.speed > 5.0 and toy._heads.visible == (date != 110), "the pinwheel starts day %d at rest and still turns, in rain or snow" % date)
	Settings.set_value("reduced_motion", true)
	suite.check(not toy.is_processing() and toy.speed == 0.0, "choosing Less motion stops the wheel")
	colour = toy.top()
	toy.push()
	suite.check(toy.top() != colour and toy._shine.visible and not toy.is_processing() and not toy._petal.visible and toy._lean[0] == Vector2.ZERO, "Less motion turns up another colour and a glint, and nothing swings")
	suite.check(patch._visits.find_children("Butterfly", "", true, false).size() == 1, "there is still one butterfly")
	Days.current_day = day
	WorldState.set_fact(patch.yard.THEME, "butterfly")
	suite.check(WorldState.to_save().hash() == saved and Journal.entries().size() == pages, "playing with it leaves nothing in the save")
	Settings.set_value("reduced_motion", still)
	toy._morning()


static func _stand(suite: Node, world: World, at: Vector3) -> void:
	world.player.teleport(at, 0)
	await suite.frames(4)
	world.rig.snap()
	await suite.get_tree().physics_frame


## The grain bin stands behind it. A finger anywhere on the bin means the bin,
## from both ends of the path and from beside the beds.
static func _beside_the_bin(suite: Node, world: World, toy: Node3D) -> void:
	var child := world.player
	var home: Region = world.regions.home
	var bin: Interactable = home.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool: return it.prompt == "Scatter grain for the hens")[0]
	var lost := PackedStringArray()
	for from: Vector3 in [Vector3(2.5, .1, 12.3), Vector3(-3, .1, 12.3), Vector3(-.67, .1, 7.6), Vector3(-.67, .1, 12.13)]:
		await _stand(suite, world, home.to_global(from))
		var tub: Rect2 = bin.patches(child.camera)[0]
		var middle := child.camera.unproject_position(toy.to_global(toy.HUB))
		var rim := middle.distance_to(child.camera.unproject_position(toy.to_global(toy.HUB + Vector3.RIGHT * .45)))
		for i in 25:
			var spot := tub.position + tub.size * Vector2(.1 + .2 * (i % 5), .1 + .2 * (i / 5))
			if child._thing_at(spot) != bin:
				lost.append("bin %s from %s" % [Vector2(i % 5, i / 5), from])
		for i in 8:
			if child._thing_at(middle + Vector2.from_angle(TAU * i / 8.0) * rim) != toy.use:
				lost.append("wheel %d from %s" % [i, from])
	suite.check(lost.is_empty(), "a finger on the grain bin means the bin, and one on the pinwheel the pinwheel (%s)" % ", ".join(lost.slice(0, 4)))


static func _finger(child: Player, at: Vector2, down: bool) -> void:
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = down
	touch.position = at
	if down:
		child._unhandled_input(touch)
	else:
		child._input(touch)
