extends Node
## Tells the Easter story in the Garden of the Resurrection, from Good Friday to
## Easter morning, through light, land and a few people. A PROTOTYPE for the
## story's director: docs/review/EASTER_PROTOTYPE.md. Only the preview tool makes
## it (tools/easter_preview.tscn); the game never does.
##
##   begin(id)                   one scene, set up whole, wherever the story was
##   play_from(id)               that scene and everything after it
##   pause() / resume() / skip() / stop()
##   take_part(role, figure)     hands in a finished figure for a kept place
##
## Every scene sets everything it needs, so any one of them can be entered from
## anywhere. Nothing is saved, counted or earned. THE CHILD IS A WITNESS: the
## stone, the morning and the lilies follow the story's own clock, and nothing
## a hand can touch in here moves any of them.

signal scene_changed(id: String)
signal scene_over(id: String)
signal paused_changed(paused: bool)
signal stopped

const Scenes := preload("res://scripts/world/resurrection/easter_scenes.gd")
const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Light := preload("res://scripts/world/resurrection/easter_light.gd")
const People := preload("res://scripts/world/resurrection/easter_people.gd")
const Things := preload("res://scripts/world/resurrection/easter_props.gd")
const Lilies := preload("res://scripts/world/resurrection/easter_lilies.gd")
const Birds := preload("res://scripts/world/resurrection/easter_birds.gd")
const Family := preload("res://scripts/family.gd")

const JESUS := Vector3(4.6, 0, 2.4) # his place on the path (Garden.MARKS.risen_jesus)
const BLANKET := Vector3(-6.9, 0, -0.75)
const BLANKET_TURN := -0.5
const WITNESS := Vector3(-2.3, 0, -3.2) # where the child sees the stone and the women
const MARY_BY_DOOR := Vector3(-0.15, 0, -7.1) # after the news, both beside the open door
const OTHER_BY_DOOR := Vector3(-0.65, 0, -6.35)
const LILY := Vector3(-1.2, 0, 0.2) # the clump by the path (Plants.LILIES)
const YARD_CROSS := Vector3(4.0, 0, 8.3) # from the middle of the chapel
const YARD_TABLE := Vector3(-2.7, 0, 9.0)
const YARD_CHILD := Vector3(-0.85, 0, 1.6) # from the cross, clear of the narcissi

var world: World
var main: Main
var gate: Gate
var garden: Garden
var scene := {} # the row of Scenes.ORDER being told, empty when none is
var time := 0.0 # seconds into it
var running := false
var paused := false
var going_on := false # the next scene follows by itself
## The child is walked through the free scenes, for a recording or a first look.
## The first touch of a key, a finger or a stick takes over again.
var guided := false
var over := false # the scene has come to its end and rests there
var still := false # Less motion
## How the two moments that have a painting are left; the owner chose this way on
## 27 December 2026. After the news the picture stays low, by the women and the
## open door, so the angel is not seen turning back into a light. The meeting stays
## close on the two of them, never on the empty path. False is how it was first
## staged, kept in the preview to compare.
var stay_with_women := true
var show_marks := false: # written labels over the places kept free
	set(on):
		show_marks = on
		for mark: Node3D in get_tree().get_nodes_in_group("easter_marks") if is_inside_tree() else []:
			mark.visible = on

var people := {}
var figures := {} # role -> a finished figure somebody handed in
var things := {}
var lilies: Lilies
var birds: Birds
var village_light: Light

var _cues: Array = [] # [seconds, what], in order
var _during: Callable # called with `time`, for what moves smoothly
var _ends_when: Callable # a free scene may see for itself that the child has arrived
var _flow := false # this scene runs on from the last one
var _cam := {} # from, to, start, long
var _holding := false # the watching mode is on
var _moving := false # the story itself is taking the child in or out
var _touched := false
var _their_air: Environment # what the valley's camera wore before
var _veil := ColorRect.new()
var _veiling: Tween
var _turn := 0 # counts scenes, so a late fade never starts an old one
var _seen_leaves := 0.0
var _saw_through := true


