extends RefCounted
## The eight patterns a child lays on a board and finds again in the world
## (scripts/world/kept_pattern.gd): the same pieces in the same order, there
## at once, still there after a reload, in one garden and not the next.

const Kept := preload("res://scripts/world/kept_pattern.gd")
const Art := preload("res://scripts/world/kept_art.gd")
const Trial := preload("res://scripts/trial_garden.gd")
## Where each one is made to be found.
const PLACES := {
	"book_border": "scriptorium", "city_fair_bunting": "city", "lantern_flags": "village", "mountain_cairn": "mountains",
	"mountain_trail_stones": "mountains", "road_city_flags": "city", "sea_signal_flags": "coast", "wild_spring_flowers": "wilderness",
}


static func run(suite: Node) -> void:
	for level: String in LearningRecord.LEVELS:
		for id: String in PLACES:
			_board(suite, id, level)
	var path := SaveService.path
	SaveService.path = path + ".made"
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames(4)
	main.start_new_game()
	await suite.frames(4)
	var things := {}
	for id: String in PLACES:
		things[id] = main.world.regions[PLACES[id]].get_node_or_null("Kept_" + id)
		suite.check(things[id] != null and not things[id].visible and things[id].mesh == null, "nothing of %s before the child has made it" % id)
	await _played(suite, main, things.mountain_cairn)
	await _done_again(suite, main, things)
	await _all_made(suite, things)
	await _replayed(suite, things)
	await _older_garden(suite, things)
	await _winter(suite, things.wild_spring_flowers)
	_out_of_the_way(suite, main, things)
	await _saved(suite, main, things, path)
	main.quit_to_title()
	await suite.frames(2)
	main.queue_free()
	await suite.frames(3)
	SaveService.delete_save()
	SaveService.path = path


## The row a finished board hands over is the row that was on it, and the job
## writes it down. A garden grown on paper gets the same.
static func _board(suite: Node, id: String, level: String) -> void:
	var def := Content.get_activity(id).at_level(level)
	var step: ActivityStep = suite._make_step("continue_pattern", def.steps[0])
	var got := []
	step.completed.connect(func(r: Dictionary) -> void: got.append(r))
	for i in range(step._given, step.places.size()):
		var want: String = step.kind_at(i)
		suite._drop(step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == want and p.placed_in == null)[0], step.places[i].center())
	var seen: Array = step.places.map(func(p: DropSlot) -> String: return p.contents[0].kind)
	suite.check(got.size() == 1 and got[0].row == seen and seen.size() == int(def.steps[0].length), "%s, %s: the board hands over the %d pieces that lie on it" % [id, level, seen.size()])
	step.free()
	var facts := WorldState.to_save()
	WorldState.set_fact("family.settings.work_level", level)
	Trial.finish(Content.get_activity(id))
	suite.eq(WorldState.get_fact(Kept.FACT + id), seen, "%s, %s: a garden grown on paper has the same row" % [id, level])
	suite.check(WorldState.has_fact(Kept.DAY[id]), "%s still leaves its day" % id)
	WorldState.from_save(facts)


## Played through on the real board, and written to the disk before the
## closing words are over.
static func _played(suite: Node, main: Main, cairn: MeshInstance3D) -> void:
	Days.current_day = 80
	suite.check(ActivityRunner.start("mountain_cairn"), "the cairn can be built")
	var ws := ActivityRunner.workspace
	for i in 6:
		if ws.current_step() == null:
			ws.press_primary()
			await suite.frames(2)
	var step: ActivityStep = ws.current_step()
	for i in range(step._given, step.places.size()):
		var want: String = step.kind_at(i)
		suite._drop(step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == want and p.placed_in == null)[0], step.places[i].center())
	var seen: Array = step.places.map(func(p: DropSlot) -> String: return p.contents[0].kind)
	for i in 120:
		if WorldState.has_fact("made.mountain_cairn"):
			break
		await suite.frames(1)
	suite.check(ActivityRunner.is_running(), "the closing words are still to come")
	suite.eq(SaveService._file_data().get("world", {}).get("made.mountain_cairn"), seen, "the stones are on the disk already")
	await suite.frames(2)
	suite.check(cairn.visible and cairn.mesh.get_surface_count() == 1, "and the cairn stands before the board closes")
	for i in 12:
		if not ActivityRunner.is_running():
			break
		ws.press_primary()
		await suite.frames(3)
	if ActivityRunner.is_running():
		ActivityRunner.set_aside()
	await suite.frames(3)


