extends Node3D
## On dry cobbles the three friends play catch, show a lap of the chalk
## parade or follow in any order the child chooses. No separate game mode.

const Route := preload("res://scripts/world/parade_route.gd")
const Chalk := preload("res://scripts/world/parade_chalk.gd")
const Company := preload("res://scripts/world/parade_company.gd")
## One chalk picture more after each finished parade, all of them at a
## festival. Where they stand comes from the loop round the fountain
## (Route.pictures), spaced for however many there are today.
const STEPS := ["Step on the sun", "Step on the heart", "Step on the star", "Step on the flower", "Step on the paw", "Step on the butterfly", "Step on the moon", "Step on the fish"]
const ICONS := ["sun", "heart", "wonder", "flower", "dog", "bug", "moon", "fish"]
const SUN := Route.SUN
const GAP := 0.87
## Looking down over the loop, so the pictures beyond the fountain show.
const FEAST_VIEW := {"pitch": 42.0, "distance": 12.5, "height": 1.25}
const VIEW := {"pitch": 40.0, "distance": 9.4, "height": 1.6}

@onready var world := get_parent() as World
@onready var square: HideAndSeek = world.regions.village.get_node("HideAndSeek")

var leading := false
var company := Company.new()
var count := 3
var festival := false
var touring := false
var _prize := {}
var _flags: Array[Node3D] = []
var _starts: Array[Transform3D] = []
var _next_note := 0.0
var _note := 0
var _roads: Array[String] = []
var _leg := -1
var _celebration := preload("res://scripts/world/parade_festival.gd").new()
var _mask := 0
var _homeward := false
var _outside := false
var ball := preload("res://scripts/world/playground_ball.gd").new()
var _catch_rest := 0.0
var _stood := 0.0 # how long the child has been watching
var _friends: Array[Wanderer] = []
var _bystanders: Array[Wanderer] = []
var _bodies: Array[StaticBody3D] = []
var _pictures: Array[MeshInstance3D] = []
var steps: Array[Interactable] = []
## Where today's pictures are (village-local), the sun first.
var spots: Array[Vector3] = []
var _demo_path: Array[Vector3] = []
var _shortcut := Interactable.new()
var _seek_first := false
var _demo := -1
var _demo_left := 0.0
var _shown := false
var _invited := false
var _rest := 0.0
var _trail: Array[Vector3] = []
var _visited := 0
var _action := -1
var _beat := 0.0


func _ready() -> void:
	global_position = square.global_position
	add_child(ball)
	# Tom leads the others past the sun when they demonstrate.
	for i: int in [2, 1, 0]:
		var w := square.friends[i]
		_friends.append(w)
		for child in w.get_children():
			if child is StaticBody3D:
				_bodies.append(child)
	for child in square.get_parent().get_children():
		if child is Wanderer and child.gait == "walk":
			_bystanders.append(child)
	for i in STEPS.size():
		var pic := Chalk.new().draw(i)
		add_child(pic)
		_pictures.append(pic)
		var step := Interactable.create(self, SUN, STEPS[i], _step.bind(i), 0.68, 0.44)
		step.reach = 1.65
		step.icon = ICONS[i]
		steps.append(step)
	# One suggestion on the HUD. The chalk itself still takes any order.
	steps[0].add_to_group("square_game")
	_shortcut.reach = 0.2
	add_child(_shortcut)
	Days.day_started.connect(_morning)
	Interaction.interacted.connect(_interacted)
	_morning(Days.current_day)