func build(through: Gate, game: Main) -> void:
	name = "EasterStory"
	gate = through
	main = game
	world = gate.world
	world.add_child(self)
	still = Settings.get_value("reduced_motion")
	var layer := CanvasLayer.new()
	layer.layer = 2 # over the garden, under every card and button
	add_child(layer)
	_veil.color = Color("e9e2d6", 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	Settings.changed.connect(_on_setting)
	gate.came_out.connect(func() -> void:
		if running and not _moving:
			stop()) # by the lane, the map or bedtime
	set_process(false)


# --- For whoever tells the story ------------------------------------------------

func play_from(id := "friday_village") -> void:
	going_on = true
	begin(id)


## Sets up one scene and starts it. The eyes close for a moment first, unless
## it runs on from the scene before (or `at_once`, for tests and pictures).
func begin(id: String, at_once := false) -> void:
	var i := Scenes.index_of(id)
	if i < 0:
		push_warning("Easter story: no scene called %s" % id)
		return
	var next: Dictionary = Scenes.ORDER[i]
	var follows: bool = running and not scene.is_empty() and Scenes.index_of(scene.id) == i - 1 and over
	_turn += 1
	var mine := _turn
	_flow = follows and next.get("flows", false)
	if stay_with_women and id == "sunday_gold":
		_flow = false # the eyes close on their faces
	if not _flow and not at_once and running:
		over = true # nothing more happens behind closed eyes
		await _close_eyes()
		if mine != _turn or not running:
			return
	_set_up(next)
	if not _flow:
		_open_eyes(at_once)


## Stands still where it is. The picture stays; a child who may walk, walks on.
func pause() -> void:
	if not running or paused:
		return
	paused = true
	_hush(true)
	paused_changed.emit(true)


func resume() -> void:
	if not paused:
		return
	paused = false
	_hush(false)
	paused_changed.emit(false)


## On to the next scene. It opens exactly as if this one had been watched.
func skip() -> void:
	if not running:
		return
	var i := Scenes.index_of(scene.id) + 1
	if i < Scenes.ORDER.size():
		var before := over
		over = false # a skipped scene never flows on
		begin(Scenes.ORDER[i].id)
		if not running:
			over = before


## Puts everything back: the garden as it stands open, the valley as it was.
func stop() -> void:
	if not running:
		return
	running = false
	_turn += 1
	set_process(false)
	resume()
	_open_eyes(true)
	_let_go()
	_leave_village()
	for id: String in people:
		people[id].queue_free()
	for id: String in things:
		things[id].queue_free()
	people.clear()
	things.clear()
	if is_instance_valid(garden):
		if lilies:
			lilies.stand_in(false)
			lilies.queue_free()
			birds.queue_free()
		garden.tomb.linen.show()
		garden.show_state("open_garden")
		garden.stone.set_process(false)
		if is_instance_valid(gate.way_back):
			gate.way_back.enabled = true
	lilies = null
	birds = null
	if not gate.inside:
		gate.remembered = {"state": "open_garden"}
	scene = {}
	stopped.emit()


## A finished figure for a place kept free: "risen_jesus" or "angel". It stands
## there in the scenes that need it, facing the way the mark does, and the
## angel's light steps aside for it.
func take_part(role: String, figure: Node3D) -> void:
	figures[role] = figure


## Back to the title in the middle of it: the world goes, and these stay behind.
func _exit_tree() -> void:
	if _holding:
		CameraRig.set_see_through(_saw_through)
		if is_instance_valid(main) and is_instance_valid(main.hud):
			main.hud.show()


# --- The clock -------------------------------------------------------------------

func _process(delta: float) -> void:
	if delta > 1.0:
		delta = 1.0 / 60.0 # the tablet was put away
	if not paused and not over:
		time += delta
		while not _cues.is_empty() and float(_cues[0][0]) <= time:
			(_cues.pop_front()[1] as Callable).call()
		if _during.is_valid():
			_during.call(time)
	if not paused:
		for id: String in people:
			if people[id].visible:
				people[id].step(delta)
		if birds:
			# In the tomb the view hangs where they sit.
			birds.visible = not garden.chamber.inside
			birds.step(delta)
	_move_camera()
	if paused or over:
		return
	var free: bool = scene.kind == Scenes.FREE
	if free and not _touched and guided and _child_took_over():
		_touched = true
	var done: bool = time >= float(scene.seconds)
	if free:
		done = _ends_when.is_valid() and _ends_when.call() or done and guided and not _touched
	if done:
		over = true
		var id: String = scene.id
		scene_over.emit(id)
		if going_on and scene.get("id", "") == id and over:
			var i := Scenes.index_of(id) + 1
			if i < Scenes.ORDER.size():
				begin(Scenes.ORDER[i].id)


## Runs a scene on to its own end, at once: what a skipped scene would have left.
func finish_scene() -> void:
	while not _cues.is_empty():
		(_cues.pop_front()[1] as Callable).call()
	time = scene.seconds
	if _during.is_valid():
		_during.call(time)
	for id: String in people:
		people[id].finish()
	if _light().is_changing():
		_light().show_state(_light().state)
	if is_instance_valid(garden):
		garden.stone.finish()
	_move_camera()


func _at(seconds: float, what: Callable) -> void:
	_cues.append([seconds, what])


func _child_took_over() -> bool:
	return world.player._steering or not Input.get_vector("move_left", "move_right", "move_up", "move_down").is_zero_approx()


func _unhandled_input(event: InputEvent) -> void:
	if running and guided and scene.get("kind") == Scenes.FREE and event.is_pressed() and (event is InputEventMouseButton or event is InputEventScreenTouch):
		_touched = true


# --- Setting a scene ---------------------------------------------------------------

func _set_up(next: Dictionary) -> void:
	scene = next
	time = 0.0
	over = false
	_touched = false
	_cues.clear()
	_during = Callable()
	_ends_when = Callable()
	if paused:
		resume()
	running = true
	set_process(true)
	if not _flow:
		_let_go()
		if next.place == "village":
			_go_to_village()
		else:
			_go_to_garden()
		_only([])
		for id: String in people:
			people[id].hide()
			people[id].look_at_place(null)
		for role: String in figures:
			figures[role].hide()
	call("_" + str(next.id))
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if next.kind == Scenes.WATCH:
		_hold()
	else:
		_let_go()
	if not _flow:
		_move_camera()
		world.settle()
		if next.kind == Scenes.FREE:
			world.rig.arrive()
		else:
			world.rig.snap()
		for id: String in people:
			people[id].step(0.0)
	show_marks = show_marks
	scene_changed.emit(next.id)


func _hold() -> void:
	world.player.stop()
	if not _holding:
		_holding = true
		GameState.push_mode(GameState.Mode.REFLECTION)
		main.hud.hide()
		# These pictures are composed: nothing need melt away before the child.
		_saw_through = CameraRig.see_through_on
		CameraRig.set_see_through(false)


## Back to walking: up from a seat, the camera behind the child again.
func _let_go() -> void:
	var stand: Button = main._stand_button
	if is_instance_valid(stand) and not stand.is_queued_for_deletion():
		stand.pressed.emit()
	_cam = {}
	if _holding:
		_holding = false
		GameState.pop_mode(GameState.Mode.REFLECTION)
		CameraRig.set_see_through(_saw_through)
		world.rig.release_focus()
		main.hud.show()


func _go_to_garden() -> void:
	_leave_village()
	if not gate.inside:
		_moving = true
		gate.enter()
		_moving = false
	if garden != gate.garden: # another picture quality: the old one is gone, and all in it
		garden = gate.garden
		people.clear()
		lilies = null
		for id: String in things.keys():
			if not is_instance_valid(things[id]) or things[id].is_queued_for_deletion():
				things.erase(id)
	if lilies == null:
		lilies = Lilies.new()
		garden.add_child(lilies)
		lilies.build(garden)
		lilies.stand_in(true)
		birds = Birds.new()
		garden.add_child(birds)
		birds.build(Garden.cut)
	birds.still = still
	birds.sleep()
	gate.way_back.enabled = false # the story's own button leads out


func _go_to_village() -> void:
	if gate.inside:
		_moving = true
		gate.leave()
		_moving = false
	if village_light == null:
		village_light = Light.new()
		village_light.still = still
		world.add_child(village_light)
		village_light.build(world)
		village_light.match_quality()
		_their_air = world.rig.camera.environment
	world.rig.camera.environment = village_light.environment
	world.sun.visible = false


func _leave_village() -> void:
	if village_light:
		village_light.queue_free()
		village_light = null
		world.rig.camera.environment = _their_air
		world.sun.visible = true


func _light() -> Light:
	return village_light if village_light else garden.light


func _hush(on: bool) -> void:
	_light().process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if is_instance_valid(garden) and garden.is_inside_tree():
		if on:
			garden.stone.hold()
		elif not over and garden.stone.share > 0.0 and garden.stone.share < 1.0:
			garden.stone.go_on()
		garden.wonders.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _on_setting(key: String) -> void:
	if key != "reduced_motion":
		return
	still = Settings.get_value(key)
	for id: String in people:
		people[id].still = still
		if still:
			people[id].finish()
	if birds:
		birds.still = still
	if village_light:
		village_light.still = still
		if still:
			village_light.show_state(village_light.state)


# --- Closing the eyes ----------------------------------------------------------------

func _close_eyes() -> void:
	if _veiling:
		_veiling.kill()
	_veiling = create_tween()
	_veiling.tween_property(_veil, "color:a", 1.0, 0.05 if still else 0.9)
	await get_tree().create_timer(0.1 if still else 1.0, false).timeout


func _open_eyes(at_once := false) -> void:
	if _veiling:
		_veiling.kill()
	if at_once or still:
		_veil.color.a = 0.0
		return
	_veiling = create_tween()
	_veiling.tween_interval(0.25)
	_veiling.tween_property(_veil, "color:a", 0.0, 1.2)


# --- What scenes are made of -------------------------------------------------------

static func _down(p: Vector3) -> Vector3:
	return Vector3(p.x, Land.floor_at(p.x, p.z) if p.y == 0.0 else p.y, p.z)


## The light this scene opens with. One that runs on has it already.
func _begin_light(id: String, open := false) -> void:
	if _light().state != id or not _flow:
		_light().show_state(id)
	if _light() != garden_light():
		return
	if not _flow:
		garden.rest_stone(open)


func garden_light() -> Light:
	return garden.light if is_instance_valid(garden) else null


func _lighten(id: String, seconds: float) -> void:
	_light().show_state(id, 0.0 if still else seconds)


func _put_child(at: Vector3, deg: float) -> void:
	if _flow:
		return
	world.player.teleport(garden.to_global(_down(at)), deg_to_rad(deg))
	world.player.model.show()


## Shows somebody here. In a scene that runs on, whoever is near already stays.
func _somebody(id: String, at: Vector3, deg: float) -> People:
	if not people.has(id):
		var made := People.new(id)
		garden.add_child(made)
		made.still = still
		people[id] = made
	var it: People = people[id]
	if not (_flow and it.visible and Vector2(it.position.x - at.x, it.position.z - at.z).length() < 0.8):
		it.place(at, deg_to_rad(deg))
		it.feel("gentle")
		if it.has_node("Jar"): # only the scenes that ask for it (_carry)
			(it.get_node("Jar") as Node3D).hide()
	it.show()
	return it


## One of the things in easter_props.gd, made the first time it is asked for.
func _thing(id: String, maker: Callable) -> Node3D:
	if not things.has(id):
		things[id] = maker.call()
	things[id].show()
	return things[id]


## Everything but these is put away.
func _only(wanted: Array) -> void:
	for id: String in things:
		var on := id in wanted
		things[id].visible = on
		for use: Interactable in things[id].find_children("*", "Interactable", true, false):
			use.enabled = on


func _lamp(id: String, at: Vector3, reach := 2.6, power := 0.7) -> Node3D:
	return _thing(id, func() -> Node3D: return Things.lamp(garden, _down(at), reach, power))


## Turns the picture to `point` over `seconds` (at once without).
func _look(point: Vector3, distance: float, pitch: float, yaw: float, seconds := 0.0) -> void:
	var to := {"point": point, "distance": distance, "pitch": pitch, "yaw": yaw}
	if _cam.is_empty() or seconds <= 0.0 or still:
		_cam = {"from": to, "to": to, "start": time, "long": 0.001}
		if still or seconds <= 0.0 and not _flow:
			_move_camera()
			world.rig.snap()
	else:
		_cam = {"from": _picture(), "to": to, "start": time, "long": seconds}


func _picture() -> Dictionary:
	var t := clampf((time - float(_cam.start)) / float(_cam.long), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var a: Dictionary = _cam.from
	var b: Dictionary = _cam.to
	return {"point": (a.point as Vector3).lerp(b.point, t), "distance": lerpf(a.distance, b.distance, t), "pitch": lerpf(a.pitch, b.pitch, t), "yaw": lerpf(a.yaw, b.yaw, t)}


func _move_camera() -> void:
	if _cam.is_empty() or not _holding and scene.get("kind") == Scenes.FREE:
		return
	var p := _picture()
	var room: Node3D = _yard() if scene.place == "village" else garden
	# The pictures are made for a tablet lying down. Held upright it is narrower, so
	# the near ones step back a little and nobody is cut off at the side. Not in the
	# village, where an awning stands behind the picture.
	var screen := get_viewport().get_visible_rect().size
	var narrow := 0.0 if room != garden else clampf(screen.y / maxf(screen.x, 1.0), 1.0, 1.4) - 1.0
	world.rig.focus_on(room.to_global(p.point), p.distance + minf(p.distance, 5.0) * narrow, p.pitch, p.yaw)


func _yard() -> Region:
	return world.regions["chapel"]


## 0 before `from`, 1 after `to`, softly between.
func _share(from: float, to: float) -> float:
	return (1.0 if time >= from else 0.0) if still else smoothstep(from, to, time)


## Walks the child by itself, in a guided walkthrough only.
func _lead(at: Vector3) -> void:
	if guided and not _touched and GameState.is_exploring():
		world.player.walk_to(garden.to_global(_down(at)))


func _lead_to(use: Interactable) -> void:
	if guided and not _touched and GameState.is_exploring() and use.is_available():
		use.action.call()


# --- Good Friday --------------------------------------------------------------------

func _friday_village() -> void:
	gate.make_ready() # while the child looks at the village
	_begin_light("friday_noon")
	_thing("yard_friday", func() -> Node3D:
		var it := Node3D.new()
		it.position = _yard().position
		world.add_child(it)
		Things.yard_cross(it, YARD_CROSS, -0.35, false)
		Things.lamp(it, YARD_CROSS + Vector3(-0.55, 0, 0.5), 2.2, 0.8)
		return it)
	world.player.teleport(_yard().to_global(YARD_CROSS + YARD_CHILD), deg_to_rad(-32))
	_look(YARD_CROSS + Vector3(-2.4, 2.5, 0.0), 8.2, 6.0, -8.0)
	_at(1.0, func() -> void: _look(YARD_CROSS + Vector3(-0.6, 1.4, 0.6), 5.6, 9.0, -9.0, 20.0))
	_at(6.0, func() -> void: _lighten("quiet_friday", 17.0))


func _friday_cross() -> void:
	_begin_light("friday_noon")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_thing("far_cross", func() -> Node3D: return Things.far_cross(garden))
	_put_child(Vector3(-8.5, 0, 0.5), 93)
	_look(Vector3(-8.5, 1.9, 0.6), 8.4, 5.0, 91.0)
	_at(1.0, func() -> void: _look(Vector3(-10.6, 2.35, 0.75), 7.2, 2.0, 93.0, 26.0))
	_at(3.0, func() -> void: _lighten("friday_hush", 11.0))
	_at(19.0, func() -> void: _lighten("friday_evening", 10.0))


func _friday_grove() -> void:
	_begin_light("friday_evening")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_thing("far_cross", func() -> Node3D: return Things.far_cross(garden))
	var place := _olive_seat()
	_family()
	_lamp("lamp_blanket", BLANKET + Vector3(-0.35, 0, -1.55).rotated(Vector3.UP, BLANKET_TURN), 3.4, 0.9)
	_put_child(Vector3(-3.6, 0, 2.6), 60)
	_at(5.0, func() -> void: _lead_to(place))


func _friday_burial() -> void:
	_begin_light("friday_evening", true)
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_lamp("lamp_door", Vector3(-1.45, 0, -7.1), 3.0, 0.9)
	var joseph := _somebody("joseph", Vector3(0.05, 0, -8.55), 180)
	var mary := _somebody("mary_magdalene", Vector3(-2.35, 0, -4.1), -18)
	var other := _somebody("other_mary", Vector3(-1.35, 0, -3.65), -8)
	for woman: People in [mary, other]:
		woman.sit_down(true)
		woman.hands("folded", true)
		woman.feel("concern")
		woman.bow(0.12, true)
	joseph.feel("concern")
	joseph.hands("folded", true)
	_put_child(Vector3(-4.6, 0, -0.9), -28)
	_look(Vector3(-0.2, 1.0, -6.4), 9.0, 9.0, 10.0)
	var stone := garden.stone
	_at(1.0, func() -> void: _look(Vector3(0.3, 1.0, -7.2), 9.9, 8.5, 2.0, 12.0))
	_at(3.0, func() -> void: joseph.walk([Vector3(0.7, 0, -7.55), Vector3(2.5, 0, -7.2), Vector3(4.1, 0, -7.75)], 0.75))
	_at(5.0, func() -> void: mary.look_at_place(Vector3(2.0, 1.3, -8.0)))
	_at(10.0, func() -> void:
		joseph.face(Vector3(0, 0, -8.35))
		joseph.hands("push"))
	_at(12.5, func() -> void: stone.roll_shut(13.0))
	_during = func(t: float) -> void:
		if t > 12.5 and t < 26.4 and joseph.visible and not joseph.is_walking():
			# His hands stay on the rim.
			var x: float = minf(4.1, stone.wheel.position.x + 1.5)
			joseph.position = _down(Vector3(x, 0, -7.95))
			joseph.bow(0.22)
	_at(27.0, func() -> void:
		joseph.bow(0.0)
		joseph.hands("folded")
		joseph.face(Vector3(0, 0, -9.0)))
	_at(29.0, func() -> void:
		joseph.bow(0.5)
		mary.bow(0.4))
	_at(28.0, func() -> void: _look(Vector3(-0.3, 1.0, -6.4), 8.4, 9.0, 16.0, 14.0))
	_at(33.5, func() -> void:
		joseph.bow(0.0)
		joseph.walk([Vector3(2.0, 0, -5.4), Vector3(2.4, 0, -1.4), Vector3(5.0, 0, 2.6), Vector3(9.0, 0, 4.6), Vector3(14.0, 0, 4.8)], 0.95))
	_at(34.0, func() -> void: _lighten("friday_dusk", 24.0))


func _friday_sealed() -> void:
	_begin_light("friday_dusk")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_only(["lamp_door"])
	_lamp("lamp_door", Vector3(-1.45, 0, -7.1), 3.0, 0.9)
	var mary := _somebody("mary_magdalene", Vector3(-2.35, 0, -4.1), -18)
	var other := _somebody("other_mary", Vector3(-1.35, 0, -3.65), -8)
	for woman: People in [mary, other]:
		woman.sit_down(not _flow)
		woman.hands("folded")
		woman.feel("concern")
	_put_child(Vector3(-4.6, 0, -0.9), -28)
	if not _flow:
		_look(Vector3(-0.3, 1.0, -6.4), 8.4, 9.0, 16.0)
	_at(1.0, func() -> void: _look(Vector3(-0.4, 1.9, -6.6), 11.5, 10.0, 8.0, 17.0))
	_at(4.0, func() -> void: other.look_at_place(mary.position + Vector3.UP * 0.9))
	_at(11.0, func() -> void:
		other.look_at_place(null)
		mary.bow(0.35)
		other.bow(0.35))
	if people.has("joseph"):
		_at(6.0, func() -> void: people.joseph.hide())


# --- Saturday -------------------------------------------------------------------------

func _saturday_morning() -> void:
	_begin_light("silver_morning")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_thing("dew", func() -> Node3D: return Things.dew(garden))
	_water_lily()
	_put_child(Vector3(1.5, 0, 0.8), 70)
	_look(LILY + Vector3(0, 0.45, 0), 2.6, 9.0, 24.0)
	_at(5.0, func() -> void: _look(Vector3(0.3, 1.5, -4.4), 11.5, 12.0, 6.0, 15.0))


func _saturday_lily() -> void:
	_begin_light("silver_morning")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_thing("dew", func() -> Node3D: return Things.dew(garden))
	var lily := _water_lily()
	_put_child(Vector3(1.5, 0, 0.8), 70)
	_at(4.0, func() -> void: _lead(Vector3(-0.5, 0, 0.95)))
	_at(8.0, func() -> void: _lead_to(lily))
	_at(16.0, func() -> void: _lead(Vector3(0.4, 0, -4.6)))


func _saturday_evening() -> void:
	_begin_light("saturday_evening")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	var at := Vector3(5.7, 0, 5.3)
	_thing("spices", func() -> Node3D: return Things.spices(garden, _down(at), 0.3))
	_lamp("lamp_lane_1", at + Vector3(-0.75, 0, 0.1), 2.8, 0.9)
	_lamp("lamp_lane_2", at + Vector3(2.6, 0, -2.4), 2.8, 0.8)
	_put_child(at + Vector3(-1.9, 0, -0.9), -100)
	_look(at + Vector3(-0.1, 0.55, -0.3), 3.0, 11.0, 20.0)
	_at(3.5, func() -> void: _look(Vector3(2.9, 1.3, 0.4), 9.6, 11.0, 22.0, 15.0))
	_at(9.0, func() -> void: _lighten("friday_dusk", 11.0))


# --- Resurrection morning ---------------------------------------------------------------

func _sunday_predawn() -> void:
	_begin_light("before_dawn")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	_thing("morning_star", func() -> Node3D: return Things.morning_star(garden))
	_put_child(Vector3(19.2, 0, 4.7), 90)
	_look(Vector3(0.6, 2.6, -7.4), 12.5, 7.0, 4.0)
	_at(1.0, func() -> void: _look(Vector3(0.9, 1.9, -8.0), 8.6, 7.0, -2.0, 21.0))
	for i in 5:
		_at([5.0, 9.0, 12.0, 13.4, 16.0][i], func() -> void: birds.wake(i))
	_at(6.0, func() -> void: AudioService.set_ambience("outdoor", 8.0))
	_at(8.0, func() -> void: _lighten("first_birds", 14.0))


func _sunday_approach() -> void:
	_begin_light("first_birds")
	lilies.show_all(0.0)
	garden.tomb.linen.hide()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(15.6, 0, 4.3), 90)
	var other := _somebody("other_mary", Vector3(16.5, 0, 5.2), 90)
	for woman: People in [mary, other]:
		woman.hands("folded", true)
		woman.feel("concern")
	_carry(mary)
	_carry(other)
	_put_child(Vector3(19.2, 0, 4.7), 90)
	# They walk ahead, and wait at the bend for whoever comes along.
	var legs := [[Vector3(12.6, 0, 4.5), Vector3(13.4, 0, 5.4)], [Vector3(6.7, 0, 3.5), Vector3(7.7, 0, 4.4)]]
	var gone := [0]
	_during = func(t: float) -> void:
		if gone[0] >= legs.size() or mary.is_walking() or t < 2.5:
			return
		var here := garden.to_local(world.player.global_position)
		if gone[0] == 0 or here.x - mary.position.x < 4.6:
			mary.walk([legs[gone[0]][0]], 0.85)
			other.walk([legs[gone[0]][1]], 0.85)
			gone[0] += 1
	_ends_when = func() -> bool:
		var here := garden.to_local(world.player.global_position)
		return here.x < 4.6 and gone[0] >= legs.size() and not mary.is_walking()
	_at(4.5, func() -> void: _lead(Vector3(15.2, 0, 4.7)))
	_at(12.0, func() -> void: _lead(Vector3(10.4, 0, 4.9)))
	_at(24.0, func() -> void: _lead(Vector3(3.4, 0, 1.6)))


func _sunday_stone() -> void:
	_begin_light("first_birds")
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(6.7, 0, 3.5), 40)
	var other := _somebody("other_mary", Vector3(7.7, 0, 4.4), 45)
	for woman: People in [mary, other]:
		woman.hands("folded", true)
		woman.feel("concern")
		_carry(woman)
	_put_child(WITNESS, -28)
	_look(Vector3(0.7, 1.75, -7.4), 11.0, 8.0, 2.0)
	var angel := _angel()
	var rest: Vector3 = Garden.MARKS.angel_on_stone[0] + Vector3(0, 0.72, 0.12)
	var stone := garden.stone
	_during = func(t: float) -> void:
		_tremble(smoothstep(4.0, 5.5, t) * (1.0 - smoothstep(8.5, 12.0, t)))
		var beside := Vector3(stone.wheel.position.x - 1.0, 1.35, -7.95)
		var down := _share(6.0, 11.0)
		var up := _share(26.0, 30.0)
		angel.position = Vector3(1.4, 7.6, -5.4).lerp(beside, down).lerp(rest, up)
		angel.visible = t >= 6.0 and not figures.has("angel")
		_shine(angel, _share(6.0, 9.0))
	_at(5.0, func() -> void:
		for woman: People in [mary, other]:
			woman.hands("heart")
			woman.feel("wonder")
			woman.look_at_place(Vector3(1.2, 2.2, -8.0)))
	_at(6.0, func() -> void: _look(Vector3(0.7, 1.6, -8.2), 10.0, 8.0, -2.0, 9.0))
	_at(13.0, func() -> void: stone.roll_away(12.0))
	_at(25.5, func() -> void:
		_look(Vector3(0.7, 1.85, -8.2), 9.6, 6.0, -2.0, 9.0)
		_figure("angel", true))


