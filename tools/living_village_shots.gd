extends Node
## Pictures of the small lives of the valley (docs/review/LIVING_VILLAGE.md),
## from the child's own view and from near by.
##   xvfb-run -a godot --fixed-fps 30 --path . --rendering-driver opengl3 --resolution 1180x820 \
##     res://tools/living_village_shots.tscn -- --out=/abs/dir --day=60 --only=hens,cat
## Uses its own throwaway garden.

const Trial := preload("res://scripts/trial_garden.gd")

var out := "user://living_village"
var main: Main
var world: World
var _tag := ""


func _ready() -> void:
	var day := 60
	var tier := "high"
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.substr(6)
		if arg.begins_with("--day="): day = int(arg.substr(6))
		if arg.begins_with("--tier="): tier = arg.substr(7)
		if arg.begins_with("--only="): only = arg.substr(7).split(",")
		if arg.begins_with("--tag="): _tag = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("scenery_quality", tier)
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://living_village/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(4)
	SaveService.new_game()
	Trial.grow(day, false, {"player.name": "Fern"})
	SaveService.save_game()
	await main._with_loading(main.continue_game)
	world = main.world
	await wait(20)
	get_tree().call_group("modal", "close")
	for page in get_tree().root.find_children("*", "ModalPanel", true, false):
		page.close()
	for one in only:
		print("SHOT ", one, " ", Time.get_ticks_msec())
		await call(one)
	print("SHOT done")
	get_tree().quit()


## Only the last few frames before a picture are drawn: the rest go by quickly.
func wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame


func seconds(s: float) -> void:
	await wait(int(s * 30.0))


func shot(title: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [out, title, _tag])


## The child stands at `at` (world) and looks towards `to`.
func stand(at: Vector3, to: Vector3) -> void:
	world.player.teleport(at, atan2(at.x - to.x, at.z - to.z))
	world.rig.release_focus()
	world.rig.arrive()
	await wait(20)
	world.lives.look_round()


func close_up(at: Vector3, distance := 2.2, pitch := 14.0, yaw := 0.0) -> void:
	world.rig.focus_on(at, distance, pitch, yaw)
	world.rig.snap()
	await wait(2)


func place(region: String, at: Vector3) -> Vector3:
	return (world.regions[region] as Region).to_global(at)


func _set_dusk(seconds_after: float) -> void:
	world.begin_evening()
	world.free_play = preload("res://scripts/world/day_light.gd").daylight(world._free_day()) + seconds_after
	world._light_the_day()


# --- Animals ---------------------------------------------------------------------

func hens() -> void:
	var coop: Vector3 = HomeSurprises.COOP
	await stand(place("home", coop + Vector3(-1.2, 0, 4.6)), place("home", coop + Vector3(-1.8, 0, 1.7)))
	var hen: Wanderer = world.regions.home.get_node("Pearl")
	var pearl := hen.routine
	await shot("hens_wide")
	pearl.start("scratch", 3.6)
	for k in 6:
		await close_up(hen.global_position + Vector3.UP * 0.25, 1.9, 12.0, rad_to_deg(hen.rotation.y) + 60.0)
		await wait(13)
		await shot("hen_scratch_%d" % k)
	var dot: Wanderer = world.regions.home.get_node("Dot")
	dot.routine.start("follow", 9.0)
	dot.routine.friend.position += Vector3(0.8, 0, 0.2)
	dot.routine.friend._target = dot.position + Vector3(2, 0, 0.6)
	dot.routine.friend._wait = 0.0
	await seconds(2.0)
	await close_up(dot.global_position + Vector3.UP * 0.25, 2.6, 12.0, 30.0)
	await shot("hens_follow")


func hens_night() -> void:
	_set_dusk(170.0)
	var coop: Vector3 = HomeSurprises.COOP
	await stand(place("home", coop + Vector3(-1.2, 0, 4.6)), place("home", coop + Vector3(-1.8, 0, 1.7)))
	await seconds(1.0)
	await shot("hens_night_wide")
	await close_up(place("home", coop + Vector3(-1.95, 0.2, 1.7)), 2.6, 14.0, 0.0)
	await shot("hens_night")


func cat() -> void:
	var tabby := _tabby()
	await stand(tabby.global_position + Vector3(0.6, 0, 6.5), tabby.global_position)
	await shot("cat_wide")
	var life := tabby.routine
	await _cat_look(tabby, "cat_nap")
	life.start("stretch", 2.6)
	await seconds(0.9)
	await _cat_look(tabby, "cat_bow")
	await seconds(0.8)
	await _cat_look(tabby, "cat_rock")
	life.start("wash", 8.4)
	await seconds(1.1)
	await _cat_look(tabby, "cat_lick")
	await seconds(0.8)
	await _cat_look(tabby, "cat_wipe")
	life.start("hark", 7.0)
	life._noise = tabby.global_position + Vector3(1.3, 0, 0.5)
	await seconds(1.0)
	await _cat_look(tabby, "cat_hark")
	await seconds(2.2)
	await _cat_look(tabby, "cat_stalk")
	life._let_fly()
	life.start("butterfly", 13.0)
	await seconds(4.2)
	await _cat_look(tabby, "cat_butterfly")
	await seconds(4.0)
	await _cat_look(tabby, "cat_nose")


