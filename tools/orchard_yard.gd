extends Node
## Look at the learning tree, then tap its crown or bird in the normal walking view.
## Run with a fresh data directory. Never replace an existing trial garden.
##   XDG_DATA_HOME="$(mktemp -d)" xvfb-run -a godot --path . --fixed-fps 30 \
##     --audio-driver Dummy --resolution 1152x768 res://tools/orchard_yard.tscn \
##     -- --out=/abs/dir --tier=low [--new] [--bird] [--walk]

const Trial := preload("res://scripts/trial_garden.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")

var main: Main
var world: World
var out := "user://orchard_yard"
var failed := false


func _ready() -> void:
	var tier := "low"
	var first := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.substr(6)
		if arg.begins_with("--tier="): tier = arg.substr(7)
		if arg == "--new": first = true
	if FileAccess.file_exists(Trial.path()):
		push_error("Run with an empty XDG_DATA_HOME. This trial garden is taken.")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("scenery_quality", tier)
	Settings.set_value("bedtime_prayer", false)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(4)
	SaveService.path = Trial.path()
	SaveService.new_game()
	Trial.grow(1 if first else Trial.ORCHARD_DAY, false, {"player.name": "Fern"})
	if not first:
		Trial.plan_units()
	if not SaveService.save_game() or not main.continue_game():
		push_error("Could not open the throwaway garden.")
		get_tree().quit(1)
		return
	world = main.world
	await _wait(20)
	for panel in main.find_children("*", "ModalPanel", true, false):
		panel.close()
	await _wait(95)
	var tree := world.find_child("LearningTree", true, false) as Node3D
	if not tree:
		push_error("The trial garden is missing its learning tree.")
		get_tree().quit(1)
		return
	_measure(tree)
	var here := tree.global_position
	main.hud.hide()
	# Same walking camera and cutaway as a child leaving the cottage.
	await _stand(Vector3(4.7, 0, 5.15), Vector3(5.7, 0, 0))
	await _shot("fork")
	await _stand(Vector3(5.7, 0, 3.2), Vector3(5.7, 0, 0))
	await _shot("lane")
	await _stand(Vector3(-.67, 0, 12.1), here)
	await _shot("beds")
	if "--walk" in OS.get_cmdline_user_args():
		WorldState.set_fact("chapel.zacchaeus.visits", 1)
		await _walk_lane()
		await _stand(Vector3(-5.8, 0, 6.1), here)
		await _shot("neighbours")
	# Framing the crown itself would cut a hole through the apples.
	var cutaway := CameraRig.see_through_on
	CameraRig.set_see_through(false)
	for angle: float in [0.0, 145.0]:
		# Stand on the near side so the leaves don't hide Fern's face.
		var spot := Vector3(-1.55, 0, 1.15) if angle == 0.0 else Vector3(-1.35, 0, -0.8)
		await _stand(here + spot, here)
		world.rig.focus_on(here + Vector3.UP * 1.35, 4.3, 12.0, angle)
		world.rig.snap()
		await _wait(4)
		await _shot("front" if angle == 0.0 else "back")
	CameraRig.set_see_through(cutaway)
	main.hud.show()
	var bird_tap := "--bird" in OS.get_cmdline_user_args()
	# Start on the pond path, out of reach. A tap must bring us to the tree.
	await _stand(Vector3(-8.4, 0, 6.2) if bird_tap else Vector3(-4.4, 0, 5.4), here)
	await _shot("approach")
	var target := here + Vector3.UP * 2.36
	if bird_tap:
		var bird := tree.get_node("Bluebird") as Node3D
		target = bird.global_position + Vector3.UP * .16
	var tap := world.rig.camera.unproject_position(target)
	await _tap(tap)
	await _wait(115)
	for panel in main.find_children("*", "ModalPanel", true, false):
		if panel is Page and panel.at_front() and panel.is_visible_in_tree():
			await _shot("opened")
			print("ORCHARD YARD tap reached the painted meadow from ", world.player.global_position)
			get_tree().quit(1 if failed else 0)
			return
	await _shot("missed")
	push_error("No painted meadow after a tap at %s. Child at %s." % [tap, world.player.global_position])
	get_tree().quit(1)


func _stand(at: Vector3, facing: Vector3) -> void:
	world.player.teleport(at, atan2(at.x - facing.x, at.z - facing.z))
	world.rig.release_focus()
	world.rig.arrive()
	await _wait(24)


func _walk_lane() -> void:
	await _stand(Vector3(3.9, 0, 5.05), Vector3(5.7, 0, 0))
	# Come back in two steps so each patch of path is on the screen.
	for z: float in [3.2, 0.15, 2.35, 4.7]:
		var goal := Vector3(5.65, 0, z)
		await _tap(world.rig.camera.unproject_position(goal))
		await _wait(60)
		if world.player.global_position.distance_to(goal) > .5:
			push_error("Could not walk to %s from the last tap" % goal)
			failed = true
			return
	await _shot("return")


func _tap(at: Vector2) -> void:
	# Send an actual finger press through Godot's touch-to-mouse translation.
	if not get_viewport().get_visible_rect().has_point(at):
		push_error("Tap outside the walking view at %s" % at)
		failed = true
		return
	var pos := get_viewport().get_final_transform() * at
	print("ORCHARD YARD tap ", at, " in window ", pos)
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = pos
		touch.pressed = down
		Input.parse_input_event(touch)
		await _wait(2)


func _wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame


func _shot(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(out.path_join(label + ".png")) != OK:
		push_error("Could not save " + label)
		failed = true


## Count the visible geometry of the tree alone. Surfaces are not GPU draw calls.
func _measure(tree: Node3D) -> void:
	var surfaces := 0
	var triangles := 0
	for part: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh:
			continue
		surfaces += part.mesh.get_surface_count()
		for i in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(i)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var count: int = indices.size() if indices != null else verts.size()
			triangles += floori(count / 3.0)
	print("ORCHARD YARD apples/ribbons ", tree.call("shown"), " surfaces ", surfaces, " triangles ", triangles)
