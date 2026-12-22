extends Node
## Measures rendering cost at fixed viewpoints for each scenery tier, to keep
## the world within a modest tablet's budget.
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x800 res://tools/perf_probe.tscn
## Reports draw calls, visible objects and triangles per view (independent of
## the machine), plus frame time on this machine (only comparable between tiers).
## --pets brings every pen animal home, mends the pen sign and has the puppy
## walk along, for the "home, full pen" and "garden with follower" budgets
## (--walk=<kind> picks another walker, --walk= none). --views=a,b measures
## only those views. --day=<n> starts on that day (closed roads and far places
## aren't drawn before they open, so day 1 is lighter than day 71).
## --merry measures with Christmas Mode on.

const VIEWS := [
	["home", "home_spawn", Vector3(3.2, 0, -0.2)],
	["pen", "home_door", Vector3(-10.0, 0, -5.3)],
	["garden", "garden_miriam", Vector3(-2.2, 0, 0.2)],
	["village", "village_plaza", Vector3.ZERO],
	["river", "riverbank", Vector3.ZERO],
	["overlook", "village_overlook", Vector3.ZERO],
]
const FRAMES := 30

var main: Main


func _ready() -> void:
	Settings.persist = false
	SaveService.path = "user://perf_probe/save.json"
	SaveService.delete_save()
	print("tier    view       draws  shadow  objects  triangles    ms/frame")
	var tiers := ["high", "medium", "low"]
	var pets := false
	var walker := "puppy"
	var only: PackedStringArray = []
	var day := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--day="):
			day = maxi(1, int(arg.substr(6)))
		if arg.begins_with("--tiers="):
			tiers = arg.substr(8).split(",")
		pets = pets or arg == "--pets"
		if arg == "--merry":
			Settings.set_value("christmas_mode", true)
		if arg.begins_with("--walk="):
			walker = arg.substr(7)
		if arg.begins_with("--views="):
			only = arg.substr(8).split(",")
	for tier: String in tiers:
		Settings.set_value("scenery_quality", tier)
		main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		await _frames(5)
		main.start_new_game()
		if day > 1:
			Days.start_day(day)
		await _frames(20)
		if pets:
			for kind: String in Pets.PEN_KINDS:
				Pets.invite(kind)
				Pets.mark_met(kind)
			WorldState.set_fact("pens.pets.sign", Days.current_day)
			WorldState.set_fact("pens.pets.sign_color", "cloth_blue")
			Pets.set_walking(walker)
			await _frames(5)
		for view: Array in VIEWS:
			if main.world.anchor(view[1]) == null or not only.is_empty() and not view[0] in only:
				continue
			var a := main.world.anchor(view[1])
			main.world.player.teleport(a.global_position + view[2], a.global_rotation.y)
			main.world.rig.snap()
			await _frames(20)
			var start := Time.get_ticks_usec()
			await _frames(FRAMES)
			var ms := (Time.get_ticks_usec() - start) / 1000.0 / FRAMES
			var vp := get_viewport().get_viewport_rid()
			var shadow := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var info := func(kind: int) -> int:
				return RenderingServer.get_rendering_info(kind)
			print("%-7s %-9s %6d %7d %8d %10d %11.1f" % [tier, view[0],
				info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), shadow,
				info.call(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ms])
		main.queue_free()
		await _frames(5)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
