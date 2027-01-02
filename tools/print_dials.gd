extends Node
## Offline printing plate for the clock and map. Run tools/print_dials.tscn
## with Godot 4.3 and a graphics driver. No render target in the game.
const Art := preload("res://scripts/activity/builder_art.gd")
const Paper := preload("res://scripts/activity/literacy_art.gd")
const Chart := preload("res://scripts/activity/map_art.gd")
const INK := Color("552c1d")
const GOLD := Color("ffcf70")
const CHERRY := Color("ad3829")
const PINE := Color("145953")
const DIAL := Vector2(640, 128)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The dials need a rendering driver.")
		get_tree().quit(1)
		return
	var sheet := SubViewport.new()
	sheet.size = Vector2i(960, 700)
	sheet.transparent_bg = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var ink := Node2D.new()
	ink.scale = Vector2.ONE * 1.25
	ink.draw.connect(_print.bind(ink))
	sheet.add_child(ink)
	await RenderingServer.frame_post_draw
	var image := sheet.get_texture().get_image()
	var error := image.save_webp("res://assets/storybook/dials.webp", false)
	get_tree().quit(error)


func _print(ci: CanvasItem) -> void:
	casework(ci, Vector2(254, 313), 214.)
	compass(ci)
	# Left and right doors, plus the board behind a direction arrow.
	for side: int in [-1, 1]:
		var x := 640 + side * 36
		Paper.panel(ci, Rect2(x - 21, 259, 42, 72), 8, PINE, INK, 3)
		Paper.panel(ci, Rect2(x - 16, 264, 32, 61), 6, Color("26776a"), Color("7dbf95"), 2)
		Art.stud(ci, Vector2(x - 11 * side, 300), 6)
	Paper.bevel(ci, Rect2(536, 349, 208, 198), Chart.GOLD, 5., 16.)


static func casework(ci: CanvasItem, middle: Vector2, face: float) -> void:
	# The crest and two eaves sit behind the dial. Keep the entire ring
	# of numbers and minute marks clear, even with both shutters open.
	ci.draw_set_transform(middle)
	var gable := PackedVector2Array([Vector2(-217, -194), Vector2(0, -298),
			Vector2(217, -194), Vector2(217, 24), Vector2(-217, 24)])
	BoardArt._fill(ci, gable, Color("a3592f"), 5)
	for i in range(-4, 5):
		var x := 45 * i
		var top := -285.0 + absf(x) * .48
		ci.draw_line(Vector2(x, top), Vector2(x, -50), Color("723e21"), 3, true)
		ci.draw_line(Vector2(x + 3, top), Vector2(x + 3, -50), Color("dc8d52"), 2, true)
	var roof := PackedVector2Array([Vector2(-236, -185), Vector2(0, -295), Vector2(236, -185)])
	ci.draw_polyline(roof, INK, 33, true)
	ci.draw_polyline(roof, CHERRY, 25, true)
	ci.draw_polyline(Transform2D(0, Vector2(0, -7)) * roof, Color("f9995a"), 4, true)
	ci.draw_polyline(Transform2D(0, Vector2(0, 9)) * roof, Color("791c1a"), 5, true)
	for side: int in [-1, 1]:
		Art.stud(ci, Vector2(side * 222, -191), 8)
		Art.icon(ci, "bluebells", side * 163, -155, 105, 113)
	ci.draw_circle(Vector2(0, 4), face + 28, Color("421c0e58"), true, -1, true)
	ci.draw_circle(Vector2.ZERO, face + 28, INK, true, -1, true)
	ci.draw_circle(Vector2.ZERO, face + 24, GOLD, true, -1, true)
	ci.draw_circle(Vector2.ZERO, face + 21, PINE, true, -1, true)
	ci.draw_circle(Vector2.ZERO, face + 6, GOLD, true, -1, true)
	ci.draw_circle(Vector2.ZERO, face + 3, INK, true, -1, true)
	ci.draw_circle(Vector2.ZERO, face, Paper.PAPER, true, -1, true)
	ci.draw_arc(Vector2.ZERO, face - 74, 0, TAU, 96, Color("ead5a0"), 2, true)
	for hour in range(1, 12):
		Art.stud(ci, Vector2.UP.rotated(hour * TAU / 12) * (face + 13), 6)
	ci.draw_set_transform(Vector2.ZERO)


static func compass(ci: CanvasItem) -> void:
	# A brass bezel with a two-tone enamel needle. Never give away the
	# requested direction on a reading map, even when the voice is on.
	ci.draw_circle(DIAL + Vector2(3, 6), 113, Color("401e1966"), true, -1., true)
	ci.draw_circle(DIAL, 112, Chart.OAK, true, -1., true)
	ci.draw_circle(DIAL, 109, Chart.GOLD, true, -1., true)
	ci.draw_circle(DIAL, 103, Chart.LIGHT, true, -1., true)
	ci.draw_circle(DIAL, 101, Chart.TEAL, true, -1., true)
	for offset in 4:
		var point := DIAL + Vector2.UP.rotated((offset + .5) * PI * .5) * 82.
		ci.draw_circle(point, 4., Chart.GOLD, true, -1., true)
	ci.draw_circle(DIAL, 61, Chart.GOLD, true, -1., true)
	ci.draw_circle(DIAL, 58, Chart.LIGHT, true, -1., true)
	Icon.dashes(ci, DIAL, 54, 32, .13, [Chart.OAK], 5)
	for i in 8:
		var d := Vector2.UP.rotated(i * TAU / 8.)
		var w := d.orthogonal() * (11 if i % 2 == 0 else 6)
		var tip := DIAL + d * (54 if i % 2 == 0 else 38)
		var tint := Color("cd3d2c") if i == 0 else (Chart.TEAL if i % 2 == 0 else Chart.GOLD)
		for sign_x: int in [-1, 1]:
			ci.draw_colored_polygon(PackedVector2Array([DIAL, DIAL + w * sign_x, tip]), tint if sign_x > 0 else tint.lightened(.3))
		if i % 2 == 0:
			var mark := DIAL + d * 81 - Vector2(18, -10)
			ci.draw_string(UiStyle.font(), mark, "NESW"[i / 2], HORIZONTAL_ALIGNMENT_CENTER, 36, 30, Chart.LIGHT)
	ci.draw_circle(DIAL, 10, Chart.OAK, true, -1., true)
	ci.draw_circle(DIAL, 7, Chart.GOLD, true, -1., true)
	ci.draw_circle(DIAL - Vector2(2, 2), 3, Chart.LIGHT, true, -1., true)
