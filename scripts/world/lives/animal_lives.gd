class_name AnimalLives
extends Node
## The animals' own lives (docs/review/LIVING_VILLAGE.md). An animal potters
## about its yard as it always has; when a child is near enough to watch, it
## is given a life of its own as its Wanderer's routine: a hen's, a cat's, a
## lamb's. When the child has gone it is taken back, so only what can be seen
## costs anything. This looks round a few times a second and does nothing
## in between.
##
## Who has been stroked is remembered in one fact, FRIENDS, and only used so
## that an animal knows its friend again. Nothing counts it or shows it.

const Life := preload("res://scripts/world/lives/life.gd")
const Hen := preload("res://scripts/world/lives/hen_life.gd")
const Cat := preload("res://scripts/world/lives/cat_life.gd")
const Farm := preload("res://scripts/world/lives/farm_life.gd")
const Bath := preload("res://scripts/world/lives/bird_bath.gd")
const WaterRings := preload("res://scripts/world/wonders/water_rings.gd")

const FRIENDS := "animals.friends" # {animal: the day it was first stroked}
const ID := &"friend_id"
const LOOK := 0.4 # seconds
const NEAR := {"low": 10.0, "medium": 13.0, "high": 16.0}
const LET_GO := 4.0 # metres farther off than that
## Seconds after the sun began to go down when the animals settle, and how
## much later each one of a flock thinks of it.
const TO_BED := 95.0
const ONE_BY_ONE := 11.0
const BATH_EVERY := 45.0

## Sleeping places, in the region's own space.
const BY_THE_COOP := [Vector3(-1.50, 0, 1.62), Vector3(-1.95, 0, 1.66), Vector3(-2.38, 0, 1.60)]
const BY_THE_WASHING := [Vector3(13.35, 0, 9.55), Vector3(13.78, 0, 9.50), Vector3(14.20, 0, 9.58)]
const BY_THE_LANTERN := {"cat": Vector3(-2.20, 0.055, -6.28), "dog": Vector3(-3.02, 0.055, -6.12)} # two friends in its light
const FOLD := Rect2(24.7, -24.4, 5.7, 3.5) # clear of the troughs

@onready var world := get_parent() as World
var _flock: Array[Dictionary] = [] # {who, kind, make}
var _look := 0.0
var _bathers: Array[Wanderer] = []
var _bath_in := 6.0
var _bather := 0
var _rings := {} # puddle -> WaterRings


func _init() -> void:
	name = "AnimalLives"


func _ready() -> void:
	for region: Region in world.regions.values():
		for one in region.get_children():
			var w := one as Wanderer
			if w == null or w.model == null or not is_instance_valid(w.model):
				continue
			var kind := str(w.model.get_meta(AnimalModel.SPECIES, w.get_meta(&"pet_kind", "")))
			match kind:
				"chicken":
					_flock.append({"who": w, "kind": "hen", "region": region})
				"cat":
					_flock.append({"who": w, "kind": "cat", "region": region})
					if region.region_id == "village":
						w.set_meta(ID, "tabby")
				"sheep", "lamb", "cow", "pig", "dog":
					_flock.append({"who": w, "kind": kind, "region": region})
				"bird":
					if region.region_id == "village":
						_bathers.append(w)
						w.model.scale = Vector3.ONE * 1.4 # as large as the ones at the feeders, or nearly
	var lambs := _of("valley", "lamb")
	for i in lambs.size():
		lambs[i].who.set_meta(ID, "lamb_%d" % i)
	for dog in _of("village", "dog"):
		dog.who.set_meta(ID, "pug")
	Days.day_started.connect(_morning.unbind(1))
	Settings.changed.connect(_setting)


func _of(place: String, kind: String) -> Array:
	return _flock.filter(func(one: Dictionary) -> bool: return one.kind == kind and one.region.region_id == place)


# --- Friends --------------------------------------------------------------------

## The child has stroked this one.
static func befriend(w: Wanderer) -> void:
	var id := str(w.get_meta(ID, ""))
	if id.is_empty():
		return
	var known: Variant = WorldState.get_fact(FRIENDS)
	var all: Dictionary = (known as Dictionary).duplicate() if known is Dictionary else {}
	if not all.has(id):
		all[id] = Days.current_day
		WorldState.set_fact(FRIENDS, all)


## Whether it has met the child before. Gardens from before this was kept
## remember that a lamb was stroked, not which: the first one says it was it.
func knows(w: Wanderer) -> bool:
	if w.has_meta(&"pet_kind"):
		return Pets.has_met(str(w.get_meta(&"pet_kind")))
	var id := str(w.get_meta(ID, ""))
	var known: Variant = WorldState.get_fact(FRIENDS)
	if known is Dictionary and not id.is_empty() and (known as Dictionary).has(id):
		return true
	return id == "lamb_0" and not (known is Dictionary and (known as Dictionary).keys().any(func(k: Variant) -> bool: return str(k).begins_with("lamb"))) and Journal.has_entry("found", "pet_lamb")


# --- Coming and going -----------------------------------------------------------

func _morning() -> void:
	for one in _flock:
		_let_go(one)
	for bird in _bathers:
		if bird.routine is Bath:
			(bird.routine as Life).finish()
	_bath_in = 6.0
	_look = 0.0


func _setting(key: String) -> void:
	if key == "reduced_motion":
		_morning()


