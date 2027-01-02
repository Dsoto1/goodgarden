extends Node2D
## A carved case on the worktable. The dial, roof and printed invitation
## are drawn once by the board. Only the little shutters and bird move here.
const Art := preload("res://scripts/activity/builder_art.gd")
const Paper := preload("res://scripts/activity/literacy_art.gd")
const INK := Color("552c1d")
const GOLD := Color("ffcf70")
const Dials := preload("res://scripts/activity/dials.gd")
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


static func casework(ci: CanvasItem, middle: Vector2) -> void:
	Dials.print_at(ci, Rect2(0, 0, 508, 560), middle - Vector2(254, 313))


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
		Dials.print_at(self, Rect2(616 + side * 36, 255, 48, 80), Vector2(x - 24, -78))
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
