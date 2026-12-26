extends Node3D
## Free time in the valley. The whole of it is open all day, and so are its
## small discoveries. What changes once the day's work is done is that they
## are easier to notice: every little while one of them near the child stirs
## by itself. Nothing is said, marked, counted or kept.
##
## Anything joins in by being in the group WONDERS and having a function
## `stir()`: a short movement or sound of its own, as if nobody had asked. It
## is only called while the thing is visible and close enough to be seen.
##
## Some of the discoveries live here: SEASONS says which are out when. To add
## one, extend finds/find.gd and put its name in the list.

const Find := preload("res://scripts/world/finds/find.gd")
const DIR := "res://scripts/world/finds/%s.gd"
const WONDERS := &"wonders"
const SEASONS := {
	"Spring": ["frogs", "hedgehog"],
	"Summer": ["dandelions", "frogs", "owl"],
	"Autumn": ["leaf_pile", "hedgehog", "owl"],
	"Winter": ["snow_lantern", "icicles", "owl"],
	"bare": ["owl"], # winter days without snow
}
const NOT_IN_RAIN := ["dandelions", "leaf_pile"]
## Seconds of play between one stirring and the next, and how near is near.
const EVERY := 13.0
const NEAR := 15.0
const TOO_NEAR := 1.6 # the child is with it already

var finds: Array[Find] = []
var _wait := EVERY
var _last: Node3D


func _init() -> void:
	name = "FreeTime"


func _ready() -> void:
	add_to_group("mood_listeners")
	Days.day_started.connect(prepare.unbind(1))
	prepare()


static func names(season: String, snow: float, rain: bool) -> Array:
	var kind := "Winter" if snow > 0.3 else ("bare" if season == "Winter" else season)
	return SEASONS.get(kind, SEASONS["Spring"]).filter(func(one: String) -> bool: return not (rain and one in NOT_IN_RAIN))


## Made in the morning, behind the closed curtain. What was here yesterday
## and belongs to today as well stays as it is.
func prepare() -> void:
	var kept := {}
	for find in finds:
		kept[str(find.name)] = find
	finds.clear()
	for each: String in names(Days.season(), Days.snow(), Days.raining()):
		var find: Find = kept.get(each)
		if find:
			kept.erase(each)
			find.go_in()
		else:
			find = load(DIR % each).new()
			find.name = each
			find.add_to_group(WONDERS)
			add_child(find)
		finds.append(find)
	for gone: Find in kept.values():
		remove_child(gone)
		gone.queue_free()
	_last = null
	_wait = EVERY
	var world := get_tree().get_first_node_in_group("world") as World
	_come_out(world != null and world.evening > 0.5, true)
	set_process(world != null and world.free_play >= 0.0)


## The day's work is done.
func begin_free_play() -> void:
	_wait = EVERY * 0.5
	set_process(true)


func begin_evening() -> void:
	_come_out(true, false)


func _come_out(dusk: bool, at_once: bool) -> void:
	for find in finds:
		if dusk or not find.for_the_evening():
			find.come_out(at_once)


func _process(delta: float) -> void:
	if not GameState.is_exploring():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var one := next_to_stir()
	if one:
		_last = one
		one.stir()


## The nearest one in the picture, but not the same twice running if there is
## another.
func next_to_stir() -> Node3D:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var camera := get_viewport().get_camera_3d()
	if player == null or camera == null:
		return null
	var best: Node3D = null
	var best_away := INF
	for one: Node3D in get_tree().get_nodes_in_group(WONDERS):
		if not one.is_visible_in_tree() or not one.has_method("stir"):
			continue
		var middle: Vector3 = one.use.middle() if one.get("use") is Interactable else one.global_position
		var away := middle.distance_to(player.global_position)
		if away > NEAR or away < TOO_NEAR or not camera.is_position_in_frustum(middle):
			continue
		if one == _last:
			away += NEAR
		if away < best_away:
			best_away = away
			best = one
	return best