func _morning(day: int) -> void:
	_stop()
	_prize = Route.prize(day)
	festival = day in Company.FEASTS or not _prize.is_empty()
	count = STEPS.size() if festival else mini(STEPS.size(), 3 + Company.completed_before(day))
	spots = Route.pictures(count, festival)
	# Tom shows the way round: from the sun a little way along the loop.
	_demo_path.assign(Route.pictures(10, festival).slice(0, 3))
	for i in steps.size():
		var at: Vector3 = spots[i] if i < count else SUN
		steps[i].position = at
		_pictures[i].position = at + Vector3.UP * 0.069
		steps[i].visible = i < count
		_pictures[i].visible = i < count
	_catch_rest = 0.0
	_rest = 0.0
	_shown = false
	_invited = false
	_seek_first = false
	var letter := Content.get_invitation(str(Days.definition().get("invitation", "")))
	for job in TodaysWork.jobs(letter):
		if job.get("fact") == "play.hide_seek_day":
			_seek_first = true
	visible = festival or (Days.weekday(day) not in ["saturday", "sunday"] and not Days.raining(day) and Days.winter_snow() == 0.0)
	set_physics_process(visible)
	# Passers-by leave the pictures free for the child to hop onto.
	Wanderer.keep_clear.clear()
	if visible:
		for i in count:
			Wanderer.keep_clear.append(to_global(spots[i]))
	visible = visible and _free()


func _free() -> bool:
	if touring:
		return true
	if not square.is_out() or square.playing or square.at_lunch or (Interaction.playing() and not leading):
		return false
	# Gathering at the sun is an entry condition only. Children following
	# the far side of the fountain can be over seven metres from it.
	if leading:
		return true
	if _seek_first and int(WorldState.get_fact("play.hide_seek_day", -1)) != Days.current_day:
		return false
	for w in _friends:
		if w.is_visiting() or w.position.distance_to(SUN) > 5.6:
			return false
	return true


func _interacted(it: Interactable) -> void:
	if it not in steps and it != _shortcut:
		if _demo >= 0 or ball.visible:
			_stop()
		_rest = 7.0


## The chalk picture a finger means, null for none. A passing friend should
## never intercept a tap on one.
func picture_at(origin: Vector3, direction: Vector3) -> Interactable:
	var point = Plane(Vector3.UP, global_position.y + 0.069).intersects_ray(origin, direction)
	if point != null:
		for i in count:
			if steps[i].global_position.distance_to(point) < 0.85:
				return steps[i]
	return null


func tap_picture(origin: Vector3, direction: Vector3) -> bool:
	var picture := picture_at(origin, direction)
	# A second tap on a small (already visited) picture shouldn't
	# redirect a walk to the ground, or count the same picture twice.
	if picture and picture.is_available():
		_step(steps.find(picture))
	return picture != null


func _step(i: int) -> void:
	if touring or not is_physics_processing() or not _free():
		return
	if not leading:
		if i != 0 or not Interaction.begin_play(_leave, [_shortcut]):
			return
		_put_away()
		if _demo < 0:
			_gather()
		_demo = -1
		leading = true
		_homeward = false
		_outside = false
		company.gather(self, world.regions.village, count - 3, festival)
		add_to_group("leading_parade")
		world.rig.push_zone(FEAST_VIEW if festival else VIEW)
		# From above, Tom is often just behind the child. Leave room for
		# both heads under his speech bubble as they round the corner.
		_friends[0].set_meta(&"speaker_height", 1.17)
		_shown = true
		_invited = true
		_trail.clear()
		_trail.append(_child())
		for j in count:
			steps[j].enabled = true
			steps[j].prompt = STEPS[j]
		_suggest()
		if not _prize.is_empty() and not World.is_open(_prize):
			_say(tr("Tom: Lead us around the village to open the road to %s!") % tr(_prize.name))
		elif festival:
			_say(tr("Tom: Everyone’s here! Let’s lead the festival parade!"))
		elif count > 3:
			_say(tr("Tom: Can you find the new pictures? We’ll follow you!"))
		else:
			_say(tr("Tom: Pick any big picture! We’ll follow!"))
	world.player.walk_to(to_global(spots[i]))