func _sunday_news() -> void:
	_begin_light("first_birds", true)
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(6.7, 0, 3.5), 40)
	var other := _somebody("other_mary", Vector3(7.7, 0, 4.4), 45)
	for woman: People in [mary, other]:
		_carry(woman)
		woman.look_at_place(null)
	# They stand as in the painting: Mary Magdalene on the right.
	_put_child(WITNESS, -28)
	var angel := _angel()
	angel.position = Garden.MARKS.angel_on_stone[0] + Vector3(0, 0.72, 0.12)
	angel.visible = not figures.has("angel")
	_shine(angel, 1.0)
	_figure("angel", true)
	if not _flow:
		_look(Vector3(0.7, 1.85, -8.2), 9.6, 6.0, -2.0)
	_at(0.5, func() -> void:
		_look(Vector3(0.9, 1.3, -6.0), 8.4, 9.0, 26.0, 7.0)
		mary.hands("folded")
		other.hands("folded")
		mary.walk([Vector3(3.6, 0, 0.7), Vector3(1.9, 0, -2.5), Vector3(0.8, 0, -4.9)], 1.35)
		other.walk([Vector3(3.6, 0, 1.6), Vector3(0.9, 0, -2.3), Vector3(-0.35, 0, -5.1)], 1.35))
	_at(10.5, func() -> void:
		var up := Vector3(2.3, 2.9, -8.8)
		for woman: People in [mary, other]:
			woman.look_at_place(up)
			woman.hands("heart")
			woman.feel("concern"))
	_at(11.0, func() -> void: _look(Vector3(0.1, 1.45, -6.4), 7.2, 7.0, 28.0, 8.0))
	_at(15.5, func() -> void:
		mary.feel("wonder")
		other.feel("wonder"))
	_at(18.5, func() -> void:
		var door := Vector3(0, 1.0, -11.0)
		mary.look_at_place(door)
		other.look_at_place(door)
		mary.walk([MARY_BY_DOOR if stay_with_women else Vector3(0.95, 0, -6.6)], 0.7)
		other.walk([OTHER_BY_DOOR if stay_with_women else Vector3(-0.75, 0, -6.9)], 0.7))
	if stay_with_women:
		_at(18.0, func() -> void:
			_only_glow(angel)
			# Side by side from the first moment, so neither hides the other.
			mary.place(MARY_BY_DOOR + Vector3(0.3, 0, 0.75), 0.0)
			other.place(OTHER_BY_DOOR + Vector3(0.3, 0, 0.75), 0.0)
			_look(Vector3(-0.6, 0.95, -7.6), 4.6, 4.0, 42.0)
			_look(Vector3(-0.45, 0.95, -7.9), 4.1, 4.0, 38.0, 9.0))
	_at(22.0, func() -> void:
		mary.face(Vector3(0, 0, -11.0))
		other.face(Vector3(0, 0, -11.0))
		other.bow(0.18))


