class_name PetFollower
extends Wanderer
## The one pet walking with the child ("Walk with me" on its card; a grown-up
## can switch walking off in the Parent Academy). It asks the navigation map for a
## way to a point about 1.4 m behind her, trots faster when far behind, and
## reappears just behind her after travel or when it has lost the way. It
## waits outside separate rooms and the chapel, sits still during jobs and
## talks, lies down beside her seat (moment 4) and, after a night's rest,
## waits for her on the doorstep, or the cat in its basket (moment 5). While it walks,
## the same pet at home is hidden. With Less motion it glides at a steady
## pace and simply appears behind her.

const Bond := preload("res://scripts/world/pet_bond.gd")
const BEHIND := 1.4
const CLOSE := 1.7
const LOST := 18.0
const REPATH := 0.4
## In the home region: the cat’s basket and the doorstep outside.
const BASKET := preload("res://scripts/world/regions/cottage_room.gd").CAT
const DOORSTEP := Vector3(0.6, 0.0, 3.7)
const PAST_DESK := Vector3(-1.3, 0.12, -2.19) # from there: the way round the letter desk
const STRETCH := 4.0 # seconds after the letter before the cat stretches, one ear on the light
const GLANCE := 0.25 # how often it looks whether the child has gone out

const Play := preload("res://scripts/world/pet_play.gd")
var _play: Play
var _guest := ""
var _fetch := false
var _outing := preload("res://scripts/world/pet_outing.gd").new()
var kind := ""
var _look := {}
var _world: World
var _use: Interactable
var _path := PackedVector3Array()
var _sample := Vector3.INF
var _floor_y := 0.0
var _repath := 0.0
var _path_for := Vector3.INF
var _curled := false
var _waiting_at_door := false
var _morning_pending := 0.0
var _morning: Tween
var _way_out: Tween # the cat's walk to the door, whichever cat it is
var _walker: Node3D
var _stretch_in := 0.0
var _home_cat_spot := Vector3.ZERO
var _abed := false # the cat has gone to its basket for the night


func _init() -> void:
	name = "PetFollower"


func _ready() -> void:
	_world = get_parent() as World
	add_to_group("pet_follower")
	super._ready()
	Pets.repair()
	WorldState.fact_changed.connect(_on_fact_changed)
	Settings.changed.connect(func(key: String) -> void:
		if key in ["pets_follow", Christmas.KEY]:
			sync())
	Days.day_started.connect(func(_d: int) -> void:
		stop_play()
		_abed = false
		_outing.reset(self)
		_morning_pending = 12.0)
	sync.call_deferred()


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key.begins_with("pets.") or key == "family.settings.pets_follow":
		sync()


## Matches the walking pet and its look to the facts.
func sync() -> void:
	if _play and (not Pets.may_walk() or not Pets.is_home(kind) or Pets.look(kind) != _look):
		stop_play()
		return
	var want := _guest if not _guest.is_empty() else Pets.walking()
	var look := Pets.look(want) if not want.is_empty() else {}
	if want != kind or look != _look:
		var was := kind
		# Another pet is to come along while the cat is still in its basket.
		var called := want != was and _morning != null and _morning.is_running()
		if called:
			_morning.kill()
			set_process(true)
		kind = want
		_look = look
		_rebuild()
		if (was.is_empty() or called) and not kind.is_empty() and is_instance_valid(_world) and _world.player:
			appear_behind(true)
	for w in get_tree().get_nodes_in_group("home_pets"):
		var home_pet := w as Node3D
		var walking_here := str(home_pet.get_meta(&"pet_kind", "")) == kind and not kind.is_empty()
		home_pet.visible = not walking_here
		for it in home_pet.find_children("*", "Interactable", false, false):
			(it as Interactable).enabled = not walking_here


