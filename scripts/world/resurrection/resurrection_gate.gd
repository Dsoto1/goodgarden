extends Node
## The way into the Garden of the Resurrection, and back.
##
## OFF unless it is asked for. Until the Easter celebration is finished, the game
## never makes this node by itself: the preview tool does
## (tools/resurrection_preview.tscn). docs/review/RESURRECTION_GARDEN.md has the
## one line that will hang it in the world when the time comes.
##
## Nothing in the valley changes while the child is away. The garden is made the
## first time they walk in; when they leave, it is taken out of the scene whole,
## so it is neither drawn nor thought about, and the next visit is instant.

const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")
const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")
const Olive := preload("res://scripts/world/resurrection/olive_tree.gd")

## Beyond the last of the painted doors (Visits.X), and on their walking map.
const PLACE := Vector3(2600, 0, 0)
## In the valley: a gap in the rock at the western edge, a few steps past the
## white lilies and the round stone behind the chapel library.
const OPENING := Vector3(-35.9, 0, -29.4)
const STEP := Vector3(-34.35, 0, -29.4)
## How much of each frame may go to shaping the garden on the walk up: a quarter
## of it, and never less or more than this many seconds.
const BREATH := Vector2(0.004, 0.008)
const SETTING := "good_garden/resurrection_garden"

signal went_in
signal came_out

var world: World
var garden: Garden
var way_in: Interactable
var way_back: Interactable
var inside := false
## What the garden showed last. Kept for this sitting only: what a save should
## hold is for the Easter story to decide.
var remembered := {"state": "open_garden"}
var entry_ms := 0.0 # the last way in, for the performance notes

var _bird: Node
var _their_air: Environment
var _provider: Callable


## Whether this copy of the game may show the garden at all.
static func is_on() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, false)) or "--resurrection-garden" in OS.get_cmdline_user_args()


func build(into: World) -> void:
	name = "ResurrectionGate"
	world = into
	world.add_child(self)
	add_to_group("own_floor")
	set_process(false)
	_opening()


## Two shoulders of limestone with an olive tree over them, and a few worn stones
## that lead on from the lilies. It stands on the valley's very edge, where
## nobody could walk before.
func _opening() -> void:
	var art := Node3D.new()
	art.name = "ResurrectionOpening"
	art.position = OPENING
	add_child(art)
	Rock.show(art, Garden.cut("opening", _shoulders), "Shoulders")
	var tree := Rock.show(art, Garden.cut("olive_1_0.75", Olive.grow.bind(1, 0.75)), "Olive")
	tree.transform = Transform3D(Basis(Vector3.UP, 1.9).scaled(Vector3.ONE * 0.95), Vector3(-1.9, 0.5, -2.35))
	way_in = Interactable.create(world, STEP, "Walk into the quiet garden", enter, 0.62, 1.7)
	way_in.icon = "leaf"
	way_in.reach = 1.7
	# Coming near is enough to start shaping the garden, a little in each frame.
	# From the edge of this it is five seconds' walk to the opening.
	var near := Zone.create(world, OPENING + Vector3(8.0, 1, 0), Vector3(20, 4, 18))
	near.player_entered.connect(make_ready)
	way_in.tap_box(OPENING + Vector3(-0.2, 1.0, 0), Vector3(1.6, 2.0, 1.7))


## Shapes the garden ahead of time, a few milliseconds in each frame.
func make_ready() -> void:
	set_process(_to_shape())


func _to_shape() -> bool:
	return not Garden.is_prepared() and (garden == null or garden.made_for != Quality.tier())


func _process(delta: float) -> void:
	if _to_shape():
		Garden.prepare() # goes on from wherever it was
		Rock.breathe(roundi(clampf(delta * 0.25, BREATH.x, BREATH.y) * 1e6))
	else:
		set_process(false)