func _suggest() -> void:
	if Interaction.focused == _shortcut:
		Interaction.clear_focus()
	for i in steps.size():
		if steps[i].enabled:
			_shortcut.prompt = steps[i].prompt
			_shortcut.icon = steps[i].icon
			_shortcut.action = steps[i].action
			return


func _child() -> Vector3:
	var p := to_local(world.player.global_position)
	return Vector3(p.x, p.y if touring else 0.0, p.z)


func _physics_process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	var p := _child()
	var distance := p.distance_squared_to(SUN)
	if distance > 16.0 * 16.0 and not leading and _demo < 0 and not ball.visible:
		return
	visible = _free()
	if not visible or not GameState.is_exploring() or world.mood != "outdoor":
		if (leading or _demo >= 0 or ball.visible) and (not visible or GameState.mode() != GameState.Mode.MENU):
			_stop()
		return
	_catch_rest = maxf(0.0, _catch_rest - delta)
	if touring:
		_tour(delta, p)
		return
	if leading:
		_shortcut.enabled = _visited < _goal()
		_shortcut.position = p
		# Wait on the cobbles if the child takes a wide turn. The same
		# illustrated shortcut can bring them back, with no time limit.
		if not Route.in_parade_area(p, festival):
			if _visited == _goal():
				_stop()
			elif not Route.in_parade_area(p, festival, 3.0):
				_leave(false)
			elif not _outside:
				_outside = true
				_say(tr("Tom: Tap the picture to come back!"))
			return
		_outside = false
		# The animals follow in the friends' footsteps round the loop.
		company.march(delta, p, _behind)
		_record(p)
		_beat += delta
		for i in steps.size():
			if steps[i].enabled and i < count and p.distance_squared_to(spots[i]) < 0.7 * 0.7:
				_land(i)
		if _visited == _goal() and _beat > (4.0 if festival else 1.8):
			_stop()
			return
	elif world.player.approaching():
		if _demo >= 0 or ball.visible:
			_stop()
		return
	elif _demo < 0:
		if ball.visible and not _can_play_catch(p):
			_put_away()
			_rest = 2.5
		if _rest > 0.0 or Gifts.count() > 0:
			return
		if _catch_rest == 0.0 and not ball.visible and _can_play_catch(p):
			ball.begin(_friends)
		if ball.visible:
			ball.guest = _watching(delta, p)
			if ball.step(delta):
				_put_away()
		elif not _shown and p.z > 4.0 and distance < 10.0 * 10.0:
			_shown = true
			if not Settings.get_value("reduced_motion") and distance > 3.3 * 3.3 and not Interaction.focused:
				_gather()
				_demo = 0
				_demo_left = 7.0
		if not _invited and distance < 5.5 * 5.5 and not Interaction.focused:
			var main := world.get_parent() as Main
			if main and main.hud and main.hud.caption_text().is_empty() and not AudioService.is_speaking():
				_invited = true
				if not _prize.is_empty() and not World.is_open(_prize):
					_say(tr("Tom: Today’s parade opens the road to %s! Tap the sun.") % tr(_prize.name))
				else:
					_say(tr("Tom: Want to lead our parade? Start at the chalk sun!"))
		if _demo < 0:
			return
	if _demo >= 0:
		# Give someone approaching to talk or give flowers a stationary target.
		_demo_left -= delta
		if Gifts.count() > 0 or Interaction.focused or _demo_left <= 0 or distance > 12.0 * 12.0:
			_stop()
			return
		if _friends[0].position.distance_to(_demo_path[_demo]) < 0.32:
			_demo += 1
			if _demo >= _demo_path.size():
				_stop()
				return
	_march(delta, p)


