extends RefCounted
## The Easter story (scripts/world/resurrection/easter_story.gd): every scene can
## be entered from anywhere, paused, skipped and left; the child is only ever a
## witness; and nothing of it stays behind in the valley or in the save.

const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")
const Story := preload("res://scripts/world/resurrection/easter_story.gd")
const Scenes := preload("res://scripts/world/resurrection/easter_scenes.gd")
const Light := preload("res://scripts/world/resurrection/easter_light.gd")
const People := preload("res://scripts/world/resurrection/easter_people.gd")
const Plants := preload("res://scripts/world/resurrection/garden_plants.gd")
const Bar := preload("res://scripts/world/resurrection/easter_bar.gd")

## Where the stone is when a scene opens, and when it is over.
const OPEN := {
	"friday_burial": [true, false], "sunday_stone": [false, true], "sunday_news": [true, true], "sunday_first_light": [true, true],
	"sunday_empty_tomb": [true, true], "sunday_meeting": [true, true], "sunday_gold": [true, true], "sunday_lilies": [true, true], "afterwards": [true, true],
}


static func in_game(suite: Node) -> void:
	SaveService.new_game()
	var still: bool = Settings.get_value("reduced_motion")
	var tier: String = Settings.get_value("scenery_quality")
	Settings.set_value("reduced_motion", false)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	suite.add_child(main)
	await suite.frames(2)
	main.start_new_game()
	for i in 900:
		await suite.frames(1)
		if is_instance_valid(main.world) and main.world.weather and not main._opening_garden:
			break
	await suite.frames(3)
	_words(suite)
	_shapes(suite)
	suite.check(main.world.find_children("EasterStory", "", false, false).is_empty(), "the game does not tell the Easter story by itself")
	var gate := Gate.new()
	gate.build(main.world)
	var story := Story.new()
	story.build(gate, main)
	var bar := Bar.new()
	bar.build(story, main)
	story.begin("friday_village", true)
	var made: bool = await _until(suite, Garden.is_prepared, 600)
	suite.check(made and story.time < 12.0 and story.garden == null, "the garden is shaped while the village is on the screen (%.1f s)" % story.time)
	await _every_scene(suite, main, story, bar)
	await _going_on(suite, main, story)
	await _pausing(suite, main, story, bar)
	await _skipping(suite, story)
	await _witness(suite, main, story)
	await _meeting(suite, main, story)
	await _pictures(suite, main, story)
	_robes(suite, story)
	await _staying(suite, main, story)
	await _less_motion(suite, main, story)
	await _leaving(suite, main, story)
	Settings.set_value("scenery_quality", tier)
	await suite.frames(2)
	# Home to the title in the middle of a scene.
	story.begin("sunday_meeting", true)
	await suite.frames(3)
	main.quit_to_title()
	await suite.frames(5)
	suite.check(not is_instance_valid(story) and CameraRig.see_through_on and GameState.mode() == GameState.Mode.TITLE, "going to the title in the middle of it leaves everything in order")
	main.free()
	await suite.frames(2)
	Settings.set_value("reduced_motion", still)
	SaveService.new_game()


static func _words(suite: Node) -> void:
	var story: GDScript = Story
	var wrong := []
	var seen := {}
	for s: Dictionary in Scenes.ORDER:
		if seen.has(s.id) or not story.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "_" + s.id):
			wrong.append(s.id)
		seen[s.id] = true
		# Until the Scripture review: a day, a time and a reference. Nobody speaks.
		for word: String in [s.day, s.title, s.from]:
			if word.length() > 24 or word.contains("“") or word.contains("\"") or word.contains("!"):
				wrong.append(word)
	suite.check(wrong.is_empty() and Scenes.ORDER.size() == 19, "every scene is staged, and shows only a day, a time and a reference: %s" % [wrong])
	suite.check(Scenes.ORDER[0].day == "Good Friday" and Scenes.ORDER[5].day == "Saturday" and Scenes.ORDER[8].day == "Easter Morning", "Friday, Saturday, Sunday, in order")
	var longest: Dictionary = Scenes.ORDER.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.seconds >= b.seconds else b)
	suite.check(longest.id == "sunday_meeting", "the meeting with the risen Jesus has the most time of all")
	var dark := []
	for id: String in Light.STATES:
		var s: Dictionary = Light.STATES[id]
		if (s.fill as Color).get_luminance() * float(s.fill_power) + (s.sun as Color).get_luminance() * float(s.sun_power) < 0.24 or (s.sky as Color).get_luminance() < 0.07:
			dark.append(id)
	suite.check(dark.is_empty(), "no light in it is frightening: %s" % [dark])


