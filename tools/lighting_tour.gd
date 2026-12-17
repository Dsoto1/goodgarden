extends "res://tools/screenshot_tour.gd"
## Reproducible valley views for comparing light, weather and scenery.
## Optional --tier=low, --still, --only=cottage,plaza,lamps or --only=sunset.
## The special sunset sequence compresses the 25-second transition to 55 frames.

var only := PackedStringArray()


func _ready() -> void:
	Settings.persist = false
	Settings.set_value("reduced_motion", OS.get_cmdline_user_args().has("--still"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		if arg.begins_with("--tier="):
			Settings.set_value("scenery_quality", arg.substr(7))
		if arg.begins_with("--only="):
			only = arg.substr(7).split(",", false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	SaveService.path = "user://lighting_tour/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _settle(2)
	main.start_new_game()
	main.hud.hide()
	await _settle(5)
	if "sunset" in only:
		await _view("sunset", "village_plaza", Vector3(0, 0, -0.6), 9.1, 11, -7)
		for i in 55:
			main.world.set_evening(smoothstep(4.0, 46.0, float(i)))
			await shot("sun_%03d" % i)
		get_tree().quit()
		return
	await _view("cottage", "home_door", Vector3(1, 0, 3))
	await _view("garden", "garden_miriam", Vector3(-2.2, 0, 0.2))
	await _view("bridge", "riverbank", Vector3.ZERO)
	await _view("lane", "village_plaza", Vector3(0, 0, 3), 10, 12)
	await _view("plaza", "village_plaza", Vector3.ZERO)
	await _view("market", "village_plaza", Vector3(0, 0, -2), 7.6, 11, 18)
	await _view("chapel", "chapel_door", Vector3(0, 0, 3))
	await _view("hall", "chapel_door", Vector3(0, 0, -5.9))
	await _view("hills", "village_overlook", Vector3.ZERO)
	await _view("home", "home_spawn", Vector3.ZERO)
	# Check that finished work still lands in the decorated rooms.
	WorldState.set_fact("home.table_set_day", Days.current_day)
	await _view("supper", "home_spawn", Vector3.ZERO)
	WorldState.set_fact("season3.garland_pattern", ["flower_red", "flower_yellow", "flower_blue", "flower_yellow"])
	WorldState.set_fact("season3.harvest_garland_day", Days.current_day)
	await _view("garland", "chapel_door", Vector3(0, 0, 3), 8.4, 8, 4)
	main.world.set_evening(1)
	await _view("dusk", "village_plaza", Vector3(0, 0, 0.1), 9, 14, -8)
	await _view("lamps", "home_door", Vector3(1, 0, 3))
	Days.start_day(7)
	await _view("rain", "village_plaza", Vector3.ZERO)
	Days.start_day(78)
	await _view("fall", "garden_miriam", Vector3(-2.2, 0, 0.2))
	Days.start_day(110)
	await _view("winter", "village_plaza", Vector3.ZERO)
	if "walk" in only:
		await _walk_in_snow()
	get_tree().quit()


## Use the gameplay camera unless a distance is supplied for a closer look.
func _view(tag: String, id: String, offset: Vector3, distance := 0.0, pitch := 0.0, yaw := 0.0) -> void:
	if not only.is_empty() and not tag in only:
		return
	var world := main.world
	world.player.teleport(world.anchor(id).global_position + offset, 0)
	world.rig.release_focus()
	if distance > 0:
		world.rig.focus_on(world.player.global_position + Vector3(0, 1.8, -3.7), distance, pitch, yaw)
	world.rig.snap()
	await _settle(3)
	# Finish the room transition before recording its colours.
	world._refresh_light(false)
	world.rig.snap()
	await shot(tag)
	print(tag, " ", world.mood)


## Leave real footprints using the usual tap-to-walk route and stride.
func _walk_in_snow() -> void:
	var world := main.world
	var child := world.player
	child.teleport(Vector3(-9.5, 0, 6.6), 0.0)
	await _settle(3)
	RenderingServer.render_loop_enabled = false
	child.walk_to(Vector3(-9.5, 0, -5.7))
	for i in 360:
		await get_tree().physics_frame
		if child.walk_goal() == null:
			break
	RenderingServer.render_loop_enabled = true
	world._refresh_light(false)
	world.rig.snap()
	await _settle(3)
	await shot("walk")
