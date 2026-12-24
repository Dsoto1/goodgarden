extends RefCounted
## The child's calendar: what it knows (Almanac), the page (CalendarPanel),
## the one on the cottage wall, and the ways in from the screen.

const NAMES := ["Wilderness", "Farmlands", "Lake", "Bellhaven", "Monastery", "Coast", "Mountains"]


static func run(suite: Node) -> void:
	_weeks(suite)
	_never_ahead_of_itself(suite)
	_seasons(suite)
	_roads(suite)
	_memories(suite)
	await _page(suite)
	Days.current_day = 1


## This week and the next, and nothing further.
static func _weeks(suite: Node) -> void:
	Days.current_day = 1
	suite.eq(Almanac.this_week(), [1, 2, 3, 4, 5, 6, 7] as Array[int], "the first week runs Monday to Sunday")
	suite.eq(Almanac.next_week()[6], 14, "next week follows it")
	Days.current_day = 10
	suite.eq([Almanac.when(8), Almanac.when(10), Almanac.when(12), Almanac.when(15), Almanac.when(21), Almanac.when(22)],
		[Almanac.PAST, Almanac.TODAY, Almanac.AHEAD, Almanac.NEXT_WEEK, Almanac.NEXT_WEEK, Almanac.HIDDEN], "days gone, today, this week, next week, and the rest hidden")
	suite.eq(Almanac.sleeps(13), 3, "days ahead are counted in sleeps")
	suite.eq(Almanac.heading(11), "Tomorrow is Thursday", "tomorrow is named")
	suite.eq(Almanac.heading(13), "Saturday is 3 sleeps away", "and Saturday is some sleeps away")
	Days.current_day = 14
	suite.check(Almanac.when(15) == Almanac.NEXT_WEEK and Almanac.when(22) == Almanac.HIDDEN, "on Sunday night next week is still only next week")
	suite.check(Almanac.happenings(22).is_empty() and Almanac.heading(22).is_empty() and Almanac.lines(22).is_empty(), "a hidden day says nothing at all")


## Every day of three seasons has something to say, in pictures that exist,
## and no closed place is named before the week its road opens.
static func _never_ahead_of_itself(suite: Node) -> void:
	var known := _drawn_icons()
	var opens := {}
	for entry: Dictionary in Content.get_world("regions")["regions"]:
		if entry.get("world_map", false):
			opens[str(entry["name"]).trim_prefix("The ")] = Almanac.opening_day(entry)
	suite.eq(opens.size(), NAMES.size(), "seven places wait beyond the valley")
	var silent: Array[int] = []
	var undrawn := {}
	var leaks: Array[String] = []
	var long: Array[String] = []
	var dull := 0
	for today in range(1, 253):
		Days.current_day = today
		Invitations.pending_id = ""
		if Almanac.next_treat() == 0:
			dull += 1
		for day in Almanac.this_week() + Almanac.next_week():
			var list := Almanac.happenings(day)
			if list.is_empty():
				silent.append(day)
			for h in list:
				if not known.has(h["icon"]):
					undrawn[h["icon"]] = day
				if str(h["text"]).length() > 78:
					long.append(str(h["text"]))
			if day <= today:
				continue
			var said := Almanac.spoken(day)
			for name: String in opens:
				var allowed: bool = today >= int(opens[name]) or (day >= int(opens[name]) and Almanac.when(day) == Almanac.AHEAD)
				if said.contains(name) and not allowed:
					leaks.append("%s on day %d, from day %d" % [name, day, today])
	suite.check(silent.is_empty(), "every day the calendar shows has something on it (%s)" % [silent.slice(0, 5)])
	suite.check(undrawn.is_empty(), "every picture on the calendar can be drawn (%s)" % [undrawn])
	suite.check(leaks.is_empty(), "no place is named before the week its road opens (%s)" % [leaks.slice(0, 4)])
	suite.check(long.is_empty(), "the words stay short (%s)" % [long.slice(0, 3)])
	suite.check(dull < 12, "there is nearly always a treat to look forward to (%d days without)" % dull)
	Days.current_day = 253
	suite.eq(Almanac.picture(253), "sun", "past the written days a weekday is a free day")
	suite.check(Almanac.happenings(258).size() > 0 and Almanac.year_position(400) < 4.0, "and the calendar goes on")


static func _drawn_icons() -> Dictionary:
	var out := {}
	var kinds := RegEx.create_from_string("(?m)^\\t\\t(\"[a-z_\", ]+\"):")
	for path: String in ["icon", "pet_icons", "calendar_icons"]:
		for m in kinds.search_all(FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % path)):
			for k in m.get_string(1).split(","):
				out[k.strip_edges().trim_prefix("\"").trim_suffix("\"")] = true
	return out