static func _shapes(suite: Node) -> void:
	var bud: Array = Plants.lily(0.0, false).surface_get_arrays(0)
	var wide: Array = Plants.lily(1.0, false).surface_get_arrays(0)
	suite.check(bud[Mesh.ARRAY_VERTEX].size() == wide[Mesh.ARRAY_VERTEX].size() and bud[Mesh.ARRAY_VERTEX] != wide[Mesh.ARRAY_VERTEX], "a bud and an open lily have the same corners, so one can become the other")
	suite.check(People.WHO.keys() == ["mary_magdalene", "other_mary", "joseph"], "nobody plays Jesus or the angel")


static func _every_scene(suite: Node, main: Main, story: Story, bar: Bar) -> void:
	var astray := []
	var stones := []
	var modes := []
	var lost := []
	var order := Scenes.ORDER.duplicate()
	# Backwards, so no scene can lean on the one before it.
	order.reverse()
	for s: Dictionary in order:
		story.begin(s.id, true)
		await suite.frames(1)
		var here := main.world.player.global_position
		if story.scene.id != s.id or (here.x > 2000.0) != (s.place == "garden"):
			astray.append(s.id)
		if (GameState.mode() == GameState.Mode.EXPLORE) != (s.kind == "free") or not bar.visible:
			modes.append(s.id)
		if s.place == "garden":
			var wanted: Array = OPEN.get(s.id, [false, false])
			var began: bool = story.garden.stone.share >= 1.0
			story.finish_scene()
			if began != wanted[0] or (story.garden.stone.share >= 1.0) != wanted[1]:
				stones.append(s.id)
			for id: String in story.people:
				var who: People = story.people[id]
				if who.visible and (absf(who.position.y - Garden.Land.floor_at(who.position.x, who.position.z)) > 0.05 or not Garden.WHOLE.has_point(who.position + Vector3.UP)):
					lost.append([s.id, id])
		else:
			story.finish_scene()
	suite.check(astray.is_empty(), "every scene can be entered by itself, the last one first: %s" % [astray])
	suite.check(modes.is_empty(), "the child walks in the free scenes and watches in the others: %s" % [modes])
	suite.check(stones.is_empty(), "the stone is shut on Friday, opened on Sunday, and stays so: %s" % [stones])
	suite.check(lost.is_empty(), "nobody floats or leaves the garden: %s" % [lost])


static func _until(suite: Node, what: Callable, most := 900) -> bool:
	for i in most:
		if what.call():
			return true
		await suite.frames(1)
	return false


