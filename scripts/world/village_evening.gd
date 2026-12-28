extends Node
## How the village goes to rest while the evening is golden. One neighbour
## after another puts the day's things away, walks home and is gone behind
## their own door; cloths lie over the market stalls, the birds go up to
## roost. (The lamps have their own turns: World.lamps.) The square stays open
## all night, and whoever the child is with stays as long as they like.
##
## The hour is that of the day's free play (DayLight), so a child who comes
## back late finds the village as it would be by then.

const DayLight := preload("res://scripts/world/day_light.gd")
const Round := preload("res://scripts/world/neighbour_day.gd")
const Cover := preload("res://scripts/world/stall_cover.gd")

## Who goes when, in seconds after the sun began to go down; the stall they
## put away first, or -1; and their door: a house number (Visits.HOMES) or an
## anchor in front of it. (Numbers for names are the market visitors.)
const PLAN := {
	"0": [25.0, 1, 6],
	"tobias": [55.0, 0, "village_bakery_door"],
	"1": [85.0, 2, 2],
	"ruth": [120.0, 3, 5],
	"3": [155.0, -1, 1],
	"4": [180.0, -1, 4],
	"2": [205.0, -1, 3],
	"amos": [230.0, -1, "village_workshop_door"],
	"miriam": [250.0, -1, 7],
}
const LOADS := {0: "bread", 3: "basket"} # what is left of the day; the others carry a sack
## Mrs. Ruth takes the washing in on her way. Where she stands, in the village.
const WASHING := "ruth"
const BY_THE_LINE := Vector3(14.0, 0, 6.95)
const CHILDREN := 300.0
const FAMILY := 170.0 # the child's own family comes home
const KITTEN := 190.0 # and the cat to its basket
const ROOST := [140.0, 163.0, 175.0, 210.0]
## After this long nobody waits any more for the right moment to walk.
const LATE := 90.0
const FAR := 40.0
const LOOK := 0.5

@onready var world := get_parent() as World
@onready var market: Region = world.regions.village
@onready var square: HideAndSeek = market.get_node_or_null("HideAndSeek")

var covers := {} # stall -> Cover, those made so far
var covered := {} # stall -> true, those laid
var washing: Node3D # on the line behind her house
var steps := preload("res://scripts/world/doorstep_lights.gd").new()
var _people := {} # as in PLAN
var _birds: Array = [] # [bird, its place on the ground]
var _look := 0.0


func _init() -> void:
	name = "VillageEvening"


func _ready() -> void:
	add_to_group("mood_listeners")
	add_to_group("village_evening")
	_people["miriam"] = world.npcs.miriam.routine
	for id: String in market._villagers:
		_people[id] = market._villagers[id][0].routine
	for i in market.shoppers.size():
		_people[str(i)] = market.shoppers[i].routine
	for bird: Wanderer in market.birds:
		_birds.append([bird, bird.position])
	washing = market.find_child("Washing", true, false)
	world.add_child.call_deferred(steps)
	var doors := {}
	for id: String in PLAN:
		doors[id] = _door(PLAN[id][2])
	steps.build(doors)
	Days.day_started.connect(_morning.unbind(1))
	_morning()


## Everyone up and everything open again. (The neighbours see to themselves.)
func _morning() -> void:
	for i: int in covers:
		(covers[i] as Cover).fold(true)
	covered.clear()
	steps.all_out()
	for each: Array in _birds:
		_land(each[0], each[1])
	if square:
		square.go_home(false)
	world.household.gather(false)
	_look = 0.0
	set_process(clock() >= 0.0)
	if is_processing():
		_arrange(true)


func begin_evening() -> void:
	set_process(true)


## Seconds since the sun began to go down, or less than 0.
func clock() -> float:
	return world.free_play - DayLight.daylight(world._free_day()) if world.free_play >= 0.0 else -1.0


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0 and GameState.is_exploring():
		_look = LOOK
		_arrange(false)


## `at_once`: the garden is just being opened.
func _arrange(at_once: bool) -> void:
	var now := clock()
	for id: String in PLAN:
		var person := _people.get(id) as Round
		if person == null or person.gone:
			if at_once and person and PLAN[id][1] >= 0:
				cover(PLAN[id][1], true)
			if person and now >= PLAN[id][0]:
				steps.burn(id)
				if id == WASHING and washing:
					washing.bring_in()
			continue
		if now >= PLAN[id][0]:
			_send_home(person, PLAN[id], now - float(PLAN[id][0]), at_once, id)
	for k in _birds.size():
		var bird: Wanderer = _birds[k][0]
		if bird.is_processing() and now >= ROOST[k % ROOST.size()]:
			_fly_up(bird, k, at_once)
	if square and square.is_out() and not Interaction.playing():
		if now >= CHILDREN and (at_once or not square.playing and not square.at_lunch and _unseen(square)):
			square.go_home(true)
	if now >= FAMILY and not world.household.evening and (at_once or _nobody_sees_the_family()):
		world.household.gather(true)
		var line: Node = (world.regions.home as Region).find_child("Washing", true, false)
		if line:
			line.bring_in()
	if now >= KITTEN:
		get_tree().call_group("pet_follower", "bedtime")


