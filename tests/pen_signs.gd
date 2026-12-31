extends RefCounted
## The signs at the animals' pens (PenSign): one at every pen, fallen apart
## until the child builds its word again, sound by sound. A new garden, the
## day 2 letter, a garden from before the signs fell apart, where they stand,
## the sound tiles and the page of signs mended. Uses the running garden and
## restores it.

## What each sign's job asks for, sound by sound.
const SOUNDS := {
	"hen": ["h", "e", "n"], "pets": ["p", "e", "t", "s"], "pig": ["p", "i", "g"], "horse": ["h", "or", "se"],
	"sheep": ["sh", "ee", "p"], "cow": ["c", "ow"], "farm_hens": ["e", "gg", "s"], "farm_cows": ["m", "i", "l", "k"],
}


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	var signs := {}
	for s: PenSign in main.world.find_children("*", "PenSign", true, false):
		signs[s.pen_id] = s
	suite.eq(signs.size(), PenSign.PENS.size(), "a sign at every pen")
	if signs.size() == PenSign.PENS.size():
		await _jobs(suite)
		await _sounds(suite)
		await _new_garden(suite, main, signs)
		await _old_garden(suite, main, signs)
		await _mend(suite, main, signs)
		_paint(suite, signs)
		await _where(suite, main, signs)
		await _found(suite, main)
	Days.start_day(before.days.current_day)
	SaveService.restore(before)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)


static func _clear() -> void:
	for pen: String in PenSign.PENS:
		WorldState.clear_fact("pens.%s.sign" % pen)
		WorldState.clear_fact("pens.%s.sign_color" % pen)
		WorldState.clear_fact(ActivityRunner.completion_fact("pen_sign_" + pen))
		WorldState.clear_fact("activity.pen_sign_%s.last_day" % pen)
	for key: String in ["home.signs", "home.signs_day", "stars.signs", "activity.home_animal_signs.last_day", ActivityRunner.completion_fact("home_animal_signs")]:
		WorldState.clear_fact(key)


## Whether it hangs in pieces: the board askew, the last letter in the grass.
static func _in_pieces(sign: PenSign) -> bool:
	return not sign.is_mended() and sign._board.rotation.z != 0.0 and sign._letters.back().get_parent() == sign and not sign._whole.visible


static func _straight(sign: PenSign) -> bool:
	return sign.is_mended() and sign._board.rotation == Vector3.ZERO and sign._whole.visible and sign._whole.text == str(PenSign.PENS[sign.pen_id]["word"]).to_upper() \
		and sign._letters.all(func(l: Label3D) -> bool: return not l.visible and l.get_parent() == sign._board)


## Every pen's own small job: its word, its sounds, its cut-out for a picture.
static func _jobs(suite: Node) -> void:
	var art := preload("res://scripts/activity/literacy_art.gd")
	var cat := art.illustration("cat") as AtlasTexture
	suite.check(cat != null and cat.get_width() >= 180 and cat.get_width() == cat.get_height(), "spelling uses a full square kitten illustration")
	var cells := []
	for sheet: String in art.PICTURES:
		for kind: String in art.PICTURES[sheet]:
			var image := art.illustration(kind) as AtlasTexture
			if image and image.filter_clip and Rect2(Vector2.ZERO, image.atlas.get_size()).encloses(image.region):
				var key := [image.atlas, image.region]
				if not cells.has(key):
					cells.append(key)
	suite.eq(cells.size(), 32, "every picture has its own bounded region, including the last row")
	suite.check(PenSign.PENS.values().all(func(pen: Dictionary) -> bool:
		var kind: String = pen.shape
		return art.illustration(kind) != null and art.illustration("sign_" + kind) == art.illustration(kind)),
		"every pen sign shares the same illustration with matching and spelling")
	var wrong: Array[String] = []
	for pen: String in PenSign.PENS:
		var def := Content.get_activity("pen_sign_" + pen)
		var word: String = PenSign.PENS[pen]["word"]
		if def == null:
			wrong.append(pen)
			continue
		var step: Node = suite._make_step("build_word", def.steps[0])
		if step.current_word() != word or step.sounds_of(word) != SOUNDS[pen] or step.config["pictures"].get(word) != "sign_" + str(PenSign.PENS[pen]["shape"]):
			wrong.append("%s: %s %s %s" % [pen, step.current_word(), step.sounds_of(word), step.config["pictures"]])
		var last: DropSlot = step.slots.back()
		if step.slots.size() != SOUNDS[pen].size() or step.slots[0].position.x < 330.0 or last.position.x + last.size.x > 970.0:
			wrong.append(pen + ": the word doesn't fit its board")
		if step.tiles.map(func(t: DragPiece) -> String: return str(t.data["letter"])) == SOUNDS[pen]:
			wrong.append(pen + ": the word lies there ready made")
		if not def.world_effects.any(func(e: Dictionary) -> bool: return e["fact"] == "pens.%s.sign" % pen and str(e["value"]) == "$day"):
			wrong.append(pen + ": nothing remembers it")
		if SignShapes.mesh(str(PenSign.PENS[pen]["shape"])).get_surface_count() != 1:
			wrong.append(pen + ": no cut-out")
		step.queue_free()
	suite.check(wrong.is_empty(), "each sign has a word to build, sound by sound, and an animal on top %s" % [wrong])
	await suite.frames(1)