func _tabby() -> Wanderer:
	return world.lives._of("village", "cat")[0].who


func _cat_look(tabby: Wanderer, title: String) -> void:
	await close_up(tabby.global_position + Vector3.UP * 0.25, 1.9, 12.0, rad_to_deg(tabby.rotation.y) + 135.0)
	await shot(title)


func lantern() -> void:
	_set_dusk(170.0)
	await stand(place("village", Vector3(-1.4, 0, -2.6)), place("village", Vector3(-2.6, 0, -6.2)))
	await seconds(1.0)
	await shot("lantern_wide")
	await close_up(place("village", Vector3(-2.6, 0.2, -6.2)), 2.6, 18.0, 0.0)
	await shot("lantern")


func lambs() -> void:
	WorldState.set_fact("animals.friends", {"lamb_0": 3})
	var first: Wanderer = world.lives._of("valley", "lamb")[0].who
	await stand(Vector3(24.6, 0, -21.4), first.global_position)
	await shot("lambs_0")
	for k in 4:
		await seconds(1.6)
		await shot("lambs_%d" % (k + 1))


func fold_night() -> void:
	_set_dusk(190.0)
	await stand(Vector3(24.6, 0, -21.4), Vector3(27.5, 0, -22.8))
	await seconds(1.0)
	await shot("fold_night")
	for one: Dictionary in world.lives._flock:
		if one.kind in ["sheep", "lamb"] and one.region.region_id == "valley":
			await close_up(one.who.global_position + Vector3.UP * 0.2, 2.4, 10.0, 40.0)
			await shot("fold_night_" + str(one.kind))


func pasture_night() -> void:
	_set_dusk(190.0)
	await stand(Vector3(30.0, 0, -32.0), Vector3(30.0, 0, -36.0))
	await seconds(2.0)
	await shot("pasture_night")
	await stand(Vector3(-26.0, 0, 0.6), Vector3(-30.0, 0, 0.6))
	await seconds(2.0)
	await shot("sty_night")


func puddle() -> void:
	await stand(place("village", Vector3(2.0, 0, 7.6)), place("village", Vector3(2, 0, 3)))
	world.lives._bath_in = 0.0
	await seconds(3.0)
	await shot("puddle_wide")
	var bather: Wanderer = world.lives._bathers.filter(func(b: Wanderer) -> bool: return b.routine != null)[0]
	await close_up(bather.routine.spot + Vector3.UP * 0.1, 1.7, 16.0, 0.0)
	for k in 8:
		await seconds(0.55)
		await shot("puddle_%d" % k)


## How deep each lies in the grass, from the side.
func lying() -> void:
	_set_dusk(190.0)
	var stage := Vector3(-14.0, 0, 11.5)
	await stand(stage + Vector3(-6, 0, 3), stage)
	var deep := preload("res://scripts/world/lives/farm_life.gd").LIES
	var k := 0
	for kind: String in deep:
		var one := AnimalModel.make(kind)
		world.add_child(one)
		one.position = stage + Vector3(k * 1.7, float(deep[kind]), 0)
		one.rotation.y = 1.2
		k += 1
	await close_up(stage + Vector3(3.4, 0.4, 0), 6.5, 8.0, 0.0)
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await shot("lying")


# --- Neighbours ------------------------------------------------------------------

## Puts a neighbour at a stop of their round, `t` seconds into it.
func _busy(round: Node, work: String, t: float, nth := 0) -> Node3D:
	for i in round.route.size():
		if round.route[i].work == work:
			if nth > 0:
				nth -= 1
				continue
			round.station = i
			round._arrived = true
			round.actor.global_position = round.route[i].at
			round.actor.rotation.y = round.route[i].yaw
			round.elapsed = 0.0
			round._wave_time = -1.0
			round._greeted = true
			break
	await seconds(t)
	return round.actor


func _village(at: Vector3) -> Vector3:
	return place("village", at)


func quilt() -> void:
	var round: Node = world.regions.village._villagers.ruth[0].routine
	await stand(_village(Vector3(5.2, 0, 11.6)), _village(Vector3(7.7, 0, 8.3)))
	await _busy(round, "stitch", 3.4)
	await shot("quilt_wide")
	await close_up(_village(Vector3(7.75, 0.85, 8.4)), 2.5, 10.0, -45.0)
	await shot("quilt_stitch")
	await _busy(round, "choose", 2.0)
	await close_up(_village(Vector3(7.75, 0.85, 8.4)), 2.5, 10.0, -45.0)
	await shot("quilt_choose")


