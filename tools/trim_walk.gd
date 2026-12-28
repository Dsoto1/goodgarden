extends "res://tools/living_village_shots.gd"
## See the Christmas ties from the path and from an angle.
## godot --fixed-fps 30 --resolution 1024x768 res://tools/trim_walk.tscn -- --out=/tmp/ties

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value(Christmas.KEY, true)
	Settings.set_value("scenery_quality", "low")
	Settings.set_value("reduced_motion", "--still" in args)
	SaveService.path = "user://trim_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		push_error("Use a fresh data directory.")
		get_tree().quit(1)
		return
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(4)
	main.start_new_game()
	await wait(130)
	world = main.world
	Days.start_day(98)
	await wait(45)
	for page in main.find_children("*", "ModalPanel", true, false):
		page.close()
	main.hud.hide()
	await wait(14)
	await _view("garden", "path", Vector3(-1, 0, -1), Vector3(0, 1, -5), 0)
	await _view("garden", "fence", Vector3(-2, 0, -3), Vector3(-.8, 1, -6.7), 6.5, 24, -36)
	await _view("garden", "shed", Vector3(3, 0, -2.4), Vector3(4.38, 1.35, -5.07), 3.9, 18, -30)
	await _view("garden", "gate", Vector3(-4, 0, 2.5), Vector3(-6, 1.52, 0), 5, 17, -52)
	await _view("valley", "bridge", Vector3(5.5, 0, -9), Vector3(5.5, 1, -14), 7, 21, 29)
	await _view("home", "porch", Vector3(0, 0, 7), Vector3(0, 2.3, 3.7), 7, 16, 32)
	await _view("chapel", "chapel", Vector3(0, 0, 8), Vector3(0, 3, 5), 8, 15, 36)
	await _view("city", "gatehouse", Vector3(0, 0, -13), Vector3(0, 3.5, -19), 9, 17, 37)
	await _view("monastery", "monastery", Vector3(0, 0, -4), Vector3(0, 2, -7.8), 5, 20, 30)
	await _view("village", "bakery", Vector3(-7.7, 0, -7.8), Vector3(-8.1, 1.5, -10), 3.7, 10, 16)
	await _view("city", "wall", Vector3(6, 0, -13), Vector3(9, 3.6, -19), 6, 14, -42)
	var pen := world.regions.home.get_node("PetPenYard") as Node3D
	await _view("home", "pen", pen.position + Vector3(0,0,3), pen.position + Vector3.UP * .5, 6.4, 29, 26)
	await _view("village", "market", Vector3(-1, 0, 6), Vector3(-4, 1, 3.2), 6, 18, 15)
	print("TRIM WALK done")
	get_tree().quit()


func _view(region: String, label: String, child: Vector3, look: Vector3, distance: float, pitch := 16.0, yaw := 0.0) -> void:
	var point := place(region, look)
	await stand(place(region, child), point)
	if distance > 0:
		await close_up(point, distance, pitch, yaw)
	await shot(label)
	print("TRIM ", label)
