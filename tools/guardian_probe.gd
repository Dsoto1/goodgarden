extends Node
## One table for the whole game: what a frame costs and what the first moment
## of each thing costs, in the places a child spends time. Run the same
## scenarios on two versions and compare; the numbers are this computer's,
## never a tablet's.
##
## Script and physics only, no drawing (the steadiest numbers):
##   godot --headless --fixed-fps 60 --path . res://tools/guardian_probe.tscn -- --only=walk,garden
## Draw calls and triangles, on a software renderer:
##   xvfb-run -a godot --fixed-fps 60 --path . --rendering-driver opengl3 --resolution 1180x820 res://tools/guardian_probe.tscn
## In a browser: tools/check_web_pace.js does it on an export that keeps tools/.
##
## --tier=medium|low|high  --day=97  --frames=120  --only=<scenarios>
## --level=younger|older|oldest  whose boards are opened
## --title waits at the title until the head start is done, as a slower child does.
## --who names the scripts that take the most time in each place.
## --wide-orchard adds the old zooming map for comparisons during learning.
## Prints "GUARD {json}" lines. Uses its own throwaway garden.

const SCENARIOS := ["load", "cottage", "walk", "taps", "garden", "rain", "snow", "christmas", "evening", "dusk", "wonders", "square", "parade", "rooms", "pages", "learning", "boards", "piano", "save", "memory"]
const SHELVES := ["math", "reading", "nature", "maps", "making", "bible"]
const ROUTE := [
	["to the square", "village_plaza", Vector3(0, 0, 1.5)],
	["to the chapel", "chapel_door", Vector3(0, 0, 2.0)],
	["to Miriam", "garden_gate", Vector3(0, 0, -1.5)],
]
const Trial := preload("res://scripts/trial_garden.gd")

var main: Main
var world: World
var _frames := 120
var _day := 97
var _who := false
var _rows: Array = []
var _on := false
var _last := 0
var _began := 0
var _physics_began := 0
var _physics := 0.0


## Runs before everything else, so the whole step of all scripts is timed.
class First extends Node:
	var probe: Node
	func _process(_d: float) -> void:
		probe._began = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		probe._physics_began = Time.get_ticks_usec()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1 << 30
	process_physics_priority = 1 << 30
	var first := First.new()
	first.probe = self
	first.process_mode = Node.PROCESS_MODE_ALWAYS
	first.process_priority = -(1 << 30)
	first.process_physics_priority = -(1 << 30)
	add_child(first)
	OS.low_processor_usage_mode_sleep_usec = 1
	var tier := "medium"
	var level := "younger"
	var only := PackedStringArray(SCENARIOS)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tier="): tier = arg.substr(7)
		if arg.begins_with("--only="): only = arg.substr(7).split(",")
		if arg.begins_with("--frames="): _frames = int(arg.substr(9))
		if arg.begins_with("--day="): _day = int(arg.substr(6))
		if arg.begins_with("--level="): level = arg.substr(8)
		_who = _who or arg == "--who"
	Settings.persist = false
	Settings.set_value("scenery_quality", tier)
	Settings.set_value("bedtime_prayer", false)
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1180, 820)
	SaveService.path = "user://guardian_probe/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(10)
	_say("start", {"tier": tier, "day": _day, "web": OS.has_feature("web"), "renderer": RenderingServer.get_video_adapter_name(), "size": str(get_window().size)})
	if "--title" in OS.get_cmdline_user_args():
		var t := Time.get_ticks_msec()
		while is_instance_valid(main._head_start) and Time.get_ticks_msec() - t < 90000:
			await get_tree().process_frame
		_say("once", {"what": "head start at the title", "ms": Time.get_ticks_msec() - t})
	await _open_garden("load" in only)
	Settings.set_value("work_level", level)
	for s: String in SCENARIOS:
		if s in only and s != "load":
			_say("scenario", {"name": s})
			await call("_" + ("memory_scenario" if s == "memory" else s))
			await _home()
	_say("done", _memory())
	get_tree().quit()