static func _going_on(suite: Node, main: Main, story: Story) -> void:
	var told := []
	var listen := func(id: String) -> void: told.append(id)
	story.scene_changed.connect(listen)
	story.guided = true
	Engine.time_scale = 12.0
	story.play_from("sunday_stone")
	var there: bool = await _until(suite, func() -> bool: return story.scene.get("id") == "sunday_first_light")
	suite.check(there and told == ["sunday_stone", "sunday_news", "sunday_first_light"], "one scene leads to the next: %s" % [told])
	suite.check(story.garden.stone.share >= 1.0 and story.people.mary_magdalene.position.z < -5.0, "the stone is away and the women have come to the door")
	var lit: bool = await _until(suite, func() -> bool: return story.garden.light.state == "first_light" and not story.garden.light.is_changing())
	suite.check(lit and story.garden.light.sun.rotation_degrees.x > -14.0 and absf(story.garden.light.sun.rotation_degrees.y) < 6.0, "the first sun stands low enough to reach the ledge")
	# A free scene waits for the child, and only a guided one goes on alone.
	story.guided = false
	story.play_from("saturday_lily")
	await _until(suite, func() -> bool: return story.scene.get("id") == "saturday_lily" and story.time > 45.0)
	suite.check(story.scene.id == "saturday_lily" and not story.over, "a free scene waits as long as the child likes")
	Engine.time_scale = 1.0
	story.scene_changed.disconnect(listen)
	story.going_on = false


static func _pausing(suite: Node, main: Main, story: Story, bar: Bar) -> void:
	story.begin("sunday_stone", true)
	story.time = 12.9
	await _until(suite, func() -> bool: return story.garden.stone.share > 0.03)
	bar.hold.pressed.emit()
	var at := [story.time, story.garden.stone.share, story.garden.light.sun.rotation]
	await suite.frames(30)
	suite.check(story.paused and at == [story.time, story.garden.stone.share, story.garden.light.sun.rotation], "Pause holds the clock, the stone and the light")
	bar.hold.pressed.emit()
	await suite.frames(10)
	suite.check(not story.paused and story.time > at[0] and story.garden.stone.share > at[1], "and they carry on from there")
	story.begin("friday_burial", true)
	story.time = 12.4
	await _until(suite, func() -> bool: return story.garden.stone.phase == Garden.Stone.Phase.CLOSING)
	await suite.frames(20)
	story.pause()
	var shut: float = story.garden.stone.share
	story.resume()
	await suite.frames(10)
	suite.check(shut < 1.0 and story.garden.stone.share < shut, "a stone held on its way shut goes on shutting")
	story.garden.stone._process(0.1)
	Engine.time_scale = 10.0
	await _until(suite, func() -> bool: return not story.garden.stone.is_moving())
	Engine.time_scale = 1.0
	suite.check(story.garden.stone.share == 0.0 and not story.garden.stone.rested_open, "and stays before the doorway")
	main.open_pause()
	await suite.frames(2)
	suite.check(not bar.visible, "the pause page has the screen to itself")
	(main._overlay_root.get_child(-1) as PauseMenu).close()
	await suite.frames(2)
	suite.check(bar.visible and GameState.mode() == GameState.Mode.REFLECTION, "and hands it back to the story")


static func _skipping(suite: Node, story: Story) -> void:
	story.begin("friday_burial", true)
	story.time = 14.0
	await suite.frames(3)
	story.skip()
	story.skip() # an impatient finger
	await _until(suite, func() -> bool: return story.scene.id != "friday_burial")
	await suite.frames(3)
	suite.check(story.scene.id == "friday_sealed" and story.garden.stone.share == 0.0 and story.people.mary_magdalene.visible, "skipping half a burial finds the tomb closed and the women there")
	await suite.frames(100)
	suite.check(story._veil.color.a < 0.05, "and the eyes open again")