## A passer-by can watch, walk on, or go straight to a friend. No
## collision exceptions or changes to the player's camera during catch.
func _can_play_catch(p: Vector3) -> bool:
	if Gifts.count() > 0 or Settings.get_value("reduced_motion"):
		return false
	var target := world.player._pending_use
	if is_instance_valid(target) and square.is_ancestor_of(target):
		return false
	if p.distance_squared_to(SUN) > 12.0 * 12.0:
		return false
	for i in _friends.size():
		var w := _friends[i]
		if w._face_player > 0 or w.position.distance_squared_to(p) < 1.8 * 1.8:
			return false
		if p.distance_squared_to(ball.MARKS[i]) < 1.8 * 1.8:
			return false
		if not ball.visible and (not w.is_processing() or w.position.distance_to(ball.MARKS[i]) > 2.1):
			return false
	return true


## The child, once they have stood still and near for a moment.
func _watching(delta: float, p: Vector3) -> Player:
	var child := world.player
	if child.velocity.length_squared() > 0.05 or is_instance_valid(child._pending_use) or p.distance_to(ball.MARKS[0].lerp(ball.MARKS[1], 0.5)) > 5.6:
		_stood = 0.0
		return null
	_stood += delta
	return child if _stood > 1.2 else null


func _put_away() -> void:
	if ball.visible:
		ball.finish()
		_catch_rest = 20.0


func _gather() -> void:
	# A tight turn can double back through the line. Let the child through
	# and have their friends step aside, leaving all tap areas in service.
	for body in _bodies:
		world.player.add_collision_exception_with(body)
	for w in _friends:
		w.set_process(false)
		w.model.set_expression("joy")


func _leave(stop_walking := true) -> void:
	if stop_walking:
		world.player.stop()
	var finished := not touring and _visited == _goal()
	_stop()
	if not finished:
		_say(tr("Tom: We can play again at the sun!"))


func _stop() -> void:
	if touring:
		_end_tour(true)
	_put_away()
	if leading or _demo >= 0:
		# Give the children a chance to settle and respond to the player
		# before a new game claims their movement on the next physics tick.
		_catch_rest = maxf(_catch_rest, 8.0)
		for body in _bodies:
			world.player.remove_collision_exception_with(body)
		for w in _friends:
			w.set_process(true)
			w.model.gesture(0.0)
			w.model.position.y = 0.0
			w.model.look_at_point(null)
			w.model.set_expression("smile")
		if leading:
			Interaction.end_play(_leave)
			company.dismiss()
			remove_from_group("leading_parade")
			world.rig.pop_zone(FEAST_VIEW if festival else VIEW)
			_friends[0].set_meta(&"speaker_height", HideAndSeek.FRIENDS[2][1].height)
			world.player.model.gesture(0.0)
			world.player.model.position.y = 0.0
	leading = false
	_shortcut.enabled = false
	_demo = -1
	_action = -1
	_visited = 0
	for i in steps.size():
		steps[i].enabled = i == 0
		_pictures[i].scale = Vector3.ONE
	steps[0].prompt = "Lead the parade"


## Keep enough footsteps for the last friend or animal. Sampling by distance (not by
## frames) means the line stops and turns wherever the child does.
func _record(p: Vector3) -> void:
	if _trail[0].distance_to(p) > 0.1:
		_trail.push_front(p)
		if _trail.size() > 136:
			_trail.pop_back()


func _behind(p: Vector3, gap: float) -> Vector3:
	for q in _trail:
		var d := p.distance_to(q)
		if d >= gap:
			return p.move_toward(q, gap)
		gap -= d
		p = q
	return p