static func _seasons(suite: Node) -> void:
	var steady := true
	for day in range(2, 253):
		var a := Almanac.year_position(day - 1)
		var b := Almanac.year_position(day)
		steady = steady and b >= 0.0 and b < 4.0
		if Almanac.season(day) == Almanac.season(day - 1):
			steady = steady and b > a and b - a < 0.1
		else:
			steady = steady and int(b) == (int(a) + 1) % 4
	suite.check(steady, "the child walks through each season in turn, a little every day")
	suite.check(int(Almanac.year_position(1)) == 0 and int(Almanac.year_position(43)) == 1 and int(Almanac.year_position(71)) == 2 and int(Almanac.year_position(85)) == 3, "spring, summer, autumn, winter")


## A road is a surprise next week, has a name the week it opens, and isn't
## announced twice when a parade opened it early.
static func _roads(suite: Node) -> void:
	Days.current_day = 15
	suite.check(Almanac.is_big(22) and Almanac.happenings(22)[0]["text"] == "A new road opens!", "a week before, a road is coming but not where to")
	suite.check(Almanac.happenings(19)[0]["icon"] == "flag", "the parade that can open it early gets a flag")
	var wild: Dictionary = Content.get_world("regions")["regions"].filter(func(e: Dictionary) -> bool: return e["id"] == "wilderness")[0]
	suite.check(Almanac.opens_soon(wild), "the map may show it faintly by then")
	Days.current_day = 14
	suite.check(not Almanac.opens_soon(wild), "but not before it is on the calendar")
	Days.current_day = 22
	suite.eq(Almanac.happenings(22)[0]["text"], "The road to the Wilderness opens!", "on the day, it has its name")
	WorldState.set_fact("parade.road.wilderness", 19)
	suite.check(not Almanac.happenings(22).any(func(h: Dictionary) -> bool: return h["icon"] == "road"), "a road the parade opened isn't announced again")
	WorldState.clear_fact("parade.road.wilderness")
	Days.current_day = 82
	suite.eq(Almanac.happenings(82)[0]["text"], "The Harvest Supper", "a big day is called by its own name")
	suite.eq(Almanac.picture(83), "flag", "and the festival goes on into Saturday")


## Days gone by keep what the child did. None is ever missed.
static func _memories(suite: Node) -> void:
	Journal.reset()
	Days.current_day = 2
	Journal.add("invitation", "My dear friend, the seeds have come.", "inv_day_002")
	Journal.add("work", "I made signs for the hen and the cat. They look fine.", "home_animal_signs", {"stamp": "letters"})
	Journal.add("found", "I found a poppy seed.", "seed_poppy")
	Journal.add("work", "I petted a lamb.", "lamb", {"stamp": "sheep"})
	Days.current_day = 4
	suite.eq(Almanac.stamps(2), ["letters", "sheep", "seedling"] as Array[String], "a day gone by shows the stamps it left, then what was found")
	suite.eq(Almanac.memories(2)[0]["text"], "I made signs for the hen and the cat.", "in the child's own words")
	suite.eq(Almanac.heading(2), "What I did on Tuesday", "under its own name")
	suite.eq(Almanac.lines(3)[0]["text"], "A quiet day in the garden.", "a day with nothing in the journal was a quiet day, not a missed one")
	suite.check(not Almanac.is_big(4) and Almanac.picture(4) == "water", "today shows the letter's main work")
	Invitations.pending_id = "inv_day_004"
	suite.eq(Almanac.lines(4)[0]["icon"], "letter", "a waiting letter comes first")
	Invitations.open("inv_day_004")
	suite.eq(Almanac.lines(4)[0]["text"], "Plant beans first, in Miss Miriam's garden", "then the next step: beans still to plant come before watering them")
	Invitations.pending_id = ""


static func _page(suite: Node) -> void:
	Days.current_day = 4
	GameState.reset(GameState.Mode.EXPLORE)
	var root := Control.new()
	root.theme = UiStyle.build_theme(UiStyle.text_scale())
	suite.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := CalendarPanel.new()
	root.add_child(page)
	page.show_calendar()
	var sheet := page.content.get_parent() as Control
	var drawings := page.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return "waits" in c)
	suite.check(drawings.size() >= 16 and drawings.all(func(c: Node) -> bool: return c.waits) and sheet.modulate.a == 0.0, "the page finds its size before anything on it is drawn")
	await suite.frames(3)
	suite.check(drawings.all(func(c: Node) -> bool: return not c.waits) and sheet.modulate.a == 1.0, "and then it is all there")
	suite.eq(page.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b is CalendarPanel.DayTile).size(), 14, "two weeks of days, each a square to tap")
	suite.check(page.tile(14) != null and page.tile(15) == null, "nothing past next week")
	suite.check(page.selected == 4 and page.tile(4).chosen and page._heading.text == "Today is Thursday", "it opens on today")
	suite.check(page.tile(2).strength() == 1.0 and page.tile(4).strength() == 1.0 and page.tile(5).strength() < 0.8 and page.tile(9).strength() < page.tile(5).strength(), "days ahead are softer, next week's softer still")
	page.tile(6).pressed.emit()
	suite.check(page.selected == 6 and page._heading.text == "Saturday is 2 sleeps away" and not page.tile(4).chosen, "tapping Saturday tells about it")
	suite.check((page._lines.get_child(-1).get_child(1) as Label).text == "A picnic by the pond", "the picnic is on it")
	suite.check(page.greeting().contains("It is Spring") and page.greeting().contains("Saturday is 2 sleeps away: A picnic"), "it says the season, today and the next treat aloud")
	suite.eq(SpokenButton.words(page.tile(2)), Almanac.spoken(2), "each square reads its day aloud")
	suite.eq(page._road.current(), 0, "the child stands on the road in spring")
	var tap := true
	for d in range(1, 15):
		tap = tap and page.tile(d).size.x >= 96.0 and page.tile(d).size.y >= 80.0
	suite.check(tap, "every square is big enough for a small finger")
	page.close()
	suite.check(GameState.is_exploring(), "closing it hands the garden back")
	await suite.frames(2)
	root.free()