func _rebuild() -> void:
	_outing.reset(self)
	_fetch = false
	_face_player = 0.0
	if is_instance_valid(model):
		model.queue_free()
		model = null
	if is_instance_valid(_use):
		_use.queue_free()
		_use = null
	_path.clear()
	_curled = false
	_waiting_at_door = false
	visible = not kind.is_empty()
	if kind.is_empty():
		return
	model = PetModel.make(kind, _look)
	add_child(model)
	set_meta(&"pet_kind", kind)
	set_meta(&"animal_kind", {"bunny": "rabbit", "bird": "bird"}.get(kind, "cat") if not model is FarmAnimal else (model as FarmAnimal).kind)
	_use = PetMoments.pettable(self, kind)
	if kind == "puppy":
		var pat := _use.action
		_use.action = func() -> void:
			if _fetch and play_hint().is_empty():
				play_with("puppy")
			else:
				pat.call()
	# Always a step behind her: no marker over it, and the action button
	# offers a pat only when she is right beside it.
	_use.reach = 1.0
	if _use._marker:
		_use._marker.free()
		_use._marker = null


func is_walking() -> bool:
	return not kind.is_empty()


## Pops in just behind the child (no pop with Less motion).
func appear_behind(quiet := false) -> void:
	_outing.reset(self)
	var player := _world.player
	var back := -player.facing()
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var spot := player.global_position + back * BEHIND
	var map := _world.walking_map(player.global_position)
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		# Behind her, else beside or ahead: walkable ground at her own level,
		# never a bench top or the inside of a wall.
		for turn: float in [0.0, PI / 2.0, -PI / 2.0, PI / 4.0, -PI / 4.0, PI]:
			var want := player.global_position + back.rotated(Vector3.UP, turn) * BEHIND
			var near := NavigationServer3D.map_get_closest_point(map, want)
			if _flat(near).distance_to(_flat(want)) < 0.4 and absf(near.y - player.global_position.y) < 0.3:
				spot = near
				break
	_sample = Vector3.INF
	spot.y = _paws(spot)
	global_position = spot
	rotation.y = player.global_rotation.y
	_path.clear()
	_path_for = Vector3.INF
	if is_instance_valid(model) and not quiet and not Settings.get_value("reduced_motion"):
		var full := model.scale
		model.scale = full * 0.05
		model.create_tween().tween_property(model, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A Play visit borrows the single walker. It never changes the child's
## choice of walking companion or makes a second copy in the pen.
func play_hint() -> String:
	if not Pets.may_walk() or not _world or not _world.player:
		return tr("Let's play later.")
	if _world.mood != "outdoor" or waits_outside(_world.player):
		return tr("Step outside to play.")
	if _world.player.is_sitting():
		return tr("Stand up to play.")
	if Interaction.playing() or _world.player.on_parade or _world.player.in_hand.is_valid():
		return tr("Finish this game first.")
	if _morning and _morning.is_running():
		return tr("Give your friend a moment.")
	return ""


func play_with(friend: String) -> void:
	if not GameState.is_exploring() or not friend in Pets.KINDS or not Pets.is_home(friend) or not play_hint().is_empty():
		return
	var player := _world.player
	player.stop()
	var swap := friend != kind
	_guest = friend
	sync()
	if friend == "bird":
		_ride(player)
	elif swap or _waiting_at_door or global_position.distance_to(player.global_position) > 2.4:
		_waiting_at_door = false
		appear_behind(true)
	_play = Play.new()
	add_child(_play)
	if not _play.begin(self, _world, kind):
		stop_play()
		get_tree().call_group("main", "show_caption", tr("Let's try a more open patch of ground!"), 3.0)
		return
	_path.clear()
	_face_player = 0.0
	_outing.reset(self)
	_offer_fetch(false)


func stop_play() -> void:
	if not _play:
		return
	var visit := _play
	var visitor := kind
	_play = null
	_guest = ""
	visit.finish()
	visit.queue_free()
	_outing.reset(self)
	sync()
	if kind == "bird":
		_ride(_world.player)
	elif kind != visitor and not kind.is_empty():
		appear_behind(true)


## A puppy holding a stick can be asked directly, without the book.
func _offer_fetch(on: bool) -> void:
	if _fetch == on:
		return
	_fetch = on
	_use.prompt = "Play fetch" if on else "Pet the puppy"
	_use.icon = "dog" if on else ""
	_use.reach = 1.95 if on else 1.0
	if Interaction.focused == _use:
		Interaction.focus_changed.emit(_use)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_world) or _world.player == null:
		return
	if _play:
		_play.step(delta)
		if _play and kind != "bird" and _play.phase in [Play.Phase.GO, Play.Phase.HOME]:
			_outing._step(self, kind, _play._still)
		return
	if _morning_pending > 0.0:
		_morning_pending -= delta
		if _wake_up():
			_morning_pending = 0.0
	if kind.is_empty() or is_instance_valid(_morning) and _morning.is_running():
		return
	var player := _world.player
	if not _waiting_at_door:
		_outing.follow(self, kind, _world, delta)
		if kind == "puppy":
			_offer_fetch(model.get_meta(&"offering", "") == "gift")
	if _face_player > 0.0:
		_face_player = maxf(0.0, _face_player - delta)
		_turn_to_player(delta)
		_settle(delta)
		return
	if _waiting_at_door:
		PetMoments.wag(model, _t)
		# Once she is out of the door, it comes along.
		if _world.mood == "outdoor" and _flat(player.global_position).distance_to(_flat(global_position)) < 3.2 and GameState.is_exploring():
			_waiting_at_door = false
			model.rotation.z = 0.0
		return
	if waits_outside(player):
		_set_riding(false)
		_settle(delta)
		return
	if kind == "bird":
		_ride(player)
		return
	if player.is_sitting():
		_rest_beside(player, delta)
		return
	if _curled:
		_curled = false
		PetMoments.stand_up(model)
		Bond.expression(model, false)
	if not GameState.is_exploring():
		_settle(delta)
		return
	_walk_after(player, delta)


