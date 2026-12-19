extends Node
## Walks the child along the path from the chapel side to Miss Miriam's gate
## in fixed 1/60 s steps and prints how far the camera moves each step, so a
## camera jolt shows up the same on any machine (no rendering needed):
##   godot --headless --path . res://tools/camera_steps.tscn [-- --shots=/abs/dir]
## Prints "CAMERA" lines: the largest one-step moves, and how long the camera
## stays pulled in. Uses a throwaway save, never a player's garden.

const PATH := [Vector2(-9, -12), Vector2(-5, -10), Vector2(-1, -8), Vector2(1.5, -6.2), Vector2(4.2, -4.3), Vector2(6.5, -2.5)]
const STEP := 1.0 / 60.0
const SPEED := 3.0 # metres a second, about the child's walk


func _ready() -> void:
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.substr(8)
			DirAccess.make_dir_recursive_absolute(shots)
	Settings.persist = false
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://camera_steps/save.json"
	SaveService.delete_save()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	main.start_new_game()
	for i in 40:
		await get_tree().physics_frame
	for c in main.find_children("*", "ModalPanel", true, false):
		(c as ModalPanel).close()
	var rig: CameraRig = main.world.rig
	var player: Player = main.world.player
	rig.set_process(false)
	player.set_physics_process(false)
	var at: Vector2 = PATH[0]
	player.global_position = Vector3(at.x, Terrain.height(at.x, at.y), at.y)
	for i in 10:
		await get_tree().physics_frame
	rig.snap()
	var moves: Array = [] # [metres, x, z, distance to child]
	var last := rig.camera.global_position
	var pulled := 0
	var frame := 0
	for i in range(1, PATH.size()):
		var goal: Vector2 = PATH[i]
		while at.distance_to(goal) > 0.001:
			at = at.move_toward(goal, SPEED * STEP)
			player.global_position = Vector3(at.x, Terrain.height(at.x, at.y), at.y)
			# Framing zones (indoors, doorways) notice the child on a physics tick.
			await get_tree().physics_frame
			rig._update(STEP, false)
			var cam := rig.camera.global_position
			var reach := cam.distance_to(player.global_position)
			moves.append([cam.distance_to(last), at.x, at.y, reach])
			if reach < 6.0:
				pulled += 1
			last = cam
			frame += 1
			if not shots.is_empty() and frame % 6 == 0 and at.x > -0.5 and at.x < 5.0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(shots.path_join("step_%04d.png" % frame))
	var sorted := moves.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("CAMERA steps %d at %d a second; the child moves %.3f m a step" % [moves.size(), int(1.0 / STEP), SPEED * STEP])
	print("CAMERA largest one-step move %.2f m; steps over 0.5 m: %d; steps pulled in under 6 m: %d" % [
		sorted[0][0], moves.filter(func(m: Array) -> bool: return m[0] > 0.5).size(), pulled])
	for m: Array in sorted.slice(0, 6):
		print("CAMERA   %.2f m at %.1f,%.1f (camera %.1f m from the child)" % m)
	get_tree().quit()
