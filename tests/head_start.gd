extends RefCounted
## What a garden needs is made ready while the title is up
## (scripts/head_start.gd, scripts/world/rehearsal.gd).


static func run(suite: Node, main: Main) -> void:
	await _pieces(suite)
	_bodies(suite)
	_sheet(suite, main.world)
	await _title(suite, main)


static func _pieces(suite: Node) -> void:
	var models: Dictionary = Props.catalog()["props"]
	suite.check(HeadStart.SPARE.all(func(id: String) -> bool: return models.has(id)), "the models left for later are in the catalogue")
	var start := HeadStart.new()
	suite.add_child(start)
	var all := start._jobs.size()
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	start._input(touch)
	start._process(0.0)
	suite.check(all > 150 and start._jobs.size() == all, "nothing is made ready right after a touch")
	start._rest_until = 0
	start._process(0.0)
	suite.check(start._jobs.size() < all, "and then it goes on, a little in each frame")
	var stuck := []
	for job in start._jobs:
		var turns := 0
		while not job.call() and turns < 500:
			turns += 1
		if turns == 500:
			stuck.append(job)
	suite.check(stuck.is_empty(), "every piece comes to an end")
	var glass: Variant = HeadStart.Creator
	var first: Dictionary = glass.Profile.look(glass.newcomer())
	suite.check(BodyMesh._own.has("%s %s" % [first, first.get("build", 1.0)]) and start.find_children("*", "CharacterModel", true, false).size() == 1, "a new child is ready to step before the looking glass")
	for picture: String in [glass.GLASS, glass.CHOICES_PICTURE]:
		var kept := picture.get_file().get_basename()
		suite.check(suite.get_meta(kept, null) is Texture2D, "and so is its %s" % kept)
		suite.remove_meta(kept)
	var missing := HeadStart._kept.keys().filter(func(path: String) -> bool: return HeadStart._kept[path] == null)
	suite.check(missing.is_empty(), "every file it reads is there: %s" % ", ".join(missing))
	start._jobs.clear()
	start._process(0.0)
	var stage := start.get_node_or_null("Rehearsal") as Rehearsal
	suite.check(stage != null, "at the end the materials are tried out on a small stage")
	for i in 400:
		if not is_instance_valid(start):
			break
		await suite.get_tree().process_frame
	suite.check(not is_instance_valid(start) and not is_instance_valid(stage), "which is gone when it is done")


static func _bodies(suite: Node) -> void:
	var looks := HeadStart._neighbours()
	var first: Dictionary = looks[0]
	suite.check(looks.size() > 20 and BodyMesh.build(first, first.get("build", 1.0)) == BodyMesh.build(first.duplicate(), first.get("build", 1.0)), "people who look the same share a body")
	var child := {"gender": "girl", "height": 0.8}
	suite.check(BodyMesh.build(child, 1.0) != BodyMesh.build(child, 1.0), "the gardener has a body to themselves")


## The baked list of materials should still be much like the garden's. If this
## fails after adding shaders, run tools/bake_rehearsal.tscn once more.
static func _sheet(suite: Node, world: World) -> void:
	var listed := {}
	var looks: Dictionary = load(Rehearsal.SHEET).get_meta("looks")
	for list: String in looks:
		if list != "sky":
			for material: Material in looks[list]:
				listed["%s %s" % [list.begins_with("many"), DrawAhead.kind(material)]] = true
	var used := {}
	for thing: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		for look: Array in DrawAhead.looks(thing):
			used["%s %s" % [look[0], DrawAhead.kind(look[1])]] = true
	var known := used.keys().filter(func(look: String) -> bool: return listed.has(look))
	suite.check(known.size() >= used.size() * 0.75, "the stage knows most of a garden's materials (%d of %d; tools/bake_rehearsal.tscn lists them anew)" % [known.size(), used.size()])


static func _title(suite: Node, main: Main) -> void:
	var title := TitleScreen.new()
	var kept: TitleScreen = main.title if is_instance_valid(main.title) else null
	main.title = title
	main._overlay_root.add_child(title)
	main._title_shown()
	await suite.frames(5)
	var start := main._head_start
	suite.check(is_instance_valid(start) and start.get_parent() == title, "the title gives the garden a head start")
	title.queue_free()
	await suite.frames(2)
	suite.check(not is_instance_valid(start), "which ends with the title")
	main.title = kept