## Whether it is bedtime, for this one.
func resting(who: Wanderer = null) -> bool:
	var evening := get_tree().get_first_node_in_group("village_evening")
	if evening == null:
		return false
	return evening.clock() > TO_BED + (ONE_BY_ONE * (who.get_index() % 4) if who else 0.0)


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or world.player == null:
		return
	_look = LOOK
	look_round()


func look_round() -> void:
	var child := world.player.global_position
	var near: float = NEAR.get(Quality.tier(), 13.0)
	var outdoors: bool = world.mood in ["outdoor", "home"] # from the cottage door one sees the yard
	var camera := world.rig.camera
	for one in _flock:
		var w: Wanderer = one.who
		var life := w.routine as Life
		var gap := w.global_position.distance_to(child)
		var free := outdoors and w.is_processing() and w.is_visible_in_tree()
		if life == null:
			if free and gap < near and w.routine == null and not _at_play(w):
				_give(one)
		elif not free or gap > near + LET_GO or _at_play(w) or _stale(one):
			_let_go(one)
		else:
			life.seen = camera.is_position_in_frustum(w.global_position + Vector3.UP * 0.2)
	_bath_in -= LOOK
	if _bath_in <= 0.0:
		_bath_in = 2.0
		if _bathe(child):
			_bath_in = BATH_EVERY


## The family's cat has its joints from the game with the light on the rug.
func _at_play(w: Wanderer) -> bool:
	if not w.has_meta(&"pet_kind"):
		return false
	var spot := (world.regions.home as Region).get("sunspot") as Node
	return spot != null and (spot.kitten.joints != null or spot.in_room(w.global_position))


## A new coat or collar is a new model.
func _stale(one: Dictionary) -> bool:
	return one.kind == "cat" and (one.life as Cat).joints.model != one.who.model


func _give(one: Dictionary) -> void:
	var w: Wanderer = one.who
	var village: bool = one.region.region_id == "village"
	var life: Life
	match one.kind:
		"hen":
			life = Hen.new()
			var yard := _of(one.region.region_id, "hen")
			var i := yard.find(one)
			# The second goes after the first, the third after the second.
			if i > 0 and one.region.region_id != "home" or i == 1:
				life.friend = yard[i - 1].who
			life.scratcher = [0.35, 0.3, 0.75, 0.5][i % 4]
			var row: Array = BY_THE_WASHING if village else (BY_THE_COOP if one.region.region_id == "home" else [])
			if i < row.size():
				life.perch = row[i] + (HomeSurprises.COOP if one.region.region_id == "home" else Vector3.ZERO)
				life.perch_turn = [PI + 0.25, PI, PI - 0.3][i]
		"cat":
			life = Cat.new()
			life.look = {"marks": "tabby"} if village else Pets.look("cat")
			if village:
				life.bed = BY_THE_LANTERN.cat
				life.bed_turn = 0.9
		_:
			life = Farm.new()
			if one.kind == "lamb" and one.region.region_id == "valley":
				life.pen = FOLD
				var lambs := _of("valley", "lamb")
				var knows_first := lambs.find(one)
				for k in lambs.size():
					if knows(lambs[k].who):
						knows_first = k
						break
				if lambs[knows_first] != one:
					life.elder = lambs[knows_first].who
			if one.kind == "dog":
				life.bed = BY_THE_LANTERN.dog
				life.bed_turn = -0.7
				life.way_to_bed = [Vector3(-3.4, 0, 3.0), Vector3(-3.4, 0, -3.0)] as Array[Vector3] # round the fountain
	one.life = life
	life.begin(self, w)
	if resting(w) and get_tree().get_first_node_in_group("village_evening").clock() > TO_BED + 60.0:
		life.call("be_at_rest")


func _let_go(one: Dictionary) -> void:
	var w: Wanderer = one.who
	if is_instance_valid(w) and w.routine is Life:
		# In the morning, and once nobody looks, it is back in its own place.
		var strayed := w.position.distance_to(w.home) > w.radius + 1.0
		(w.routine as Life).finish()
		if strayed and not w.is_following() and not w.is_visiting():
			w.position = w.home
			w._target = w.home


# --- The morning after rain -----------------------------------------------------

## One bird, then another, at the puddle the child can see but isn't in.
func _bathe(child: Vector3) -> bool:
	if not Days.after_rain() or world.mood != "outdoor" or Settings.get_value("reduced_motion") or resting() or _bathers.is_empty():
		return false
	if _bathers.any(func(b: Wanderer) -> bool: return b.routine is Bath):
		return false
	var best: Node3D = null
	var best_gap := 13.0
	for puddle in world.weather._puddles:
		var gap := puddle.global_position.distance_to(child)
		if gap > 3.2 and gap < best_gap and world.rig.camera.is_position_in_frustum(puddle.global_position):
			best = puddle
			best_gap = gap
	if best == null or best.global_position.distance_to((world.regions.village as Region).global_position) > 14.0:
		return false
	var bird := _bathers[_bather % _bathers.size()]
	_bather += 1
	if not bird.is_processing() or bird.routine != null:
		return false
	var life := Bath.new()
	life.puddle = best
	if not _rings.has(best):
		var rings := WaterRings.new(6)
		rings.position.y = 0.045
		best.add_child(rings)
		rings.keep_within(0.62)
		_rings[best] = rings
	life.rings = _rings[best]
	life.spot = best.global_position + Vector3(0.05, 0.03, -0.10)
	life.begin(self, bird)
	return true
