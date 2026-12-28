extends RefCounted
## The Garden of the Resurrection (scripts/world/resurrection/): the way in and
## out, the walk, the tomb and its stone, the five lights, and what it leaves
## behind in the valley and in the save, which is nothing.

const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")
const Stone := preload("res://scripts/world/resurrection/rolling_stone.gd")
const Tomb := preload("res://scripts/world/resurrection/rock_tomb.gd")
const Light := preload("res://scripts/world/resurrection/easter_light.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Plants := preload("res://scripts/world/resurrection/garden_plants.gd")
const Rock := preload("res://scripts/world/resurrection/stone_work.gd")


## In a garden of its own, so that nothing here can disturb the other checks.
static func in_game(suite: Node) -> void:
	SaveService.new_game()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames(2)
	main.start_new_game()
	for i in 900:
		await suite.frames(1)
		if is_instance_valid(main.world) and main.world.weather and not main._opening_garden:
			break
	await suite.frames(3)
	await run(suite, main)
	# Straight from the garden to the title.
	var gate := Gate.new()
	gate.build(main.world)
	gate.enter()
	await suite.frames(3)
	main.quit_to_title()
	await suite.frames(5)
	suite.check(not is_instance_valid(gate) and get_bird(main).process_mode == Node.PROCESS_MODE_INHERIT and get_bird(main).is_in_group("guide_bird"), "going to the title from in here leaves everything in order")
	# A copy of the game without the garden opens such a save beside the lilies.
	suite.check(Vector2(SaveService.loaded_player.get("position", [0, 0, 0])[0], 0).x < 100.0, "and no save ever points into it")
	main.free()
	await suite.frames(2)
	SaveService.new_game()


static func run(suite: Node, main: Main) -> void:
	_rolling(suite)
	var world := main.world
	var player := world.player
	var still: bool = Settings.get_value("reduced_motion")
	var tier: String = Settings.get_value("scenery_quality")
	var from := player.global_transform
	suite.check(not Gate.is_on() and world.get_node_or_null("ResurrectionGate") == null, "the game does not show the garden by itself")
	_shaping(suite)
	var gate := Gate.new()
	gate.build(world)
	await _walk_up(suite, main, gate)
	await _way_in(suite, main, gate)
	await _walk(suite, main, gate)
	await _tomb(suite, main, gate)
	await _fingers(suite, main, gate)
	await _interrupted(suite, main, gate)
	_lights(suite, gate)
	await _seat(suite, main, gate)
	await _way_out(suite, main, gate)
	await _bird(suite, main, gate)
	await _light_tablet(suite, main, gate)
	await _planting(suite)
	Settings.set_value("reduced_motion", still)
	Settings.set_value("scenery_quality", tier)
	var garden := gate.garden
	gate.free()
	suite.check(not is_instance_valid(garden), "the garden goes with its gate")
	player.global_transform = from
	world.settle()
	await suite.frames(2)


## The stone's own sums, with no game round them.
static func _rolling(suite: Node) -> void:
	var stone := Stone.new()
	suite.add_child(stone)
	stone.build(Garden.cut)
	var slips := 0.0
	var backwards := 0.0
	var fastest := 0.0
	var fastest_at := 0.0
	var last := 0.0
	var lowest := INF
	var highest := -INF
	var furthest := 0.0
	var hub := stone.wheel.position.y
	for i in 201:
		stone.seek(i / 200.0)
		var metres := stone.wheel.position.x
		slips = maxf(slips, absf(metres + stone.wheel.rotation.z * Stone.RADIUS))
		if metres - last > fastest:
			fastest = metres - last
			fastest_at = i / 200.0
		if i / 200.0 < Stone.ARRIVES:
			backwards = maxf(backwards, last - metres)
		last = metres
		furthest = maxf(furthest, metres)
		lowest = minf(lowest, stone.wheel.position.y - hub)
		highest = maxf(highest, stone.wheel.position.y - hub)
	suite.check(slips < 0.0001, "the stone turns by just the ground it covers")
	suite.check(absf(last - Stone.TRAVEL) < 0.001 and Stone.distance_at(Stone.GIVES) < 0.08, "it gives a little, and ends beside the doorway")
	suite.check(backwards < 0.03 and fastest_at > 0.35 and fastest_at < 0.75, "it is quickest in the middle and never jumps back")
	suite.check(highest - lowest < 0.05, "it stays on the ground")
	suite.check(furthest + Stone.RADIUS * 1.03 < Tomb.CHANNEL_TO and Tomb.CHANNEL_FROM < -Stone.RADIUS * 1.03, "the rock never touches the ends of the channel")
	suite.check(Tomb.CHANNEL_Z - Stone.THICK * 0.55 > Tomb.PANEL_Z, "nor the wall behind it")
	suite.check(Stone.uncovered_at(0.0) == 0.0 and Stone.uncovered_at(Stone.TRAVEL) == 1.0, "closed it covers the doorway, open it leaves all of it free")
	var steps: Array[int] = []
	stone.phase_changed.connect(func(phase: int) -> void: steps.append(phase))
	stone.rest(false)
	steps.clear()
	stone.roll_away(4.0)
	for i in 60:
		stone._process(0.1)
	suite.eq(steps, [1, 2, 3, 4] as Array[int], "it stirs, rolls, settles and lies open, in that order")
	suite.check(not stone.is_moving() and not stone.is_processing() and not stone._dust.emitting and not stone._grains.emitting, "and then nothing moves any more")
	suite.check((stone._dust.mesh.surface_get_material(0) as BaseMaterial3D).billboard_keep_scale, "dust that is still to come does not show as a dark spot")
	stone.rest(false)
	stone.still = true
	steps.clear()
	stone.roll_away()
	suite.check(stone.share == 1.0 and steps == ([1, 2, 3, 4] as Array[int]) and not stone.is_processing(), "with Less motion it is one quiet step, and says the same")
	stone.free()


## As if nobody had come near the garden yet.
static func _forget() -> void:
	Garden._cuts.clear()
	Garden._ready_for = ""
	Plants._sown.clear()
	for sums: Variant in [Land._rock, Land._ridge, Land._worn, Land._rows]:
		sums.clear()


## Every shape, corner for corner.
static func _shapes_now() -> Dictionary:
	var out := {}
	for part: Array in Garden._shapes():
		out[part[0]] = hash(Garden.cut(part[0], part[1]).surface_get_arrays(0))
	out["plants"] = hash(Plants.sow.call(Garden._density()))
	return out


## The child asked for a walk on the map, and goes into the garden on the way.
static func _bird(suite: Node, main: Main, gate: Gate) -> void:
	var bird := get_bird(main)
	var player := main.world.player
	player.teleport(Gate.STEP, PI * 0.5)
	main.world.settle()
	await suite.frames(2)
	suite.check(bird.guide_to_landmark("mill") and bird.is_leading(), "the bird leads to the mill from the garden's opening")
	gate.enter()
	await suite.frames(20)
	suite.check(gate.inside and not bird.visible and bird.active_landmark().is_empty() and bird._ribbon.strength == 0.0 and not bird._ribbon.is_visible_in_tree(), "going in ends the walk: no bird and no golden thread in the garden")
	var map := MapPanel.new()
	main.add_child(map)
	map.show_map()
	var you := map.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is MapPanel.YouAreHere)
	suite.check(not map._wide and you.size() == 1 and you[0].position.is_equal_approx(map.map_point(Gate.STEP)), "the map opens on the valley and shows the child where they went in")
	for id: String in MapPanel.LANDMARKS:
		map._look(id, false)
		suite.check(not map._walk.visible, "in here the map does not offer to lead to %s" % id)
	map.close()
	await suite.frames(3)
	main.get_tree().call_group("guide_bird", "guide_from_letter")
	main.get_tree().call_group("guide_bird", "show_home")
	await suite.frames(3)
	suite.check(gate.inside and not bird.visible, "and neither the letter nor the bedtime badge wakes the bird")
	gate.leave()
	suite.check(main.world.outdoors(player.global_position) == player.global_position, "and out here where they are")
	await suite.frames(20)
	suite.check(not bird.visible and bird.active_landmark().is_empty(), "outside again it does not take up the old walk by itself")
	suite.check(bird.guide_to_landmark("bridge") and bird.is_leading() and bird.global_position.distance_to(player.global_position) < 6.0, "but comes at once when it is asked")
	bird.hide_now()
	gate.enter()
	await suite.frames(2)
	main.world.move_player_to_anchor("home_spawn") # the map, or bedtime
	await suite.frames(4)
	suite.check(not gate.inside and bird.is_in_group("guide_bird") and bird.guide_to_landmark("mill") and bird.is_leading(), "and so it does when the child left by the map")
	bird.hide_now()