func _sunday_first_light() -> void:
	_begin_light("first_birds", true)
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", MARY_BY_DOOR if stay_with_women else Vector3(0.95, 0, -6.6), 0)
	var other := _somebody("other_mary", OTHER_BY_DOOR if stay_with_women else Vector3(-0.75, 0, -6.9), 0)
	for woman: People in [mary, other]:
		_carry(woman)
		woman.bow(0.0)
		woman.hands("heart")
		woman.feel("wonder")
	_put_child(WITNESS, -28)
	var angel := _angel()
	angel.position = Garden.MARKS.angel_on_stone[0] + Vector3(0, 0.72, 0.12)
	if stay_with_women:
		_only_glow(angel)
	_during = func(_t: float) -> void:
		angel.visible = time < 8.0 and not figures.has("angel")
		_shine(angel, 1.0 - _share(1.0, 7.0))
	if not _flow:
		if stay_with_women:
			_look(Vector3(-0.45, 0.95, -7.9), 4.1, 4.0, 38.0)
		else:
			_look(Vector3(0.4, 1.2, -7.6), 6.0, 7.0, 14.0)
	_at(0.4, func() -> void:
		# Aside, so the morning can come in.
		mary.walk([Vector3(-1.75, 0, -6.95) if stay_with_women else Vector3(1.75, 0, -6.6)], 0.6)
		other.walk([Vector3(-1.5, 0, -5.7) if stay_with_women else Vector3(-1.75, 0, -6.95)], 0.6)
		_look(Vector3(0.05, 0.95, -10.6), 4.1, 8.0, 3.0, 9.0))
	_at(2.5, func() -> void: _lighten("first_light", 13.0))
	_at(3.0, func() -> void:
		mary.face(Vector3(0, 0, -9.6))
		other.face(Vector3(0, 0, -9.6))
		_figure("angel", false))
	_at(12.0, func() -> void: _look(Vector3(-0.08, 0.82, -12.4), 3.0, 8.0, 0.0, 10.0))