## The little bird rides on her hair or hat and looks about. While it rides it
## can't be tapped, so it never steals a tap meant for something else.
func _ride(player: Player) -> void:
	_set_riding(true)
	if player.is_sitting() != _curled:
		_curled = player.is_sitting()
		if _curled:
			Bond.share(kind, "rest")
		Bond.expression(model, _curled and Bond.familiar(kind))
	global_position = player.model.perch_position()
	rotation.y = player.model.global_rotation.y
	if Settings.get_value("reduced_motion"):
		model.rotation.y = 0.0
	else:
		model.rotation.y = sin(_t * 0.9) * 0.5
	model.position.y = 0.0
	_path.clear()


func _set_riding(on: bool) -> void:
	if is_instance_valid(_use):
		_use.enabled = not on


## Separate rooms and the chapel: the pet sits by the door outside and joins
## her when she comes out. The cottage is home, so it comes in.
func waits_outside(player: Player) -> bool:
	if _world.mood == "chapel":
		return true
	return in_room(player.global_position)


func in_room(at: Vector3) -> bool:
	for r: Region in _world.regions.values():
		if r is RoomRegion:
			var a := (r as RoomRegion).area.grow(1.0)
			if a.has_point(Vector2(at.x - r.global_position.x, at.z - r.global_position.z)):
				return true
	return false


## Navigation bakes a cell above the soil. Sample the actual path at
## most once a stride. Don't project through a bridge or a room floor.
func _paws(at: Vector3) -> float:
	if _world.mood != "outdoor" or at.x > 900.0 or kind == "bird":
		return at.y
	if _sample.distance_squared_to(at) > 0.09:
		_sample = at
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.29, at - Vector3.UP * 0.34, MeshKit.LAYER_GROUND)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		_floor_y = at.y if hit.is_empty() else hit.position.y
	return _floor_y


