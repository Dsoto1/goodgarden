extends Node
## Farm Road with real screen-touch events. Use a disposable XDG_DATA_HOME.
## godot --fixed-fps 30 --resolution 960x720 res://tools/farm_walk.tscn \
##   -- --out=/tmp/farm [--signs | --letter | --detour] [--still] [--winter] [--no-pictures]

var world: World
var out := "user://road"
var pictures := true
var failed := false
var fastest := 0.0
var measure := false
var last_yaw := 0.0
var taps := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	pictures = "--no-pictures" not in args
	Settings.persist = false
	Settings.set_value("reduced_motion", "--still" in args)
	Settings.set_value("scenery_quality", "low")
	Settings.set_value(Christmas.KEY, "--winter" in args)
	SaveService.path = "user://farm_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		get_tree().quit(1)
		return
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(25)
	world = main.world
	Days.start_day(8)
	await _wait(65)
	for c in main.find_children("*", "ModalPanel", true, false):
		c.close()
	if "--letter" in args or "--detour" in args:
		var letter := InvitationCard.new()
		main._overlay_root.add_child(letter)
		letter.show_invitation(Invitations.pending_id)
		await _wait(8)
		await _shot("letter")
		var walk := letter.find_child("WalkFarm", true, false) as Button
		await _touch(walk.get_global_rect().get_center())
		if "--detour" in args:
			await _detour()
			print("DETOUR ", "FAIL" if failed else "PASS")
			get_tree().quit(int(failed))
			return
		for i in 900:
			if world.player.walk_goal() == null:
				break
			await _wait(1)
		await _wait(20)
		failed = world.player.global_position.distance_to(world.anchor("farmlands_arrive").global_position) > 1.0
		print("LETTER ", "FAIL" if failed else "PASS", " ", world.player.global_position)
		await _shot("arrival")
		get_tree().quit(int(failed))
		return
	# The only setup position. From the doorstep on, every step is by touch.
	world.move_player_to_anchor("home_door")
	await _wait(24)
	last_yaw = world.rig.camera.global_rotation.y
	measure = true
	await _shot("porch")
	if "--signs" in args:
		# The sign is a discovery past both gardens. From the door the
		# only way to see it is to follow the cart tracks first.
		await _go(Vector3(3.25, 0, 5.19))
		await _go(Vector3(5.67, 0, 5.4))
		await _shot("corner")
		await _go(Vector3(6.28, 0, 8.1))
		await _go(Vector3(6.25, 0, 11.5))
		await _shot("gardens")
		await _go(Vector3(5.30, 0, 13.3))
		await _shot("bend")
		await _post("Signpost_farmlands", "farmlands_arrive")
		if not failed:
			await _shot("lane")
			await _post("WayHome", "home_door")
		await _shot("return")
		print("SIGNS ", "FAIL" if failed else "PASS", " ", taps, " touches at ", world.player.global_position, " max turn ", fastest)
		get_tree().quit(int(failed))
		return
	var at := world.anchor("farmlands_arrive").global_position
	var turn := Roads.CART_TURN + Terrain.ROADS[Roadside.FARM]
	await _go(Vector3(3.25, 0, 5.19))
	for back: bool in [false, true]:
		var marks: Array[float] = [5.4, 8.0, 10.5, 13.3, 16.2, 19.2, 22.4, 25.5, 29.0, 33.0, 37.0, 41.0, 45.0, 51.0, 57.0, 63.0, 69.0]
		if back:
			marks = [66.5, 64.0, 61.5, 59.0, 56.5, 54.0, 51.5, 49.0, 46.5, 44.0, 41.5, 39.0, 36.5, 34.0, 31.5, 29.0, 26.5, 24.0, 21.0, 18.0, 14.0, 10.0, 5.4]
		for z in marks:
			var x := 4.
			for k in range(1, turn.size()):
				var a: Vector2 = turn[k-1]
				var b: Vector2 = turn[k]
				if z >= a.y:
					x = lerpf(a.x, b.x, minf(1., (z-a.y)/(b.y-a.y)))
			await _go(Vector3(x, Terrain.height(x, z), z))
			if (not back and z in [5.4, 10.5, 16.2, 22.4, 25.5, 29., 33., 37., 41., 51., 63., 69.]) or (back and z in [64., 49., 34., 21., 10.]):
				await _shot(("back" if back else "out")+str(z))
			if failed:
				break
		if failed:
			break
		if not back:
			failed = world.player.global_position.distance_to(at) > 1.
		else:
			await _go(Vector3(3.25, 0, 5.19))
			await _go(world.anchor("home_door").global_position)
			await _shot("home")
	if fastest > 3.0:
		failed = true
	if failed:
		await _shot("fail")
	print("WALK ", "FAIL" if failed else "PASS", " ", taps, " touches at ", world.player.global_position, " max turn ", fastest)
	get_tree().quit(int(failed))