func _march(delta: float, child: Vector3) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	if leading:
		_copy(world.player.model, _beat, still)
	var eyes := world.player.model.global_position + Vector3.UP * world.player.model.eye_height()
	for i in _friends.size():
		var w := _friends[i]
		var goal: Vector3
		if leading:
			goal = _behind(child, GAP * (i + 1))
		elif i == 0:
			goal = _demo_path[_demo]
		else:
			var ahead := _friends[i - 1].position
			goal = ahead.move_toward(w.position, GAP)
		var pace := 3.75 if leading else 2.15
		var p := w.position.move_toward(goal, pace * delta)
		# The square has two roaming neighbours, a dog and the other two
		# friends. Avoid those bodies as well as the child's own footsteps.
		if not touring:
			for other in _bystanders:
				p = _apart(p, other.position, 0.68)
		for other in _friends:
			if other != w:
				p = _apart(p, other.position, 0.7)
		p = _apart(p, child, 0.83)
		if not touring:
			# Round the fountain, never through it, and within the loop's lane.
			p = _apart(p, Vector3.ZERO, 2.25)
			if not Route.in_parade_area(p, festival):
				p = w.position
		var move := (p - w.position).limit_length(4.2 * delta)
		w.position += move
		var speed := move.length() / delta
		var facing := child - p if speed < 0.15 else move
		if facing.length_squared() > 0.000001:
			w.rotation.y = lerp_angle(w.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, 10.0 * delta))
		w.model.look_at_point(eyes if speed < 0.15 else null)
		_copy(w.model, _beat - (i+1)*0.16, still)
		w.model.animate(delta, speed, still)


static func _apart(p: Vector3, other: Vector3, radius: float) -> Vector3:
	var away := p - other
	away.y = 0.0
	if away.length_squared() >= radius * radius:
		return p
	return p + away.normalized() * (radius - away.length())


func _goal() -> int:
	return count + (1 if count > 3 else 0)


func _land(i: int) -> void:
	steps[i].enabled = false
	_pictures[i].scale = Vector3(0.57, 1.0, 0.57)
	_visited += 1
	_suggest()
	_shortcut.enabled = _visited < _goal()
	_action = i
	_beat = 0.0
	ToyPiano.play_note(get_tree(), 72 if _homeward else [60, 64, 67, 65, 69, 71, 72, 74][i], "bells")
	if count > 3 and _visited == count:
		_homeward = true
		steps[0].enabled = true
		steps[0].prompt = "March through the village"
		_pictures[0].scale = Vector3.ONE * 1.14
		_pictures[0].scale.y = 1.0
		_suggest()
		_say(tr("Rosie: Tap the sun to lead us down the open roads!"))
		return
	if _visited == _goal():
		if _homeward:
			_begin_tour()
		else:
			_finish()


func _begin_tour() -> void:
	touring = true
	_next_note = 0.0
	_note = 0
	_mask = world.player.collision_mask
	world.player.collision_mask &= ~MeshKit.LAYER_CHARACTER
	for w in _friends:
		_starts.append(w.transform)
		_flags.append(Route.pennant(w, _flags.size()))
	_roads = Route.open_roads()
	_leg = -1
	var lanes := Route.path(self, Route.WEST)
	if _roads.is_empty():
		lanes.append_array(Route.path(self, Route.EAST))
	world.player.lead_parade(lanes)
	_say(tr("Tom: Here we go! We’ll march all the way back to the sun."))


## Cut across the long connecting roads under a fade. The walkers keep
## using the same village-relative coordinates, including each hill's height.
func _next_walk() -> void:
	_leg += 1
	var lanes: PackedVector3Array
	var place := ""
	if _leg < _roads.size():
		place = _roads[_leg]
		lanes = Route.walk(world.regions[place])
	else:
		var back := Route.OVERLOOK + Route.EAST if "city" in _roads else Route.EAST
		lanes = Route.path(self, [Route.WEST.back()] + back)
	var start := lanes[0]
	lanes.remove_at(0)
	var dir := start.direction_to(lanes[0])
	var yaw := atan2(-dir.x, -dir.z)
	world.player.teleport(start + Vector3.UP * 0.04, yaw)
	world.player.lead_parade(lanes)
	var local := to_local(start)
	_trail.assign([local, local - dir * 13])
	if place.is_empty():
		_trail.clear()
		for point: Vector2 in Route.WEST:
			_trail.push_front(Vector3(point.x, 0, point.y))
	for i in _friends.size():
		_friends[i].position = _behind(local, GAP * (i + 1))
		_friends[i].rotation.y = yaw
	company.march(0, local, _behind, true)
	world.rig.parade_direction = Vector3.ZERO if place.is_empty() else dir
	world.rig.snap()
	_beat = 0.0
	_next_note = 0.0
	_note = 0
	_celebration.begin(self, place, start, dir)