## The child cannot bring the morning.
static func _witness(suite: Node, main: Main, story: Story) -> void:
	story.begin("saturday_lily", true)
	await suite.frames(2)
	var garden := story.garden
	var opens := []
	for use: Interactable in garden.find_children("*", "Interactable", true, false):
		if not use.enabled or not use.is_visible_in_tree():
			continue
		var before := [garden.stone.share, story.lilies.opened.duplicate(), garden.light.state]
		if use == story.things.water_lily.find_children("*", "Interactable", true, false)[0] or use == garden.wonders.touch:
			use.action.call()
			await suite.frames(20)
		if before != [garden.stone.share, story.lilies.opened, garden.light.state]:
			opens.append(use.prompt)
		if use.prompt.to_lower().contains("stone") and not use.is_seat or garden.to_local(use.global_position).distance_to(Vector3(0, 0, -8.9)) < 2.5:
			opens.append(use.prompt)
	suite.check(opens.is_empty(), "nothing in the garden offers the stone, and a watered lily stays shut: %s" % [opens])
	suite.check(not SaveService.save_text().contains("easter") and not SaveService.save_text().contains("lily.water"), "and watering is nobody's business but the child's")
	story.begin("sunday_empty_tomb", true)
	await suite.frames(3)
	main.world.player.walk_to(garden.to_global(Vector3(-0.1, 0, -11.2)))
	var in_there: bool = await _until(suite, func() -> bool: return garden.chamber.inside, 500)
	await suite.frames(2)
	suite.check(in_there and not story.birds.visible and garden.tomb.linen.visible, "the child can walk into the empty tomb and see the linen")
	story.begin("afterwards", true)
	await suite.frames(2)
	story._olive_seat().action.call()
	await suite.frames(3)
	suite.check(main.world.player.is_sitting(), "and sit beneath the olive tree afterwards")
	story.begin("sunday_meeting", true)
	await suite.frames(3)
	suite.check(not main.world.player.is_sitting() and not is_instance_valid(main._stand_button), "a scene that begins helps them up first")


static func _meeting(suite: Node, main: Main, story: Story) -> void:
	var garden := story.garden
	var figure := Node3D.new()
	story.take_part("risen_jesus", figure)
	var with_jars := func() -> bool: return story.people.values().any(func(who: People) -> bool: return who.has_node("Jar") and (who.get_node("Jar") as Node3D).visible)
	story.begin("sunday_news", true)
	var carried: bool = with_jars.call()
	story.begin("sunday_meeting", true)
	suite.check(carried and not with_jars.call(), "they bring the spices to the tomb, and meet him with empty hands")
	Engine.time_scale = 12.0
	await _until(suite, func() -> bool: return story.time > 6.0)
	var witness := _in_picture(main, story, [story.people.mary_magdalene, story.people.other_mary, main.world.player])
	await _until(suite, func() -> bool: return story.time > 38.0)
	Engine.time_scale = 1.0
	var mary: People = story.people.mary_magdalene
	var other: People = story.people.other_mary
	var his: Vector3 = garden.to_global(Story.JESUS)
	var near := func(who: People) -> bool:
		var gap := Vector2(who.global_position.x - his.x, who.global_position.z - his.z)
		var ahead := -who.global_basis.z
		return gap.length() > 0.7 and gap.length() < 1.6 and Vector2(ahead.x, ahead.z).normalized().dot(-gap.normalized()) > 0.9
	suite.check(near.call(mary) and near.call(other) and mary._down > 0.95 and other._down > 0.95, "both women kneel at his feet, turned to him")
	suite.check(figure.visible and figure.get_parent() == garden and Vector2(figure.position.x - Story.JESUS.x, figure.position.z - Story.JESUS.z).length() < 0.01, "a finished figure can take his place")
	var glowing := []
	for light: Light3D in garden.find_children("*", "Light3D", true, false):
		if light is OmniLight3D and light.is_visible_in_tree() and light.global_position.distance_to(his + Vector3.UP) < 3.0:
			glowing.append(light.name)
	suite.check(glowing.is_empty() and not story.things.has("angel") or not story.things.angel.visible, "no light stands for him: %s" % [glowing])
	story.show_marks = false
	suite.check(garden.find_children("StagingMark*", "Label3D", true, false).all(func(m: Label3D) -> bool: return not m.visible), "the written marks can be put away")
	suite.check(witness.is_empty(), "the child who watches is in the picture as they stop: %s" % [witness])
	suite.check(_in_picture(main, story, [mary, other]).is_empty(), "and it holds both women as they kneel")
	story.begin("saturday_morning", true)
	suite.check(not figure.visible, "and is nowhere to be seen before that")
	story.figures.clear()
	figure.queue_free()


