class_name WildernessRegion
extends FarRegion
## The wilderness west of the valley, at the foot of the great waterfall:
## old trees, ferns and mossy rocks, a forest trail with its signpost, deer
## grazing in a clearing, and leaves of every shape underfoot.


const Kept := preload("res://scripts/world/kept_pattern.gd")
const KeptArt := preload("res://scripts/world/kept_art.gd")
const Wild := preload("res://scripts/world/woodland_animal.gd")
## Off the paths, by the fallen log, flower patch and pair of glades.
const SIGHTINGS := ["squirrel", "fox", "doe", "fawn", "deer"]
## The forest trail from the valley to the waterfall.
const TRAIL := [Vector3(16.5, 0, 12.0), Vector3(10.0, 0, 8.5), Vector3(3.0, 0, 3.0), Vector3(-3.0, 0, -3.0), Vector3(-9.0, 0, -9.0), Vector3(-14.0, 0, -15.5)]

var _kin: Array[Wild] = []
var _clock := 0.0
var _herd := 0.0
var _elapsed := 0.0
var _resting := false


func build() -> void:
	area = Rect2(-17, -17, 34, 34)
	# Arrive from the valley (east) looking north-west, toward the waterfall.
	lay_ground(Vector3(13.0, 0, 11.0), 0.9)
	path(TRAIL, 1.6, "path")
	path([Vector3(3.0, 0, 3.0), Vector3(-4.0, 0, 9.0), Vector3(-11.0, 0, 11.0)], 1.2, "path")
	CraftedProps.signpost(self, Vector3(5.2, 0, 2.8), [["Waterfall", 0.79], ["Valley", PI + 0.9]])
	# Big old trees round the clearings.
	for t: Array in [["grove_a_large", Vector3(-10.0, 0, 3.0)], ["twisted_tree", Vector3(9.0, 0, -6.0)], ["tree_b", Vector3(-4.0, 0, 14.0)],
			["grove_a_medium", Vector3(10.4, 0, 1.6)], ["tree_a", Vector3(-11.0, 0, -4.0)], ["twisted_tree_b", Vector3(2.5, 0, -10.0)], ["pine_wide", Vector3(13.0, 0, 15.0)],
			["grove_a_large", Vector3(6.0, 0, -14.0)], ["tree_a", Vector3(-15.0, 0, 13.0)], ["twisted_tree", Vector3(-5.0, 0, -13.0)], ["grove_a_medium", Vector3(12.5, 0, -13.5)]]:
		Props.place(self, str(t[0]), t[1], t[1].x, 1.25)
	ring_of_trees(["grove_b_medium", "tree_a", "pine_wide", "grove_a_small"], 20, 0.4, 81)
	for f: Vector3 in [Vector3(-7.8, 0, 1.0), Vector3(-1.0, 0, 10.0), Vector3(6.0, 0, -3.5), Vector3(-12.3, 0, -7.2), Vector3(5.0, 0, 9.0), Vector3(-2.0, 0, -9.0),
			Vector3(-12.0, 0, 7.0), Vector3(10.0, 0, -9.5), Vector3(0.5, 0, 12.0)]:
		Props.place(self, "fern", f, f.x, 1.3)
	for r: Array in [["rock_b", Vector3(-3.8, 0, -1.0)], ["rock_c", Vector3(6.5, 0, 9.1)], ["rock", Vector3(-9.0, 0, 8.0)], ["rock_flat", Vector3(8.0, 0, -1.0)],
			["rock_b", Vector3(-13.0, 0, -11.0)], ["rock_c", Vector3(-8.0, 0, -12.5)]]:
		Props.place(self, str(r[0]), r[1], r[1].z, 1.1)
	for m: Vector3 in [Vector3(-8.6, 0, 2.0), Vector3(-8.2, 0, 2.8), Vector3(8.4, 0, -4.6), Vector3(-3.0, 0, -8.0), Vector3(-3.6, 0, 12.8)]:
		Props.place(self, "mushroom", m, m.x)
	MeshKit.flowers(self, Vector3(-3.0, 0, 4.0), 2.6, 22, 83)
	MeshKit.flowers(self, Vector3(7.0, 0, -9.0), 2.0, 14, 84)
	# The border the child plants along the trail, on the way in.
	Kept.place(self, "wild_spring_flowers", Transform3D.IDENTITY, func(row: Array) -> Mesh:
		return KeptArt.flower_border(row, Kept.beside(TRAIL, row.size(), 5.6, 14.4, -1.24), Kept.winter())).grows()
	Props.place(self, "fallen_log", Vector3(6.0, 0, 1.0), 0.7)
	Props.place(self, "fallen_log", Vector3(-6.6, 0, -2.6), 2.2, 0.8)
	# A little woodcutter's camp off the side path.
	Props.place(self, "camp_tent", Vector3(-12.0, 0, 13.6), 2.6)
	Props.place(self, "campfire", Vector3(-9.6, 0, 13.0), 0.0)
	Props.place(self, "firewood", Vector3(-8.6, 0, 14.4), 0.4)
	# Fallen leaves of different shapes at the foot of the big trees.
	var colours := ["cloth_gold", "leaf_autumn", "leaf_light", "cloth_red"]
	for k in 30:
		var a := k * 2.39
		var at := Vector3(-9.4, 0.03, 3.0) + Vector3(cos(a), 0, sin(a)) * (0.5 + (k % 6) * 0.4)
		MeshKit.box(self, Vector3(0.18, 0.02, 0.12), at, colours[k % 4]).rotation.y = a
	visibility_changed.connect(_watch_glade)
	_watch_glade()
	for i in 4:
		var b := Wanderer.new().setup(AnimalModel.make("butterfly"), 960 + i)
		b.gait = "flutter"
		b.radius = 2.4
		b.position = Vector3(-4.0 + i, 0.4, 4.0)
		add_child(b)
	SoundSpot.looping(self, "waterfall", Vector3(-15.0, 1.0, -15.0), 34.0, -6.0)
	add_activity_focus(Vector3(0, 0.8, 0))