# --- The scenarios ----------------------------------------------------------------

func _open_garden(timed: bool) -> void:
	if timed:
		var t := Time.get_ticks_msec()
		main.start_new_game()
		_say("once", {"what": "build a new garden", "ms": Time.get_ticks_msec() - t})
		await _wait(5)
	SaveService.new_game()
	Trial.grow(_day, false, {"player.name": "Fern"})
	for k in 8:
		_plant(k)
	SaveService.save_game()
	var t0 := Time.get_ticks_usec()
	SaveService.load_game()
	_say("once", {"what": "read a save", "ms": _since(t0)})
	var began := Time.get_ticks_msec()
	# The whole way a child waits for: the cover, the build, and what the
	# game reads and draws ahead.
	await main._with_loading(main.continue_game)
	world = main.world
	_say("once", {"what": "from the button to a saved garden", "ms": Time.get_ticks_msec() - began})
	await _wait(60)
	_close_pages()


func _plant(k: int) -> void:
	WorldState.set_fact("garden.plot%d.kind" % k, ["sunflower", "rose", "daisy", "lavender"][k % 4])
	WorldState.set_fact("garden.plot%d.waters" % k, 3)
	WorldState.set_fact("garden.plot%d.watered_day" % k, _day - 1)


func _cottage() -> void:
	await _stand("cottage", world.anchor("home_spawn").global_position)


func _garden() -> void:
	await _stand("personal garden, 8 beds", world.anchor("my_garden").global_position)


func _walk() -> void:
	var at := world.anchor("home_door").global_position + Vector3(0, 0, 1.6)
	world.player.teleport(at, 0)
	world.rig.snap()
	await _wait(20)
	for leg: Array in ROUTE:
		_begin()
		world.player.walk_to(world.anchor(leg[1]).global_position + leg[2])
		var n := 0
		while world.player.walk_goal() != null and n < 3000:
			await get_tree().process_frame
			n += 1
		_end("walk " + leg[0])


## One finger on the world, all over the picture: how long the game works on
## it, and how many steps of the world pass (60 a second) before the child has
## set off.
func _taps() -> void:
	for place: Array in [["the cottage", "home_spawn", 0.0], ["the garden", "my_garden", 0.0], ["the square", "village_plaza", 1.5]]:
		var home := world.anchor(place[1]).global_position + Vector3(0, 0, place[2])
		var down: Array[float] = []
		var up: Array[float] = []
		var steps: Array[float] = []
		var box := get_viewport().get_visible_rect().size
		for n in 24:
			world.player.teleport(home, 0)
			world.rig.snap()
			await _wait(4)
			var at := box * Vector2((n % 6 + 0.5) / 6.0, 0.28 + floorf(n / 6.0) * 0.17)
			var finger := InputEventMouseButton.new()
			finger.button_index = MOUSE_BUTTON_LEFT
			finger.position = at
			finger.pressed = true
			var t := Time.get_ticks_usec()
			world.player._unhandled_input(finger)
			down.append(_since(t))
			await _wait(3)
			finger = finger.duplicate()
			finger.pressed = false
			var from := world.player.global_position
			var step := Engine.get_physics_frames()
			t = Time.get_ticks_usec()
			world.player._input(finger)
			var took := _since(t)
			if world.player.walk_goal() == null:
				_close_pages() # something within reach was used instead
				continue
			up.append(took)
			while world.player.global_position.distance_to(from) < 0.01 and Engine.get_physics_frames() - step < 30 and world.player.walk_goal() != null:
				await get_tree().physics_frame
			steps.append(Engine.get_physics_frames() - step)
			world.player.stop()
		for one: Array[float] in [down, up, steps]:
			one.sort()
		if not up.is_empty():
			_say("once", {"what": "a finger in " + place[0], "down_ms": down[down.size() / 2], "down_max": down.back(), "lifted_ms": up[up.size() / 2], "lifted_max": up.back(),
				"steps": steps[steps.size() / 2], "steps_max": steps.back(), "taps": up.size()})