## They are never seen to vanish from the market or to appear at the hearth.
func _nobody_sees_the_family() -> bool:
	var child := world.player.global_position
	if world.mood == "home" or child.distance_to((world.regions.home as Region).global_position) < 16.0:
		return false
	return world.household.guests.values().all(func(who: Node3D) -> bool: return who.global_position.distance_to(child) > 20.0)


func _send_home(person: Round, plan: Array, waited: float, at_once: bool, id := "") -> void:
	var stall: int = plan[1]
	if at_once and waited > 40.0 or _unseen(person.actor) and (person.can_go_home() or person.homeward):
		if stall >= 0:
			cover(stall, true)
		if id == WASHING and washing:
			washing.bring_in()
		person.be_home()
		steps.burn(id)
	elif person.homeward == null and not at_once and not Settings.get_value("reduced_motion"):
		# With Less motion nobody walks about: they are gone the next time
		# the child looks.
		var work := _work(stall)
		if id == WASHING and washing and washing.hanging() > 0:
			work.then = {"at": market.to_global(BY_THE_LINE), "yaw": market.global_rotation.y - PI / 2.0, "pieces": washing.hanging()}
		if person.go_home(_door(plan[2]), work) and stall >= 0:
			person.homeward.packed.connect(cover.bind(stall))
			if work.has("then"):
				person.homeward.taken_down.connect(washing.take_one)


## Out of the child's sight: far off, indoors, or for a while already behind
## their back.
func _unseen(who: Node3D) -> bool:
	if world.mood != "outdoor":
		return true
	var away := who.global_position.distance_to(world.player.global_position)
	if away > FAR:
		return true
	return away > 12.0 and clock() > PLAN.miriam[0] + LATE and not world.rig.camera.is_position_in_frustum(who.global_position + Vector3.UP)


func _door(which: Variant) -> Dictionary:
	if which is String:
		var mark := world.anchor(which)
		return {"out": mark.global_position, "in": mark.global_position + mark.global_basis.z * 1.0}
	var home: Array = world.visits.HOMES[which]
	var region: Region = world.regions[home[0]]
	var sill: Vector3 = region.to_global(world.visits.threshold(region, which))
	return {"out": sill + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(home[5])) * 1.05, "in": sill}


## At the fountain side of the counter, where there is room to stand.
func _work(stall: int) -> Dictionary:
	if stall < 0:
		return {}
	var counter: Node3D = market.stalls[stall]
	return {"at": counter.to_global(Vector3(0.1, 0, 0.98)), "yaw": counter.global_rotation.y, "load": LOADS.get(stall, "flour")}


# --- The stalls ------------------------------------------------------------

func cover(stall: int, at_once := false) -> void:
	if covered.has(stall):
		return
	covered[stall] = true
	if not covers.has(stall):
		var cloth := Cover.new()
		cloth.name = "Cover"
		market.stalls[stall].add_child(cloth)
		cloth.sew(market.goods[stall], str(market.STALLS[stall][1]).replace("awning", "cloth"))
		covers[stall] = cloth
	(covers[stall] as Cover).lay(at_once)


## The child wants something from it after all.
func uncover(stall: int) -> void:
	if covered.erase(stall):
		(covers[stall] as Cover).fold()


# --- The birds -------------------------------------------------------------

## Up on the ends of the awnings, two and two.
func _fly_up(bird: Wanderer, k: int, at_once: bool) -> void:
	bird.set_process(false)
	var counter: Node3D = market.stalls[[1, 3, 1, 3][k % 4]]
	var side := -1.0 if k < 2 else 1.0
	var perch: Vector3 = market.to_local(counter.to_global(Vector3(side * 0.87, 2.575, -0.36)))
	var turn := counter.global_rotation.y + side * 0.5
	if at_once or Settings.get_value("reduced_motion") or _unseen(bird):
		bird.position = perch
		bird.rotation.y = turn
		return
	var from := bird.position
	bird.rotation.y = atan2(from.x - perch.x, from.z - perch.z)
	var tw := bird.create_tween()
	tw.tween_method(func(t: float) -> void:
		bird.position = from.lerp(perch, t) + Vector3.UP * (0.7 * sin(t * PI))
		bird.model.rotation.x = 0.35 * cos(t * PI)
		bird.model.position.y = 0.03 * sin(t * 60.0), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		bird.model.rotation.x = 0.0
		bird.model.position.y = 0.0)
	tw.tween_property(bird, "rotation:y", turn, 0.4)


func _land(bird: Wanderer, at: Vector3) -> void:
	if not bird.is_processing():
		bird.position = at
		bird._target = at
		bird.model.rotation.x = 0.0
		bird.set_process(true)