## Choose the ewe halfway through Hannah's walk. Her patch and the
## drover's used to overlap when the child came up the hill.
func _detour() -> void:
	for frame in 800:
		if world.player.global_position.z > 41.0:
			break
		await _wait(1)
	await _shot("verges")
	var road: Roadside = world.get_node("Roadside")
	var ewe: Interactable
	for it: Interactable in road.find_children("*", "Interactable", true, false):
		if "animals.sheep.petted_day" in it.guide_jobs:
			ewe = it
			break
	if not ewe or world.player.walk_goal() == null:
		failed = true
		return
	for it: Interactable in [ewe, road._talk[Roadside.FARM]]:
		var aim := it.global_position + Vector3.UP * (.46 if it == ewe else 1.0)
		var pos := world.rig.camera.unproject_position(aim)
		if world.player._thing_at(pos) != it or not get_viewport().get_visible_rect().has_point(pos):
			print("Cannot reach ", it.prompt)
			failed = true
			return
		await _touch(pos)
		for frame in 160:
			if world.player.walk_goal() == null:
				break
			await _wait(1)
		await _wait(16)
		await _shot("pet" if it == ewe else "hello")
		if world.player.walk_goal() != null or world.player.global_position.distance_to(it.global_position) > it.reach + .35:
			failed = true
	if WorldState.get_fact("animals.sheep.petted_day", -1) != Days.current_day:
		failed = true


func _go(point: Vector3) -> void:
	var camera := world.rig.camera
	var pos := camera.unproject_position(point)
	var size := get_viewport().get_visible_rect().size
	var child := world.player
	var item := child._thing_at(pos)
	print("TAP ", point, " xy ", pos/size, " yaw ", world.rig.heading, " item ", item.prompt if item else "-")
	if item or not get_viewport().get_visible_rect().grow(-9).has_point(pos) or camera.is_position_behind(point):
		failed = true
		return
	await _touch(pos)
	for i in 110:
		if child.walk_goal() == null:
			break
		await _wait(1)
	await _wait(13)
	var error := (child.global_position-point)*Vector3(1, 0, 1)
	if error.length() > .72 or not GameState.is_exploring():
		print("missed by ", error)
		failed = true


func _post(id: String, dest: String) -> void:
	var post: Node3D = world.get_node("Roadside/"+id)
	var pos := world.rig.camera.unproject_position(post.to_global(Vector3.UP*1.49))
	var item := world.player._thing_at(pos)
	print("SIGN ", id, " ", pos/get_viewport().get_visible_rect().size, " ", item.prompt if item else "-")
	if not item or item.get_parent() != post or not get_viewport().get_visible_rect().has_point(pos):
		failed = true
		return
	await _touch(pos)
	for frame in 900:
		if frame % 90 == 0:
			print("PASSING ", world.player.global_position)
		if world.player.walk_goal() == null:
			break
		await _wait(1)
	await _wait(24)
	print("ARRIVED ", world.player.global_position)
	if fastest > 3.0 or world.player.global_position.distance_to(world.anchor(dest).global_position) > 1.0 or not GameState.is_exploring():
		failed = true


func _touch(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * pos
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)
	taps += 1


func _wait(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in count:
		await get_tree().process_frame
		if measure:
			var next := world.rig.camera.global_rotation.y
			fastest = maxf(fastest, absf(rad_to_deg(wrapf(next-last_yaw, -PI, PI))))
			last_yaw = next


func _shot(label: String) -> void:
	if not pictures:
		return
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), .90)