## Two letters that make one sound share a tile and a place. Everywhere else
## the word is plain.
static func _sounds(suite: Node) -> void:
	var step: Node = suite._make_step("build_word", {"id": "sign", "words": ["sh-ee-p"], "extra_letters": 3, "show_letters": false, "hint": "Show me"})
	suite.eq(step.current_word(), "sheep", "the word itself is plain")
	suite.eq(step.slots.size(), 3, "sheep has three sounds, so three places")
	var tile := func(sound: String) -> DragPiece:
		return step.tiles.filter(func(t: DragPiece) -> bool: return str(t.data["letter"]) == sound)[0]
	suite.check(tile.call("sh").size.x > tile.call("p").size.x and step.slots[0].size == tile.call("sh").size, "the letters that hold hands have a wider tile")
	var others: Array = step.tiles.map(func(t: DragPiece) -> String: return str(t.data["letter"])).filter(func(l: String) -> bool: return not l in ["sh", "ee", "p"])
	suite.check(others.size() == 3 and not others.any(func(l: String) -> bool: return l in "sheep"), "no extra letter could also be right %s" % [others])
	suite.check(step.tiles.all(func(t: DragPiece) -> bool: return t.position.x >= step.BOX.position.x and t.position.x + t.size.x <= step.BOX.end.x), "and all of them lie in the box")
	suite.check(step.sound_out("sheep").begins_with("shh, ee, puh"), "it is sounded out in its three sounds")
	var said: Array[String] = []
	step.prompt_changed.connect(func(words: String) -> void: said.append(words))
	step.show_hint()
	suite.check(step._hint_tile == tile.call("sh") and said.back().contains("“sh”"), "Show me points to the first two letters together (%s)" % [said])
	suite._drop(tile.call("ee"), step.slots[0].center())
	suite.check(step.slots[0].contents.is_empty(), "a sound in the wrong place goes back")
	for i in 3:
		suite._drop(tile.call(["sh", "ee", "p"][i]), step.slots[i].center())
	suite.eq(step.finished, ["sheep"] as Array[String], "sheep is made")
	await suite.wait(2.6)
	suite.check(step.is_done, "and the board is finished")
	step.queue_free()