func _tour(delta: float, child: Vector3) -> void:
	if not world.player.on_parade:
		if world.player.finished_parade and not _roads.is_empty() and _leg < _roads.size():
			_next_walk()
		elif world.player.finished_parade and child.distance_to(SUN) < 0.55:
			_end_tour(false)
			_finish()
		else:
			_leave(false)
		return
	_record(child)
	_beat += delta
	_celebration.tick(self, _beat)
	if not _roads.is_empty() and _leg < _roads.size():
		var goal: Vector3 = world.player.walk_goal()
		_celebration.fade_out(self, world.player.global_position.distance_to(goal))
	_march(delta, child)
	company.march(delta, child, _behind)
	if not Settings.get_value("reduced_motion"):
		for i in _flags.size():
			_flags[i].rotation.z = 0.12 * sin(_beat * 7 + i)
	_next_note -= delta
	if _next_note <= 0:
		var tune: Array = ToyPiano.SONGS[_celebration.song]
		ToyPiano.play_note(get_tree(), tune[_note], _celebration.voice)
		_next_note += _celebration.tempo * int(ToyPiano.RHYTHMS[_celebration.song][_note])
		_note = (_note + 1) % tune.size()


func _end_tour(interrupted: bool) -> void:
	touring = false
	world.rig.parade_direction = Vector3.ZERO
	_celebration.clear()
	world.player.collision_mask = _mask
	if world.player.on_parade:
		world.player.stop()
	for i in _friends.size():
		_flags[i].queue_free()
		if interrupted:
			_friends[i].transform = _starts[i]
	_flags.clear()
	_starts.clear()


func _finish() -> void:
	_beat = 0.0
	company.cheer()
	var reward := ""
	if not _prize.is_empty() and not World.is_open(_prize):
		WorldState.set_fact("parade.road." + str(_prize.id), Days.current_day)
		reward = tr("The road to %s is open! Look on your map.") % tr(_prize.name)
		_say(tr("Tom: We did it! ") + reward)
	else:
		_say(tr("Tom: Hooray! The whole village is marching together!") if festival else tr("Tom: We did it together! I love our little parade."))
	var ref := "parade_%d" % Days.current_day
	if not Journal.has_entry("work", ref):
		var memory := tr("I led Pip, Rosie and Tom in a parade across the chalk pictures.")
		if festival:
			memory = tr("I led the festival parade all the way back to the sun!")
		elif count > 3:
			memory = tr("We marched past the bakery and the workshop and back to the square.")
		if count > 3 and not _roads.is_empty():
			if _roads.size() > 1:
				memory += " " + tr("We marched through %d places together!") % _roads.size()
			else:
				memory += " " + tr("We followed the road beyond the village!")
		if reward:
			memory += " " + reward
		if not company.animals.is_empty():
			memory += " " + tr("My animal friends joined in.")
		Journal.add("work", memory, ref)


## A hop for the sun, a wave for the heart, two little skips for the star.
func _copy(model: CharacterModel, t: float, still: bool) -> void:
	if _action < 0:
		return
	var f := clampf(t / 0.77, 0, 1)
	var wave := sin(f * PI)
	model.gesture(wave if not still else 0.0)
	model.position.y = 0.0
	if not still and _action != 1:
		var hop := fmod(f * 2, 1.0) if _action == 2 else f
		model.position.y = 4.0 * hop * (1.0 - hop) * (0.13 if _action == 2 else 0.23)


func _say(line: String) -> void:
	get_tree().call_group("main", "show_caption", line, 4.0)
