extends Node
## Renders the review pictures of the Garden of the Resurrection from the real
## game, and measures what it costs. Not part of the game.
##   xvfb-run godot --path . --rendering-driver opengl3 res://tools/resurrection_shots.tscn -- --out=/abs/dir
## --only=03,04    some of the pictures     --stone    frames of the rolling stone
## --walk          the paths both ways through the child's own camera, buttons showing, and
##                 whether a finger finds everything; the planting plan from above as well
## --measure       draws, memory and frame times instead of pictures
## --quality=low   another picture quality

const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")

var out_dir := "user://resurrection"
var only: PackedStringArray = []
var main: Main
var world: World
var gate: Gate
var _tried := 0


func _arg(name: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.substr(name.length() + 3)
	return ""


func _ready() -> void:
	if not _arg("out").is_empty():
		out_dir = _arg("out")
	only = _arg("only").split(",", false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Settings.persist = false
	Settings.set_value("bedtime_prayer", false)
	if not _arg("quality").is_empty():
		Settings.set_value("scenery_quality", _arg("quality"))
	# Only the pictures are drawn, not the waiting between them.
	get_viewport().disable_3d = not "--measure" in OS.get_cmdline_user_args()
	SaveService.path = "user://resurrection_shots/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	while main.world == null or main.world.weather == null:
		await get_tree().process_frame
	world = main.world
	await _wait(5)
	print("game ready after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	var args := OS.get_cmdline_user_args()
	if "--measure" in args:
		await _measure()
	elif "--walk" in args:
		await _walk()
	elif "--stone" in args:
		await _rolling()
	else:
		await _pictures()
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _place(at: Vector3, facing: float) -> void:
	world.player.teleport(at, facing)
	world.settle()
	world.rig.arrive()
	world.player.model.show()


func _shot(called: String, frame := "") -> void:
	if not only.is_empty() and not only.has(called.get_slice("_", 0)):
		return
	if not frame.is_empty():
		gate.garden.frame(frame)
	world.rig.snap()
	await _wait(3)
	world.rig.snap()
	get_viewport().disable_3d = false
	await _wait(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(called + ".png"))
	get_viewport().disable_3d = true
	print("%s after %.1f s" % [called, Time.get_ticks_msec() / 1000.0])
	if not frame.is_empty():
		gate.garden.release_frame()


func _stand(at: Vector3, facing_deg: float) -> void:
	at.y = Garden.Land.floor_at(at.x, at.z)
	_place(Gate.PLACE + at, deg_to_rad(facing_deg))


func _pictures() -> void:
	gate = Gate.new()
	gate.build(world)
	_place(Vector3(-33.0, 0, -28.6), 0.9)
	await _wait(40) # the garden is shaped meanwhile
	await get_tree().create_timer(5.0).timeout # and the good morning has been said
	await _shot("00_opening")
	gate.enter()
	var g := gate.garden
	_stand(Vector3(18.6, 0, 4.8), 90)
	await _shot("01_approach")
	_stand(Vector3(10.6, 0, 4.7), 60)
	await _shot("01b_bend")
	_stand(Vector3(1.2, 0, 0.9), 10)
	await _shot("02_garden_daylight", "whole_garden")
	await _shot("02b_play_camera")
	g.show_state("saturday_waiting")
	_stand(Vector3(-0.8, 0, -5.6), -8)
	await _shot("03_stone_closed", "tomb")
	g.show_state("resurrection_morning")
	g.stone.seek(0.56)
	_stand(Vector3(-1.5, 0, -5.3), -20)
	await _shot("04_stone_half", "tomb")
	g.rest_stone(true)
	_stand(Vector3(-1.5, 0, -5.9), -25)
	await _shot("05_stone_open", "tomb")
	await _shot("05b_stone_close", "stone_close")
	_stand(Vector3(0.7, 0, -11.2), 15)
	await _shot("06_chamber")
	g.show_state("quiet_friday")
	_stand(Vector3(1.0, 0, -1.2), 5)
	await _shot("10_quiet_friday")
	g.show_state("saturday_waiting")
	await _shot("11_saturday_waiting")
	g.show_state("before_dawn")
	await _shot("07_before_dawn")
	g.show_state("resurrection_morning")
	g.rest_stone(true)
	await _shot("08_resurrection_morning")
	g.show_state("open_garden")
	_stand(Vector3(-5.6, 0, 2.6), 0)
	await _wait(3)
	g.seat.action.call()
	await _wait(50)
	await _shot("09_from_the_seat")
	gate.leave()


## Every path, there and back, at the child's own height and with the buttons on.
const STOPS := [
	[19.0, 4.8, 13.0, 4.8], [12.5, 4.8, 7.0, 4.1], [7.0, 4.1, 3.2, 1.3], [3.2, 1.3, 0.6, -4.0], [0.4, -4.4, 0.0, -8.0], # up to the tomb
	[0.2, -5.6, 1.2, -1.8], [1.2, -1.8, 4.4, 2.4], [4.4, 2.4, 10.0, 4.8], [10.6, 4.9, 17.0, 4.7], # and back
	[3.2, 2.7, -3.4, 4.6], [-3.4, 4.6, -6.2, 4.4], [-7.4, 3.6, -9.0, 1.0], [-9.0, 0.8, -5.6, -3.1], [-5.2, -3.4, -1.0, -5.8], # the quiet way round
	[-1.4, -5.6, -6.0, -3.0], [-8.2, -1.4, -8.8, 2.4], [-6.6, 4.4, 0.0, 3.6],
]


func _walk() -> void:
	gate = Gate.new()
	gate.build(world)
	gate.enter()
	gate.garden.show_state("open_garden")
	gate.garden.rest_stone(true)
	if only.is_empty() or only.has("plan"):
		await _plan()
	for i in STOPS.size():
		var a := Vector3(STOPS[i][0], 0, STOPS[i][1])
		var b := Vector3(STOPS[i][2], 0, STOPS[i][3])
		_stand(a, rad_to_deg(atan2(a.x - b.x, a.z - b.z)))
		await _shot("w%02d" % i)
		await _finger(i)


## Does a tap in the middle of each thing near the child find that thing?
func _finger(stop: int) -> void:
	var cam := world.rig.camera
	var screen := get_viewport().get_visible_rect().grow(-25)
	for item: Interactable in gate.garden.find_children("*", "Interactable", true, false):
		var seen := item.patches(cam)
		if not item.is_available() or seen.is_empty() or cam.is_position_behind(item.middle()):
			continue
		var away := item.global_position.distance_to(world.player.global_position)
		var pos := seen[0].get_center()
		if away < 0.75 or away > 4.8 or not screen.has_point(pos):
			continue
		_tried += 1
		var hit := world.player._thing_at(pos)
		if hit != item:
			print("finger: stop %d, %s, found %s" % [stop, item.prompt, hit.prompt if hit else "the ground"])
	if stop == STOPS.size() - 1:
		print("finger: %d targets tried" % _tried)


## Straight down, without the crowns: what grows where.
func _plan() -> void:
	var over := Camera3D.new()
	over.projection = Camera3D.PROJECTION_ORTHOGONAL
	over.size = 25.0
	over.far = 60.0
	world.add_child(over)
	over.global_position = Gate.PLACE + Vector3(4.0, 40, 1.5)
	over.rotation.x = -PI / 2
	over.make_current()
	var crowns := gate.garden.find_children("Olive*", "", true, false)
	for crown: Node3D in crowns:
		crown.hide()
	main.hud.hide()
	get_viewport().disable_3d = false
	await _wait(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("plan.png"))
	get_viewport().disable_3d = true
	main.hud.show()
	for crown: Node3D in crowns:
		crown.show()
	over.queue_free()
	world.rig.camera.make_current()


## The whole movement as it is played. Start Godot with --fixed-fps 10, so that
## every picture is a tenth of a second of it, however long it takes to draw.
func _rolling() -> void:
	gate = Gate.new()
	gate.build(world)
	gate.enter()
	var g := gate.garden
	g.show_state("resurrection_morning")
	_stand(Vector3(-1.7, 0, -5.2), -20)
	g.frame("tomb")
	await _wait(3)
	world.rig.snap()
	main.hud.hide()
	get_viewport().disable_3d = false
	await _wait(3)
	g.roll_stone_away()
	var i := 0
	while i < 130 and (g.stone.is_moving() or i % 10 != 0 or i < 100):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("stone_%03d.png" % i))
		i += 1
		await get_tree().process_frame


func _numbers(what: String, frames := 8) -> void:
	await _wait(6)
	var began := Time.get_ticks_usec()
	await _wait(frames)
	var ms := (Time.get_ticks_usec() - began) / 1000.0 / frames
	var info := func(k: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(k)
	print("%-34s %4d draws  %7d faces  %6.1f ms/frame  static %.1f MB  buffers %.1f MB  textures %.1f MB  nodes %d" % [
		what, info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ms,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, info.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0,
		info.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


func _measure() -> void:
	print("quality ", Quality.tier(), ", window ", get_window().size)
	_place(Vector3(-22.0, 0, -18.0), 0.0)
	await _numbers("valley, before the chapel")
	_place(Vector3(-31.0, 0, -27.0), 0.6)
	await _numbers("valley, by the lilies, no gate")
	gate = Gate.new()
	gate.build(world)
	await _numbers("the same, gate standing", 30)
	var began := Time.get_ticks_usec()
	gate.enter()
	print("first way in: %.1f ms, of which building %s" % [(Time.get_ticks_usec() - began) / 1000.0, gate.garden.built_in])
	await _numbers("garden, the lane")
	_stand(Vector3(1.2, 0, 0.9), 10)
	await _numbers("garden, the middle")
	_stand(Vector3(0.0, 0, -11.2), 0)
	await _numbers("garden, in the chamber")
	_stand(Vector3(-1.5, 0, -5.6), 0)
	gate.garden.rest_stone(false)
	gate.garden.roll_stone_away(4.0)
	await _numbers("garden, the stone rolling", 8)
	gate.garden.rest_stone(true)
	gate.leave()
	await _numbers("valley again")
	for i in 3:
		gate.enter()
		await _wait(2)
		gate.leave()
		await _wait(2)
	print("later ways in: %.1f ms" % gate.entry_ms)
	await _numbers("valley, after four visits")