func _walk_after(player: Player, delta: float) -> void:
	var child := player.global_position
	var gap := _flat(child).distance_to(_flat(global_position))
	if gap > LOST:
		appear_behind()
		return
	if gap < CLOSE:
		_path.clear()
		_settle(delta)
		return
	_repath -= delta
	if _repath <= 0.0 or _path.is_empty() or child.distance_to(_path_for) > 1.0:
		_repath = REPATH
		_path_for = child
		# Behind her, or failing that, to her side of the hedge or wall.
		if not _find_path(child - player.facing() * BEHIND) and not _find_path(child) and gap > 3.0:
			appear_behind()
			return
	if _path.is_empty():
		_settle(delta)
		return
	var still: bool = Settings.get_value("reduced_motion")
	var pace := 2.6 if still else clampf(gap * 1.2, 1.1, 4.2)
	var to := _path[0] - global_position
	var flat := Vector2(to.x, to.z)
	var step := pace * delta
	if flat.length() <= step:
		global_position = Vector3(_path[0].x, global_position.y, _path[0].z)
		_path.remove_at(0)
	else:
		var d := flat.normalized() * step
		global_position += Vector3(d.x, 0, d.y)
		# Keep to the ground near her level (a path can cross a bench top).
		var ground := _path[0].y if absf(_path[0].y - player.global_position.y) < 0.35 else player.global_position.y
		var at := global_position
		at.y = ground
		global_position.y = lerpf(global_position.y, _paws(at), minf(1.0, step * 8.0))
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.y), minf(delta * 8.0, 1.0))
	if model is FarmAnimal:
		(model as FarmAnimal).set_moving(true, pace)
	elif still:
		model.position.y = 0.0
	else:
		model.position.y = absf(sin(_t * 10.0)) * 0.03


## Asks the navigation map for the way. Returns false when there is none.
func _find_path(goal: Vector3) -> bool:
	var map := _world.walking_map(goal)
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		_path = PackedVector3Array([goal])
		return true
	var path := NavigationServer3D.map_get_path(map, global_position, goal, true)
	if path.size() == 0 or _flat(path[path.size() - 1]).distance_to(_flat(goal)) > 2.0:
		_path.clear()
		return false
	path.remove_at(0)
	_path = path
	return true


## Moment 4: trots to her seat and lies down beside it.
func _rest_beside(player: Player, delta: float) -> void:
	var seat := player.model.global_position
	var right := player.model.global_transform.basis.x.normalized()
	var spot := seat + right * 0.6
	spot.y = player.global_position.y
	var to := _flat(spot) - _flat(global_position)
	if to.length() > 0.12 and not _curled:
		var step := (2.6 if Settings.get_value("reduced_motion") else 2.0) * delta
		var d := to.normalized() * minf(step, to.length())
		global_position += Vector3(d.x, 0, d.y)
		global_position.y = lerpf(global_position.y, spot.y, 0.2)
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.y), minf(delta * 8.0, 1.0))
		if model is FarmAnimal:
			(model as FarmAnimal).set_moving(true, 2.0)
		return
	var first := not _curled
	if first:
		Bond.share(kind, "rest")
		if Bond.familiar(kind) and (kind == "lamb" or Bond.favorite(kind) == "rest"):
			Bond.expression(model, true, 0.0 if Settings.get_value("reduced_motion") else 0.24)
		rotation.y = player.model.global_rotation.y
	_curled = true
	PetMoments.curl_up(model, kind, _t, first, self)


## Moment 5, once the child wakes in the cottage. The cat is asleep in its
## basket until she goes out; any other walking pet waits on the doorstep.
func _wake_up() -> bool:
	var home: Region = _world.regions.get("home")
	if home == null or not GameState.is_exploring():
		return false
	var player := _world.player
	if _flat(player.global_position).distance_to(_flat(home.to_global(Vector3(-0.4, 0, 1.1)))) > 2.5:
		return false
	var doorstep := home.to_global(DOORSTEP)
	var cat: Node3D = self if kind == "cat" else _home_cat()
	if cat != null:
		_lie_in(cat)
	if not kind.is_empty() and kind != "cat":
		global_position = doorstep + Vector3(0.7, 0, 0.3)
		rotation.y = PI
		_waiting_at_door = true
	return true


