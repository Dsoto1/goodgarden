extends VillageStory
## Somebody in the treehouse.
##
## Pip, Tom and Rosie have their games on the square. But the girl in the red
## cap who comes to market with the grown-ups has found out about the ladder
## by the oak, and on some fine days, once Mr. Amos has finished, she climbs it
## with her spyglass. From up there she waves to whoever comes by. She climbs
## down again to go on with her errands: she is only ever in one place.

const Art := preload("res://scripts/world/soul/story_art.gd")
const Habits := preload("res://scripts/world/soul/habits.gd")
const Treehouse := preload("res://scripts/world/soul/amos_treehouse.gd")

const SCOUT := 4 # her place among the market's visitors
const RUNG := 0.29
const LAST_CLIMB := 95.0 # seconds into the evening: later she is on her way home

var _going := false
var _packed := false
var _oak := Vector3.ZERO # in the village's own space


func _init() -> void:
	who = "shopper_%d" % SCOUT
	friend = ""
	small = true
	_oak = Treehouse.FROM_VILLAGE


func stage(day: int) -> int:
	return 1 if out_today(day) else 0


## Two or three fine days in a week, never a feast.
func out_today(day: int) -> bool:
	return day >= 71 and day % 5 in [0, 2] and not Days.raining(day) and Days.weekday(day) != "sunday" \
		and day not in preload("res://scripts/world/parade_company.gd").FEASTS


func habits() -> Array[String]:
	return ["climb_up", "spyglass", "elbows", "climb_down"]


func weave(round: Round, day: int) -> void:
	if not out_today(day):
		return
	var foot := _oak + Vector3(Treehouse.LADDER_X, 0, Treehouse.Z1 + 0.86)
	var head := _oak + Vector3(Treehouse.LADDER_X, Treehouse.DECK, Treehouse.Z1 - 0.3)
	var rail := _oak + Vector3(-0.62, Treehouse.DECK, Treehouse.Z1 - 0.32)
	for leg: Array in [
		[Vector3(9.4, 0, -5.8), 0.05, 0.0, ""], [Vector3(11.9, 0, -6.9), 0.05, 0.0, ""], [Vector3(13.45, 0, -7.0), 0.05, 0.0, ""],
		[Vector3(15.2, 0, -4.6), 0.05, 0.0, ""], [foot, 4.2, 0.0, "climb_up"], [head, 0.05, PI, ""],
		[rail, 11.0, PI, "spyglass"], [rail, 9.0, PI, "elbows"], [rail, 8.0, PI, "spyglass"],
		[head, 4.2, 0.0, "climb_down"], [foot, 0.05, 0.0, ""],
		[Vector3(15.2, 0, -4.6), 0.05, 0.0, ""], [Vector3(13.45, 0, -7.0), 0.05, 0.0, ""], [Vector3(11.9, 0, -6.9), 0.05, 0.0, ""], [Vector3(9.4, 0, -5.8), 0.05, 0.0, ""],
	]:
		var stop := stop_at(leg[0].x, leg[0].z, leg[1], leg[2], leg[3], 2, 1)
		stop.at.y = leg[0].y
		round.route.append(stop)
		stop.free = _set_out if leg[0] == Vector3(9.4, 0, -5.8) and not _packed else _on_the_way
		_packed = true
	_packed = false


## The whole trip or none of it: decided at the first step, so nobody is left
## up there when the evening comes.
func _set_out() -> bool:
	var town := world.get_node_or_null("VillageEvening")
	_going = town == null or town.clock() < LAST_CLIMB
	return _going


func _on_the_way() -> bool:
	return _going


func quiet_station(round: Round, day: int) -> int:
	if out_today(day):
		for i in round.route.size():
			if round.route[i].work == "elbows":
				return i
	return 0


