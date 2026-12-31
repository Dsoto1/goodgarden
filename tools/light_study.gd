extends Node
## Use the same fixed step, viewport and renderer for each side of a lighting study.
## godot --fixed-fps 30 --resolution 1024x640 --rendering-driver opengl3 \
##   res://tools/light_study.tscn -- --out=/tmp/garden --samples=9
## --samples=0 for pictures only. --fallback exercises Auto without shadow maps.
## A disposable XDG_DATA_HOME keeps the warm-up and save independent of play.

const VIEWS := [
	["porch", "home_door", Vector3(.4, 0, 2.35), 0., 0.],
	["garden", "my_garden", Vector3.ZERO, 0., 0.],
	["square", "village_plaza", Vector3(0, 0, -.7), 0., 0.],
	["chapel", "chapel_door", Vector3(0, 0, -5.9), 0., 0.],
	["farm", "farmlands_arrive", Vector3.ZERO, 0., 0.],
	["kitchen", "home_spawn", Vector3(.65, 0, .35), 0., 0.],
	["golden", "home_door", Vector3(.4, 0, 2.35), .68, 0.],
	["dusk", "village_plaza", Vector3(0, 0, -.7), 1., 0.],
	["night", "village_plaza", Vector3(0, 0, -.7), 1., 1.],
	["snow", "village_plaza", Vector3(0, 0, -.7), .86, 0.],
]
var folder := "user://study"
var samples := 9
var world: World


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Settings.persist = false
	Settings.set_value("scenery_quality", "medium")
	for arg in args:
		if arg.begins_with("--out="):
			folder = arg.substr(6)
		if arg.begins_with("--samples="):
			samples = maxi(0, int(arg.substr(10)))
	DirAccess.make_dir_recursive_absolute(folder)
	SaveService.path = "user://light_study/garden.json"
	if FileAccess.file_exists(SaveService.path):
		get_tree().quit(1)
		return
	seed(4316)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _settle(5)
	main.start_new_game()
	main.hud.hide()
	await _settle(25)
	world = main.world
	Days.start_day(8)
	world.free_play = -1.
	var plants := ["sunflower", "rose", "strawberry", "daisy", "lavender", "poppy", "pumpkin", "bean"]
	for k in plants.size():
		WorldState.set_fact("garden.plot%d.kind" % k, plants[k])
		WorldState.set_fact("garden.plot%d.waters" % k, 3)
	world.get_node("SeedGarden").sync()
	await _settle(38)
	if "--fallback" in args:
		world._budget.level = 2
		world._apply_budget()
	print("STUDY ", get_viewport().get_visible_rect().size, " scale ", get_viewport().scaling_3d_scale, " sun shadows ", world.sun.shadow_enabled)
	for view: Array in VIEWS:
		if view[0] == "snow":
			Days.start_day(110)
			world.free_play = -1.
		await _view(view)
	get_tree().quit()


func _settle(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame


func _view(view: Array) -> void:
	var id: String = view[0]
	world.player.teleport(world.anchor(view[1]).global_position + view[2], 0.)
	world.rig.snap()
	await _settle(28)
	world.set_night(view[4])
	world.set_evening(view[3])
	world._refresh_light(false)
	world.rig.snap()
	await _settle(4)
	RenderingServer.render_loop_enabled = true
	for i in (4 if samples else 2):
		await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	var shadow := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var image := get_viewport().get_texture().get_image()
	if image.save_png(folder.path_join(id + ".png")) != OK:
		get_tree().quit(1)
		return
	var timings: Array[float] = []
	if samples > 0:
		# Leave the screenshot readback and its PNG encode out of the measurement.
		await RenderingServer.frame_post_draw
		for i in samples:
			var start := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			timings.append((Time.get_ticks_usec() - start) / 1000.)
	print("LIGHT ", JSON.stringify({"view": id, "mood": world.mood, "draws": draws, "shadows": shadow, "primitives": tris, "frame_ms": timings}))