## Whom a 4:3 tablet, the narrowest we play on, would cut off at the side.
static func _in_picture(main: Main, story: Story, who: Array) -> Array:
	story._move_camera()
	main.world.rig.snap()
	var cam := main.world.rig.camera
	return who.filter(func(one: Node3D) -> bool:
		var p := cam.to_local(one.global_position + Vector3.UP * 0.6)
		return absf(p.x) + 0.25 > -p.z * tan(deg_to_rad(cam.fov * 0.5)) * 4.0 / 3.0).map(func(one: Node3D) -> String: return one.name)


## Whoever a scene is about is in its picture, all the way through what matters.
static func _pictures(suite: Node, main: Main, story: Story) -> void:
	Engine.time_scale = 12.0
	for row: Array in [["friday_burial", [1.0, 8.0, 16.0, 24.0, 32.0], ["mary_magdalene", "other_mary", "joseph"]], ["friday_sealed", [1.0, 10.0, 18.0], ["mary_magdalene", "other_mary"]],
			["sunday_stone", [4.0, 14.0, 24.0, 34.0], ["child"]], ["sunday_news", [8.0, 16.0], ["mary_magdalene", "other_mary", "child"]], ["sunday_news", [20.0, 24.0], ["mary_magdalene", "other_mary"]], ["sunday_meeting", [6.0, 16.0, 26.0, 50.0, 66.0], ["mary_magdalene", "other_mary"]]]:
		story.begin(row[0], true)
		var cut := []
		for t: float in row[1]:
			await _until(suite, func() -> bool: return story.time >= t)
			for one: String in _in_picture(main, story, row[2].map(func(id: String) -> Node3D: return main.world.player if id == "child" else story.people[id])):
				cut.append([t, one])
		suite.check(cut.is_empty(), "%s keeps its people in the picture: %s" % [row[0], cut])
	Engine.time_scale = 1.0


