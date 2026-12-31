extends RefCounted
const Games := preload("res://tests/visit_play.gd")


static func keys(suite: Node) -> void:
	var effects: float = Settings.get_value("volume_effects")
	var music: float = Settings.get_value("volume_music")
	var instruments: float = Settings.get_value("volume_instruments")
	var master: float = Settings.get_value("volume_master")
	Settings.set_value("volume_effects", 0.0)
	Settings.set_value("volume_music", 0.0)
	var bus := AudioServer.get_bus_index("Instruments")
	suite.check(bus > 0 and AudioServer.get_bus_send(bus) == &"Master" and AudioServer.get_bus_volume_db(bus) > -10.0 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects")) < -70.0, "a family can quiet little sounds and music and keep playing the piano")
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
	floor_keys.position = FloorPiano.PLACE
	var first := ToyPiano._next
	var foot := floor_keys.to_global(Vector3(-.45, 0, .79))
	suite.check(floor_keys.step_at(foot) and floor_keys._sounding == 65, "the landing step sounds before another physics tick")
	floor_keys.step_at(foot)
	suite.eq(ToyPiano._next, (first + 1) % ToyPiano.VOICES, "standing on a key never repeats it")
	floor_keys.step_at(floor_keys._keys[66].global_position)
	suite.check(is_equal_approx(floor_keys._keys[65].position.y,.1) and is_equal_approx(floor_keys._keys[66].position.y,.11), "a step releases the old key and lights just one new note")
	var voice := ToyPiano._players[posmod(ToyPiano._next-1,ToyPiano.VOICES)]
	suite.check(voice.stream==ToyPiano._note(66,"piano") and voice.bus=="Instruments" and is_zero_approx(voice.volume_db), "the pressed floor note plays at full strength on the instrument bus")
	suite.check(not floor_keys.step_at(foot + Vector3.BACK) and floor_keys._sounding == -1, "the first step off the keys releases the piano")
	floor_keys.free()
	var was := Christmas.on()
	Settings.set_value(Christmas.KEY, true)
	var accumulated := Input.use_accumulated_input
	var panel := ToyKeyboardPanel.new()
	panel.theme = UiStyle.build_theme(1.0)
	suite.add_child(panel)
	panel.show_keyboard()
	suite.check(not Input.use_accumulated_input, "keyboard receives slides without frame batching")
	var level: float = Settings.get_value("volume_ambience")
	var air := AudioServer.get_bus_index("Ambience")
	AudioService.piano_focus(suite,true)
	await suite.wait(.24)
	suite.check(AudioService._ambience_level("rain")<=-16. and AudioService._air_gain<.26,"rain and insects make room for the notes")
	AudioService.piano_focus(suite,false)
	await suite.frames(6)
	suite.check(AudioService._pianos.has(panel) and AudioService._air_gain<.26, "the keyboard still holds the room quiet after leaving the meadow")
	Settings.set_value("volume_ambience",0.)
	suite.check(AudioServer.get_bus_volume_db(air)<-70., "a muted landscape stays muted")
	Settings.set_value("volume_ambience",level)
	var sounds := panel._page.get_node("Sounds") as HBoxContainer
	suite.eq(sounds.get_child_count(), 8, "all three effects and five animals have buttons")
	var heard := []
	for tile: Icon.Tile in sounds.get_children():
		_caption(suite, tile)
		var at := tile.get_global_rect()
		suite.check(tile.is_visible_in_tree() and panel.get_viewport_rect().encloses(at) and not panel.content.has_node("FitScroll"), "the whole sound button stays on the page for "+tile.caption)
		tile.pressed.connect(func() -> void: heard.append(tile.name))
		var slot := ToyPiano._next
		_mouse(suite, at.get_center(), true)
		var pad := ToyPiano._players[slot]
		var sound := String(tile.name)
		var matches := pad.stream == ToyPiano._fun(sound) if ToyPiano.FUN.has(sound) else pad.stream in AudioService._recorded(sound)
		suite.check(ToyPiano._next == (slot + 1) % ToyPiano.VOICES and pad.bus == "Instruments" and matches, tile.caption+" reaches a piano voice with the right sound")
		suite.eq(heard, [tile.name], "pressing "+tile.caption+" starts one sound immediately")
		_mouse(suite, at.get_center(), false)
		await suite.frames(1)
		suite.check(heard.size() == 1 and tile.get_global_rect() == at, "release keeps "+tile.caption+" in place without a second sound")
		heard.clear()
	panel._show_book()
	suite.eq(Input.use_accumulated_input, accumulated, "scrolling the songbook uses the usual input mode")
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
	suite.eq(ToyPiano._players[ToyPiano._next - 1].bus, &"Instruments", "a second fingertip uses the same instrument mix as a step")
	suite.eq(played, [60,61], "a held white note and a second finger on the raised black key")
	_touch(panel, 2, Vector2(804,180), "move")
	suite.eq(played, [60,61,62,64,65,67,69,71,72], "a single rapid sweep strikes each white key")
	_touch(panel, 2, Vector2(804,180), "up")
	suite.check(panel._keys[61].button_pressed and not panel._keys[72].button_pressed, "lifting one finger leaves the other down")
	_touch(panel, 5, Vector2(116,60), "cancel")
	suite.check(panel._fingers.is_empty() and panel._held.is_empty(), "a cancelled gesture releases the key")
	suite.check(panel._afterglow.has(72) and not panel._keys[72].button_pressed, "a quick tap leaves a visible light without holding the note")
	await suite.wait(.18)
	suite.check(panel._afterglow.is_empty() and not panel.is_processing(), "the keyboard rests between touches")
	played.clear()
	panel._start_song("Joy to the World")
	_touch(panel, 0, Vector2(799,180))
	_touch(panel, 0, Vector2(53,180), "move")
	suite.check(panel._step == 8 and played.size() == 8, "a descending slide plays the opening scale")
	suite.check(panel._line == 8 and panel._beat == 8 and panel._ball.visible and panel._letter(66) == "F♯", "the next row is legible after a whole scale")
	panel._show_book()
	suite.check(panel._held.is_empty(), "turning the page lets go of every note")
	panel._show_keys()
	panel._demo()
	suite.eq(ToyPiano._players[ToyPiano._next - 1].bus, &"Instruments", "Listen uses the same volume as playing along")
	Settings.set_value("volume_instruments", 0.0)
	panel._free_play()
	suite.check(AudioServer.get_bus_volume_db(bus) < -70.0 and "Piano & pads" in panel._hint.text, "the keyboard explains its own mute")
	Settings.set_value("volume_instruments", instruments)
	Settings.set_value("volume_master", 0.0)
	panel._free_play()
	suite.check(AudioServer.get_bus_volume_db(0) < -70.0 and "All sound" in panel._hint.text, "the keyboard respects a family mute and explains it")
	Settings.set_value("volume_master", master)
	ToyPiano.play_note(suite.get_tree(), 72, "bells")
	suite.eq(ToyPiano._players[ToyPiano._next - 1].bus, &"Effects", "a village chime stays with little sounds when it reuses a keyboard voice")
	Settings.set_value("volume_effects", effects)
	Settings.set_value("volume_music", music)
	panel.close()
	Settings.set_value(Christmas.KEY, was)
	await suite.frames(2)
	suite.eq(Input.use_accumulated_input, accumulated, "leaving the keyboard restores walking input")
	await suite.wait(1.3)
	suite.check(AudioService._pianos.is_empty() and is_equal_approx(AudioService._air_gain,1.) and Settings.get_value("volume_ambience")==level,"the family's landscape returns on closing the keyboard")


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
	suite.check(visits.active == null and visits.doors.size() == 53, "the new rooms stay unbuilt on the first morning")
	suite.check(visits.doors[1].is_available() and visits.doors[59].is_available() and not visits.doors[30].is_available() and not visits.doors[52].is_available(), "a village door is open while Bellhaven waits")
	# Check the real door panels from the approach, as well as from
	# the landing used below. The garden gate itself must not steal a tap.
	var yard: GardenRegion = world.regions.garden
	for n: int in [59, 7]:
		var approach := Vector3(-5.65,0,0) if n == 59 else Vector3(7.78,0,-2.01)
		var panel := GardenRegion.COTTAGE + Vector3(-.67,1.2,1.68) if n == 59 else GardenRegion.SHED + Vector3(-.4,.94,1.03)
		child.teleport(yard.to_global(approach),PI)
		await suite.frames(3)
		world.rig.arrive()
		var tap := child.camera.unproject_position(yard.to_global(panel))
		suite.check(child._thing_at(tap) == visits.doors[n], "the painted garden door answers a tap at " + visits.doors[n].prompt)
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
		await Games.finish(suite,world,53+Games.Pages.SPECIAL.find(id))
		suite.check(WorldState.get_fact(key, 0) == 2, "finish the discovery at " + id)
		if id in ["village_bakery", "village_workshop"]:
			_keepsake(suite, room, room.get_node("SoundStory/Keepsake"))
	await preload("res://tests/door_views.gd").approaches(suite,world)
	var save_at := Vector3.ZERO
	var job_day: Variant = WorldState.get_fact("village.flour_day")
	var old_flower: Variant = WorldState.get_fact("discovery.potting.flower")
	WorldState.set_fact("discovery.potting.flower","sunflower")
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
		suite.check(toy.step == old, "opening the game preserves the room")
		await Games.finish(suite,world,i)
		suite.check(toy.step == 2 and WorldState.get_fact(toy.key) == toy.step, "tap the discovery in "+inside.display_name)
		if i in [7,8,9,10,12,16]:
			suite.check(inside.has_node("CountryJoinery") and inside.has_node("Room_country_views"), "one carved room and a painted view in "+inside.display_name)
		if i == 59:
			suite.check(world.regions.garden.get_node("PairedFlowers").visible, "matching the pairs brings flowers to Miriam’s door")
		if i==7:
			var flower := toy.moving.get_node("Batched") as MeshInstance3D
			suite.check(toy.flower=="sunflower" and flower.mesh==garden._sculptures["sunflower3"][0],"the pot displays the child's own garden sculpture")
			if old_flower == null:
				WorldState.clear_fact("discovery.potting.flower")
			else:
				WorldState.set_fact("discovery.potting.flower", old_flower)
		if i in [8,9,12]:
			suite.check(toy._flour.visible and 75 in WorldState.get_fact("discovery.flour.deliveries",[]),"grinding sends flour from "+inside.display_name)
		if toy.has_node("Stand"):
			var made := toy.get_node("Sewn%d" % i) as MeshInstance3D
			suite.check(made.is_visible_in_tree() and made.mesh != null and not (toy.keepsake if toy.keepsake else toy.moving).visible, "what the child sewed stands in "+inside.display_name)
		elif i <= 6:
			_keepsake(suite, inside, toy.keepsake)
		world.rig.snap()
		child._pointer_at(child.camera.unproject_position(inside.way_out.global_position+Vector3.UP*.31))
		await _walk(child)
		suite.check(child.global_position.distance_to(outside)<.64, "tap back outside "+inside.display_name)
		await suite.frames(3)
		if i==10:
			world.rig.snap()
			var hatch: Vector3 = world.regions.home.to_global(HomeSurprises.COOP+Vector3(0,.78,.65))
			suite.check(child._thing_at(child.camera.unproject_position(hatch))==d,"a tap on the hatch on return enters the coop without petting Dot")
	suite.check(visits.restore(save_at) and visits.active.number == 1 and visits.active.toy.step == 2, "a saved indoor position rebuilds the right room with its last discovery")
	suite.check(visits.active.toy.keepsake.step == 2 and visits.active.toy.keepsake.poses.size() == 1, "return to the honey jars with just the remembered pose built")
	suite.check(world.regions.keys().filter(func(key: String) -> bool: return key.begins_with("visit_")).size()==1, "only one extra furnished room in memory")
	await _morning(suite,world,job_day)
	child.teleport(pos,0)
	Discovery.from_save(known)
	Days.current_day = saved_day
	roads.sync()
	world._show_open_places()
	Settings.set_value("reduced_motion",calm)


static func _morning(suite: Node, world: World, job_day: Variant) -> void:
	var baking_day: Variant = WorldState.get_fact("village.baked_day")
	var bakery: BakeryRoom = world.regions.village_bakery
	suite.check(not bakery._delivery.visible and WorldState.get_fact("village.flour_day")==job_day,"no early flour or lesson credit for a mill visit")
	var deliveries: Array = WorldState.to_save()["discovery.flour.deliveries"]
	suite.eq(deliveries,[75],"the three mills save one morning delivery")
	WorldState.clear_fact("discovery.flour.deliveries")
	WorldState.set_fact("discovery.flour.deliveries",JSON.parse_string(JSON.stringify(deliveries)))
	Days.current_day=75
	suite.check(BakeryRoom.has_delivery(),"a mill delivery survives JSON and a night of sleep")
	bakery.sync_with_world()
	suite.check(bakery._delivery.visible and bakery._bag.visible and not bakery._roll.visible,"the flour arrives in the morning")
	BakeryRoom.send_flour()
	suite.check(BakeryRoom.has_delivery() and 76 in WorldState.get_fact("discovery.flour.deliveries"), "grinding again keeps today's sack")
	world.move_player_to_anchor("village_bakery_arrive")
	await suite.frames(6)
	world.rig.snap()
	var child := world.player
	child._pointer_at(child.camera.unproject_position(bakery._bag.global_position+Vector3.UP*.44))
	await _walk(child)
	suite.check(bakery._roll.visible and not bakery._bag.visible and WorldState.get_fact("village.baked_day")==baking_day,"tap the sack to share a loaf without completing the oven lesson")
	bakery.sync_with_world()
	suite.eq(WorldState.to_save()["discovery.flour.loaf"],75,"the loaf stays in this garden")
	Days.current_day=76
	bakery.sync_with_world()
	suite.check(bakery._delivery.visible and bakery._bag.visible,"another day, another sack")
	Days.current_day=77
	bakery.sync_with_world()
	suite.check(not bakery._delivery.visible and not bakery._delivery.is_available(),"without fresh flour the bench is clear")
	for key in ["discovery.flour.loaf","discovery.flour.deliveries"]:
		WorldState.clear_fact(key)
	world.move_player_to_anchor("home_spawn")
	await suite.frames(6)
	world.rig.snap()
	var bed := world.regions.home.get_node("CatBasket") as Node3D
	child._pointer_at(child.camera.unproject_position(bed.global_position+Vector3.UP*.39))
	await _walk(child)
	suite.eq(WorldState.get_fact("discovery.cat.quilt"),1,"tap the cushion inside the cottage and remember the blanket")


static func _keepsake(suite: Node, room: Region, toy: MeshInstance3D) -> void:
	var key := "discovery.room." + room.region_id
	var flowers := room.get_node("WindowFlowers") as MeshInstance3D
	suite.check(flowers.mesh != null and flowers.is_visible_in_tree(), "window flowers inside " + room.region_id)
	var first := toy.mesh
	suite.check(first != null and toy.step == 2 and toy.is_visible_in_tree(), "a finished display in " + room.region_id)
	toy.pose(2,false)
	suite.check(WorldState.get_fact(key)==2 and toy.motion==null and toy.mesh == first and toy.poses.size() <= 2 and toy.mesh.get_surface_count()==1, "reuse the finished surface in " + room.region_id)


static func _walk(child: Player) -> void:
	for i in 180:
		await child.get_tree().physics_frame
		if child.walk_goal() == null:
			break