## Every plant has a reason to grow where it does (docs/design/ART_DIRECTION.md).
static func _planting(suite: Node) -> void:
	var astray := []
	var hiding := []
	for kind: Array in [["yellow", Plants.YELLOWS], ["purple", Plants.PURPLES], ["thyme", Plants.THYMES], ["lily", Plants.LILIES]]:
		for g: Array in kind[1]:
			if Land.room_at(g[0], g[1]) < 0.2 or Land.trodden(g[0], g[1]) > 0.3:
				astray.append([kind[0], g[0], g[1]])
	# The child's camera looks north: nothing tall stands close before a path.
	for g: Array in Plants.LILIES:
		for step in 7:
			if Land.trodden(g[0], g[1] - 0.2 * step) > 0.5 and Land.room_at(g[0], g[1] - 0.2 * step) > 0.3:
				hiding.append([g[0], g[1]])
				break
	suite.check(astray.is_empty(), "every group of flowers has ground of its own, off the paths and out of the rock: %s" % [astray])
	suite.check(hiding.is_empty(), "no lilies stand where they would hide a path: %s" % [hiding])
	var rich: Dictionary = await Plants.sow.call(1.0)
	var light: Dictionary = await Plants.sow.call(0.45)
	var on_lawn := 0
	for id: String in ["tuft", "yellow", "purple", "thyme", "lily"]:
		for t: Transform3D in rich[id]:
			for l: Array in Plants.LAWNS:
				on_lawn += 1 if Vector2(t.origin.x - l[0], t.origin.z - l[1]).length() < l[2] * 0.7 else 0
	suite.check(on_lawn == 0, "the lawns are open (%d plants on them)" % on_lawn)
	var bare := []
	for kind: Array in [["yellow", Plants.YELLOWS], ["purple", Plants.PURPLES], ["thyme", Plants.THYMES], ["lily", Plants.LILIES]]:
		for g: Array in kind[1]:
			var here: int = light[kind[0]].filter(func(t: Transform3D) -> bool: return Vector2(t.origin.x - g[0], t.origin.z - g[1]).length() <= g[3] + 0.05).size()
			if here < 3:
				bare.append([kind[0], g[0], g[1], here])
	suite.check(bare.is_empty() and light.tuft.size() < rich.tuft.size() * 0.6, "a light tablet has every group too, only smaller: %s" % [bare])
	var perches: Array = preload("res://scripts/world/resurrection/quiet_wonders.gd").PERCHES
	suite.check(perches.all(func(p: Vector3) -> bool: return Plants.LILIES.any(func(g: Array) -> bool: return Vector2(p.x - g[0], p.z - g[1]).length() < g[3] + 0.1)), "the butterfly rests on lilies")