func _sunday_empty_tomb() -> void:
	_begin_light("first_light", true)
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(2.0, 0, -6.4), 30)
	var other := _somebody("other_mary", Vector3(-1.95, 0, -6.7), -30)
	for woman: People in [mary, other]:
		woman.hands("heart", true)
		woman.feel("wonder")
	_put_child(Vector3(0.1, 0, -6.1), 0)
	_at(2.5, func() -> void: _lead(Vector3(-0.1, 0, -11.2)))
	_at(20.0, func() -> void: _lead(Vector3(0.1, 0, -6.4)))


## The heart of it. Long, quiet, and told by their faces. His own place is kept
## free: no light, no outline, nothing that could be taken for him.
func _sunday_meeting() -> void:
	_begin_light("first_light", true)
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(-0.35, 0, -5.9), 180)
	var other := _somebody("other_mary", Vector3(0.75, 0, -6.2), 180)
	var face := JESUS + Vector3.UP * 1.62
	for woman: People in [mary, other]:
		woman.feel("wonder")
		woman.hands("heart", true)
	_put_child(Vector3(0.2, 0, 2.5), -92)
	_kept_place()
	_figure("risen_jesus", true)
	_look(Vector3(1.4, 1.2, -3.0), 7.4, 9.0, 30.0)
	_at(0.8, func() -> void:
		_lighten("resurrection_morning", 26.0)
		_look(Vector3(1.6, 1.15, 0.6), 5.9, 6.0, 46.0, 5.5) # the child who watches stands left of them
		mary.walk([Vector3(1.0, 0, -2.6), Vector3(2.75, 0, 0.55)], 1.75)
		other.walk([Vector3(1.9, 0, -2.6), Vector3(3.6, 0, -0.15)], 1.7))
	# They stop. They look up.
	_at(6.2, func() -> void:
		mary.face(JESUS)
		other.face(JESUS)
		mary.look_at_place(face)
		other.look_at_place(face)
		mary.feel("concern")
		other.feel("wonder"))
	_at(8.0, func() -> void: _look(Vector3(3.15, 1.24, 0.25), 2.75, 3.0, 46.0, 9.0))
	_at(12.5, func() -> void: mary.feel("wonder"))
	_at(18.0, func() -> void: mary.feel("joy"))
	_at(20.5, func() -> void: other.feel("joy"))
	# They come to him, and kneel.
	_at(23.0, func() -> void:
		mary.walk([Vector3(3.62, 0, 1.85)], 0.7)
		other.walk([Vector3(4.35, 0, 1.25)], 0.7)
		if stay_with_women:
			_look(Vector3(3.95, 0.85, 1.5), 2.8, 6.0, 40.0, 8.0)
		else:
			_look(Vector3(3.75, 0.85, 1.4), 3.9, 8.0, 40.0, 9.0))
	_at(27.0, func() -> void:
		mary.face(JESUS)
		other.face(JESUS)
		mary.kneel()
		other.kneel())
	_at(29.0, func() -> void:
		mary.hands("feet")
		other.hands("feet")
		mary.look_at_place(null)
		other.look_at_place(null)
		mary.bow(0.55)
		other.bow(0.45))
	if stay_with_women:
		_at(31.0, func() -> void: _look(Vector3(3.98, 0.8, 1.55), 2.05, 5.0, 40.0, 12.0))
	else:
		_at(33.0, func() -> void: _look(Vector3(3.3, 1.1, 0.2), 7.0, 7.0, 24.0, 14.0))
	# And look up at him again.
	_at(46.0, func() -> void:
		mary.bow(0.0)
		other.bow(0.0)
		mary.hands("heart")
		other.hands("heart")
		mary.look_at_place(face)
		other.look_at_place(face)
		if stay_with_women:
			_look(Vector3(3.98, 0.95, 1.55), 1.95, 2.0, 38.0, 9.0)
		else:
			_look(Vector3(3.85, 0.85, 1.35), 3.0, 4.0, 44.0, 10.0))
	if stay_with_women:
		# On their feet by the time the painting goes, and only their faces.
		_at(57.0, func() -> void:
			mary.stand()
			other.stand()
			_look(Vector3(3.95, 1.38, 1.5), 2.5, 2.0, 34.0)
			_look(Vector3(3.95, 1.4, 1.5), 2.1, 1.0, 36.0, 12.0))
		return
	_at(60.0, func() -> void:
		mary.stand()
		other.stand()
		_look(Vector3(3.6, 1.3, 0.8), 6.0, 7.0, 34.0, 8.0))