func perform(round: Round, habit: String, duration: float, amount: float) -> void:
	var model := round.model
	var t := round.elapsed
	match habit:
		"climb_up", "climb_down":
			var here: Vector3 = round.route[round.station].at
			var other: Vector3 = round.route[posmod(round.station + 1, round.route.size())].at
			var up := clampf(t / duration, 0.0, 1.0)
			var low := here if habit == "climb_up" else other
			var high := other if habit == "climb_up" else here
			var k := up if habit == "climb_up" else 1.0 - up
			# Up along the rungs, then a step in over the top.
			var foot := low + Vector3(0, 0, -0.18)
			var top := Vector3(high.x, high.y, high.z + 0.42)
			var at := low.lerp(foot, clampf(k / 0.08, 0.0, 1.0))
			at = at.lerp(top, clampf((k - 0.08) / 0.8, 0.0, 1.0))
			at = at.lerp(high, smoothstep(0.88, 1.0, k))
			round.actor.global_position = at
			var climbing := smoothstep(0.02, 0.1, k) * (1.0 - smoothstep(0.86, 0.96, k))
			var step := (at.y - low.y) / RUNG * PI
			for s: float in [-1.0, 1.0]:
				var reach := 0.5 + 0.5 * sin(step + (0.0 if s < 0 else PI))
				Habits.Poses.reach(model, s > 0, Vector3(s * 0.13, 0.7 + 0.28 * reach, -0.24), climbing)
				var leg := Habits.B.R_THIGH if s > 0 else Habits.B.L_THIGH
				model._pose(leg, Vector3(1.05 * (1.0 - reach) * climbing, 0, 0))
				model._pose(leg + 1, Vector3(-1.25 * (1.0 - reach) * climbing, 0, 0))
		"spyglass":
			var glass := tool(round, "spyglass", _make_spyglass)
			var up := smoothstep(0.4, 1.3, t) * (1.0 - smoothstep(duration - 1.3, duration - 0.5, t))
			var sweep := 0.5 * sin(t * 0.55)
			var eye := Vector3(0.03, model.eye_height() - 0.01, -0.16)
			var way := Vector3(sin(sweep) * -1.0, -0.06, -cos(sweep))
			for s: float in [-1.0, 1.0]:
				var hand := eye + way * (0.16 if s > 0 else 0.3) + Vector3(0, -0.05, 0)
				Habits.Poses.reach(model, s > 0, Vector3(s * 0.1, 0.56, -0.2).lerp(hand, up), amount)
			glass.position = Vector3(0.03, 0.58, -0.24).lerp(eye + way * 0.05, up)
			glass.basis = Basis.looking_at(way) * Basis(Vector3.RIGHT, -0.7 * (1.0 - up))
			glass.visible = amount > 0.3
			model._pose(Habits.B.HEAD, Vector3(0, sweep * 0.8 * up, 0))
			model.set_expression("wonder" if up > 0.5 else "smile")
		"elbows":
			# Leaning on the rail with both arms, swinging one foot.
			Habits.Poses.lean(model, 0.2 * amount)
			for s: float in [-1.0, 1.0]:
				Habits.Poses.reach(model, s > 0, Vector3(s * 0.08, 0.66, -0.23), amount)
			model._pose(Habits.B.R_THIGH, Vector3(-0.22 * maxf(0.0, sin(t * 2.1)) * amount, 0, 0))
			model._pose(Habits.B.HEAD, Vector3(-0.12 * amount, 0.22 * sin(t * 0.6) * amount, 0.06))
			model.set_expression("gentle")


func gaze(_at: Round, habit: String) -> Variant:
	return Vector3(0, 1.3, -1.0) if habit.begins_with("climb") else null


func _make_spyglass(holder: Node3D) -> void:
	var art := Art.new()
	art.stick(Vector3(0, 0, 0.02), Vector3(0, 0, -0.14), 0.026, Art.DEEP_RED, 1.0, 0.0, 9)
	art.stick(Vector3(0, 0, -0.13), Vector3(0, 0, -0.29), 0.034, Art.TIMBER_OLD, 1.0, 0.0, 9)
	for z: float in [0.02, -0.135, -0.285]:
		art.stick(Vector3(0, 0, z + 0.01), Vector3(0, 0, z - 0.012), 0.03 if z > 0 else 0.038, Art.GOLD, 1.0, 0.0, 9)
	art.finish(holder, "Spyglass")