## New: all in pieces. The hens' and pigs' signs wait for the day 2 letter,
## which mends them from the bench or at the pen; the others can be mended
## whenever the child finds them.
static func _new_garden(suite: Node, main: Main, signs: Dictionary) -> void:
	_clear()
	var early := Discovery.to_save()
	early.erase("farmlands")
	Discovery.from_save(early)
	WorldState.clear_fact("parade.road.farmlands")
	Days.start_day(1)
	await suite.frames(2)
	suite.check(signs.values().all(_in_pieces), "in a new garden every sign has fallen apart")
	var offered := func() -> Array:
		return signs.keys().filter(func(pen: String) -> bool: return signs[pen]._fix.is_available())
	var first: Array = offered.call()
	suite.check(not first.has("hen") and first.size() == 2 and first.has("sheep") and first.has("pets"), "only the two reachable boards are ready on the first day %s" % [first])
	suite.check(not signs.values().any(func(s: PenSign) -> bool: return s._paint.is_available()), "and none can be painted yet")
	_walk(suite, main, signs, "in a new garden")
	Days.start_day(2)
	await suite.frames(2)
	suite.check(offered.call().has("hen") and not offered.call().has("pig") and signs["hen"].activity_id() == "home_animal_signs" and signs["cow"].activity_id() == "pen_sign_cow", "Tuesday’s boards can be made here before the farm opens")
	var home: Node3D = main.world.regions["home"]
	var bench := GuideBird.find_spot({"activity": "home_animal_signs", "text": "Make new animal signs"}, home.global_position)
	suite.check(bench != null and bench.prompt.contains("name signs"), "to which the bird still leads by way of the bench")
	signs["hen"]._fix.trigger()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "home_animal_signs", "a tap on the hens' sign starts it too")
	if ActivityRunner.is_running():
		ActivityRunner.workspace.finished.emit({"signs": {"words": ["hen", "cat", "pig"]}})
	await suite.wait(2.5)
	suite.eq(WorldState.get_fact("home.signs_day"), 2, "the new boards are up that day")
	suite.check(_straight(signs["hen"]) and _straight(signs["pig"]) and _in_pieces(signs["cow"]), "the hens and the pigs have a good sign; the cows' waits")
	suite.check(home.get_node("CatBasket/StitchedWord").visible and home.find_child("NameSign_cat", true, false) == null, "the cat word belongs indoors on the pillow")
	suite.check(main.world.find_child("NameSign_hen", true, false) == null and main.world.find_child("NameSign_pig", true, false) == null, "and no pen has two")
	WorldState.set_fact("home.signs", ["hen", "cat", "pig", "cow"])
	await suite.frames(2)
	suite.check(_straight(signs["cow"]), "an older child makes the cows' with them")


## A garden from before: its small name signs were made long ago. The pens'
## signs have fallen apart there too, and each is mended where it stands.
static func _old_garden(suite: Node, main: Main, signs: Dictionary) -> void:
	_clear()
	WorldState.set_fact("home.signs", ["hen", "cat", "pig", "cow"])
	Days.start_day(100)
	await suite.frames(2)
	suite.check(signs.values().all(_in_pieces), "in an old garden every sign has fallen apart as well")
	suite.check(signs.keys().all(func(pen: String) -> bool: return signs[pen]._fix.is_available() and signs[pen].activity_id() == "pen_sign_" + pen and ActivityRunner.can_start("pen_sign_" + pen)), "and can be mended at its pen")
	suite.check(not ActivityRunner.can_start("home_animal_signs"), "without making the first signs again")
	_walk(suite, main, signs, "in an old one")


