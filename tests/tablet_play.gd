extends RefCounted


static func keys(suite: Node) -> void:
	var floor_keys := FloorPiano.new()
	suite.add_child(floor_keys)
	floor_keys.build()
	var notes := []
	for i in 8:
		notes.append(floor_keys._note_at(Vector3((i-3.5)*floor_keys.KEY_W,0,.79)))
	suite.eq(notes, FloorPiano.WHITE, "stepping on the inlaid letters plays the octave")
	for sharp: int in FloorPiano.BLACK:
		var at: Vector3 = floor_keys._keys[sharp].position
		suite.eq(floor_keys._note_at(at), sharp, "a raised key sounds alone")
	floor_keys._sound(65)
	floor_keys._sound(65)
	floor_keys._sound(66)
	suite.check(is_equal_approx(floor_keys._keys[65].position.y,.1) and is_equal_approx(floor_keys._keys[66].position.y,.11), "a step releases the old key and lights just one new note")
	floor_keys._sound(-1)
	floor_keys.free()
	var was := Christmas.on()
	Settings.set_value(Christmas.KEY, true)
	var panel := ToyKeyboardPanel.new()
	panel.theme = UiStyle.build_theme(1.0)
	suite.add_child(panel)
	panel.show_keyboard()
	await suite.frames(6)
	var sounds := panel._page.get_node("Sounds") as HBoxContainer
	suite.eq(sounds.get_child_count(), 8, "all three effects and five animals have buttons")
	var heard := []
	for tile: Icon.Tile in sounds.get_children():
		_caption(suite, tile)
		var at := tile.get_global_rect()
		suite.check(tile.is_visible_in_tree() and panel.get_viewport_rect().encloses(at) and not panel.content.has_node("FitScroll"), "the whole sound button stays on the page for "+tile.caption)
		tile.pressed.connect(func() -> void: heard.append(tile.name))
		_mouse(suite, at.get_center(), true)
		suite.eq(heard, [tile.name], "pressing "+tile.caption+" starts one sound immediately")
		_mouse(suite, at.get_center(), false)
		await suite.frames(1)
		suite.check(heard.size() == 1 and tile.get_global_rect() == at, "release keeps "+tile.caption+" in place without a second sound")
		heard.clear()
	panel._show_book()
	await suite.frames(4)
	var paper := panel.get_child(0) as ColorRect
	suite.check(paper != null and paper.color.a == 1.0 and paper.color.get_luminance() > .8, "opaque cream paper behind the songbook even if the artwork is missing")
	suite.check(panel._christmas and panel._book.find_children("*","Button",true,false).size() >= 10, "Christmas opens eight songs, with the usual book and keyboard within reach")
	for scale in [1.0, UiStyle.MAX_TEXT]:
		panel.theme = UiStyle.build_theme(scale)
		await suite.frames(3)
		suite.check(not panel._book_scroll.get_v_scroll_bar().visible, "all eight carols fit on one page")
		for b in panel._book.find_children("*", "Button", true, false):
			if b is Icon.Tile:
				_caption(suite, b)
		for title in ["Backpack","Pause"]:
			var tile := Icon.Tile.new("bag", title)
			panel.add_child(tile)
			tile.size = Vector2(136 if title == "Backpack" else 108, 108)
			_caption(suite, tile)
			tile.free()
	panel.theme = UiStyle.build_theme(1.0)
	var before := ToyPiano.available()
	for title: String in panel.CAROLS:
		panel._start_song(title)
		suite.check(panel._song.size() == panel._beats.size() and panel._song.size() == panel.CAROLS[title][2] and panel._song.all(func(n: int) -> bool: return panel._keys.has(n)), "each note has a key and beat in "+title)
		panel._demo()
		suite.check(panel._beat == 0 and panel._ball.visible and panel._step == 0, "the gold ball marks the preview only")
		panel._stop_demo()
		suite.check(not WorldState.has_fact(panel._learn_key), "listening to "+title+" leaves it for the child")
		for note: int in panel._song:
			panel._played(note)
		suite.check(WorldState.get_fact(panel._learn_key,false), "the garden remembers "+title)
	suite.eq(ToyPiano.available(), before, "Christmas keeps the usual song order and unlocks")
	panel._free_play()
	await suite.frames(5)
	var played := []
	for note: int in panel._keys:
		panel._keys[note].button_down.connect(func() -> void: played.append(note))
	_touch(panel, 2, Vector2(55,182))
	_touch(panel, 2, Vector2(57,183), "move")
	_touch(panel, 5, Vector2(116,60))
	suite.eq(played, [60,61], "a held white note and a second finger on the raised black key")
	_touch(panel, 2, Vector2(804,180), "move")
	suite.eq(played, [60,61,62,64,65,67,69,71,72], "a single rapid sweep strikes each white key")
	_touch(panel, 2, Vector2(804,180), "up")
	suite.check(panel._keys[61].button_pressed and not panel._keys[72].button_pressed, "lifting one finger leaves the other down")
	_touch(panel, 5, Vector2(116,60), "cancel")
	suite.check(panel._fingers.is_empty() and panel._held.is_empty(), "a cancelled gesture releases the key")
	played.clear()
	panel._start_song("Joy to the World")
	_touch(panel, 0, Vector2(799,180))
	_touch(panel, 0, Vector2(53,180), "move")
	suite.check(panel._step == 8 and played.size() == 8, "a descending slide plays the opening scale")
	suite.check(panel._line == 8 and panel._beat == 8 and panel._ball.visible and panel._letter(66) == "F♯", "the next row is legible after a whole scale")
	panel._show_book()
	suite.check(panel._held.is_empty(), "turning the page lets go of every note")
	panel.close()
	Settings.set_value(Christmas.KEY, was)
	await suite.frames(2)