## The shapes made on the walk up, a little at a time.
static func _shaping(suite: Node) -> void:
	_forget()
	var at_once := _shapes_now()
	_forget()
	# The shortest of breaths: it stops wherever it is able to.
	var breaths := 0
	while not Garden.is_prepared() and breaths < 20000:
		Garden.prepare()
		Rock.breathe(1)
		breaths += 1
	suite.check(Garden.is_prepared() and breaths > 700, "the garden can be shaped in many small pieces (%d)" % breaths)
	suite.eq(_shapes_now(), at_once, "and comes out the same as in one go")
	# Another picture quality, chosen half way.
	_forget()
	Garden.prepare()
	Rock.breathe(1)
	var tier: String = Settings.get_value("scenery_quality")
	Settings.set_value("scenery_quality", "low" if Garden._lush() > 0.5 else "high")
	for i in 20000:
		if Garden.is_prepared():
			break
		Garden.prepare()
		Rock.breathe(1000)
	suite.check(Garden.is_prepared() and Garden._cuts.has("olive_2_%s" % Garden._lush()) and Plants._sown.has(Garden._density()), "a new picture quality half way is minded")
	Settings.set_value("scenery_quality", tier)
	_forget()


static func _walk_up(suite: Node, main: Main, gate: Gate) -> void:
	var player := main.world.player
	player.teleport(Vector3(-10, 0, -24), PI * 0.5)
	main.world.settle()
	await suite.frames(5)
	suite.check(not gate.is_processing() and not Garden._cuts.has("land"), "nothing is made while the child is elsewhere")
	player.teleport(Vector3(-19, 0, -26), PI * 0.5)
	main.world.settle()
	await suite.frames(4)
	suite.check(gate.is_processing() and not Garden.is_prepared(), "coming near begins it")
	var path := NavigationServer3D.map_get_path(main.world.walking_map(Gate.STEP), player.global_position, Gate.STEP, true)
	var long := 0.0
	for i in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	suite.check(long / Player.SPEED > 4.0, "well before the child is there (%.1f s)" % (long / Player.SPEED))
	for i in 3000:
		await suite.frames(1)
		if not gate.is_processing():
			break
	suite.check(Garden.is_prepared() and not gate.is_processing() and gate.garden == null, "then it is ready, and rests")
	_forget() # the next one comes in a hurry