func _rain() -> void:
	await _weather("rain", 7)


func _snow() -> void:
	await _weather("snow", 110)


func _weather(what: String, day: int) -> void:
	var t := Time.get_ticks_usec()
	Days.start_day(day)
	_say("once", {"what": "a morning with " + what, "ms": _since(t)})
	await _wait(30)
	_close_pages()
	await _stand(what + ", garden", world.anchor("my_garden").global_position)
	await _stand(what + ", square", world.anchor("village_plaza").global_position)
	Days.start_day(_day)
	await _wait(30)


func _christmas() -> void:
	for on: bool in [true, false]:
		_begin()
		Settings.set_value("christmas_mode", on)
		await _wait(60)
		_end("switch Christmas " + ("on" if on else "off"), true)
		if on:
			await _stand("Christmas, garden", world.anchor("my_garden").global_position)
			await _stand("Christmas, square", world.anchor("village_plaza").global_position)


func _evening() -> void:
	world.set_evening(1.0)
	await _stand("evening, garden", world.anchor("my_garden").global_position)
	await _stand("evening, square", world.anchor("village_plaza").global_position)
	world.set_evening(0.0)


## The sun goes down on the square: the stalls are put away, the neighbours
## walk home and the lamps come on. Each row begins a second before somebody
## goes; the quiet minutes between are left out.
func _dusk() -> void:
	const DayLight := preload("res://scripts/world/day_light.gd")
	world.player.global_position = world.anchor("village_plaza").global_position + Vector3(0, .1, 1.5)
	await _wait(60)
	world.begin_free_play()
	var sunset := DayLight.daylight(world._free_day())
	for at: Array in [["the sun begins to go down", -1.0], ["the first neighbour packs up", 24.0], ["the bread stall", 54.0], ["birds up to roost", 139.0], ["the last neighbours", 249.0], ["night falls", 400.0]]:
		world.free_play = maxf(world.free_play, sunset + at[1])
		_begin()
		await _seconds(6.0)
		_end("dusk, " + at[0], true)
	var village := world.regions.village as Region
	_say("once", {"what": "gone home", "ms": 0, "gone": village.shoppers.filter(func(w: Node) -> bool: return w.routine.gone).size(), "covered": world.get_node("VillageEvening").covered.size()})


## The two small discoveries: untouched, played with, and left alone again.
func _wonders() -> void:
	var here := Days.current_day
	for thing: Node3D in world.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("at_home") and n.has_method("asleep")):
		var what := str(thing.get_script().resource_path).get_file().get_basename()
		Days.current_day = 1
		while not thing.at_home() and Days.current_day < 250:
			Days.current_day += 7
		Days.day_started.emit(Days.current_day)
		await _wait(30)
		var stand: Vector3 = thing.use.approach_point(thing.global_position + Vector3(0, 0, 3))
		world.player.global_position = Vector3(stand.x, .1, stand.z)
		await _wait(60)
		_begin()
		await _seconds(2.0)
		_end(what + ", left alone")
		_begin()
		for i in 5:
			thing.use.trigger()
			await _seconds(1.0)
		_end(what + ", played with", true)
		var n := 0
		while thing.is_processing() and n < 60:
			await _seconds(1.0)
			n += 1
		_say("once", {"what": what + " asleep again", "ms": 0, "after_s": n, "asleep": not thing.is_processing()})
	Days.current_day = here
	Days.day_started.emit(here)
	await _wait(10)


func _square() -> void:
	await _stand("busy square", world.anchor("village_plaza").global_position)


func _parade() -> void:
	Days.start_day(167)
	await _wait(30)
	_close_pages()
	var game: Node3D = world.get_node("Playmates")
	var sun: Vector3 = game.to_global(game.SUN)
	world.player.teleport(sun, 0)
	world.rig.snap()
	await _wait(20)
	_begin()
	Interaction.interact(game.steps[0])
	await _wait(30)
	_end("parade gathers", true)
	for i: int in range(1, game.count) + [0]:
		world.player.teleport(game.to_global(game.spots[i]), 0)
		await _wait(4)
	_begin()
	for i in 1500:
		if not game.touring:
			break
		await get_tree().process_frame
	_end("parade marches")
	game._stop()
	Days.start_day(_day)
	await _wait(30)
	_close_pages()