## The jobs that came with a letter: any day in their own week, then again on a
## free Saturday, once that day, with words that fit. Never done, they pass as
## they always did.
static func _done_again(suite: Node, main: Main, things: Dictionary) -> void:
	var facts := WorldState.to_save()
	var today := Days.current_day
	for spot: Dictionary in Content.get_world("job_spots").spots:
		var id := str(spot.activity)
		if not things.has(id) or id == "mountain_cairn":
			continue
		var def := Content.get_activity(id)
		var region: Region = main.world.regions[PLACES[id]]
		var from := int(spot.from_day)
		var saturday := from + 5 - (from - 1) % 7
		var jobs: Array = region._job_spots[Vector3(spot.at[0], spot.at[1], spot.at[2])]
		var job: Dictionary = jobs.filter(func(j: Dictionary) -> bool: return j.use.get_meta(&"activity") == id)[0]
		var bench: bool = job.prop.get_child_count() > 0
		var at := func(day: int) -> Array:
			Days.current_day = day
			region._sync_job_spots()
			return [ActivityRunner.can_start(id), job.use.enabled, job.prop.visible]
		suite.eq(at.call(from), [true, true, bench], "%s waits on its own day" % id)
		var alone := jobs.size() == 1 # else a newer job at the same bench comes first
		suite.eq([at.call(saturday)[0], at.call(saturday + 1), at.call(saturday + 7)], [true, [false, false, false], [false, false, false]], "%s, not done, passes with its week" % id)
		suite.check(at.call(saturday)[1] or not alone, "%s is there to the end of it" % id)
		Days.current_day = from
		Trial.finish(def)
		suite.eq([at.call(from)[0], at.call(from + 1)[0]], [false, from + 1 == saturday], "%s, done, is done for the week" % id)
		suite.eq(at.call(saturday + 2), [false, false, false], "no bench for %s on a day with a letter" % id)
		suite.check(at.call(saturday + 7)[0] and str(Content.get_day(saturday + 7).get("invitation", "")).is_empty(), "%s can be done again on a free Saturday" % id)
		if alone:
			suite.eq(at.call(saturday + 7), [true, true, bench], "and its bench is out again")
		# A new row takes the place of the old one, with other words.
		var pages := Journal.entries().size()
		suite.check(ActivityRunner.start(id) and ActivityRunner.current.intro == def.again.intro and ActivityRunner.current.outro == def.again.outro and ActivityRunner.current.outro != def.outro, "%s has its own words the second time" % id)
		suite.eq(_laid(ActivityRunner.current), _laid(def.with_other([])), "%s: the board has the other pattern" % id)
		ActivityRunner._commit({def.steps[0].id: {"row": _laid(ActivityRunner.current)}}, ActivityRunner.workspace)
		ActivityRunner.set_aside()
		await suite.frames(3)
		suite.eq(Kept.row(id), _laid(def.with_other([])), "%s: the new row is the one that stays" % id)
		suite.check(Journal.entries().size() > pages and Journal.entries().any(func(e: Dictionary) -> bool: return e.text == def.again.journal_line), "and the journal says so")
		suite.check(not ActivityRunner.can_start(id) and (job.prop.visible == bench or not alone), "%s once is enough for one day, and the bench stays till evening" % id)
		Days.current_day = saturday + 14
		if ActivityRunner.start(id):
			suite.eq(_laid(ActivityRunner.current), _row(id, "younger"), "%s: and the time after, the first one again" % id)
			ActivityRunner.set_aside()
		else:
			suite.check(false, "%s can be done a third time" % id)
		suite.check(def.done_before().at_level("oldest").outro == def.again.outro, "%s: the same words at every level" % id)
	for id: String in things:
		var def := Content.get_activity(id)
		for level: String in LearningRecord.LEVELS:
			var at := def.at_level(level)
			var first := _laid(at)
			var second := _laid(at.with_other(first))
			suite.check(first == _row(id, level) and second != first and second.size() == first.size(), "%s, %s: two patterns of one size" % [id, level])
			suite.eq([_laid(at.with_other(second)), _laid(at.with_other([])), _laid(at.with_other(["flag_red", "nothing"]))], [first, second, first], "%s, %s: always the one that isn't up" % [id, level])
	# Practice from the grown-ups' page keeps the lesson's own board.
	WorldState.set_fact("activity.lantern_flags.completed", 1)
	suite.check(ActivityRunner.practise("lantern_flags", "younger") and _laid(ActivityRunner.current) == _row("lantern_flags", "younger"), "practice shows the first pattern")
	ActivityRunner.set_aside()
	Days.current_day = today
	WorldState.from_save(facts)
	await suite.frames(2)