static func _way_in(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var player := world.player
	player.teleport(Vector3(-32.4, 0, -28.4), PI * 0.5)
	world.settle()
	await suite.frames(3)
	suite.check(world.open_spot(Gate.STEP).distance_to(Gate.STEP) < 0.6, "there is standing room at the opening")
	var path := NavigationServer3D.map_get_path(world.walking_map(Gate.STEP), Vector3(-22, 0, -20), Gate.STEP, true)
	suite.check(not path.is_empty() and path[-1].distance_to(Gate.STEP) < 0.7, "a path leads there from the chapel")
	suite.check(gate.garden == null, "the garden is not made before somebody goes in")
	suite.check(gate.way_in.is_available(), "the opening can be used")
	var weather_air := world.rig.camera.environment
	var evening := world.evening
	gate.way_in.action.call()
	await suite.frames(3)
	suite.check(not Garden.is_prepared() and not gate.is_processing() and gate.garden.find_children("*", "MeshInstance3D", true, false).all(func(m: MeshInstance3D) -> bool: return m.mesh != null), "whoever hurries in finds a whole garden all the same")
	suite.check(gate.inside and gate.garden.whole.inside and Discovery.current == Garden.ID, "one touch leads into the garden")
	suite.eq(main.hud._place_name(), TranslationServer.translate("The Quiet Garden"), "which has its name")
	suite.check(world.rig.camera.environment == gate.garden.light.environment and world.rig.camera.environment != weather_air, "the camera wears the garden's sky")
	suite.check(not world.sun.visible and world.evening == evening, "the valley's day stands still, untouched")
	var here := gate.garden.to_local(player.global_position)
	suite.check(absf(here.y - Land.floor_at(here.x, here.z)) < 0.12, "the child stands on the path")
	suite.check(not gate.garden.light.sun.shadow_enabled or world.sun.shadow_enabled, "it asks for no shadow the player has turned off")
	suite.check(get_bird(main).process_mode == Node.PROCESS_MODE_DISABLED and not get_bird(main).visible, "nobody calls the child away")


static func get_bird(main: Main) -> GuideBird:
	return main.get_node("GuideBird") as GuideBird


## Walks as a tap would send the child, and says how near they came.
static func _go(suite: Node, world: World, garden: Garden, to: Vector3) -> float:
	to.y = Land.floor_at(to.x, to.z)
	world.player.walk_to(garden.to_global(to))
	for i in 1500:
		await suite.get_tree().physics_frame
		if world.player.walk_goal() == null:
			break
	var here := garden.to_local(world.player.global_position)
	return Vector2(here.x - to.x, here.z - to.z).length()


static func _walk(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var garden := gate.garden
	var views := {}
	for to: Vector3 in [Vector3(10.4, 0, 4.4), Vector3(0.1, 0, -6.3), Vector3(-8.0, 0, 1.0), Vector3(3.0, 0, 6.5)]:
		var off := await _go(suite, world, garden, to)
		suite.check(off < 0.5, "a touch leads to %s (%.2f m off)" % [to, off])
		views[to] = _seen(world)
	suite.check(views.values().all(func(ok: bool) -> bool: return ok), "the child is in sight all the way: %s" % views)
	# Every place kept for the story is on ground, and in the garden.
	var lost: Array[String] = []
	for id: String in Garden.MARKS:
		var at: Vector3 = garden.to_local(garden.mark(id).origin)
		if id not in ["angel_on_stone", "hill_top", "in_chamber"] and Land.room_at(at.x, at.z) < 0.25:
			lost.append(id)
	suite.check(lost.is_empty(), "the marks for the story stand free: %s" % ", ".join(lost))
	# Straight at the walls, with no path to help.
	var out: Array[String] = []
	for push: Array in [[Vector3(0, 0, 8.5), Vector3.BACK], [Vector3(-13, 0, 3), Vector3.LEFT], [Vector3(18, 0, 4.6), Vector3.FORWARD], [Vector3(18, 0, 4.6), Vector3.BACK], [Vector3(-5, 0, -5), Vector3.FORWARD], [Vector3(21, 0, 4.7), Vector3.RIGHT]]:
		var start: Vector3 = push[0]
		start.y = Land.floor_at(start.x, start.z) + 0.05
		world.player.stop()
		world.player.teleport(garden.to_global(start), 0.0)
		for i in 150:
			world.player.velocity = push[1] * 3.0 + Vector3.DOWN
			world.player.move_and_slide()
			if i % 30 == 0:
				await suite.get_tree().physics_frame
		var here := garden.to_local(world.player.global_position)
		if here.y < -0.4 or here.x < -16.5 or here.x > 23.0 or here.z > 11.6 or Land.room_at(here.x, here.z) < -0.45:
			out.append("%s to %s" % [start, here])
	suite.check(out.is_empty(), "nobody walks out of the garden or into the rock: %s" % ", ".join(out))


## Whether the camera sees the child, with nothing solid in between.
static func _seen(world: World) -> bool:
	world.rig.snap()
	var camera := world.rig.camera
	var head := world.player.global_position + Vector3.UP * 0.8
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, head, MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_GROUND | MeshKit.LAYER_ROOF)
	return camera.is_position_in_frustum(head) and world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


static func _tomb(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var garden := gate.garden
	garden.show_state("saturday_waiting")
	await suite.frames(3)
	suite.check(garden.stone.phase == Stone.Phase.CLOSED and not garden.light.lamp.visible, "on Saturday the stone stands before a dark tomb")
	await _go(suite, world, garden, Vector3(0, 0, -6.3))
	await _go(suite, world, garden, Vector3(0, 0, -11))
	suite.check(garden.to_local(world.player.global_position).z > -8.4, "nobody walks through the closed stone")
	# Nothing the child can touch has anything to do with the stone.
	var uses: Array[String] = []
	for use: Interactable in garden.find_children("*", "Interactable", true, false):
		uses.append(use.prompt)
	uses.sort()
	suite.eq(uses, ["Go back to the valley", "Sit on the stone bench", "Touch the olive leaves"] as Array[String], "the child is never asked to open the tomb")
	Settings.set_value("reduced_motion", false)
	garden.show_state("resurrection_morning")
	var light := [0.0]
	garden.stone.moved.connect(func(_s: float, _u: float) -> void: light.append(garden.light.lamp.light_energy if garden.light.lamp.visible else 0.0))
	garden.roll_stone_away(2.0)
	var early := garden.to_local(world.player.global_position).z
	for i in 240:
		await suite.get_tree().process_frame
		if not garden.stone.is_moving():
			break
	suite.check(garden.stone.phase == Stone.Phase.OPEN and early > -8.4, "the stone rolls away while the child stands by")
	var falls := false
	for i in range(1, light.size()):
		falls = falls or (light[i] < light[i - 1] - 0.03 and light[i] > 0.0)
	suite.check(light[-1] > 1.0 and not falls, "the light grows inside as the doorway clears")
	Settings.set_value("reduced_motion", true)
	await suite.frames(3)
	var off := await _go(suite, world, garden, Vector3(-0.2, 0, -11.0))
	await suite.frames(3)
	suite.check(off < 0.5 and garden.chamber.inside, "then the child can walk into the chamber (%.2f m off)" % off)
	suite.check(garden.tomb.linen.is_visible_in_tree() and _seen(world), "where the folded linen lies, and the child is in sight")
	suite.check(world.rig.indoors() or world.rig.camera.global_position.y > 2.5, "seen from above, not from inside the rock")
	off = await _go(suite, world, garden, Vector3(0.2, 0, -6.0))
	await suite.frames(3)
	suite.check(off < 0.5 and not garden.chamber.inside, "and out again")


## One finger on the screen, down and up again, where `at` is seen (in the
## garden's own metres). Says where the child ends up.
static func _tap(suite: Node, world: World, garden: Garden, at: Vector3) -> Vector3:
	world.rig.snap()
	var camera := world.rig.camera
	for down: bool in [true, false]:
		var finger := InputEventMouseButton.new()
		finger.button_index = MOUSE_BUTTON_LEFT
		finger.pressed = down
		finger.position = camera.unproject_position(garden.to_global(at))
		if down:
			world.player._unhandled_input(finger)
		else:
			world.player._input(finger)
	for i in 1500:
		await suite.get_tree().physics_frame
		if world.player.walk_goal() == null:
			break
	await suite.frames(3)
	return garden.to_local(world.player.global_position) if garden.is_inside_tree() else Vector3.ZERO


## From the lane into the tomb, out and back again, with nothing but taps.
static func _fingers(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var garden := gate.garden
	garden.show_state("open_garden")
	world.move_player_to_anchor("resurrection_arrival")
	await suite.frames(3)
	var here := await _tap(suite, world, garden, gate.way_back.position + Vector3.UP * 0.3)
	suite.check(not gate.inside, "a tap behind the child leads back to the valley")
	if not gate.inside:
		gate.enter()
		await suite.frames(3)
	for at: Vector3 in [Vector3(14.6, 0, 4.4), Vector3(9.8, 0, 3.8), Vector3(5.2, 0, 0.6), Vector3(0.6, 0, -5.6)]:
		here = await _tap(suite, world, garden, Vector3(at.x, Land.floor_at(at.x, at.z), at.z))
	suite.check(Vector2(here.x - 0.6, here.z + 5.6).length() < 0.6, "four taps lead from the lane to the tomb (%s)" % here)
	here = await _tap(suite, world, garden, Vector3(2.36, 1.1, -8.7))
	suite.check(not garden.chamber.inside and here.z > -8.4 and here.x > 1.2, "a tap on the open stone leads to the stone (%s)" % here)
	here = await _tap(suite, world, garden, Vector3(-4.6, 1.4, -8.4))
	suite.check(not garden.chamber.inside and here.x < -2.5 and here.z > -8.6, "a tap on the rock leads to its foot (%s)" % here)
	here = await _tap(suite, world, garden, Vector3(0.0, Land.floor_at(0.0, -6.4), -6.4))
	here = await _tap(suite, world, garden, Vector3(0.0, 0.05, -10.6))
	suite.check(garden.chamber.inside, "a tap through the doorway leads in (%s)" % here)
	here = await _tap(suite, world, garden, Vector3(1.0, 0.05, -11.4))
	suite.check(garden.chamber.inside and Vector2(here.x - 1.0, here.z + 11.4).length() < 0.6, "the child can look about in there (%s)" % here)
	suite.check(_seen(world), "in plain sight")
	here = await _tap(suite, world, garden, Vector3(0.0, 0.0, -7.9))
	suite.check(not garden.chamber.inside and here.z > -8.6, "and a tap on the light outside leads out (%s)" % here)


static func _interrupted(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var garden := gate.garden
	Settings.set_value("reduced_motion", false)
	garden.rest_stone(false)
	garden.roll_stone_away(9.0)
	await suite.frames(90)
	garden.stone.hold()
	var held := garden.stone.share
	await suite.frames(10)
	suite.check(held > 0.0 and held < 1.0 and garden.stone.share == held, "the stone can be held where it is")
	garden.stone.go_on()
	suite.check(garden.stone.is_moving(), "and go on")
	await suite.frames(10)
	gate.leave()
	await suite.frames(3)
	suite.check(not gate.inside and garden.stone.share == 0.0 and not garden.stone.is_moving(), "leaving in the middle brings it back to its last rest")
	gate.enter()
	await suite.frames(3)
	suite.check(garden.stone.phase == Stone.Phase.CLOSED and garden._door.collision_layer != 0, "and it is closed when the child comes back")
	# Closing it with the child inside: they are brought out first.
	garden.rest_stone(true)
	await suite.frames(2)
	world.player.teleport(garden.to_global(Vector3(0, 0.05, -11)), 0.0)
	world.settle()
	garden.rest_stone(false)
	await suite.frames(3)
	suite.check(garden.to_local(world.player.global_position).z > -8.0 and not garden.chamber.inside, "nobody is ever shut in")
	Settings.set_value("reduced_motion", true)
	garden.restore({"state": "before_dawn", "open": false})
	suite.eq(garden.presentation(), {"state": "before_dawn", "open": false}, "a presentation is remembered")
	garden.restore({"state": "from a newer game"})
	suite.eq(garden.presentation(), {"state": "open_garden", "open": true}, "an unknown one opens the peaceful garden")


static func _lights(suite: Node, gate: Gate) -> void:
	var light := gate.garden.light
	var dark: Array[String] = []
	for id: String in Light.ORDER:
		gate.garden.show_state(id)
		var s: Dictionary = Light.STATES[id]
		if s.sun_power + s.fill_power < 0.6 or gate.garden.stone.share != (1.0 if s.open else 0.0):
			dark.append(id)
	suite.check(dark.is_empty() and Light.ORDER.size() == 5, "five lights, none of them frightening: %s" % ", ".join(dark))
	light.still = false
	light.show_state("before_dawn")
	light.show_state("resurrection_morning", 2.0)
	light._process(1.0)
	var half := light.sun.light_energy
	light._process(1.1)
	suite.check(not light.is_changing() and half < light.sun.light_energy, "the morning can come slowly")
	light.still = true
	light.show_state("before_dawn", 20.0)
	suite.check(not light.is_changing(), "with Less motion it is there at once")
	gate.garden.show_state("open_garden")


static func _seat(suite: Node, main: Main, gate: Gate) -> void:
	var garden := gate.garden
	await _go(suite, main.world, garden, Vector3(-5.4, 0, 2.6))
	garden.seat.action.call()
	await suite.frames(4)
	main.world.rig.snap()
	var camera := main.world.rig.camera
	suite.check(main.world.player.is_sitting(), "the child can sit on the bench")
	suite.check(camera.is_position_in_frustum(garden.to_global(Vector3(0, 0.8, -9.2))) and camera.is_position_in_frustum(garden.to_global(Vector3(2.36, 1.1, -8.9))), "and sees the tomb and its stone from there")
	(main._overlay_root.get_child(-1) as Button).pressed.emit()
	await suite.frames(3)
	suite.check(GameState.is_exploring() and not main.world.player.is_sitting(), "and stands up again")


static func _way_out(suite: Node, main: Main, gate: Gate) -> void:
	var world := main.world
	var saved: Dictionary = SaveService.player_provider.call()
	var at: Array = saved.position
	suite.check(Vector3(at[0], at[1], at[2]).distance_to(Gate.STEP) < 0.01, "a save made in here holds the step in the valley")
	suite.check(not SaveService.save_text().contains("resurrection"), "and not a word about the garden")
	gate.way_back.action.call()
	await suite.frames(3)
	suite.check(not gate.inside and world.player.global_position.distance_to(Gate.STEP) < 0.7, "the lane leads back to the valley")
	suite.check(world.sun.visible and world.rig.camera.environment != gate.garden.light.environment and not world.regions.has(Garden.ID), "whose sky is as it was")
	suite.check(SaveService.player_provider == world.player.save_state and Discovery.current != Garden.ID, "and so is the save")
	suite.check(not gate.garden.is_inside_tree() and get_bird(main).process_mode == Node.PROCESS_MODE_INHERIT and get_bird(main).is_in_group("guide_bird"), "the garden rests, out of the scene")
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var spots: int = Interaction._all.size()
	for i in 5:
		gate.enter()
		await suite.frames(2)
		gate.leave()
		await suite.frames(2)
	suite.check(absf(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes) < 12.0 and Interaction._all.size() == spots, "five more visits leave nothing behind")
	gate.enter()
	await suite.frames(2)
	suite.check(gate.garden.seat in Interaction._all and gate.garden.seat.is_available(), "the bench can still be used")
	world.move_player_to_anchor("home_spawn") # as the map and bedtime do
	await suite.frames(3)
	suite.check(not gate.inside and world.sun.visible and not gate.garden.is_inside_tree(), "leaving by the map closes the garden too")


static func _light_tablet(suite: Node, main: Main, gate: Gate) -> void:
	var count := func() -> int:
		var all := 0
		for many: MultiMeshInstance3D in gate.garden.find_children("*", "MultiMeshInstance3D", true, false):
			all += many.multimesh.instance_count
		return all
	gate.enter()
	await suite.frames(2)
	var rich: int = count.call()
	gate.leave()
	await suite.frames(2)
	Settings.set_value("scenery_quality", "low")
	await suite.frames(2)
	gate.enter()
	await suite.frames(2)
	var few: int = count.call()
	suite.check(few < rich * 0.75, "a light tablet grows fewer plants (%d, not %d)" % [few, rich])
	suite.check(not gate.garden.light.sun.shadow_enabled or main.world.sun.shadow_enabled, "and gets the valley's own shadows")
	suite.check(gate.garden.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled and not l is DirectionalLight3D).is_empty(), "no lamp casts a shadow")
	gate.leave()
	await suite.frames(2)