func _home_cat() -> Node3D:
	for w in get_tree().get_nodes_in_group("home_pets"):
		if str(w.get_meta(&"pet_kind", "")) == "cat":
			return w
	return null


## The cat stays in its basket until the child goes out, so that whoever finds
## the sun catcher finds somebody to play with. Once the letter has been read it
## stretches, turns an ear to the light and lies down again.
func _lie_in(cat: Node3D) -> void:
	var home: Region = _world.regions["home"]
	var bed := home.to_global(BASKET + Vector3.UP * 0.366)
	var way := home.to_global(DOORSTEP) + PAST_DESK - bed
	if _way_out:
		_way_out.kill()
	cat.set_process(false)
	cat.global_position = bed
	cat.rotation.y = atan2(-way.x, -way.z)
	_stretch_in = STRETCH
	_way_out = cat.create_tween().set_loops()
	_walker = cat
	if cat == self:
		_morning = _way_out
	_way_out.tween_interval(GLANCE)
	_way_out.tween_callback(_glance.bind(cat))
	_sunspot().lay_down(cat)


## Late in the evening, with the child at home: the cat comes in as well, goes
## to its basket and curls up. (VillageEvening asks until it is there.)
func bedtime() -> void:
	var cat: Node3D = self if kind == "cat" else _home_cat()
	if _abed or cat == null or not cat.is_visible_in_tree() or not GameState.is_exploring():
		return
	var home: Region = _world.regions["home"]
	if not _sunspot().in_room(_world.player.global_position) or _sunspot().kitten.is_playing() or (cat as Wanderer)._face_player > 0.0:
		return
	if _way_out and _way_out.is_running():
		return
	_abed = true
	var bed := home.to_global(BASKET + Vector3.UP * 0.366)
	if Settings.get_value("reduced_motion"):
		_lie_in(cat)
		_stretch_in = 0.0
		return
	var door := home.to_global(DOORSTEP)
	if not _sunspot().in_room(cat.global_position):
		cat.global_position = door
		cat.rotation.y = 0.0
	cat.set_process(false)
	var way := PackedVector3Array([cat.global_position, door + PAST_DESK, bed])
	var map := _world.walking_map(bed)
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		way = NavigationServer3D.map_get_path(map, cat.global_position, Vector3(bed.x, door.y, bed.z), true)
	var tw := cat.create_tween()
	_way_out = tw
	_walker = cat
	if cat == self:
		_morning = tw
	var at := cat.global_position
	var facing := cat.rotation.y
	for p in way:
		var next := Vector3(p.x, maxf(p.y, home.to_global(BASKET).y) if _sunspot().in_room(p) else door.y, p.z)
		if _flat(next).distance_to(_flat(bed)) < 0.62 or _flat(next).distance_to(_flat(at)) < 0.03:
			continue
		facing = _turn_on_the_way(cat, tw, facing, next - at)
		tw.tween_property(cat, "global_position", next, _flat(next).distance_to(_flat(at)) / 1.05)
		at = next
	# Up to the rim, and in with one hop.
	_turn_on_the_way(cat, tw, facing, bed - at)
	var near := bed + (at - bed).limit_length(0.62)
	near.y = at.y
	tw.tween_property(cat, "global_position", near, at.distance_to(near) / 1.05)
	tw.tween_method(func(part: float) -> void:
		cat.global_position = near.lerp(bed, part) + Vector3.UP * (0.34 * sin(part * PI)), 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void:
		_lie_in(cat)
		_stretch_in = 0.0)