func _rooms() -> void:
	var ins: Array = []
	for lap in 2:
		for number: int in [1, 5, 9, 14, 20, 30, 42, 48]:
			if not world.visits.doors.has(number) or not world.visits.doors[number].is_available():
				continue
			_begin()
			var t := Time.get_ticks_usec()
			world.visits.enter(number)
			var call_ms := _since(t)
			await _wait(12)
			_end("room %d, visit %d" % [number, lap + 1], true, {"call_ms": call_ms})
			if lap == 1 and number == 1:
				await _measure("inside room 1")
			_begin()
			t = Time.get_ticks_usec()
			world.move_player_to_anchor("outside_%d" % number)
			call_ms = _since(t)
			await _wait(12)
			_end("out of room %d, visit %d" % [number, lap + 1], true, {"call_ms": call_ms})
			_close_pages()
	ins.clear()


func _pages() -> void:
	var pages := {
		"backpack": func() -> void: main.hud._show_pack(true),
		"journal": main.open_journal, "scrapbook": func() -> void: main.hud._book_tile.pressed.emit(),
		"calendar": main.open_calendar, "map": main.open_map, "pets": main.open_pets,
		"library": main.open_library, "pause": main.open_pause, "settings": main.open_settings, "parents": main.open_parents,
		"mirror": main.open_mirror,
	}
	for page: String in pages:
		for lap in 3:
			_begin()
			var t := Time.get_ticks_usec()
			(pages[page] as Callable).call()
			var call_ms := _since(t)
			await _wait(12)
			_end("open %s, %d" % [page, lap + 1], true, {"call_ms": call_ms})
			_close_pages()
			main.hud._show_pack(false)
			await _wait(8)


## A family that teaches at home: a year of plans, the Academy's pages and the
## orchard prototype. Every page twice; the first time reads what it needs.
func _learning() -> void:
	const Academy := "res://scripts/ui/academy/academy_panel.gd"
	var t := Time.get_ticks_usec()
	for i in 20:
		main.hud.refresh()
	_say("once", {"what": "the corner of the screen without a plan", "ms": snappedf(_since(t) / 20.0, .001)})
	load("res://scripts/academy/academy_family.gd").roster = func() -> Array: return [{"slot": SaveService.active_slot(), "open": true, "data": SaveService.snapshot()}]
	var plan: Object = load("res://scripts/academy/child_plan.gd").open(preload("res://scripts/family.gd").me())
	var day := LearningPlan.today()
	var dates: Variant = load("res://scripts/academy/academy_dates.gd")
	var lessons := Content.activities.keys()
	for i in 900:
		plan.items["probe%d" % i] = plan.clean({"id": "probe%d" % i, "lesson": lessons[i % lessons.size()], "title": "", "date": dates.add(day, i / 4 - 100), "order": i % 4, "state": "done" if i < 398 else "planned", "how": "planned"})
	plan.save()
	t = Time.get_ticks_usec()
	main.hud.refresh()
	var first := _since(t)
	t = Time.get_ticks_usec()
	for i in 20:
		main.hud.refresh()
	_say("once", {"what": "the corner of the screen with 900 things planned", "first_ms": first, "ms": snappedf(_since(t) / 20.0, .001)})
	Settings.set_value("parents_intro_seen", true)
	await _wait(30) # keeping those 900 things isn't part of the page
	_begin()
	var parent := ParentPanel.new()
	main.add_overlay(parent)
	parent.show_gate()
	await _wait(150) # a grown-up holds the button for three seconds
	_end("hold the grown-ups' button", true, {})
	for lap in 2:
		if lap > 0:
			parent = ParentPanel.new()
			main.add_overlay(parent)
			parent.show_gate()
			await _wait(80) # what it reads ahead is measured by its own frames
		_begin()
		t = Time.get_ticks_usec()
		parent._show_page()
		var desk: Control = parent.academy
		var call_ms := _since(t)
		await _wait(12)
		_end("open the Academy, %d" % (lap + 1), true, {"call_ms": call_ms})
		for page: Array in [["lessons", {}], ["lessons", {"find": {"text": "sharing"}}], ["plan", {}], ["units", {}], ["ideas", {}], ["records", {}], ["choices", {}],
				["progress", {}], ["curriculum", {}], ["curriculum", {"shelf": "math"}], ["curriculum", {"shelf": "bible"}], ["skill", {"skill": "math.groups.fair_shares"}]]:
			if not ResourceLoader.exists("res://scripts/ui/academy/%s_page.gd" % page[0]):
				continue
			_begin()
			t = Time.get_ticks_usec()
			desk.go(page[0], page[1])
			call_ms = _since(t)
			await _wait(12)
			_end("Academy, %s%s, %d" % [page[0], str(page[1].values().front()) if not page[1].is_empty() else "", lap + 1], true, {"call_ms": call_ms})
		desk.close() # and its gate with it
		await _wait(60)
	load("res://scripts/academy/academy_family.gd").roster = Callable()
	await _wait(8)
	await _orchard()


