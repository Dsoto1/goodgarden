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