func _sunday_gold() -> void:
	_begin_light("resurrection_morning", true)
	lilies.show_all(0.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var mary := _somebody("mary_magdalene", Vector3(3.62, 0, 1.85), -60)
	var other := _somebody("other_mary", Vector3(4.35, 0, 1.25), -80)
	_put_child(Vector3(0.2, 0, 2.5), -92)
	for woman: People in [mary, other]:
		woman.stand()
		woman.bow(0.0)
		woman.feel("joy")
		woman.look_at_place(null)
		woman.hands("")
	_figure("risen_jesus", false)
	if things.has("kept_place"):
		things.kept_place.hide()
	if not _flow:
		_look(Vector3(3.6, 1.3, 0.8), 6.0, 7.0, 34.0)
	_at(0.3, func() -> void:
		mary.walk([Vector3(5.6, 0, 3.3), Vector3(8.0, 0, 4.3), Vector3(12.0, 0, 4.9), Vector3(20.0, 0, 4.8)], 2.0)
		other.walk([Vector3(5.6, 0, 2.6), Vector3(8.0, 0, 3.5), Vector3(12.0, 0, 4.1), Vector3(20.0, 0, 4.2)], 2.05)
		_look(Vector3(0.9, 1.4, -2.4), 13.5, 13.0, 16.0, 10.0))
	_at(3.0, func() -> void: _lighten("golden_morning", 13.0))
	_at(12.0, func() -> void:
		mary.hide()
		other.hide())


func _sunday_lilies() -> void:
	_begin_light("golden_morning", true)
	garden.tomb.linen.show()
	birds.all_awake()
	lilies.show_all(0.0)
	_put_child(Vector3(0.2, 0, 2.5), -92)
	if _flow:
		for id: String in people:
			people[id].hide()
	_look(Vector3(-2.65, 0.55, -7.2), 2.3, 9.0, 24.0, 4.0)
	_during = func(_t: float) -> void:
		lilies.show_wave(0, _share(2.5, 10.0))
		lilies.show_wave(1, _share(9.0, 15.0))
		lilies.show_wave(2, _share(11.0, 17.0))
	_at(8.5, func() -> void: _look(Vector3(0.2, 1.2, -4.6), 10.5, 12.0, 4.0, 12.0))


func _sunday_village() -> void:
	_begin_light("golden_morning")
	_thing("yard_easter", func() -> Node3D:
		var it := Node3D.new()
		it.position = _yard().position
		world.add_child(it)
		Things.yard_cross(it, YARD_CROSS, -0.35, true)
		Things.table(it, YARD_TABLE, 0.2)
		var folk := Family.household()
		for i in mini(folk.size(), 3):
			var who := _relative(folk[i], it)
			who.position = YARD_TABLE + Vector3([-0.85, 0.15, 1.75][i], 0, [-1.0, -1.05, 0.0][i])
			who.rotation.y = [PI - 0.1, PI - 0.35, PI - 0.9][i]
			who.animate(0.0, 0.0, true)
			who.set_expression("joy")
		return it)
	world.player.teleport(_yard().to_global(YARD_CROSS + YARD_CHILD), deg_to_rad(-32))
	_look(YARD_CROSS + Vector3(-0.5, 1.3, 0.5), 5.2, 9.0, -8.0)
	_at(1.5, func() -> void: SoundSpot.once(_yard(), "bells", Vector3(0, 7.0, -2.0), 140.0, -3.0))
	_at(5.0, func() -> void: _look(Vector3(0.7, 1.65, 8.4), 8.2, 9.0, -5.0, 14.0))


func _afterwards() -> void:
	_begin_light("open_garden", true)
	lilies.show_all(1.0)
	garden.tomb.linen.show()
	birds.all_awake()
	var place := _olive_seat()
	_put_child(Vector3(2.4, 0, -0.2), 20)
	_at(3.0, func() -> void: _lead(Vector3(0.0, 0, -11.0)))
	_at(17.0, func() -> void: _lead(Vector3(0.6, 0, -4.4)))
	_at(25.0, func() -> void: _lead(Vector3(-4.9, 0, -0.6)))
	_at(32.0, func() -> void: _lead_to(place))


# --- The parts they share -----------------------------------------------------------------

## A blanket under the old olive tree, to sit on with whoever is there.
func _olive_seat() -> Interactable:
	var it := _thing("blanket", func() -> Node3D:
		var made := Things.blanket(garden, _down(BLANKET), BLANKET_TURN)
		var use := Interactable.create(made, Vector3(0.35, 0, 0.45), "Sit under the olive tree", func() -> void:
			main.take_seat(made.to_global(Vector3(0.35, 0.05, 0.45)), BLANKET_TURN + PI + 0.5, true, made.to_global(Vector3(0, 0.75, 0.2)), 4.6, 12.0, 26.0), 0.8, 0.8)
		use.is_seat = true
		use.reach = 1.8
		use.icon = "leaf"
		use.tap_box(Vector3(0, 0.1, 0), Vector3(2.0, 0.3, 2.6))
		return made)
	var use: Interactable = it.find_children("*", "Interactable", true, false)[0]
	use.enabled = true
	Interaction.register(use)
	return use


## The child's own household, as they look at home. With nobody there yet, the
## blanket and the lamp are for the child alone. Never a second neighbour.
func _family() -> void:
	if things.has("family"):
		things.family.queue_free()
		things.erase("family")
	_thing("family", func() -> Node3D:
		var it := Node3D.new()
		it.name = "EasterFamily"
		it.position = _down(BLANKET)
		it.rotation.y = BLANKET_TURN
		garden.add_child(it)
		var spots := [[Vector3(-0.45, 0.05, 0.25), PI + 0.15], [Vector3(-0.2, 0.05, -0.75), PI - 0.2], [Vector3(0.6, 0.05, -0.6), PI + 0.1]]
		var folk := Family.household()
		for i in mini(folk.size(), spots.size()):
			var who := _relative(folk[i], it)
			who.position = spots[i][0]
			who.rotation.y = spots[i][1] + 0.5
			who.seat_pose(0.0, true, 1.0)
			who.animate(0.0, 0.0, true)
			who.set_expression("gentle")
		return it)


static func _relative(person: Dictionary, parent: Node3D) -> CharacterModel:
	var who := CharacterModel.new().build(Family.portrait(person.style))
	parent.add_child(who)
	StaticBatch.mark_live(who)
	return who


## The lily the child may water. It does not open for it: it opens tomorrow.
func _water_lily() -> Interactable:
	var it := _thing("water_lily", func() -> Node3D:
		var made := Node3D.new()
		made.name = "WaterLily"
		made.position = _down(LILY)
		garden.add_child(made)
		CraftedProps.watering_can(made, Vector3(1.05, 0, 0.55), 0.9)
		var use := Interactable.create(made, Vector3(0.75, 0, 0.35), "Water the lily", _water, 0.6, 0.9)
		use.icon = "water"
		use.reach = 1.6
		return made)
	var use: Interactable = it.find_children("*", "Interactable", true, false)[0]
	use.enabled = true
	Interaction.register(use)
	return use


func _water() -> void:
	var bed: Node3D = things.water_lily
	if bed.has_node("Pouring"):
		return
	world.player.stop()
	world.player.rotation.y = atan2(world.player.global_position.x - bed.global_position.x, world.player.global_position.z - bed.global_position.z)
	AudioService.play("place")
	if still:
		return
	var pour := Node3D.new()
	pour.name = "Pouring"
	bed.add_child(pour)
	preload("res://scripts/world/friendship_garden.gd").sprinkle(pour, pour.tree_exiting)
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
		if is_instance_valid(pour):
			pour.queue_free())