## Has the child gone out? Then the cat comes out of the door behind them.
func _glance(cat: Node3D) -> void:
	if _sunspot().in_room(_world.player.global_position) and cat.is_visible_in_tree():
		_sunspot().lay_down(cat) # again, if it has a new coat on
		if _stretch_in > 0.0 and not Invitations.has_unread() and GameState.is_exploring() and (cat as Wanderer)._face_player <= 0.0:
			_stretch_in -= GLANCE
			if _stretch_in <= 0.0:
				_sunspot().stretch()
		return
	if _abed and cat != self:
		return # sound asleep until the morning
	_abed = false
	var door: Vector3 = (_world.regions["home"] as Region).to_global(DOORSTEP)
	cat.global_position = door + PAST_DESK
	_sunspot().wake_cat(cat)
	_walk_out(cat, door, 0.0, 2.13)


func _sunspot() -> Node3D:
	return (_world.regions["home"] as Region).get("sunspot")


## Stops the cat in its basket or on its way to the door, for a game
## (SunspotKitten). True if it had yet to go out; go_out then sends it on.
func hold_morning(cat: Node3D) -> bool:
	if cat != _walker or _way_out == null or not _way_out.is_running():
		return false
	_way_out.kill()
	return true


## On to the door from wherever the cat is, no faster than it walks in the
## morning. A cat that has only looked up from its basket stays there.
func go_out(cat: Node3D) -> void:
	var door: Vector3 = (_world.regions["home"] as Region).to_global(DOORSTEP)
	var here := cat.global_position
	var in_bed := _flat(here).distance_to(_flat((_world.regions["home"] as Region).to_global(BASKET))) < 0.1
	# With Less motion it would be gone in a blink.
	if (in_bed or Settings.get_value("reduced_motion")) and _sunspot().in_room(_world.player.global_position):
		_lie_in(cat)
		return
	var past := here.z > (door + PAST_DESK).z - 0.1
	cat.set_process(false)
	_walk_out(cat, door, 0.0 if past else here.distance_to(door + PAST_DESK) / 1.05, here.distance_to(door) / 1.2 if past else 2.13)


## Bound around the letter desk, then pass through the middle of the door.
## The two times are how long the cat takes for each part.
func _walk_out(cat: Node3D, door: Vector3, to_rug: float, to_door: float) -> void:
	var home_spot: Vector3 = (cat as Wanderer).home if cat is Wanderer and cat != self else Vector3.ZERO
	var start := cat.global_position
	var rug := door + PAST_DESK
	var facing := cat.rotation.y
	if _way_out:
		_way_out.kill()
	var tw := cat.create_tween()
	_way_out = tw
	_walker = cat
	if cat == self:
		_morning = tw
	var still: bool = Settings.get_value("reduced_motion")
	if not still:
		if to_rug > 0.0:
			facing = _turn_on_the_way(cat, tw, facing, rug - start)
			tw.tween_method(func(part: float) -> void:
				cat.global_position = start.lerp(rug, part)
				if start.y > rug.y + 0.2: # out of the basket in one hop, over the rim
					var hop := clampf((part - 0.1) / 0.22, 0.0, 1.0)
					cat.global_position.y = lerpf(start.y, rug.y, hop * hop) + 0.32 * hop * (1.0 - hop), 0.0, 1.0, to_rug)
			start = rug
		_turn_on_the_way(cat, tw, facing, door - start)
	tw.tween_property(cat, "global_position", door, 0.0 if still else to_door)
	tw.tween_callback(func() -> void:
		cat.set_process(true)
		if cat == self:
			_waiting_at_door = _world.mood != "outdoor" # or she is out already
			rotation.y = PI
		elif cat is Wanderer:
			# Back to pottering about the yard from the doorstep.
			(cat as Wanderer).home = home_spot
			(cat as Wanderer)._target = cat.position)


## Turns the cat the shorter way round, unless it faces there already. Returns
## which way it faces then.
static func _turn_on_the_way(cat: Node3D, tw: Tween, facing: float, way: Vector3) -> float:
	var turn := angle_difference(facing, atan2(-way.x, -way.z))
	if absf(turn) > 0.02:
		tw.tween_property(cat, "rotation:y", facing + turn, maxf(0.17, absf(turn) / 8.0))
	return facing + turn


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
