extends RefCounted
## Exercise the same job selectors used by the HUD, guide bird and player,
## including days reached by resting without completing earlier letters.

# The pointer tests need the physics space and destination marker, without
# a walking animation or player model.
class TapPlayer:
	extends Player

	func _ready() -> void:
		set_physics_process(false)
		_dest_marker = MeshInstance3D.new()
		add_child(_dest_marker)


static func run(suite: Node) -> void:
	# Without any previous work, each activity request should point to a
	# possible first step. No invented completions for days the child skipped.
	for day: int in Content.days:
		if day == 0:
			continue
		Days.current_day = day
		var letter := Content.get_invitation(str(Days.definition().get("invitation", "")))
		for job: Dictionary in TodaysWork.jobs(letter):
			if not job.activity.is_empty():
				suite.check(ActivityRunner.can_start(job.activity), "day %d can begin with %s after skipped days" % [day, job.activity])
	var village := Region.new()
	village.region_id = "village"
	suite.add_child(village)
	Days.start_day(50)
	Invitations.open(Invitations.pending_id)
	_check_next(suite, "pack_cart")
	WorldState.set_fact("community.cart_packed", true)
	_check_next(suite, "cart_route")
	Days.start_day(79)
	Invitations.open(Invitations.pending_id)
	_check_next(suite, "paint_tables")
	WorldState.set_fact("project.painted", ["shape_circle"])
	_check_next(suite, "arrange_tables")
	WorldState.set_fact("project.tables", true)
	_check_next(suite, "set_long_table")
	WorldState.set_fact("activity.set_long_table.last_day", 79)
	suite.check(TodaysWork.today()[0].done, "only setting the long table earns the tick")
	village.free()

	# At the coast the rock pools and the repeatable loading job share a
	# position. A read or hidden object above them must not take the tap.
	Days.start_day(148)
	Invitations.open(Invitations.pending_id)
	var coast := Region.new()
	coast.region_id = "coast"
	suite.add_child(coast)
	var pools := GuideBird.find_spot(GuideBird.next_job(), Vector3.ZERO)
	suite.check(pools != null and pools.get_meta(&"activity") == "coast_rock_pools", "bird finds today's rock pools")
	if pools:
		var at := pools.global_position
		Interaction.update_focus(at, Vector3.FORWARD)
		suite.eq(Interaction.focused, pools, "keys and controller select today's job first")
		MeshKit.solid(coast, Vector3(10, 1, 10), at + Vector3.DOWN * 0.5, 0.0, MeshKit.LAYER_GROUND)
		var hidden := Interactable.create(coast, at + Vector3.UP * 2.0, "Old job", func() -> void: pass)
		hidden.enabled = false
		var player := TapPlayer.new()
		player.position = at + Vector3.RIGHT * 4.0
		coast.add_child(player)
		player.camera = Camera3D.new()
		coast.add_child(player.camera)
		player.camera.position = at + Vector3.UP * 8.0
		player.camera.rotation.x = -PI / 2.0
		await suite.get_tree().physics_frame
		await suite.get_tree().physics_frame
		var tap := player.camera.unproject_position(at)
		player._pointer_at(tap, true)
		suite.eq(player._pending_use, pools, "tap through an inactive hit area to the rock pools")
		WorldState.set_fact("season2.coast_rock_pools_day", 148)
		Interaction.update_focus(at, Vector3.FORWARD)
		suite.check(Interaction.focused != null and Interaction.focused.get_meta(&"activity") == "coast_supplies", "free work returns once the letter's job is done")
		WorldState.set_fact("places.coast_supplies_day", 148)
		player.stop()
		player._pointer_at(tap, true)
		suite.check(player.walk_goal() != null and player._pending_use == null, "tap through inactive hit areas to walk")
	# A cabin is a separate indoor floor. Follow the ship's door from
	# outside, the chart once inside and the exit to return to the coast.
	var cabin := RoomRegion.new()
	cabin.region_id = "ship_cabin"
	cabin.position = Vector3(2000, 0, 120)
	suite.add_child(cabin)
	cabin.room(Vector2(10, 7), "coast_ship_door", "Go back ashore")
	var door := RoomRegion.door(coast, Vector3.RIGHT * 3, "Go aboard", "ship_cabin")
	Days.start_day(142)
	Invitations.open(Invitations.pending_id)
	var chart := GuideBird.next_job()
	suite.eq(GuideBird.find_spot(chart, Vector3.ZERO), door, "from the shore the door leads to the chart")
	var inside := GuideBird.find_spot(chart, cabin.position)
	suite.check(inside != null and inside.get_meta(&"activity", "") == "coast_chart", "inside the cabin the chart is in reach")
	var way_out := GuideBird.find_spot({"activity": "coast_catch"}, cabin.position)
	suite.check(way_out != null and way_out.prompt == "Go back ashore", "leaving the cabin starts at the exit")
	cabin.free()
	coast.free()


static func _check_next(suite: Node, expected: String) -> void:
	var job := GuideBird.next_job()
	suite.eq(job.get("activity"), expected, "the next unfinished step is %s" % expected)
	var spot := GuideBird.find_spot(job, Vector3.ZERO)
	suite.check(spot != null and spot.get_meta(&"activity", "") == expected, "%s still has an available spot" % expected)


## Called with a live world. Check the full catalogue without moving the
## player or advancing the day. Each target must be named by an interaction,
## even on days when it is too early to use it.
static func check_guide_coverage(suite: Node) -> void:
	var keys := {}
	for it: Interactable in Interaction._all:
		if it.has_meta(&"activity"):
			keys[it.get_meta(&"activity")] = true
		for key: String in it.guide_jobs:
			keys[key] = true
	var missing := []
	for letter: Dictionary in Content.invitations.values():
		for task: Dictionary in letter.get("tasks", []):
			var key := str(task.get("activity", ""))
			if key.is_empty() and task.has("done_when") and task.done_when.size() == 1:
				key = str(task.done_when[0].get("fact", ""))
			if not key.is_empty() and not keys.has(key):
				missing.append([letter.id, key])
	suite.check(missing.is_empty(), "the bird has a target for every job (missing %s)" % str(missing))