## Open the book and turn the same pages a child can reach. The old
## zooming map stays out of the measurements unless explicitly requested.
func _turn(page: Control, key: String) -> bool:
	var button := page.front._mat.get_node_or_null(key) as Button
	if not button or not button.is_visible_in_tree() or button.disabled:
		push_error("No orchard button " + key)
		return false
	button.pressed.emit()
	return true


func _orchard() -> void:
	var Orchard := "res://tools/orchard_map.gd" if "--wide-orchard" in OS.get_cmdline_user_args() else "res://scripts/ui/orchard/orchard_page.gd"
	if not ResourceLoader.exists(Orchard):
		return
	for lap in 2:
		_begin()
		var t := Time.get_ticks_usec()
		var page: Control = load(Orchard).new()
		main.add_overlay(page)
		page.show_orchard()
		var call_ms := _since(t)
		await _wait(20)
		_end("open the orchard, %d" % (lap + 1), true, {"call_ms": call_ms})
		if lap == 0:
			await _measure("the orchard book, standing open")
		var steps := {}
		for shelf: String in SHELVES:
			steps["into " + shelf] = _turn.bind(page, "Shelf_" + shelf)
			if shelf == "math":
				steps["a math group"] = _turn.bind(page, "Group0")
				steps["back from a group"] = _turn.bind(page, "Back")
				steps["the book of sharing"] = _turn.bind(page, "Sharing")
				steps["back from sharing"] = _turn.bind(page, "Back")
			steps["out of " + shelf] = _turn.bind(page, "Back")
		steps["keepsakes"] = _turn.bind(page, "Keepsakes")
		steps["back from keepsakes"] = _turn.bind(page, "Back")
		var wide := "--wide-orchard" in OS.get_cmdline_user_args() and page.has_method("show_wide")
		if wide:
			steps["all the trees"] = page.show_wide
			for subject: String in Curriculum.open().subjects:
				steps["wide into " + subject] = page.enter.bind(subject)
				steps["wide out of " + subject] = page.step_out
		for step: String in steps:
			_begin()
			t = Time.get_ticks_usec()
			(steps[step] as Callable).call()
			call_ms = _since(t)
			await _wait(45)
			_end("orchard, %s, %d" % [step, lap + 1], true, {"call_ms": call_ms})
		if wide and lap == 0:
			page.enter("math")
			await _wait(60)
			await _measure("the number trees, standing open")
			_begin()
			for i in 60:
				page._look_at(page.ground.size / 2.0 + Vector2(sin(i * .1) * 300, 0), false)
				await get_tree().process_frame
			_end("moving about among the number trees")
			_begin()
			for i in 60:
				page.zoom_by(1.02 if i % 30 < 15 else 1.0 / 1.02, page.size / 2.0)
				await get_tree().process_frame
			_end("zooming among the number trees")
		page.close()
		await _wait(8)


