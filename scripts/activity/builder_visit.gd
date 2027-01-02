extends Node2D
## One short, silent event over a finished puzzle. The board underneath
## stays cached and this node never participates in picking or dragging.
const Art := preload("res://scripts/activity/builder_art.gd")
const CROSS_TIME := 1.88
const START := Vector2(211, 206)
const END := Vector2(771, 206)

var subject: String
var progress := -1.0
var split_wall := false


func celebrate(reduced: bool) -> void:
	# A press raises a piece among its siblings. Reclaim the front only
	# after the final release, before showing any of the visitors.
	move_to_front()
	if reduced:
		_advance(1.0)
		return
	var motion := create_tween()
	motion.tween_interval(.14) # let the last piece land
	motion.tween_method(_advance, 0., 1., CROSS_TIME if subject == "road_footbridge" else .92)


func _advance(amount: float) -> void:
	# Only repaint on a new pose, even on fast displays.
	var next := snappedf(amount, .025)
	if progress != next:
		progress = next
		queue_redraw()


func _draw() -> void:
	if subject == "road_footbridge":
		_cross()
		return
	if progress <= 0.:
		return
	var t := smoothstep(0., 1., progress)
	match subject:
		"workshop_birdhouse", "abbey_bee_house":
			if split_wall:
				Art.entrance(self, Vector2(500, 230), subject)
			var bees := subject == "abbey_bee_house"
			var p := Vector2(807, 76).lerp(Vector2(572, 211), t)
			p.y -= sin(t * PI) * 62.
			var width := 76. if bees else 142.
			Art.icon(self, "golden_bee" if bees else "nest_flight", p.x, p.y, width, width)
		"patch_roof":
			Art.icon(self, "chick_friend", 642 - 67 * t, 322 - absf(sin(t * TAU)) * 11, 60, 63)
			Art.icon(self, "chick_friend", 349 + 74 * t, 322 - absf(sin(t * PI)) * 16, 60, 63)
		"arrange_tables":
			for y in [120, 240]:
				Art.icon(self, "wild_vase", 500, y - 12, 62 * t, 72 * t)
				for x in [439, 561]:
					draw_circle(Vector2(x, y), 21. * t, Art.CREAM, true, -1., true)
					draw_circle(Vector2(x, y), 16. * t, Art.TEAL, false, 2., true)
		"abbey_floor":
			Art.icon(self, "ginger_nap", 661, 296 - 37 * t, 148 * t, 104 * t)
		"winter_window", "workshop_window":
			Art.icon(self, "nest_flight", 870 - 248 * t, 79 - sin(PI * t) * 22, 102, 102)
			_shine(Vector2(423, 99), t)
			_shine(Vector2(545, 207), t)
		"city_lantern_panes":
			for i in 5:
				draw_circle(Vector2(500, 161), t * (57 + i * 24), Color(1., .8, .22, .09), true, -1., true)
			_shine(Vector2(500, 153), t)


func _shine(at: Vector2, t: float) -> void:
	var length := (23 + sin(t * PI) * 13) * t
	if length < 3.:
		return
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(TAU * i / 8.) * length * (.22 if i % 2 else 1.))
	draw_colored_polygon(points, Color("fffde3"))


func _cross() -> void:
	var t := clampf(progress, 0., 1.)
	var at := START.lerp(END, smoothstep(0., 1., t))
	# Follow the path onto the little arch and down to the far bank.
	at.y += 66. * smoothstep(132., 246., absf(at.x - 500.))
	var phase := t * 8.
	var gait := absf(sin(phase * PI))
	var pose := "hedge_wait"
	if t >= .99:
		pose = "hedge_smile"
	elif fmod(phase, 1.) > .42:
		pose = "hedge_step"
	draw_colored_polygon(BoardArt._ellipse(at, Vector2(48, 10)), Color(.16, .08, .02, .23))
	Art.icon(self, pose, at.x, at.y - 57 - gait * 7, 118, 122)
	if t >= .99:
		_shine(at + Vector2(58, -122), .63)
