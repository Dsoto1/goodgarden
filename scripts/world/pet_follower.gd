class_name PetFollower
extends Wanderer
## The one pet walking with the child ("Walk with me" on its card; a grown-up
## can switch walking off in Parent Garden). It asks the navigation map for a
## way to a point about 1.4 m behind her, trots faster when far behind, and
## reappears just behind her after travel or when it has lost the way. It
## waits outside separate rooms and the chapel, sits still during jobs and
## talks, lies down beside her seat (moment 4) and, after a night's rest,
## stretches by the bed and waits on the doorstep (moment 5). While it walks,
## the same pet at home is hidden. With Less motion it glides at a steady
## pace and simply appears behind her.

const BEHIND := 1.4
const CLOSE := 1.7
const LOST := 18.0
const REPATH := 0.4
## In the home region: the cat’s basket and the doorstep outside.
const BASKET := preload("res://scripts/world/regions/cottage_room.gd").CAT
const DOORSTEP := Vector3(0.6, 0.0, 3.7)

var kind := ""
var _look := {}
var _world: World
var _use: Interactable
var _path := PackedVector3Array()
var _repath := 0.0
var _path_for := Vector3.INF
var _curled := false
var _waiting_at_door := false
var _morning_pending := 0.0
var _morning: Tween
var _home_cat_spot := Vector3.ZERO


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
	Days.day_started.connect(func(_d: int) -> void: _morning_pending = 12.0)
	sync.call_deferred()


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key.begins_with("pets.") or key == "family.settings.pets_follow":
		sync()


## Matches the walking pet and its look to the facts.
func sync() -> void:
	var want := Pets.walking()
	var look := Pets.look(want) if not want.is_empty() else {}
	if want != kind or look != _look:
		var was := kind
		kind = want
		_look = look
		_rebuild()
		if was.is_empty() and not kind.is_empty() and is_instance_valid(_world) and _world.player:
			appear_behind(true)
	for w in get_tree().get_nodes_in_group("home_pets"):
		var home_pet := w as Node3D
		var walking_here := str(home_pet.get_meta(&"pet_kind", "")) == kind and not kind.is_empty()
		home_pet.visible = not walking_here
		for it in home_pet.find_children("*", "Interactable", false, false):
			(it as Interactable).enabled = not walking_here


func _rebuild() -> void:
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
	global_position = spot
	rotation.y = player.global_rotation.y
	_path.clear()
	_path_for = Vector3.INF
	if is_instance_valid(model) and not quiet and not Settings.get_value("reduced_motion"):
		var full := model.scale
		model.scale = full * 0.05
		model.create_tween().tween_property(model, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_world) or _world.player == null:
		return
	if _morning_pending > 0.0:
		_morning_pending -= delta
		if _wake_up():
			_morning_pending = 0.0
	if kind.is_empty() or is_instance_valid(_morning) and _morning.is_running():
		return
	var player := _world.player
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
	if not GameState.is_exploring():
		_settle(delta)
		return
	_walk_after(player, delta)


## The little bird rides on her hair or hat and looks about. While it rides it
## can't be tapped, so it never steals a tap meant for something else.
func _ride(player: Player) -> void:
	_set_riding(true)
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
		global_position.y = lerpf(global_position.y, ground, clampf(step / maxf(flat.length(), 0.01), 0.0, 1.0))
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
		rotation.y = player.model.global_rotation.y
	_curled = true
	PetMoments.curl_up(model, kind, _t, first, self)


## Moment 5, once the child wakes in the cottage. The cat stretches at the
## basket and pads to the door; a walking pet waits on the doorstep.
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
		_morning_walk(cat, home.to_global(BASKET + Vector3.UP*.366), doorstep)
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


func _morning_walk(cat: Node3D, bed: Vector3, door: Vector3) -> void:
	var cat_model: Node3D = model if cat == self else (cat as Wanderer).model
	var home_spot: Vector3 = (cat as Wanderer).home if cat is Wanderer and cat != self else Vector3.ZERO
	cat.set_process(false)
	cat.global_position = bed
	# Bound around the letter desk, then pass through the middle of the door.
	var rug := door + Vector3(-1.3, .12, -2.19)
	cat.rotation.y = atan2(-(rug - bed).x, -(rug - bed).z)
	var tw := cat.create_tween()
	if cat == self:
		_morning = tw
	var stretch := PetMoments.stretch(cat_model)
	tw.tween_interval(2.3 if stretch else 0.3)
	var still: bool = Settings.get_value("reduced_motion")
	if not still:
		tw.tween_property(cat, "global_position", rug, 2.3)
		tw.tween_property(cat, "rotation:y", atan2(-(door - rug).x, -(door - rug).z), .17)
	tw.tween_property(cat, "global_position", door, 0.0 if still else 2.13)
	tw.tween_callback(func() -> void:
		cat.set_process(true)
		if cat == self:
			_waiting_at_door = true
			rotation.y = PI
		elif cat is Wanderer:
			# Back to pottering about the yard from the doorstep.
			(cat as Wanderer).home = home_spot
			(cat as Wanderer)._target = cat.position)


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