# --- In the garden ----------------------------------------------------------------

static func run_world(suite: Node, main: Main) -> void:
	var world := main.world
	var home: Region = world.regions["home"]
	var wall := home.get_node_or_null("WallCalendar") as WallCalendar
	suite.check(wall != null and wall.look.is_available(), "a calendar hangs over the bed")
	if wall == null:
		return
	var drawn := wall.get_node("Page").find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).mesh != null)
	suite.eq(drawn.size(), 1, "the whole page is drawn in one call")
	suite.eq(wall.shown_day(), Days.current_day, "it is open at today")
	var spawn := world.anchor("home_spawn").global_position
	var way := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, spawn, wall.look.global_position, true)
	suite.check(way.size() > 1 and Vector2(way[-1].x - wall.look.global_position.x, way[-1].z - wall.look.global_position.z).length() < wall.look.reach, "the child can walk up to it")
	# Tapping the page itself works from across the room.
	world.move_player_to_anchor("home_spawn")
	for i in 20:
		await world.get_tree().physics_frame
	world.rig.snap()
	var camera := world.player.camera
	var from := camera.project_ray_origin(camera.unproject_position(wall.global_position))
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(camera.unproject_position(wall.global_position)) * 60.0, MeshKit.LAYER_INTERACTABLE)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	suite.eq(world.get_world_3d().direct_space_state.intersect_ray(query).get("collider"), wall.look, "a tap on the page reaches it, not what stands below")
	_apart(suite, world, home)
	wall.look._used.clear()
	wall.look.set_nearby(true)
	suite.check(wall.look.is_marked() and wall.look.own_glow.visible and wall.look._halo == null, "the page itself glows softly until it is looked at")
	suite.check(wall.look.marker_position().distance_to(wall.global_position) < 0.8, "and its picture floats over the page, not over the floor")
	wall.look.trigger()
	await suite.frames(2)
	suite.check(not wall.look.own_glow.visible and wall.look.is_available(), "looked at today, it stops glowing but still opens")
	var page := main._overlay_root.get_child(-1) as CalendarPanel
	suite.check(page != null and page.selected == Days.current_day, "looking at it opens the calendar")
	if page:
		page.close()
		await suite.frames(2)
	main.hud._day_button.pressed.emit()
	await suite.frames(2)
	page = main._overlay_root.get_child(-1) as CalendarPanel
	suite.check(page != null, "so does the day in the corner of the screen")
	if page:
		page.close()
		await suite.frames(2)
	var was := Days.current_day
	for day: int in [1, 50, 75, 100, 253]:
		Days.current_day = day
		wall._shown = -1
		wall.refresh()
		var sheet := wall.get_node("Page").find_children("*", "MeshInstance3D", true, false)
		suite.check(sheet.size() == 1 and (sheet[0] as MeshInstance3D).mesh.get_surface_count() == 1, "the page is painted for %s" % Days.season().to_lower())
	Days.current_day = was
	Days.start_day(was + 1)
	await suite.frames(2)
	suite.eq(wall.shown_day(), was + 1, "each morning the page moves on a day")
	Days.start_day(was)
	await suite.frames(2)


## Each thing to do at home has a part of the room to itself.
static func _apart(suite: Node, world: World, home: Region) -> void:
	var things := home.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool:
		return it.prompt in ["Rest until morning", "Look at the calendar", "Look in the mirror", "Dress up", "Set the table", "Choose a blanket"])
	suite.eq(things.size(), 6, "bed, calendar, mirror, hats, table and the cat's blanket are in the room")
	var close := []
	var missed := []
	for it: Interactable in things:
		for other: Interactable in things:
			if it != other and it.middle().distance_to(other.middle()) < 1.5:
				close.append("%s and %s" % [it.prompt, other.prompt])
		var at := world.player.camera.unproject_position(it.middle())
		for k in 8:
			var near := world.player._thing_at(at + Vector2.from_angle(TAU * k / 8.0) * 24.0)
			if it.is_available() and near != it:
				missed.append("%s for %s" % [near.prompt if near else "the floor", it.prompt])
	suite.check(close.is_empty(), "none crowds another: %s" % ", ".join(close))
	suite.check(missed.is_empty(), "and from the letter a finger finds each of them: %s" % ", ".join(missed))