## The word is built: the sign springs upright and the animals come to look.
static func _mend(suite: Node, main: Main, signs: Dictionary) -> void:
	Settings.set_value("reduced_motion", false)
	var sheep: PenSign = signs["sheep"]
	sheep._fix.trigger()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "pen_sign_sheep", "tapping the sheep's sign starts its job")
	if not ActivityRunner.is_running():
		return
	var flock := sheep.animals()
	suite.check(flock.size() >= 3, "the sheep and lambs of the fold are the ones it is for (%d)" % flock.size())
	WorldState.set_fact("pens.sheep.sign", Days.current_day)
	await suite.frames(2)
	suite.check(sheep._board.rotation.z != 0.0, "behind the letters it stays as it was")
	ActivityRunner.workspace.finished.emit({})
	await suite.frames(1)
	suite.check(_straight(sheep) and sheep._stand.rotation.z != 0.0, "then the child sees it spring upright")
	suite.check(flock.all(func(w: Wanderer) -> bool: return w._visit_until > 0.0 and w.home.distance_to(sheep.gather) < 0.1), "and the flock comes to the fence to look")
	await suite.wait(2.5)
	suite.check(is_zero_approx(sheep._stand.rotation.z) and GameState.is_exploring(), "it stands straight, and she can walk on")
	suite.check(not sheep._fix.is_available() and sheep._paint.is_available(), "next it can be painted")
	Settings.set_value("reduced_motion", true)
	var cow: PenSign = signs["cow"]
	var herd := cow.animals()
	ActivityRunner.start("pen_sign_cow")
	await suite.frames(2)
	ActivityRunner.workspace.finished.emit({})
	await suite.frames(1)
	suite.check(_straight(cow) and cow._stand.rotation.z == 0.0 and herd.size() >= 2 and herd.all(func(w: Wanderer) -> bool: return w._visit_until < 0.0 and w._face_player > 0.0), "with Less motion it is simply straight, and the cows turn to look")
	var lonely: Array = signs.keys().filter(func(pen: String) -> bool: return pen != "pets" and signs[pen].animals().is_empty())
	suite.check(lonely.is_empty(), "every pen's animals are near enough to come %s" % [lonely])
	await suite.wait(2.5)


## Letters can be read on every paint.
static func _paint(suite: Node, signs: Dictionary) -> void:
	var faint: Array[String] = []
	for paint: String in PenSign.COLORS.map(func(c: Array) -> String: return c[0]) + ["wood_light"]:
		var board := Palette.color(paint).srgb_to_linear().get_luminance()
		var ink := PenSign.ink_on(paint).srgb_to_linear().get_luminance()
		var contrast := (maxf(board, ink) + 0.05) / (minf(board, ink) + 0.05)
		if contrast < 3.0:
			faint.append("%s %.1f" % [paint, contrast])
	suite.check(faint.is_empty(), "the letters are easy to read on every paint %s" % [faint])
	var sheep: PenSign = signs["sheep"]
	suite.check(sheep._built.get_child_count() == 1 and sheep._built.get_child(0) is MeshInstance3D, "posts, planks and animal are drawn as one")


## Each stands where the child can walk up to it, clear of everything else
## there is to do, and never in front of it: from the play camera (up and
## south of the child; on the farm, north) a sign hides what is just behind.
static func _where(suite: Node, main: Main, signs: Dictionary) -> void:
	var turned: Array = signs.keys().filter(func(pen: String) -> bool: return absf(angle_difference(signs[pen].rotation.y, signs[pen].view_yaw)) > 0.5)
	suite.check(turned.is_empty() and is_equal_approx(signs["farm_cows"].view_yaw, PI), "every sign faces the play camera, on the farm to the north %s" % [turned])
	var close: Array[String] = []
	var hidden: Array[String] = []
	for pen: String in signs:
		var sign: PenSign = signs[pen]
		var to := sign._fix.global_position
		for it: Interactable in sign.get_parent().find_children("*", "Interactable", true, false):
			if it == sign._fix or it == sign._paint or it.get_parent() is Wanderer:
				continue
			if it.global_position.distance_to(to) < 0.9:
				close.append("%s: %s" % [pen, it.prompt])
			if _hides(sign, it.global_position):
				hidden.append("%s: %s" % [pen, it.prompt])
	suite.check(close.is_empty(), "none crowds something else to do %s" % [close])
	suite.check(hidden.is_empty(), "nor hides it %s" % [hidden])
	var hen: PenSign = signs["hen"]
	var milk: PenSign = signs["farm_cows"]
	suite.check(_hides(hen, hen.global_position + Vector3(0, 0, -1)) and not _hides(hen, hen.global_position + Vector3(0, 0, 1)) and _hides(milk, milk.global_position + Vector3(0, 0, 1)), "(it would hide something a step behind it)")
	await suite.frames(1)


