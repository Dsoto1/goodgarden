extends Node
## Low scenery, actual walking camera and touch input. Use a fresh XDG_DATA_HOME.
## godot --fixed-fps 30 --resolution 1024x768 res://tools/village_walk.tscn \
##   -- --out=/tmp/village [--still] [--winter | --doors | --survey]
## Run one window at a time. A focus change cancels a held finger.

var world: World
var out := "user://village_walk"
var failed := false
var tapped := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("reduced_motion", "--still" in args)
	Settings.set_value("scenery_quality", "low")
	Settings.set_value("bedtime_prayer", false)
	Settings.set_value(Christmas.KEY, "--winter" in args)
	SaveService.path = "user://village_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		push_error("Please start with a fresh data directory.")
		get_tree().quit(1)
		return
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(4)
	main.start_new_game()
	await _wait(35)
	world = main.world
	Days.start_day(72)
	WorldState.set_fact("orchard.planted", 10)
	for id in ["creation", "nativity", "zacchaeus", "good_shepherd"]:
		WorldState.set_fact("chapel.%s.visits" % id, 1)
	await _wait(95)
	for c in main.find_children("*", "ModalPanel", true, false):
		c.close()
	await _wait(12)
	if "--survey" in args:
		await _survey()
	elif "--doors" in args:
		await _doors()
	elif "--winter" in args:
		await _stand(9.1, -42)
		await _shot("spruce")
		await _stand(6, -41.2)
		await _shot("bellhaven")
		await _walk(6.1, -43.6)
		await _walk(6, -41.2)
	else:
		await _lanes()
		await _meadow()
	print("VILLAGE WALK ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


## Headless companion to the walks. Flag crowded targets for visual review.
## This uses the world picker alone. It cannot tell if a HUD button is in
## the way, and a passing animal in front may be the right thing to pet.
func _survey() -> void:
	var prompts := ["Visit the manger", "Turn the sun and moon", "Help at the mill",
		"Look in the pond", "Pick the apples", "Touch the blossom", "Pet the lost lamb",
		"Ring the shepherd’s bell", "Plant the flower border", "Visit the prayer garden"]
	var spots: Array[Interactable] = []
	for item: Interactable in world.find_children("*", "Interactable", true, false):
		if item.is_door() or item.prompt in prompts:
			spots.append(item)
	var stops := 0
	var tried := 0
	var others := 0
	var arch := 0
	var cam := world.rig.camera
	var screen := get_viewport().get_visible_rect().grow(-25)
	for id in ["valley", "village", "garden", "home", "chapel"]:
		for strip: Dictionary in world.regions[id].clearings:
			if not strip.has("a"):
				continue
			var a: Vector2 = strip.a
			var b: Vector2 = strip.b
			var steps := maxi(1, ceili(a.distance_to(b) * 2.0))
			for i in steps:
				var at := a.lerp(b, float(i) / steps)
				world.player.teleport(Vector3(at.x, Terrain.height(at.x, at.y) + .04, at.y), 0)
				await _wait(3)
				world.rig.arrive()
				stops += 1
				for item in spots:
					if not is_instance_valid(item) or not item.is_available():
						continue
					var distance := item.global_position.distance_to(world.player.global_position)
					if distance > 4.8 or distance < .75 or cam.is_position_behind(item.middle()):
						continue
					var pos := cam.unproject_position(item.middle())
					if not screen.has_point(pos):
						continue
					tried += 1
					var hit := world.player._thing_at(pos)
					if hit == item:
						continue
					others += 1
					print("REVIEW ", at, " ", item.prompt, " picked ", hit.prompt if hit else "ground")
					if item == world.visits.doors[10]:
						var top := cam.unproject_position(item.global_position + Vector3.UP * 1.46)
						if screen.has_point(top) and world.player._thing_at(top) == item:
							arch += 1
	print("SURVEY ", stops, " stops, ", tried, " centres, ", others, " to review, ", arch, " clear at arch")
	_check(stops > 0 and tried > 0, "Found paths and nearby targets")


## Approach each entrance from the street. A tap should start the walk
## and open the room. Return to the normal outside anchor between tests.
func _doors() -> void:
	var streets := [Vector2(-1.9, -26.45), Vector2(15.3, -28.25),
		Vector2(-3.2, -33.9), Vector2(16.62, -33.7), Vector2(13.1, -21.9),
		Vector2(-3.2, -22), Vector2(18.85, .37), Vector2(27.6, -39.3),
		Vector2(-21, -3.05), Vector2(-9.1, 11.88)]
	for i in streets.size():
		var number := i + 1
		var item: Interactable = world.visits.doors[number]
		await _stand(streets[i].x, streets[i].y)
		await _shot("door%02d" % number)
		await _use(item, item.middle())
		_check(Discovery.current == "visit_%d" % number, item.prompt + " inside")
		world.move_player_to_anchor("outside_%d" % number)
		await _wait(6)
		_check(not world.rig.indoors(), item.prompt + " outside")
	for key in ["village_bakery", "village_workshop"]:
		var door := get_tree().get_first_node_in_group("room_door_" + key) as Interactable
		await _stand(door.global_position.x, door.global_position.z + 2.4)
		await _shot(key)
		await _use(door, door.middle())
		_check(Discovery.current == key, key + " inside")
		world.move_player_to_anchor(key + "_door")
		await _wait(6)
		_check(not world.rig.indoors(), key + " outside")


func _lanes() -> void:
	await _stand(5.65, 3)
	await _walk(7.47, 3)
	await _shot("garden")
	await _walk(9.12, 3)
	await _stand(1.75, -21.28)
	await _shot("chapel")
	await _walk(-.65, -20.86)
	var path := [Vector2(14.6, -24.6), Vector2(16, -25), Vector2(17.6, -25.04),
		Vector2(19.85, -24.72), Vector2(21.35, -23.39), Vector2(23.4, -22.5)]
	await _stand(path[0].x, path[0].y)
	for at: Vector2 in path.slice(1):
		await _walk(at.x, at.y)
		if is_equal_approx(at.x, 17.6):
			await _shot("sheepfold")
	await _shot("gate")
	path.reverse()
	for at: Vector2 in path.slice(1):
		await _walk(at.x, at.y)
		if is_equal_approx(at.x, 19.85):
			await _shot("reverse")
	var sign := world.get_node("Roadside/Signpost_wilderness") as Node3D
	var approach: Vector3 = Roadside.spot(Roadside.WILD, 4.0, -1.2).pos
	await _stand(approach.x, approach.z)
	await _shot("arrow")
	var read := sign.find_children("*", "Interactable", false, false)[0] as Interactable
	await _use(read, sign.to_global(Vector3(-1.05, 1.64, .27)))


func _meadow() -> void:
	await _stand(4.4, 9.4)
	await _shot("letterbox")
	await _stand(-17.1, 5)
	await _shot("piano")
	# Use the front of the keys, away from the sharps.
	var piano: FloorPiano = world.get_node("FloorPiano")
	var notes := []
	await _stand(-21.22, 2.71)
	for x: float in [-19.0, -16.8, -14.75]:
		await _tap(Vector3(x, 0, 2.71))
		for i in 40:
			await get_tree().process_frame
			if piano._sounding >= 0 and piano._sounding not in notes:
				notes.append(piano._sounding)
	_check(notes == FloorPiano.WHITE, "Crossing the keys %s" % [notes])
	await _stand(-12, 4.85)
	await _shot("manger")
	var nativity: Node = world.get_node("StoryDiscoveries/nativity")
	await _use(nativity.spot, nativity.spot.middle())
	_check(GameState.mode() == GameState.Mode.REFLECTION, "Open the manger")
	nativity._leave()


func _stand(x: float, z: float) -> void:
	world.player.teleport(Vector3(x, Terrain.height(x, z), z), 0)
	world.rig.arrive()
	await _wait(14)
	world.rig.snap()
	await _wait(2)


func _walk(x: float, z: float) -> void:
	var point := Vector3(x, Terrain.height(x, z), z)
	await _tap(point)
	await _wait(48)
	_check(world.player.global_position.distance_to(point) < .55, "Walk to %s, reached %s" % [point, world.player.global_position])


func _use(item: Interactable, point: Vector3) -> void:
	tapped = false
	item.triggered.connect(func() -> void: tapped = true, CONNECT_ONE_SHOT)
	await _tap(point)
	await _wait(75)
	_check(tapped, item.prompt)


func _tap(point: Vector3) -> void:
	var pos := world.rig.camera.unproject_position(point)
	if not get_viewport().get_visible_rect().has_point(pos):
		_check(false, "Out of view %s" % point)
		return
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * pos
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)


func _wait(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in count:
		await get_tree().process_frame


func _shot(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), .91) == OK, label)


func _check(ok: bool, what: String) -> void:
	print("WALK ", "ok " if ok else "FAIL ", what)
	if not ok:
		failed = true