func _boards() -> void:
	var seen := {}
	for id: String in Content.activities:
		var def: ActivityDefinition = Content.get_activity(id)
		if def.replay == "once" and WorldState.has_fact(ActivityRunner.completion_fact(id)):
			continue # it has been done, and doesn't open again
		var steps := def.at_level(Settings.get_value("work_level")).steps
		var kind := str(steps[0].get("primitive", "")) if not steps.is_empty() else ""
		if seen.has(kind) or kind.is_empty():
			continue
		seen[kind] = id
	for kind: String in seen:
		for lap in 2:
			_begin()
			var t := Time.get_ticks_usec()
			var def: ActivityDefinition = Content.get_activity(seen[kind])
			var kept := def.prerequisites
			def.prerequisites = []
			var ok := ActivityRunner.start(seen[kind])
			def.prerequisites = kept
			var call_ms := _since(t)
			await _wait(12)
			_end("board %s, %d" % [kind, lap + 1], true, {"call_ms": call_ms, "opened": ok, "id": seen[kind]})
			if lap == 0:
				_begin()
				await _seconds(1.5)
				_end("the opening words of %s" % kind, true)
			# Past the opening words, to the pieces on the table.
			_begin()
			t = Time.get_ticks_usec()
			ActivityRunner.workspace._next_step()
			call_ms = _since(t)
			await _wait(12)
			_end("pieces of %s, %d" % [kind, lap + 1], true, {"call_ms": call_ms})
			ActivityRunner.set_aside()
			await _wait(8)
			_close_pages()


func _piano() -> void:
	main.open_keyboard()
	await _wait(20)
	var panel: Node = get_tree().root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and str(n.get_script().resource_path).ends_with("toy_keyboard_panel.gd")).front()
	if panel == null:
		_say("once", {"what": "no keyboard"})
		return
	var keys: Array = []
	for note: int in [60, 62, 64, 65, 67, 69, 71, 72]:
		for b: Button in panel.find_children("*", "Button", true, false):
			if panel._note_at(b.get_global_rect().get_center()) == note:
				keys.append(b.get_global_rect().get_center() + Vector2(0, b.size.y * .3))
				break
	var worst := 0.0
	var total := 0.0
	_begin()
	for lap in 4:
		for at: Vector2 in keys:
			for down: bool in [true, false]:
				var e := InputEventScreenTouch.new()
				e.index = 0
				e.position = at
				e.pressed = down
				var t := Time.get_ticks_usec()
				panel._input(e)
				if down:
					var took := _since(t)
					worst = maxf(worst, took)
					total += took
				await get_tree().process_frame
	_end("tap piano keys", true, {"touch_mean_ms": snappedf(total / 4 / maxi(1, keys.size()), .001), "touch_worst_ms": worst, "keys": keys.size()})
	worst = 0.0
	_begin()
	var press := InputEventScreenTouch.new()
	press.position = keys[0]
	press.pressed = true
	panel._input(press)
	for i in 90:
		var d := InputEventScreenDrag.new()
		d.position = (keys[0] as Vector2).lerp(keys.back(), absf(sin(i * .07)))
		var t := Time.get_ticks_usec()
		panel._input(d)
		worst = maxf(worst, _since(t))
		await get_tree().process_frame
	press = InputEventScreenTouch.new()
	press.position = keys[0]
	panel._input(press)
	_end("slide across keys", true, {"touch_worst_ms": worst})
	_close_pages()
	await _wait(10)
	var p := FloorPiano.PLACE
	world.player.teleport(p + Vector3(-5, .2, .8), 0)
	world.rig.snap()
	await _wait(20)
	_begin()
	world.player.walk_to(p + Vector3(5, 0, .8))
	var n := 0
	while world.player.walk_goal() != null and n < 900:
		await get_tree().process_frame
		n += 1
	_end("walk along the meadow keys", true)


