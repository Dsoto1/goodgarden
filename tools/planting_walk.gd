extends "res://tools/village_walk.gd"
## Compare the same views with a fresh data directory in each build.
## godot --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy \
##   res://tools/planting_walk.tscn -- --out=/tmp/garden [--still] [--balanced]

const STOPS := {
	"piano": Vector2(-17.1, 5), "apples": Vector2(-15.55, 1.4),
	"cottage": Vector2(-6.6, 7.4), "pond": Vector2(-23.2, 10.9),
	"mill": Vector2(-20.9, -3.05), "pen": Vector2(-14.3, -2.1),
	"fold": Vector2(24.2, -20), "gate": Vector2(6.22, 4.74),
	"chapel": Vector2(-20.2, -20.7), "river": Vector2(-6, -7.1),
	"square": Vector2(2.45, -21.2), "garden": Vector2(13, 6),
	"tower": Vector2(6, -40.2),
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("scenery_quality", "medium" if "--balanced" in args else "low")
	Settings.set_value("reduced_motion", "--still" in args)
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://planting_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		push_error("Use an empty data directory for this walk.")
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
	main.hud.hide()
	await _wait(12)
	print("COVER ", world.get_node("GroundCover").instance_count)
	for key: String in STOPS:
		var at: Vector2 = STOPS[key]
		await _stand(at.x, at.y)
		await _shot(key)
		print("COST ", key, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	main.hud.show()
	await _figs()
	main.hud.hide()
	# Revisit the same three trees, starting at the crate by the path.
	WorldState.clear_fact("orchard.planted")
	Days.start_day(10)
	await _stand(-10.6, 5.8)
	await _shot("crate")
	WorldState.set_fact("orchard.planted", 10)
	for state in [[11, "young"], [15, "blossom"], [52, "summer"], [95, "winter"]]:
		Days.start_day(state[0])
		await _wait(12)
		await _stand(-16.5, 3.25)
		await _shot(state[1])
		await _stand(-13.1, 6.5)
		await _shot("path-" + state[1])
	print("PLANTING WALK ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


func _figs() -> void:
	await _stand(-9.2, 4.9)
	var fig := world.get_node("StoryDiscoveries/zacchaeus") as Node3D
	await _use(fig.spot, fig.spot.middle())
	if not tapped:
		return
	await _shot("figs")
	for i in fig.STEMS.size():
		var fruit: Node3D = fig._figs[i]
		await _tap(fruit.global_position)
		if fig._falling == i:
			await _wait(11)
			await _tap(fruit.global_position)
		_check(i in fig._caught, "Pick fig %d from its branch" % (i + 1))
	await _shot("basket")
	fig._leave()
