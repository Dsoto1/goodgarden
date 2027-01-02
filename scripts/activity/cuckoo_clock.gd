extends Node2D
## A carved case on the worktable. The dial, roof and printed invitation
## are drawn once by the board. Only the little shutters and bird move here.
const Art := preload("res://scripts/activity/builder_art.gd")
const Paper := preload("res://scripts/activity/literacy_art.gd")
const INK := Color("552c1d")
const GOLD := Color("ffcf70")
const CHERRY := Color("ad3829")
const PINE := Color("145953")
const PERCH := Vector2(0, -223)
const STAMPS := {
	"abbey_day": "bells", "book_journey": "book", "cart_route": "road",
	"coast_set_sail": "boat", "farm_jam_sugar": "jam", "feast_milk": "milk_churn",
	"harvest_jugs": "blue_pitcher", "lake_regatta": "boat", "lantern_night": "lantern_glow",
	"road_map": "map", "sea_water_casks": "anchor", "welcome_travellers": "road",
	"winter_porridge": "porridge",
}

var progress := 0.0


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


static func invitation(ci: CanvasItem, page: Rect2, activity: String, compact: bool) -> void:
	Paper.bevel(ci, page, PINE, 7, 24, 5)
	Paper.panel(ci, page.grow(-10), 17, Paper.PAPER, Color("d3a04e"), 2)
	var stamp: String = STAMPS.get(activity, "bluebells")
	if compact and activity == "abbey_day":
		stamp = "garden_gloves"
	var mid := page.get_center().x
	var y := page.position.y + (43. if compact else 84.)
	var radius := 31. if compact else 61.
	for side: int in [-1, 1]:
		ci.draw_line(Vector2(mid + side * (radius + 19), y), Vector2(mid + side * 155, y), Color("bd8840"), 2, true)
		Art.stud(ci, Vector2(mid + side * 155, y), 5)
	Paper.stamp(ci, stamp, Rect2(mid - radius, y - radius, radius * 2, radius * 2))


func greet(still: bool) -> void:
	if still:
		_pose(1.0)
	else:
		create_tween().tween_method(_pose, 0., 1., .94)


func _pose(amount: float) -> void:
	var next := snappedf(amount, .04)
	if progress != next:
		progress = next
		queue_redraw()


func _draw() -> void:
	draw_set_transform(PERCH)
	Paper.panel(self, Rect2(-46, -79, 92, 79), 18, INK, GOLD, 4)
	# The two shutters part before the bird hops onto its perch.
	var spread := smoothstep(0., .4, progress)
	for side: int in [-1, 1]:
		var x := side * (21 + 43 * spread)
		Paper.panel(self, Rect2(x - 21, -74, 42, 72), 8, PINE, INK, 3)
		Paper.panel(self, Rect2(x - 16, -69, 32, 61), 6, Color("26776a"), Color("7dbf95"), 2)
		Art.stud(self, Vector2(x - 11 * side, -33), 6)
	Paper.panel(self, Rect2(-58, -8, 116, 12), 5, GOLD, INK, 3)
	if progress > .27:
		var up := smoothstep(.27, .75, progress)
		var size := 86 * up
		Art.icon(self, "nest_bluebird", 0, -3 - size * .50 - sin(PI * up) * 14, size, size)
		if up >= 1.:
			for i in 3:
				var angle := -.49 + .47 * i
				var start := Vector2(38, -63) + Vector2.from_angle(angle) * 8
				draw_line(start, start + Vector2.from_angle(angle) * 15, Color("fff6b4"), 4, true)