static func _mouse(suite: Node, point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	suite.get_viewport().push_input(event, true)


static func pages(suite: Node, scroll: ScrollContainer, done: Button) -> void:
	await suite.frames(3)
	var bar := scroll.get_v_scroll_bar()
	var start := done.get_global_rect()
	var limit := bar.max_value - bar.page
	suite.check(bar.is_visible_in_tree() and bar.size.x >= 72 and bar.custom_step > 0 and bar.custom_step < bar.page, "long pages have a wide touch strip and overlapping steps")
	for down in [true, false]:
		var rect := bar.get_global_rect()
		var point := rect.end - Vector2(40, 25) if down else rect.position + Vector2(40, 25)
		for i in 20:
			var old := bar.value
			_mouse(suite, point, true)
			_mouse(suite, point, false)
			await suite.frames(2)
			if is_equal_approx(old, bar.value):
				break
		suite.check(is_equal_approx(bar.value, limit if down else 0.0) and done.get_global_rect() == start, "page arrows reach both ends without shifting Done")


static func _caption(suite: Node, tile: Icon.Tile) -> void:
	var parts := tile.layout()
	var font := tile.get_theme_font("font", "Label")
	var bounds: Rect2 = parts.text
	var size := font.get_multiline_string_size(tile.caption, HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x, parts.points, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	suite.check(bounds.position.x >= 16 and bounds.end.y <= tile.size.y - 14 and parts.art.end.y < bounds.position.y and size.x <= bounds.size.x and size.y <= bounds.size.y + 1, "art and caption fit inside the stitching for "+tile.caption)


static func _touch(panel: ToyKeyboardPanel, finger: int, local: Vector2, what := "down") -> void:
	var pos := panel._board.get_global_transform_with_canvas() * local
	if what == "move":
		var move := InputEventScreenDrag.new()
		move.index = finger
		move.position = pos
		panel._input(move)
	else:
		var tap := InputEventScreenTouch.new()
		tap.index = finger
		tap.position = pos
		tap.pressed = what == "down"
		tap.canceled = what == "cancel"
		panel._input(tap)


static func homes(suite: Node, world: World) -> void:
	var garden: SeedGarden = world.get_node("SeedGarden")
	for kind: String in SeedGarden.HOME_FLOWERS.keys() + SeedGarden.KINDS.keys():
		var sprout := Node3D.new()
		var copy := Node3D.new()
		garden._draw_plant(sprout,kind,0)
		garden._draw_plant(copy,kind,0)
		suite.check(sprout.get_child_count()==1 and sprout.get_child(0) is MeshInstance3D and sprout.get_child(0).mesh==copy.get_child(0).mesh, "a shared 3D sculpture marks freshly sown "+kind)
		sprout.free()
		copy.free()
	var child := world.player
	var visits := world.visits
	var roads: Roads = world.get_node("Roads")
	var saved_day := Days.current_day
	var known := Discovery.to_save()
	var pos := child.global_position
	var calm: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion",true)
	GameState.reset(GameState.Mode.EXPLORE)
	Discovery.from_save({"home": 1})
	Days.current_day = 1
	roads.sync()
	world._show_open_places()
	suite.check(visits.active == null and visits.doors.size() == 52, "the new rooms stay unbuilt on the first morning")
	suite.check(visits.doors[1].is_available() and not visits.doors[30].is_available() and not visits.doors[52].is_available(), "a village door is open while Bellhaven waits")
	Days.current_day = 74
	roads.sync()
	world._show_open_places()
	await suite.frames(3)
	var sounds := preload("res://scripts/world/room_sounds.gd").SPOTS
	for id: String in sounds:
		world.move_player_to_anchor(id + "_arrive")
		await suite.frames(7)
		world.rig.snap()
		var room: Region = world.regions[id]
		var tap := child.camera.unproject_position(room.to_global(sounds[id][0]))
		var key := "discovery.room." + id
		child._pointer_at(tap)
		await _walk(child)
		suite.check(WorldState.get_fact(key, 0) == 1, "tap the sound story at " + id)
		if id in ["village_bakery", "village_workshop"]:
			_keepsake(suite, room, room.get_node("SoundStory"), room.get_node("SoundStory/Keepsake"))
	await preload("res://tests/door_views.gd").approaches(suite,world)
	var save_at := Vector3.ZERO
	for i: int in visits.doors:
		var d: Interactable = visits.doors[i]
		var outside := world.anchor("outside_%d" % i).global_position
		suite.check(d.is_available() and world.open_spot(outside).distance_to(outside) < .1, "clear return spot at "+d.prompt)
		world.move_player_to_anchor("outside_%d" % i)
		child._pointer_at(child.camera.unproject_position(d.global_position+Vector3.UP*(1.23 if i<=35 else .72)))
		var inside := visits.active
		suite.check(inside != null and inside.number == i and child.global_position.x > 2100, "tap the door at "+d.prompt)
		if inside == null or inside.number != i:
			continue
		await suite.frames(5)
		world.rig.snap()
		if i == 1:
			save_at = child.global_position
		var toy: Node3D = inside.toy
		var old: int = toy.step
		var aim := Vector3(1.22, .04, 0) if i == 2 else Vector3.UP * .22
		child._pointer_at(child.camera.unproject_position(toy.global_position + aim))
		await _walk(child)
		suite.check(toy.step != old and WorldState.get_fact(toy.key) == toy.step, "tap the discovery in "+inside.display_name)
		if i <= 6:
			_keepsake(suite, inside, toy.use, toy.keepsake)
		world.rig.snap()
		child._pointer_at(child.camera.unproject_position(inside.way_out.global_position+Vector3.UP*.31))
		await _walk(child)
		suite.check(child.global_position.distance_to(outside)<.64, "tap back outside "+inside.display_name)
		await suite.frames(3)
	suite.check(visits.restore(save_at) and visits.active.number == 1 and visits.active.toy.step == 1, "a saved indoor position rebuilds the right room with its last discovery")
	suite.check(visits.active.toy.keepsake.step == 1 and visits.active.toy.keepsake.poses.size() == 1, "return to the honey jars with just the remembered pose built")
	suite.check(world.regions.keys().filter(func(key: String) -> bool: return key.begins_with("visit_")).size()==1, "only one extra furnished room in memory")
	child.teleport(pos,0)
	Discovery.from_save(known)
	Days.current_day = saved_day
	roads.sync()
	world._show_open_places()
	Settings.set_value("reduced_motion",calm)


## Called after the first real tap. Finish the cycle and leave the room
## as we found it, so the existing exit and restore tests use that pose.
static func _keepsake(suite: Node, room: Region, target: Interactable, toy: MeshInstance3D) -> void:
	var key := "discovery.room." + room.region_id
	var flowers := room.get_node("WindowFlowers") as MeshInstance3D
	suite.check(flowers.mesh != null and flowers.is_visible_in_tree(), "window flowers inside " + room.region_id)
	var first := toy.mesh
	suite.check(first != null and toy.step == 1 and toy.is_visible_in_tree(), "first tap changes the model in " + room.region_id)
	for step in [2, 0, 1]:
		var previous := toy.mesh
		target.trigger()
		suite.check(toy.step == step and WorldState.get_fact(key) == step and toy.mesh != previous and toy.motion == null, "quiet saved pose %d in %s" % [step,room.region_id])
	suite.check(toy.mesh == first and toy.poses.size() == 3 and toy.mesh.get_surface_count() == 1, "reuse the one-surface poses in " + room.region_id)


static func _walk(child: Player) -> void:
	for i in 180:
		await child.get_tree().physics_frame
		if child.walk_goal() == null:
			break