func basket() -> void:
	var round: Node = world.regions.village._villagers.ruth[0].routine
	await stand(_village(Vector3(8.2, 0, 3.2)), _village(Vector3(11.0, 0, -0.9)))
	await _busy(round, "doorstep", 1.3)
	await shot("basket_wide")
	await close_up(_village(Vector3(10.8, 0.6, -0.8)), 2.6, 12.0, -40.0)
	await shot("basket_carry")
	await seconds(1.6)
	await shot("basket_down")


func cart() -> void:
	await stand(_village(Vector3(2.0, 0, -5.6)), _village(Vector3(4.2, 0, -10.2)))
	var round: Node = world.regions.village._villagers.amos[0].routine
	await _busy(round, "mallet", 1.6)
	await shot("cart_wide")
	await close_up(_village(Vector3(4.3, 0.6, -9.9)), 3.2, 16.0, -30.0)
	await shot("cart")
	await _busy(round, "sight", 2.0)
	await shot("cart_sight")


func lookout() -> void:
	var round: Node = world.regions.village.shoppers[4].routine
	await stand(_village(Vector3(16.4, 0, 1.6)), _village(Vector3(17.4, 0, -6)))
	await _busy(round, "climb_up", 1.9)
	await shot("lookout_climb")
	await _busy(round, "spyglass", 3.0)
	await shot("lookout_wide")
	await close_up(round.actor.global_position + Vector3(0, 0.75, 0), 2.6, 4.0, 14.0)
	await shot("lookout_spyglass")
	await _busy(round, "elbows", 3.0)
	await shot("lookout_elbows")


func catch() -> void:
	var games: Node = world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == preload("res://scripts/world/playmates.gd"))[0]
	await stand(_village(Vector3(-0.6, 0, 7.6)), _village(Vector3(-2.2, 0, 4.0)))
	games._shown = true
	games._invited = true
	var got := {}
	for i in 900:
		await wait(1)
		var ball: Node3D = games.ball
		var now := ""
		if ball.asking and ball._clock > 0.8: now = "ask"
		elif ball.airborne and ball._next == ball.GUEST and ball._clock - ball._wait > 0.35: now = "coming"
		elif ball._holder == ball.GUEST and ball.visible and not ball.airborne and ball._clock > 0.4: now = "mine"
		elif ball._holder == ball.GUEST and ball.airborne and ball._clock - ball._wait > 0.3: now = "back"
		if not now.is_empty() and not got.has(now):
			got[now] = true
			if now == "ask": await close_up(_village(Vector3(-1.7, 0.7, 5.6)), 5.2, 16.0, 25.0)
			await shot("catch_" + now)
		if got.size() == 4: break
	print("CATCH ", got.keys(), " ", games.ball.passes)


func washing() -> void:
	var line: Node3D = world.regions.village.find_child("Washing", true, false)
	await stand(_village(Vector3(12.9, 0, 8.6)), _village(Vector3(14.6, 0, 7.0)))
	await seconds(1.0)
	await shot("washing_wide")
	await close_up(_village(Vector3(14.6, 1.2, 7.0)), 3.4, 8.0, -58.0)
	await shot("washing_wind")
	line._push(1, -6.4)
	for k in 3:
		await wait(6)
		await shot("washing_touch_%d" % k)


func washing_home() -> void:
	await stand(place("home", Vector3(0.4, 0, -7.6)), place("home", Vector3(0.6, 0, -5.7)))
	await seconds(1.0)
	await shot("washing_home")


func take_in() -> void:
	var round: Node = world.regions.village._villagers.ruth[0].routine
	var town := world.get_node("VillageEvening")
	await stand(_village(Vector3(12.6, 0, 8.9)), _village(Vector3(14.6, 0, 7.0)))
	_set_dusk(121.0)
	for i in 300:
		await wait(1)
		if round.homeward: break
	round.actor.global_position = _village(Vector3(12.9, 0, 4.6))
	round.homeward._stall = round.homeward._stall.then
	round.homeward._next(0)
	for i in 600:
		await wait(1)
		if round.homeward.part == 1: break
	await seconds(1.5)
	await close_up(_village(Vector3(14.2, 1.0, 7.0)), 3.6, 8.0, -20.0)
	await shot("take_in_0")
	await seconds(2.2)
	await shot("take_in_1")
	await seconds(3.8)
	await shot("take_in_2")
	print("TAKEN ", town.washing.hanging(), " ", round.homeward.part if round.homeward else -1)


