extends "res://tools/living_village_shots.gd"
## Use a disposable data directory. Compare the square from the walking
## camera, then look under each blind and check the cloths at closing time.
## godot --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy \
##   res://tools/market_walk.tscn -- --out=/tmp/market [--still] [--winter] [--taps [--help-stall | --label]]

var failed := false
var tapped := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value(Christmas.KEY, "--winter" in args)
	Settings.set_value("scenery_quality", "medium" if "--balanced" in args else "low")
	Settings.set_value("bedtime_prayer", false)
	Settings.set_value("reduced_motion", "--still" in args)
	SaveService.path = "user://market_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		push_error("Use a fresh data directory.")
		get_tree().quit(1)
		return
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(4)
	main.start_new_game()
	await wait(40)
	world = main.world
	if "--label" in args:
		Days.start_day(4)
	else:
		Days.start_day(98 if "--winter" in args else 60)
		WorldState.set_fact("village.stall_labels", ["bun", "jam", "egg", "nut"])
	await wait(55)
	for page in main.find_children("*", "ModalPanel", true, false):
		page.close()
	await wait(14)
	if "--taps" in args:
		await _taps()
		print("MARKET TAPS ", "failed" if failed else "passed")
		get_tree().quit(1 if failed else 0)
		return
	main.hud.hide()
	var town: Region = world.regions.village
	for pos in [["square", 0., 6.8], ["west", -3.8, 4.], ["east", 3.8, 4.],
			["bakery", -7.4, -7.45], ["workshop", 7.8, -7.65]]:
		await stand(town.to_global(Vector3(pos[1], 0, pos[2])), town.global_position)
		await shot(pos[0])
		print("COST ", pos[0], " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	for item in [["flour", -7.97, -9.1], ["plane", 10., -9.36]]:
		var target := town.to_global(Vector3(item[1], .36, item[2]))
		await stand(target + Vector3(2.1, -.36, 2.), target)
		await close_up(target, 2.85, 29., 6.)
		await shot(item[0])
	for i in 4:
		await _goods(i, ["bread", "vegetables", "fruit", "pantry"][i])
	if not "--winter" in args:
		Days.start_day(72)
		WorldState.set_fact("harvest.apples", 71)
		await wait(8)
		await _goods(2, "shared")
	var evening := world.get_node("VillageEvening")
	for i in 4:
		evening.cover(i, true)
	await _goods(1, "greens-covered")
	await _goods(3, "pantry-covered")
	await _goods(2, "covered")
	await _goods(0, "labels")
	_set_dusk(preload("res://scripts/world/day_light.gd").SUNSET + 50.)
	await stand(town.to_global(Vector3(0, 0, 5.7)), town.global_position)
	await shot("dusk")
	print("MARKET WALK done")
	get_tree().quit()


func _goods(i: int, title: String) -> void:
	var stall: Node3D = world.regions.village.stalls[i]
	var eye := stall.to_global(Vector3(0, 1.03, 0))
	await stand(stall.to_global(Vector3(-1.52, 0, 1.39)), eye)
	var depth := 3.4 if get_viewport().size.y > get_viewport().size.x else 2.12
	await close_up(eye, depth, 16., rad_to_deg(stall.rotation.y) + 8.)
	await shot(title)


## Real presses on the two door panels, then on the bread table.
func _taps() -> void:
	for key in ["village_bakery", "village_workshop"]:
		var door := get_tree().get_first_node_in_group("room_door_" + key) as Interactable
		await stand(door.global_position + Vector3.BACK * 2.4, door.global_position)
		await shot(key)
		await _press(door)
		_check(Discovery.current == key, "Inside " + key)
		world.move_player_to_anchor(key + "_door")
		await wait(8)
		_check(not world.rig.indoors(), "Outside " + key)
	var counter: Node3D = world.regions.village.stalls[0]
	var job := "market_stall_day" if "--help-stall" in OS.get_cmdline_user_args() else "market_buy"
	if "--label" in OS.get_cmdline_user_args():
		job = "market_labels"
	var order: Interactable
	for item in counter.get_children():
		if item is Interactable and job in item.guide_jobs:
			order = item
	if order == null:
		_check(false, "Missing market shopping target")
		return
	await stand(counter.to_global(Vector3(-1.65, 0, 2.3)), order.middle())
	for item in counter.get_children():
		if item is Interactable and item.is_available():
			var spot := world.rig.camera.unproject_position(item.middle())
			_check(world.player._thing_at(spot) == item, item.prompt + " selected")
	await shot("shopping")
	await _press(order)
	await shot("shopping-after")


func _press(item: Interactable) -> void:
	tapped = false
	var pos := world.rig.camera.unproject_position(item.middle())
	_check(get_viewport().get_visible_rect().has_point(pos), item.prompt + " on screen")
	item.triggered.connect(func() -> void: tapped = true, CONNECT_ONE_SHOT)
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = get_viewport().get_final_transform() * pos
		Input.parse_input_event(touch)
		await wait(2)
	await wait(86)
	_check(tapped, item.prompt)


func _check(value: bool, title: String) -> void:
	print("MARKET ", "ok " if value else "FAIL ", title)
	failed = failed or not value