## There is a way to every sign from the door at home, or from where the road
## comes to the farm, and nothing the child would bump into on its last steps.
static func _walk(suite: Node, main: Main, signs: Dictionary, when: String) -> void:
	var world := main.world
	var body := CapsuleShape3D.new()
	body.radius = 0.2
	body.height = 1.2
	var here := PhysicsShapeQueryParameters3D.new()
	here.shape = body
	here.collision_mask = MeshKit.LAYER_OBSTACLE
	var stopped: Array[String] = []
	for pen: String in signs:
		var from: Vector3 = world.anchor("farmlands_arrive" if PenSign.PENS[pen].get("farm", false) else "home_door").global_position
		var to: Vector3 = signs[pen]._fix.global_position
		var path := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, from, to, true)
		if path.is_empty() or Vector2(path[-1].x - to.x, path[-1].z - to.z).length() > 0.3:
			stopped.append(pen + ": no way there")
			continue
		for i in range(1, path.size()):
			var steps := ceili(path[i - 1].distance_to(path[i]) / 0.3)
			for k in steps:
				var at := path[i - 1].lerp(path[i], float(k + 1) / steps)
				if Vector2(at.x - to.x, at.z - to.z).length() > 2.0:
					continue
				here.transform.origin = at + Vector3.UP * 0.95
				var hits := world.get_world_3d().direct_space_state.intersect_shape(here, 1)
				if not hits.is_empty():
					stopped.append("%s: %s at %s" % [pen, hits[0]["collider"].get_parent().name, at.snapped(Vector3.ONE * 0.1)])
	suite.check(stopped.is_empty(), "%s the child can walk to every sign %s" % [when, stopped])


## With the child at `spot` the camera is 8 m behind her and 4.2 m up: whether
## the sign then covers what is there, knee-high.
static func _hides(sign: PenSign, spot: Vector3) -> bool:
	var side := Vector3.BACK.rotated(Vector3.UP, sign.view_yaw)
	var thing := spot + Vector3(0, 0.4, 0)
	var part := side.dot(sign.global_position - thing) / 8.0
	if part <= 0.0 or part >= 1.0:
		return false
	var seen := thing + (side * 8.0 + Vector3(0, 3.8, 0)) * part - sign.global_position
	return absf(seen.x) < sign._width / 2.0 and seen.y < 1.55


## "Things I've Found": where each sign is, and a star for the last one. The
## farm signs wait until the road is open (in the suite the child has been
## there long ago; run() puts everything back).
static func _found(suite: Node, main: Main) -> void:
	_clear()
	var not_yet := Discovery.to_save()
	not_yet.erase("farmlands")
	Discovery.from_save(not_yet)
	WorldState.clear_fact("parade.road.farmlands")
	Days.start_day(7)
	await suite.frames(2)
	var page := func() -> Array:
		return JournalPanel.found_sections(true).filter(func(s: Array) -> bool: return s[2] == "signs")[0][1]
	suite.eq(page.call().size(), PenSign.PENS.size() - 5, "the page lists the signs in the valley first")
	suite.check(page.call().all(func(i: Array) -> bool: return not i[2] and str(i[3]).length() > 5), "and where each one waits")
	var panel := JournalPanel.new()
	main._overlay_root.add_child(panel)
	panel.show_journal()
	panel._toggle_found()
	await suite.frames(2)
	suite.check(panel._spoken_page().contains("Still to mend: by the hens at home, by my pets' pen"), "the page read aloud says so too")
	panel.close()
	var stars := main.get_node("CollectionStars") as CollectionStars
	WorldState.set_fact("home.signs", ["hen", "cat", "pig"])
	WorldState.set_fact("home.signs_day", 2)
	WorldState.set_fact("pens.pets.sign", 7)
	stars.check()
	suite.check(not CollectionStars.has_star("signs"), "the sheep sign is still to mend")
	WorldState.set_fact("pens.sheep.sign", 7)
	stars.check()
	suite.check(CollectionStars.has_star("signs"), "the last one in the valley earns the star, though the farm is still far off")
	Days.start_day(8)
	await suite.frames(2)
	suite.check(page.call().size() == PenSign.PENS.size() and page.call().filter(func(i: Array) -> bool: return not i[2]).size() == 4, "Monday adds five farm signs, including the pig board already made")