func _save() -> void:
	var times: Array[float] = []
	for i in 12:
		WorldState.set_fact("probe.touch", i)
		var t := Time.get_ticks_usec()
		SaveService.save_game()
		times.append(_since(t))
		await _wait(2)
	times.sort()
	_say("once", {"what": "save", "ms": times[6], "worst": times[-1], "bytes": FileAccess.get_file_as_bytes(SaveService.path).size()})
	# Something done, and the page closed before the next frame.
	WorldState.set_fact("probe.last", 41)
	main._save_before_sleep()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	_say("once", {"what": "closed at once", "kept": int(data.world.get("probe.last", -1)) == 41})


## The same visits over and over. What is still there afterwards has piled up.
func _memory_growth(what: String, once: Callable, laps := 6) -> void:
	await once.call()
	await once.call() # the first visits may keep things on purpose
	await _wait(20)
	var before := _memory()
	for i in laps:
		await once.call()
	await _wait(20)
	var after := _memory()
	var grown := {}
	for key: String in after:
		grown[key] = snappedf(float(after[key] - before[key]) / laps, .01)
	_say("growth", {"what": what, "per_visit": grown})


func _memory_visits(numbers: Array) -> void:
	for number: int in numbers:
		if world.visits.doors.has(number) and world.visits.doors[number].is_available():
			world.visits.enter(number)
			await _wait(4)
			world.move_player_to_anchor("outside_%d" % number)
			await _wait(4)
			_close_pages()


func _memory() -> Dictionary:
	return {
		"mb": snappedf(OS.get_static_memory_usage() / 1048576.0, .01), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, .01),
	}


func _memory_scenario() -> void:
	await _memory_growth("8 rooms", _memory_visits.bind([1, 5, 9, 14, 20, 30, 42, 48]))
	await _memory_growth("5 boards", func() -> void:
		for id: String in ["plant_bean_row", "set_table", "market_fruit"] if Content.get_activity("plant_bean_row") else Content.activities.keys().slice(0, 5):
			await _board(id))
	await _memory_growth("backpack pages", func() -> void:
		for open: Callable in [main.open_journal, main.open_calendar, main.open_map, main.open_pets, main.open_keyboard, main.open_pause]:
			open.call()
			await _wait(4)
			_close_pages()
			await _wait(3))
	await _memory_growth("the orchard book and its six subjects", func() -> void:
		var page: Control = load("res://scripts/ui/orchard/orchard_page.gd").new()
		main.add_overlay(page)
		page.show_orchard()
		await page.planted
		for shelf: String in SHELVES:
			if not _turn(page, "Shelf_" + shelf):
				break
			await _wait(8)
			if not _turn(page, "Back"):
				break
			await _wait(8)
		page.close()
		await _wait(8), 4)
	await _memory_growth("the Academy, seven pages", func() -> void:
		var parent := ParentPanel.new()
		main.add_overlay(parent)
		parent._show_page()
		for page: String in ["progress", "curriculum", "lessons", "plan", "units", "work", "choices"]:
			parent.academy.go(page)
			await _wait(4)
		parent.academy.close()
		await _wait(8), 4)
	await _memory_growth("round every part of the valley", func() -> void:
		for region: Region in world.regions.values():
			world.player.teleport(region.global_position + Vector3(0, .3, 0), 0.0)
			world.settle()
			await _wait(10), 4)
	await _memory_growth("a new morning", func() -> void:
		Days.start_day(_day)
		await _wait(5)
		_close_pages(), 5)
	await _memory_growth("Christmas on and off", func() -> void:
		for on: bool in [true, false]:
			Settings.set_value("christmas_mode", on)
			await _wait(60), 3)


func _board(id: String) -> void:
	var def: ActivityDefinition = Content.get_activity(id)
	if def == null:
		return
	var kept := def.prerequisites
	def.prerequisites = []
	ActivityRunner.start(id)
	def.prerequisites = kept
	await _wait(5)
	ActivityRunner.set_aside()
	await _wait(4)


# --- Measuring --------------------------------------------------------------------