## A jar of spices in her hands, for this scene.
func _carry(woman: People) -> void:
	if woman.has_node("Jar"):
		(woman.get_node("Jar") as Node3D).show()
		return
	var work := preload("res://scripts/world/resurrection/stone_work.gd").new(true)
	Things.jar(work, Vector3.ZERO, 0.82, Things.CLAY if woman.who == "mary_magdalene" else Color("d8c2a0"))
	var jar := Garden.Rock.show(woman, work.mesh(), "Jar", false)
	jar.position = Vector3(0.0, 0.98, -0.30) * woman.model._height


func _angel() -> Node3D:
	var it := _thing("angel", func() -> Node3D:
		var made := Things.angel_light(garden)
		Things.label(made, Vector3(0, 1.15, 0), "The angel: a light until the final art")
		return made)
	it.visible = false
	for i in 2:
		(it.get_child(i) as Node3D).show()
	return it


## Its light on the rock stays; the light itself is no longer seen.
func _only_glow(angel: Node3D) -> void:
	for i in 2:
		(angel.get_child(i) as Node3D).hide()


func _shine(angel: Node3D, much: float) -> void:
	for i in 2:
		var m: StandardMaterial3D = ((angel.get_child(i) as MeshInstance3D).mesh as QuadMesh).material
		m.albedo_color.a = [0.34, 0.6][i] * much * (1.0 if still else 0.94 + 0.06 * sin(time * 1.7))
	(angel.get_node("Shine") as OmniLight3D).light_energy = 1.15 * much


## The leaves tremble. That is all we show of the earthquake.
func _tremble(much: float) -> void:
	if still:
		much = 0.0
	if much == 0.0 and _seen_leaves == 0.0:
		return
	_seen_leaves = much
	var light := garden.light
	for m: ShaderMaterial in light._breezes:
		m.set_shader_parameter("sway", light._breezes[m] * (float(light._now.breeze) + 2.6 * much))


func _kept_place() -> void:
	_thing("kept_place", func() -> Node3D:
		var it := Node3D.new()
		it.name = "KeptPlace"
		it.position = _down(JESUS)
		garden.add_child(it)
		Things.label(it, Vector3(0, 1.75, 0), "The risen Jesus stands here")
		return it)


func _figure(role: String, on: bool) -> void:
	if not figures.has(role):
		return
	var it: Node3D = figures[role]
	if it.get_parent() != garden:
		if it.get_parent():
			it.get_parent().remove_child(it)
		garden.add_child(it)
	var mark: Array = Garden.MARKS["angel_on_stone" if role == "angel" else role]
	it.position = _down(mark[0])
	it.rotation.y = deg_to_rad(mark[1])
	it.visible = on