## Under a long robe no boot comes through, at any point of a step.
static func _robes(suite: Node, story: Story) -> void:
	var out := []
	for id: String in story.people:
		var who: People = story.people[id]
		who.place(who.position, 0.0)
		who.show()
		who._speed = 1.75
		var hem: Array = People.STANDING[-1]
		for i in 16:
			who.model._phase = TAU * i / 16.0
			who._way = PackedVector3Array([who.position])
			who._pose(0.0)
			who._way.clear()
			for foot: int in [BodyMesh.Bone.L_FOOT, BodyMesh.Bone.R_FOOT]:
				for z: float in [-0.15, 0.07]: # toe and heel of the shoe
					var p := who.model._skeleton.get_bone_global_pose(foot) * Vector3(0, 0, z)
					if Vector2(p.x / hem[1], (p.z - float(hem[3])) / hem[2]).length() > 0.93:
						out.append([id, i, p])
		who.place(who.position, 0.0)
	suite.check(out.is_empty(), "no shoe steps out of a robe: %s" % [out.slice(0, 3)])
	var fits := People.WHO.values().all(func(one: Dictionary) -> bool: return one.look.shirt == "cloth_green")
	var green := 0
	for id: String in story.people:
		var tints: PackedColorArray = ((story.people[id].model._skeleton.get_node("Body") as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for c in tints:
			green += 1 if c.g > c.r * 1.05 and c.g > c.b * 1.05 else 0
	suite.check(fits and green == 0, "sleeves are of the robe's own cloth (%d green)" % green)


## How the news and the meeting are left: with the women. The first staging is kept to compare.
static func _staying(suite: Node, main: Main, story: Story) -> void:
	var cam := main.world.rig.camera
	# Where a place in the garden is in the picture: 1 is the edge. Nothing if it is behind.
	var spot := func(point: Vector3, shape: float) -> Vector2:
		var p := cam.to_local(story.garden.to_global(point))
		var high := -p.z * tan(deg_to_rad(cam.fov * 0.5))
		return Vector2(p.x / (high * shape), p.y / high) if p.z < 0.0 else Vector2(INF, INF)
	var seen := func(point: Vector3, shape := 16.0 / 9.0) -> bool:
		story._move_camera()
		main.world.rig.snap()
		var at: Vector2 = spot.call(point, shape)
		return absf(at.x) < 1.0 and absf(at.y) < 1.0
	var angel_seen := func() -> bool: return story.things.angel.visible and (story.things.angel.get_child(0) as Node3D).visible
	suite.check(story.stay_with_women, "the story stays with the women, as the owner chose")
	var kept := []
	var hidden := []
	var open_path := []
	var wide := []
	Engine.time_scale = 12.0
	for stay: bool in [false, true]:
		story.stay_with_women = stay
		story.begin("sunday_news", true)
		await _until(suite, func() -> bool: return story.time > 9.0)
		var before: bool = angel_seen.call()
		var both := [story.people.mary_magdalene, story.people.other_mary]
		for t: float in [18.6, 19.5, 20.5, 21.5, 23.0, 27.0]:
			await _until(suite, func() -> bool: return story.time > t)
			if not stay:
				continue
			# From left to right: the other Mary, Mary Magdalene, the open door.
			for shape: float in [16.0 / 9.0, 4.0 / 3.0, 3.0 / 4.0]:
				var all_in: bool = both.all(func(who: People) -> bool: return seen.call(who.position + Vector3.UP * 1.3, shape))
				var x := [spot.call(both[1].position, shape).x * shape, spot.call(both[0].position, shape).x * shape, spot.call(Vector3(0, 0.8, -9.0), shape).x * shape]
				if not all_in or not seen.call(Vector3(0, 0.8, -9.0), shape) or x[1] - x[0] < 0.15 or x[2] - x[1] < 0.15:
					hidden.append([t, shape, x])
		kept.append([before, angel_seen.call(), seen.call(Vector3(0, 1.0, -9.0))])
		story.begin("sunday_meeting", true)
		for t: float in [31.0, 36.0, 44.0, 52.0, 59.0, 69.0]:
			await _until(suite, func() -> bool: return story.time > t)
			if stay and (seen.call(Story.JESUS) or not both.all(func(who: People) -> bool: return seen.call(who.position + Vector3.UP * 0.8, 4.0 / 3.0))):
				open_path.append(t)
			if not stay and t > 40.0 and t < 50.0:
				wide = _in_picture(main, story, both + [main.world.player])
		kept.append(seen.call(Story.JESUS))
		kept.append(_in_picture(main, story, both).is_empty() and both.all(func(who: People) -> bool: return who._down == 0.0 and seen.call(who.position + Vector3.UP * 1.35)))
	Engine.time_scale = 1.0
	suite.check(kept[0] == [true, true, true] and kept[1] and kept[2] and wide.is_empty(), "as first staged, the light stays on the stone and the meeting ends wide, with the child: %s" % [kept.slice(0, 3) + wide])
	suite.check(kept[3] == [true, false, true], "staying with the women, the angel is not seen turning back into a light: %s" % [kept[3]])
	suite.check(hidden.is_empty(), "and neither Mary hides the other or the open door, lying down or upright: %s" % [hidden])
	suite.check(open_path.is_empty(), "without the painting too, the meeting stays close on them and not on the path: %s" % [open_path])
	suite.check(not kept[4] and kept[5], "and it ends on their faces: %s" % [kept.slice(4)])
	await _until(suite, func() -> bool: return story.over)
	story.begin("sunday_gold")
	suite.check(not story._flow, "the eyes close before the garden is seen again")
	await _until(suite, func() -> bool: return story.scene.id == "sunday_gold")
	var root := suite.get_tree().root
	var size := root.size
	var back := []
	for shape: Vector2i in [Vector2i(1024, 768), Vector2i(768, 1024)]:
		root.size = shape
		story.begin("sunday_news", true)
		story._look(Vector3(0, 1, -7), 4.0, 4.0, 40.0)
		back.append(cam.global_position.distance_to(story.garden.to_global(Vector3(0, 1, -7))))
	root.size = size
	suite.check(back[1] > back[0] + 0.8, "an upright screen steps back from the near pictures: %s" % [back])


static func _less_motion(suite: Node, main: Main, story: Story) -> void:
	Settings.set_value("reduced_motion", true)
	story.begin("sunday_stone", true)
	story.time = 13.1
	await suite.frames(3)
	suite.check(story.garden.stone.share >= 1.0 and not story.garden.stone.is_moving(), "with Less motion the stone is away in one quiet cut")
	story.begin("sunday_news", true)
	story.time = 1.0
	await suite.frames(3)
	suite.check(not story.people.mary_magdalene.is_walking() and story.people.mary_magdalene.position.z < -4.5, "people are simply there")
	story.begin("sunday_lilies", true)
	story.time = 11.5
	await suite.frames(3)
	suite.check(story.lilies.opened.all(func(o: float) -> bool: return o == 1.0), "and the lilies stand open")
	Settings.set_value("reduced_motion", false)


static func _leaving(suite: Node, main: Main, story: Story) -> void:
	var world := main.world
	var theirs := world.rig.camera.environment
	var bird := main.get_node("GuideBird") as GuideBird
	world.move_player_to_anchor("home_spawn")
	await suite.frames(2)
	var led := bird.guide_to_landmark("mill") and bird.is_leading()
	story.begin("friday_village", true)
	await suite.frames(4)
	suite.check(led and not bird.visible and bird.active_landmark().is_empty() and not bird.show_way(true), "a walk with the guide bird ends as the village scene begins")
	suite.check(not world.sun.visible and world.rig.camera.environment == story.village_light.environment, "the village wears the story's own light")
	story.stop()
	await suite.frames(2)
	suite.check(world.sun.visible and world.rig.camera.environment == null and GameState.is_exploring() and main.hud.visible and CameraRig.see_through_on, "and has its own back afterwards")
	suite.check(theirs != null and world.find_children("ClayLamp*", "", true, false).is_empty(), "with nothing left standing in the chapel yard")
	story.begin("afterwards", true)
	await suite.frames(2)
	story.stop()
	await suite.frames(2)
	var garden := story.garden
	suite.check(story.gate.inside and garden.find_children("Easter*", "", false, false).filter(func(n: Node) -> bool: return n.name in ["EasterLilies", "EasterBirds"]).is_empty() and garden.get_node("LilyWest").visible and garden.tomb.linen.visible and garden.light.state == "open_garden", "stopping in the garden leaves the open garden, as it was")
	suite.check(story.gate.way_back.enabled, "with its own way out")
	story.begin("saturday_lily", true)
	await suite.frames(2)
	world.move_player_to_anchor("home_spawn") # the map, or bedtime
	await suite.frames(4)
	suite.check(not story.running and not story.gate.inside and world.sun.visible, "leaving by the map ends the story")
	suite.check(not SaveService.save_text().contains("resurrection") and not SaveService.save_text().contains("easter"), "and the save knows nothing of it")
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 2:
		story.begin("sunday_gold", true)
		await suite.frames(2)
		story.stop()
		story.gate.leave()
		await suite.frames(3)
	suite.check(absf(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes) < 30.0, "telling it again leaves nothing behind (%d nodes)" % (Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes))
	Settings.set_value("scenery_quality", "low")
	await suite.frames(2)
	story.begin("sunday_lilies", true)
	await suite.frames(2)
	suite.check(story.running and story.lilies.get_child_count() == 3, "a light tablet can tell it too")
	story.stop()
	story.gate.leave()
	await suite.frames(2)