static func _shoulders() -> ArrayMesh:
	var work := Rock.new()
	for lump: Array in [
		[Vector3(-0.35, 0.55, -1.75), Vector3(0.95, 1.0, 0.78), 0.3], [Vector3(-0.6, 1.15, -2.15), Vector3(1.0, 0.75, 0.85), 1.4], [Vector3(0.35, 0.22, -2.25), Vector3(0.55, 0.45, 0.5), 2.0],
		[Vector3(-0.4, 0.5, 1.65), Vector3(0.9, 0.85, 0.72), 4.0], [Vector3(-0.75, 0.95, 2.05), Vector3(0.95, 0.6, 0.8), 5.1], [Vector3(0.3, 0.16, 2.2), Vector3(0.5, 0.36, 0.45), 0.9],
		[Vector3(-2.3, 0.45, -1.9), Vector3(1.1, 0.95, 0.9), 2.2], [Vector3(-2.4, 0.4, 1.8), Vector3(1.05, 0.8, 0.85), 3.1],
	]:
		work.pebble(lump[0], lump[1], lump[2], roundi(lump[2] * 10.0), Rock.LIME.lerp(Rock.LIME_WARM, 0.25))
	for i in 7: # worn stones, flush with the grass
		var x := 1.9 - 0.62 * i
		work.pebble(Vector3(x, 0.0, 0.16 * sin(i * 2.1)), Vector3(0.27, 0.045, 0.22), i * 1.3, i + 60, Rock.LIME_PALE)
	return work.mesh()


## Walks in. The first time, the garden is made behind the same step.
func enter() -> void:
	if inside or world == null or not GameState.is_exploring():
		return
	var began := Time.get_ticks_usec()
	world.player.stop()
	_rest_the_bird()
	if garden and garden.made_for != Quality.tier():
		garden.free() # another picture quality has been chosen since
		garden = null
	if garden == null:
		garden = Garden.new()
		garden.world = world
		garden.ground = world.visits.ground
		garden.position = PLACE
		world.add_child(garden)
		_way_back()
		garden.whole.player_exited.connect(func() -> void: _left.call_deferred())
		garden.restore(remembered)
	else:
		world.add_child(garden)
	world.regions[Garden.ID] = garden
	NavigationServer3D.map_force_update(world.visits.ground)
	# A save made in here holds the step in the valley. An older copy of the
	# game, or one with this garden switched off, then opens it without a care.
	_provider = SaveService.player_provider
	SaveService.player_provider = _step_outside
	_their_air = world.rig.camera.environment
	world.rig.camera.environment = garden.light.environment
	world.sun.visible = false
	inside = true
	garden.arrive(world.player)
	world.move_player_to_anchor("resurrection_arrival")
	entry_ms = (Time.get_ticks_usec() - began) / 1000.0
	went_in.emit()


## Walks back out to the step beside the lilies.
func leave() -> void:
	if inside:
		world.player.stop()
		world.player.teleport(STEP, -PI * 0.5)
		world.settle()
		world.rig.arrive()
		_left()


## The child is no longer in the garden, by whatever way (the map, bedtime).
func _left() -> void:
	if not inside or garden.whole.inside:
		return
	inside = false
	garden.leave()
	remembered = garden.presentation()
	world.rig.camera.environment = _their_air
	world.sun.visible = true
	_wake_the_bird()
	if SaveService.player_provider == _step_outside:
		SaveService.player_provider = _provider
	world.regions.erase(Garden.ID)
	world.remove_child(garden)
	came_out.emit()


## The guide bird knows no way to a job from here, and nobody is called away
## from this garden. It sleeps until the child is back in the valley.
func _rest_the_bird() -> void:
	_bird = get_tree().get_first_node_in_group("guide_bird")
	if _bird:
		_bird.call("hide_now")
		_bird.remove_from_group("guide_bird")
		_bird.process_mode = Node.PROCESS_MODE_DISABLED


func _wake_the_bird() -> void:
	if is_instance_valid(_bird):
		_bird.process_mode = Node.PROCESS_MODE_INHERIT
		_bird.add_to_group("guide_bird")
	_bird = null


## On the map a child in the garden stands where they went in (World.outdoors).
func outdoors(at: Vector3) -> Vector3:
	return STEP if inside and absf(at.x - PLACE.x) < 100.0 else at


static func _step_outside() -> Dictionary:
	return {"position": [STEP.x, STEP.y, STEP.z], "facing": -PI * 0.5}


## At the far end of the lane, where the child came in.
func _way_back() -> void:
	var at := Vector3(21.8, Land.floor_at(21.8, 4.8), 4.8)
	# Low, and a few steps behind the child: the view goes over it, and a tap on
	# the path ahead must never mean "back".
	way_back = Interactable.create(garden, at, "Go back to the valley", leave, 0.6, 1.0)
	way_back.icon = "door"
	way_back.reach = 1.4
	way_back.from_afar = false


func _exit_tree() -> void:
	if inside: # back to the title from in here
		inside = false
		_wake_the_bird()


## A garden that rests outside the scene belongs to nobody but this gate. One
## that is in the scene goes with the world.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(garden) and garden.get_parent() == null:
		garden.free()