func doorsteps() -> void:
	_set_dusk(330.0)
	await seconds(1.0)
	var town := world.get_node("VillageEvening")
	town._arrange(true)
	print("LIT ", town.steps._lit.keys())
	await stand(_village(Vector3(2.0, 0, 1.0)), _village(Vector3(8, 0, -4)))
	await shot("doorsteps_wide")
	for who: String in town.steps._at:
		var at: Vector3 = town.steps._at[who]
		var door: Dictionary = town._door(town.PLAN[who][2])
		var out: Vector3 = (door.out - door["in"]).normalized()
		await stand(at + out * 2.4, at)
		await close_up(at + Vector3.UP * 0.6, 3.0, 14.0, rad_to_deg(atan2(out.x, out.z)))
		await shot("doorstep_" + who)


func animals_look() -> void:
	var free: Node = world.get_node("FreeTime")
	for find: Node3D in free.finds:
		find.come_out(true)
		find.set_process(true)
		await stand(find.global_position + Vector3(0.8, 0, 3.4), find.global_position)
		await seconds(0.5)
		var eye := find.global_position + Vector3.UP * 0.25
		if find.name == "owl": eye = find._bird.global_position + Vector3.UP * 0.4
		if find.name == "frogs": eye = find._frogs[0].global_position + Vector3.UP * 0.12
		for k in 3:
			await close_up(eye, 1.7, 12.0, [0.0, 60.0, -70.0][k])
			await shot("%s_%d" % [find.name, k])
		find.touched() if find.name != "frogs" else find.sing(0)
		await seconds(1.0)
		await shot("%s_touched" % find.name)


func bells() -> void:
	var stand_: Node3D = world.regions.village.get_node("AnsweringBells")
	await stand(stand_.to_global(Vector3(-1.05, 0, 0.75)), stand_.to_global(Vector3(0, 0, -0.1)))
	await shot("bells_wide")
	await close_up(stand_.to_global(Vector3(-0.15, 0.75, 0)), 3.0, 10.0, 12.0)
	stand_.ring(0)
	stand_.ring(2)
	await seconds(0.2)
	await shot("bells_ring")


func well() -> void:
	var it: Node3D = world.regions.village.get_node("WellBucket")
	await stand(it.to_global(Vector3(-0.9, 0, 1.5)), it.global_position)
	await shot("well_wide")
	await close_up(it.to_global(Vector3(0, 0.75, 0)), 1.9, 32.0, 10.0)
	await shot("well_0rest")
	it.touch()
	await seconds(0.9)
	await shot("well_1down")
	await seconds(1.0)
	await shot("well_2under")
	await seconds(4.2)
	await shot("well_3up")
	it.touch()
	await seconds(0.75)
	await shot("well_4pour")


func boats() -> void:
	var it: Node3D = world.regions.village.get_node("FountainBoats")
	await stand(it.to_global(Vector3(0.4, -0.5, 2.5)), it.global_position)
	await seconds(1.0)
	await shot("boats_wide")
	await close_up(it.global_position + Vector3.UP * 0.2, 3.2, 38.0, 0.0)
	it._wave(Vector2(0.3, 1.2), 1.0)
	await seconds(0.7)
	await shot("boats_wave")


func drifts() -> void:
	var it: Node3D = world.regions.garden.get_node("LeafDrift")
	await stand(it.to_global(it.middle + Vector3(-1.1, 0, 0.2)), it.to_global(it.middle))
	await shot("drift_wide")
	await close_up(it.to_global(it.middle + Vector3.UP * 0.2), 2.8, 30.0, -50.0)
	it._kick(it.middle, 0.7, 1.0)
	await seconds(0.45)
	await shot("drift_kick")


func drips() -> void:
	var v: Node3D = world.regions.village
	var stall: Node3D = v.stalls[1]
	await stand(stall.to_global(Vector3(1.9, 0, 1.6)), stall.to_global(Vector3(0, 0, 0.7)))
	await close_up(stall.to_global(Vector3(0, 1.1, 0.8)), 4.2, 12.0, rad_to_deg(stall.global_rotation.y))
	for j in 4:
		RenderingServer.render_loop_enabled = true
		for k in 22: await get_tree().process_frame
		await shot("drips_near_%d" % j)


func carts() -> void:
	await stand(Vector3(9.4, 0, -5.6), Vector3(8, 0, -7.2))
	await close_up(Vector3(8.0, 0.6, -7.2), 3.4, 18.0, 20.0)
	await shot("cart_valley")
	await stand(_village(Vector3(8.2, 0, -7.6)), _village(Vector3(9.5, 0, -9.4)))
	await close_up(_village(Vector3(9.5, 0.6, -9.4)), 3.4, 18.0, 0.0)
	await shot("cart_village")
