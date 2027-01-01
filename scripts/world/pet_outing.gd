extends RefCounted
## One walker, one little find at a time. These are scenery, never extra
## things between a finger and its destination. A pat can tell their story.
const Bond := preload("res://scripts/world/pet_bond.gd")
const Finds := preload("res://scripts/world/pet_finds.gd")
const Prints := preload("res://scripts/world/snow_prints.gd")
const TRACK := {"foal": Prints.Shape.HORSE, "calf": Prints.Shape.HOOF,
	"piglet": Prints.Shape.HOOF, "lamb": Prints.Shape.HOOF}

var _prints: Prints
var _guide: GuideBird
var _last := Vector3.INF
var _foot := Vector3.INF
var _walked := 0.0
var _paused := 0.0
var _shown := {}
var _find: Node3D
var _wing := false
var _age := 0.0
var _counted := false


func reset(who: Wanderer) -> void:
	_clear(who)
	_last = Vector3.INF
	_foot = Vector3.INF
	_walked = 0.0
	_paused = 0.0
	_counted = false
	if _prints:
		_prints.clear_trail()


func _clear(who: Wanderer) -> void:
	if is_instance_valid(_find):
		_find.hide()
		_find.queue_free()
		if who.model:
			who.model.remove_meta(&"offering")
	_find = null


func _step(who: Wanderer, kind: String, still: bool) -> void:
	var at := who.global_position
	var pace := at - _foot
	if pace.length_squared() < 0.1024:
		return
	_foot = at
	if still or pace.length_squared() > 1.44 or not Prints.soft_ground(at):
		return
	if not _prints:
		_prints = Prints.new()
		who.add_child(_prints)
	_prints.shape = TRACK.get(kind, Prints.Shape.PAW)
	var h := Terrain.height(at.x, at.z)
	var n := Vector3(h - Terrain.height(at.x + 0.12, at.z), 0.12, h - Terrain.height(at.x, at.z + 0.12))
	_prints.step(at, pace, n.normalized())


func follow(who: Wanderer, kind: String, world: World, delta: float) -> void:
	var child := world.player
	var here := child.global_position
	var moved := here.distance_to(_last)
	_last = here
	if moved > 1.5:
		reset(who)
		_last = here
		_foot = who.global_position
		return
	var bird := kind == "bird"
	var sitting := child.is_sitting()
	if sitting or world.mood != "outdoor" or not GameState.is_exploring() or Interaction.playing():
		if _find:
			_clear(who)
		_paused = 0.0
		_walked = 0.0
		_foot = who.global_position
		return
	var still: bool = Settings.get_value("reduced_motion")
	if not bird:
		_step(who, kind, still)
	if moved > 0.001:
		_walked += moved
		_paused = 0.0
	else:
		_paused += delta
	if _walked >= 5.0 and not _counted:
		_counted = true
		Bond.share(kind, "walk")
	if bird or (not _find and (_walked < 5.0 or _paused < 0.75)):
		return
	if not is_instance_valid(_guide):
		_guide = who.get_tree().get_first_node_in_group("guide_bird") as GuideBird
	if _guide and _guide.is_leading():
		_clear(who)
		_walked = 0.0
		return
	if _find:
		_age += delta
		# A tap walks the child the last step to her friend. Let her
		# come close enough to touch the butterfly before it leaves.
		if _age >= (6.0 if _wing else 12.0) or (_wing and (still or here.distance_squared_to(who.global_position) > 4.0)):
			_clear(who)
		elif _wing:
			Finds.flutter(_find.get_child(0), kind, _age)
		return
	if here.distance_squared_to(who.global_position) > 3.8:
		return
	if Bond.favorite(kind) != "walk" and _paused < 1.45:
		return
	_walked = 0.0
	if not Bond.familiar(kind):
		return
	_wing = not kind in Finds.MOUTH or _shown.get(kind, 0) == Days.current_day
	if _wing and (still or _shown.get("wing", 0) == Days.current_day or Days.raining() or Days.snow() > 0.0 or world.evening > 0.45):
		return
	_shown["wing" if _wing else kind] = Days.current_day
	_age = 0.0
	_find = Finds.bring(who.model, kind, _wing)
	if _wing:
		Finds.flutter(_find.get_child(0), kind, 0.0)
	if not still:
		who._face_player = 1.1
		Bond.expression(who.model, false, 0.24)