func _watch_glade() -> void:
	set_process(is_visible_in_tree())


## Nothing to build at the start of a garden. As the child approaches
## for the first time, sew one animal per tick. One clock for all five.
func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 1.0 / 30.0:
		return
	var dt := minf(_elapsed, .1)
	_elapsed = 0.0
	var world := get_parent() as World
	if not world or not world.player or not GameState.is_exploring():
		return
	var child := to_local(world.player.global_position)
	if child.length_squared() > 40.0 * 40.0:
		return
	_glade(child, dt, Settings.get_value("reduced_motion"))


func _glade(child: Vector3, dt: float, still: bool) -> void:
	if still and _resting:
		return
	if not still:
		_clock += dt
	if _kin.size() < SIGHTINGS.size():
		var animal := AnimalModel.make(SIGHTINGS[_kin.size()]) as Wild
		_kin.append(animal)
		add_child(animal)
		if animal.kind == "squirrel":
			animal.position = Vector3(7.52, 0, .8)
			animal.rotation.y = PI + .20
			animal.scale *= 1.10
		elif animal.kind == "fox":
			animal.position = Vector3(-5.94, 0, 3.48)
			animal.rotation.y = PI + .52
	# The family waits, ears still listening, instead of walking through
	# a child standing in their way. The fawn never gets left behind.
	var pace := 1.0
	for animal in _kin:
		if animal.is_deer():
			pace = minf(pace, smoothstep(1.4, 2.24, animal.position.distance_to(child)))
	if not still:
		_herd += dt * pace
	for i in _kin.size():
		var member := _kin[i]
		var step := _amble(member) * pace if member.is_deer() else 0.0
		if still or member.position.distance_squared_to(child) < 16.0 * 16.0:
			member.watch(_clock + i * 1.72, child, dt, still, step)
	_resting = still and _kin.size() == SIGHTINGS.size()


## Follow the doe instead of choosing a random destination that could
## lead over the planting basket. Ease into a pause at the fern bank.
func _amble(member: Wild) -> float:
	var buck := member.kind == "deer"
	var glade := Vector3(4.42, 0, -6.63) if buck else Vector3(-.49, 0, -7.4)
	var radius := 1.08 if buck else 1.38
	var t := _herd * (.23 if buck else .21) + (1.22 if buck else .28)
	var a := t - .96 * sin(t) + (1.04 if buck else .28)
	if member.kind == "fawn":
		a -= 1.24
	member.position = glade + Vector3(cos(a), 0, sin(a)) * radius
	member.rotation.y = PI - a
	return .216 * sin(a * (19.0 if member.kind == "fawn" else 14.0)) * smoothstep(0.0, .76, 1.0 - cos(t))