static func _row(id: String, level: String) -> Array:
	return _laid(Content.get_activity(id).at_level(level))


## The row a board asks for.
static func _laid(def: ActivityDefinition) -> Array:
	var step: Dictionary = def.steps[0]
	return range(int(step.length)).map(func(i: int) -> String: return step.unit[i % step.unit.size()])


static func _all_made(suite: Node, things: Dictionary) -> void:
	var lamps := suite.get_tree().get_nodes_in_group("anchors").size()
	for id: String in things:
		WorldState.set_fact(Kept.FACT + id, _row(id, "younger"))
	await suite.frames(2)
	var paint := []
	for id: String in things:
		var it: MeshInstance3D = things[id]
		suite.check(it.visible and it.mesh.get_surface_count() == 1 and it.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s is there: one draw, no new shadow" % id)
		suite.check(not it.is_processing() and not it.is_physics_processing() and it.find_children("*", "Light3D", true, false).is_empty(), "%s asks nothing of a frame, and brings no lamp" % id)
		var size := it.mesh.get_faces().size() / 3
		suite.check(size > 300 and size < 9000, "%s has %d triangles" % [id, size])
		if it.material_override:
			paint.append(it.material_override)
	suite.check(paint.size() == 7 and paint.count(paint[1]) == 6, "everything out of doors but the flowers shares one material")
	suite.eq(suite.get_tree().get_nodes_in_group("anchors").size(), lamps, "nobody's place has moved")
	# Every colour the child used is really in the cloth, and no other dye.
	for id: String in ["city_fair_bunting", "lantern_flags", "road_city_flags", "sea_signal_flags", "book_border"]:
		var inks: PackedColorArray = things[id].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for kind: String in Art.DYE:
			if kind.get_slice("_", 0) != _row(id, "younger")[0].get_slice("_", 0):
				continue
			var dye: Color = Art.DYE[kind]
			var found := 0
			for ink: Color in inks:
				found += int(absf(ink.h - dye.h) < .006 and absf(ink.s - dye.s) < .06)
			suite.check((found > 40) == (kind in _row(id, "younger")), "%s: %s is %s" % [id, kind, "in it" if kind in _row(id, "younger") else "not in it"])


## The same row again is not worked again; another one is, in the same place.
static func _replayed(suite: Node, things: Dictionary) -> void:
	for id: String in things:
		var it: MeshInstance3D = things[id]
		var times: int = it.times
		var old := it.mesh
		WorldState.set_fact(Kept.FACT + id, _row(id, "younger"))
		WorldState.set_fact("garden.somewhere_else", id)
		it.refresh()
		await suite.frames(1)
		suite.check(it.times == times and it.mesh == old, "%s is left alone while nothing about it changes" % id)
		WorldState.set_fact(Kept.FACT + id, _row(id, "older"))
		WorldState.set_fact(Kept.DAY[id], Days.current_day)
		await suite.frames(2)
		suite.check(it.times == times + 1 and it.mesh != old and it.mesh.surface_get_arrays(0) != old.surface_get_arrays(0), "%s takes on a new pattern, once" % id)
		var twins := it.get_parent().find_children("Kept_" + id + "*", "", false, false).size()
		suite.eq(twins, 1, "and there is still one of it")
	# The order counts, not just the colours.
	var row := _row("city_fair_bunting", "younger")
	var spans: Array = things.city_fair_bunting.get_parent().BUNTING
	var one: PackedColorArray = Art.fair_bunting(row, spans).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	row.reverse()
	suite.check(one != Art.fair_bunting(row, spans).surface_get_arrays(0)[Mesh.ARRAY_COLOR], "the same flags the other way round are another string")
	var tall := Art.cairn_height(["stone_big", "stone_big"])
	suite.check(tall > Art.cairn_height(["stone_big", "stone_small"]), "big stones stand higher than small ones")


## Gardens from before remember the day alone.
static func _older_garden(suite: Node, things: Dictionary) -> void:
	for id: String in things:
		WorldState.clear_fact(Kept.FACT + id)
		WorldState.clear_fact(Kept.DAY[id])
	await suite.frames(2)
	for id: String in things:
		suite.check(not things[id].visible, "%s goes when the garden has none" % id)
		WorldState.set_fact(Kept.DAY[id], 106)
	await suite.frames(2)
	for id: String in things:
		suite.check(things[id].visible and Kept.row(id) == _row(id, "younger") and not WorldState.has_fact(Kept.FACT + id), "%s from an older garden is up again in the job's first pattern" % id)
	for odd: Variant in ["flag_red", [7, 8], ["flag_of_the_moon"], ["stone_big", {}]]:
		WorldState.set_fact(Kept.FACT + "lantern_flags", odd)
		suite.check(Kept.row("lantern_flags") == _row("lantern_flags", "younger"), "pieces that cannot be hung give the first pattern, too (%s)" % [odd])
	WorldState.clear_fact(Kept.FACT + "lantern_flags")


static func _winter(suite: Node, flowers: MeshInstance3D) -> void:
	var day := Days.current_day
	var tops := []
	for season: String in ["Spring", "Winter", "Spring"]:
		while Days.season() != season or Days.current_day == day:
			Days.current_day = Days.current_day % 250 + 1
		Days.day_started.emit(Days.current_day)
		await suite.frames(1)
		tops.append(flowers.mesh.get_aabb().end.y)
	suite.check(flowers.visible and tops[0] > .4 and tops[1] < .2 and is_equal_approx(tops[0], tops[2]), "the flowers sleep in winter and come up the same (%s)" % [tops])
	var times: int = flowers.times
	var merry: bool = Settings.get_value(Christmas.KEY)
	Settings.set_value(Christmas.KEY, true)
	suite.check(flowers.mesh.get_aabb().end.y < .2, "and under the snow of Christmas Mode")
	Settings.set_value(Christmas.KEY, merry)
	Settings.set_value("reduced_motion", Settings.get_value("reduced_motion"))
	suite.check(flowers.mesh.get_aabb().end.y > .4 and flowers.times == times + 2, "only the switch itself wakes them")
	Days.current_day = day


## Nothing hangs in the way, stands on a path or covers what can be tapped.
static func _out_of_the_way(suite: Node, main: Main, things: Dictionary) -> void:
	for id: String in things:
		var it: MeshInstance3D = things[id]
		var region := it.get_parent() as Region
		var points := it.transform * it.mesh.get_faces()
		var low := INF
		var near := INF
		for road: Dictionary in region.clearings:
			if not road.has("a"):
				continue
			for i in range(0, points.size(), 7):
				var p := points[i]
				var on := Geometry2D.get_closest_point_to_segment(Vector2(region.position.x + p.x, region.position.z + p.z), road.a, road.b)
				var off := on.distance_to(Vector2(region.position.x + p.x, region.position.z + p.z)) - (float(road.width) - .3) / 2.0
				if off < 0.0:
					low = minf(low, p.y)
				elif p.y < 1.8:
					near = minf(near, off)
		suite.check(low > 1.8 or id == "book_border", "%s leaves the way free (lowest over a path: %.2f)" % [id, low])
		if id == "sea_signal_flags":
			suite.check(points[0].x > region._shore_x() + 2.0, "the flags fly over the water")
			continue
		var box := it.transform * it.mesh.get_aabb()
		for use: Interactable in region.find_children("*", "Interactable", true, false):
			var at := Props.relative_transform(use, region).origin
			var crowd := INF
			for i in range(0, points.size(), 7):
				if points[i].y < 1.6:
					crowd = minf(crowd, Vector2(points[i].x - at.x, points[i].z - at.z).length())
			if box.grow(1.0).has_point(at + Vector3.UP * .5):
				suite.check(crowd > .55, "%s stands clear of '%s' (%.2f m)" % [id, use.prompt, crowd])


## Off to the disk and back; and a brother's garden has none of it.
static func _saved(suite: Node, main: Main, things: Dictionary, path: String) -> void:
	for id: String in things:
		WorldState.set_fact(Kept.FACT + id, _row(id, "older"))
	await suite.frames(2)
	var before := {}
	for id: String in things:
		before[id] = things[id].mesh.get_faces()
	suite.check(SaveService.save_game(), "saved")
	SaveService.path = path + ".brother"
	SaveService.new_game()
	await suite.frames(2)
	for id: String in things:
		suite.check(not things[id].visible and Kept.row(id).is_empty(), "%s isn't in another child's garden" % id)
	WorldState.set_fact(Kept.FACT + "lantern_flags", ["flag_red", "flag_green"])
	suite.check(SaveService.save_game(), "the other garden saves its own")
	SaveService.path = path + ".made"
	suite.check(SaveService.load_game(), "the first garden opens again")
	await suite.frames(2)
	for id: String in things:
		suite.check(things[id].visible and Kept.row(id) == _row(id, "older") and things[id].mesh.get_faces() == before[id], "%s is just as the child left it" % id)
	SaveService.path = path + ".brother"
	suite.check(SaveService.load_game() and Kept.row("lantern_flags") == ["flag_red", "flag_green"], "and so is the other child's string")
	SaveService.delete_save()
	SaveService.path = path + ".made"