func _stand(what: String, at: Vector3) -> void:
	world.player.teleport(at, 0)
	world.settle()
	world.rig.snap()
	_begin()
	await _wait(20)
	_end("arrive: " + what, true)
	await _wait(40)
	await _measure(what)


func _measure(what: String) -> void:
	_begin()
	await _wait(_frames)
	_end(what, false, _awake())
	if _who:
		_blame(what)
	await _wait(3) # counting everybody takes long itself: not in the next row


func _begin() -> void:
	_say("begin", {})
	_rows.clear()
	_physics = 0.0
	_last = Time.get_ticks_usec()
	_on = true


func _end(what: String, first_moment := false, more := {}) -> void:
	_on = false
	if _rows.is_empty():
		return
	var out := {"what": what, "frames": _rows.size()}
	for i in 3:
		var key: String = ["frame", "script", "physics"][i]
		var list: Array = _rows.map(func(r: Array) -> float: return r[i])
		list.sort()
		out[key] = snappedf(list[list.size() / 2], .01)
		out[key + "_p95"] = snappedf(list[int(list.size() * .95)], .01)
		out[key + "_max"] = snappedf(list[-1], .01)
	if DisplayServer.get_name() != "headless":
		for i in 3:
			var list: Array = _rows.map(func(r: Array) -> int: return r[3 + i])
			list.sort()
			out[["draws", "triangles", "objects"][i]] = list[list.size() / 2]
	out.merge(more)
	_say("first" if first_moment else "steady", out)


func _physics_process(_delta: float) -> void:
	_physics += (Time.get_ticks_usec() - _physics_began) / 1000.0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _on:
		var info := RenderingServer.get_rendering_info
		_rows.append([(now - _last) / 1000.0, (now - _began) / 1000.0, _physics,
			info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	_last = now
	_physics = 0.0


## Who is awake: every node with a frame or physics step of its own.
func _awake() -> Dictionary:
	var process := 0
	var physics := 0
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n.can_process():
			process += int(n.is_processing())
			physics += int(n.is_physics_processing())
	return {"awake": process, "awake_physics": physics, "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))}


## Calls each script's own frame step again a few times and adds up the time.
func _blame(what: String) -> void:
	var cost := {}
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n == self or n.get_script() == null or not n.can_process():
			continue
		for how: String in ["_process", "_physics_process"]:
			if not (n.is_processing() if how == "_process" else n.is_physics_processing()) or not n.has_method(how):
				continue
			var t := Time.get_ticks_usec()
			for i in 5:
				n.call(how, 0.001)
			var key := "%s %s" % [str(n.get_script().resource_path).get_file(), how]
			if key.begins_with(" "):
				key = str(n.name) + key
			var sum: Array = cost.get_or_add(key, [0.0, 0])
			sum[0] += (Time.get_ticks_usec() - t) / 5000.0
			sum[1] += 1
	var order := cost.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return cost[a][0] > cost[b][0])
	_say("who", {"what": what, "top": order.slice(0, 12).map(func(k: String) -> String: return "%s x%d %.3f ms" % [k, cost[k][1], cost[k][0]])})


func _say(kind: String, data: Dictionary) -> void:
	print("GUARD ", JSON.stringify({"kind": kind}.merged(data)))


static func _since(usec: int) -> float:
	return snappedf((Time.get_ticks_usec() - usec) / 1000.0, .001)


func _home() -> void:
	_close_pages()
	main.hud._show_pack(false)
	world.player.teleport(world.anchor("home_spawn").global_position, 0)
	world.settle()
	world.rig.snap()
	await _wait(10)


func _close_pages() -> void:
	for layer in main.get_children():
		if layer is CanvasLayer:
			for root in layer.get_children():
				for c in root.get_children():
					if c.has_method("close") and not c.is_queued_for_deletion():
						c.close()


## Of the game's own time, however fast the pictures come.
func _seconds(length: float) -> void:
	while length > 0.0:
		await get_tree().process_frame
		length -= get_process_delta_time()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
