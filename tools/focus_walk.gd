extends "res://tools/village_walk.gd"
## Use a fresh XDG_DATA_HOME. Real screen touches, low scenery, live navigation.
## godot --fixed-fps 30 --resolution 1024x768 res://tools/focus_walk.tscn \
##   -- --out=/tmp/square [--still] [--finish]

const Parade := preload("res://scripts/world/playmates.gd")
var parade: Parade
var hud: Hud


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("reduced_motion", "--still" in args)
	Settings.set_value("scenery_quality", "low")
	SaveService.path = "user://focus_walk/garden.json"
	if FileAccess.file_exists(SaveService.path):
		push_error("Please start with a fresh data directory.")
		get_tree().quit(1)
		return
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(4)
	main.start_new_game()
	await _wait(125)
	world = main.world
	parade = world.get_node("Playmates")
	hud = main.hud
	for c in main.find_children("*", "ModalPanel", true, false):
		c.close()
	await _wait(12)
	await _festival()
	await _short_parade()
	await _seek()
	if not failed:
		await _look_back(main)
	print("FOCUS WALK ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


func _square(day: int) -> void:
	Days.start_day(day)
	var front := parade.to_global(Vector3(0, 0, 6.9))
	await _stand(front.x, front.z)
	await _wait(30)


func _festival() -> void:
	WorldState.set_fact("animals.dog.petted_day", 2)
	await _square(19)
	await _shot("start")
	await _tap(parade.steps[0].global_position)
	await _wait(54)
	_check(parade.leading and parade._visited == 1, "The sun starts the festival")
	await _shot("sun")
	if not parade.leading:
		return
	var dog := parade.company._dog
	if dog:
		await _tap(dog.global_position + Vector3.UP * 0.3)
		await _wait(30)
	_check(dog != null and parade.leading and not world.player.approaching(), "A tap on the marching dog never starts a pat")
	await _tap(parade.steps[0].global_position)
	_check(parade._visited == 1, "Repeating the sun is harmless")
	for i in range(1, parade.count) + [0]:
		var target := parade.steps[i]
		var point := world.rig.camera.unproject_position(target.global_position)
		var direct := get_viewport().get_visible_rect().grow(-30).has_point(point)
		if hud._prompt_panel.get_global_rect().grow(14).has_point(point):
			direct = false
		if direct:
			await _tap(target.global_position)
		else:
			await _press(hud._prompt_button)
		for tick in 145:
			await _wait(1)
			if not target.enabled or not parade.leading:
				break
		await _wait(22)
		_check(parade.leading and not target.enabled, "Reached %s via %s" % [i, "chalk" if direct else "picture button"])
		if i == 4:
			await _wait(100)
			var far := parade._friends.any(func(w: Wanderer) -> bool: return w.position.distance_to(Parade.SUN) > 5.6)
			_check(far and parade.leading and parade._visited == 5, "Wait for friends on the far side")
			await _shot("far-side")
		if not target.enabled and parade.leading:
			continue
		await _shot("miss-" + str(i))
		return
	_check(parade.touring, "Back to the sun for the village tour")
	await _tap(world.player.global_position + Vector3.RIGHT)
	await _wait(38)
	_check(parade.touring and world.player.on_parade, "A ground tap leaves the tour intact")
	await _shot("march")
	if "--finish" in OS.get_cmdline_user_args():
		for tick in 3600:
			if not parade.touring:
				break
			await _wait(1)
		_check(not parade.touring and World.earned_road(parade._prize) and Journal.has_entry("work", "parade_19"), "Return to the sun earns a road and a memory")
		await _shot("home-again")
		await _wait(135)
		_check(not Interaction.playing(), "Back in free play")
		return
	await _press(hud._leave_play)
	await _wait(6)
	_check(not parade.leading and not Interaction.playing() and not World.earned_road(parade._prize), "Deliberate exit gives control back without a prize")


func _short_parade() -> void:
	await _square(1)
	await _tap(parade.steps[0].global_position)
	await _wait(50)
	if not parade.leading:
		_check(false, "Day one sun")
		return
	# Pick the star before the suggested heart. Come back using the HUD.
	await _tap(parade.steps[2].global_position)
	await _wait(98)
	_check(parade._visited == 2 and parade.steps[1].enabled, "Star before heart")
	await _press(hud._prompt_button)
	await _wait(175)
	_check(not Interaction.playing() and Journal.has_entry("work", "parade_1"), "The picture button completes the short parade in reverse order")


## Rosie can finish the parade across the fountain. Give the one tap
## time to walk round it. Fail if the child stops or the tap picked a
## different person, and still check before the first count ends.
func _ask_rosie(rosie: Interactable) -> void:
	await _tap(rosie.middle())
	for i in 180:
		if parade.square.playing or world.player._pending_use != rosie:
			return
		await _wait(1)


func _seek() -> void:
	await _square(1)
	var square := parade.square
	var rosie := square._ask
	await _ask_rosie(rosie)
	_check(square.playing and square.hidden.is_empty(), "Tap Rosie and approach to play")
	if not square.playing:
		await _shot("miss-rosie")
		return
	await _wait(6)
	await _shot("playmates")
	await _press(hud._leave_play)
	await _wait(90)
	_check(not square.playing and GameState.is_exploring(), "No late count after Stop")
	var pos := world.rig.camera.unproject_position(rosie.middle())
	var target := world.player._thing_at(pos)
	print("ASK ", rosie.middle(), " ", pos, " under ", target.prompt if target else "ground")
	await _shot("ask-again")
	await _ask_rosie(rosie)
	print("COUNT ", square.playing, " ", GameState.mode(), " goal ", world.player.walk_goal(), " ", Interaction.focused)
	await _wait(350)
	_check(square.hidden.size() == 3, "Count together once")
	if square.hidden.size() != 3:
		await _shot("miss-count")
		return
	# The three spots vary. Bring the camera to each, then use touch only.
	for friend in 3:
		var at := square._found_prompts[friend].global_position
		if friend == 0:
			await _stand(at.x, at.z + 4.0)
			await _wait(8)
			await _shot("nearby")
		await _stand(at.x, at.z + 1.4)
		await _wait(8)
		if friend == 0:
			await _shot("found")
		await _press(hud._prompt_button)
		_check(not square.hidden.has(friend), "Found friend %s" % friend)
	_check(not Interaction.playing() and Journal.has_entry("work", "hide_seek_1"), "Keep the memory and release the controls")


## Reach the actual game's memories from the backpack. The other book
## walk checks page turns, large type and older entries with a sample journal.
func _look_back(main: Main) -> void:
	await _wait(90)
	await _press(hud._pack)
	await _wait(8)
	await _press(hud._book_tile)
	await _wait(10)
	var book := main._overlay_root.get_child(-1) as JournalPanel
	_check(book != null and book._shelf, "Backpack opens at the picture groups")
	if not book:
		return
	await _press(book._tabs.get_node("Section_friends"))
	await _wait(6)
	var refs := book._pages().map(func(e: Dictionary) -> String: return e.ref)
	refs.reverse()
	var completed := "--finish" in OS.get_cmdline_user_args()
	_check(refs.has("hide_seek_1") and refs.has("parade_1") and refs.has("parade_19") == completed, "Friends remembers just the games we finished")
	await _shot("my-games")
	var goal := "parade_19" if completed else "parade_1"
	var offset := refs.find(goal)
	if offset < 0 or offset >= JournalPanel.PER_PAGE:
		_check(false, "Missing the parade on the first sheet")
		return
	await _press(book._page.get_child(0).get_child(offset))
	await _wait(5)
	_check(not book._shelf and book._pages()[book._index].ref == goal, "Open the parade we just led")
	await _shot("my-parade")
	await _press(book._found_button)
	_check(book._shelf and book._section == "friends", "Back to our other games")


func _press(button: Control) -> void:
	if not button.is_visible_in_tree():
		_check(false, "Missing button " + button.name)
		return
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * button.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)
