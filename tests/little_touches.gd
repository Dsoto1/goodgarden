extends RefCounted
## Small things to touch (docs/review/LIVING_VILLAGE.md): the bells somebody
## answers, the bucket in the well, what sails round the fountain, the leaves
## along the fence, the drips after rain, and the animals and flour sacks that
## were made again.

const STEP := 1.0 / 60.0
const Sack := preload("res://scripts/world/crafted_props.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var before := child.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	var day := Days.current_day
	var letter := Invitations.pending_id
	var christmas := Christmas.on()
	Interaction.clear_focus()
	Settings.set_value("reduced_motion", false)
	Settings.set_value(Christmas.KEY, false)
	var village: Region = world.regions.village
	Days.start_day(60)
	Invitations.pending_id = ""
	await _bells(suite, village.get_node("AnsweringBells"))
	_well(suite, village.get_node("WellBucket"))
	_boats(suite, village.get_node("FountainBoats"), village)
	_leaves(suite, world, world.regions.garden.get_node("LeafDrift"))
	_drips(suite, world)
	_reach(suite, world)
	_sculpted(suite, world)
	_sacks(suite, world)
	Settings.set_value(Christmas.KEY, christmas)
	Settings.set_value("reduced_motion", still)
	child.teleport(before.origin, before.basis.get_euler().y)
	Days.start_day(day)
	Invitations.pending_id = letter
	await suite.frames()


static func _go(it: Node3D, seconds: float) -> void:
	for i in int(seconds / STEP):
		it.step(STEP)
	it.pose()


static func _bells(suite: Node, bells: Node3D) -> void:
	suite.check(bells.visible and bells.use.enabled, "the four bells stand by the music room in summer")
	await bells._get_ready()
	var facts := JSON.stringify(WorldState._facts)
	bells.ring(0)
	bells.ring(2)
	bells.ring(3)
	_go(bells, 0.1)
	suite.check(bells._bells[0].rotation.x != 0.0 and bells._bells[1].rotation.x == 0.0, "the bells that are rung swing, and the others hang still")
	suite.check(str(bells.tune) == "[0, 2, 3]", "the tune is remembered")
	_go(bells, 1.0)
	suite.check(bells.answers == 0, "nobody interrupts a child who is still playing")
	bells.ring(1)
	suite.check(bells.tune.size() == 4, "and another bell belongs to the same tune")
	_go(bells, bells.PATIENCE + bells.BEAT * 5)
	suite.check(bells.answers == 1, "after a quiet moment the piano indoors plays it back, once")
	suite.check(bells.tune.is_empty(), "and then it is somebody else's turn")
	_go(bells, 6.0)
	suite.check(bells.answers == 1 and bells.asleep(), "it does not play again by itself, and rests")
	for i in 12:
		bells.ring(i % 4)
	suite.check(bells.tune.size() == bells.LONGEST, "a very long tune is answered with its end")
	bells.settle()
	suite.check(bells.tune.is_empty() and not bells.is_processing(), "a child who walks away has left nothing unfinished")
	Settings.set_value("reduced_motion", true)
	bells.ring(0)
	_go(bells, 0.1)
	suite.check(bells._bells[0].rotation.x == 0.0, "with less motion a bell rings without swinging")
	_go(bells, bells.PATIENCE + 1.0)
	suite.check(bells.answers == 2, "and is answered all the same")
	Settings.set_value("reduced_motion", false)
	bells.settle()
	suite.check(JSON.stringify(WorldState._facts) == facts, "no bell is written down anywhere")


static func _well(suite: Node, well: Node3D) -> void:
	well.settle()
	var rest: float = well._bucket.position.y
	suite.check(well.visible and not well.full, "the bucket hangs empty over the well")
	well.touch()
	_go(well, well.DOWN)
	suite.check(well._bucket.position.y < rest - 0.4, "a touch lets it down")
	suite.check(not well._bucket.visible, "until the water closes over it")
	well.touch()
	_go(well, 1.0)
	suite.check(well.drawn == 0, "a second touch meanwhile changes nothing")
	_go(well, well.UNDER + well.UP)
	suite.check(well.full and well.drawn == 1 and well._inside.visible, "it comes up full")
	suite.check(absf(well._bucket.position.y - rest) < 0.05, "back to where it hung")
	_go(well, 5.0)
	suite.check(well.asleep() and well.full, "and hangs there full, at rest")
	well.touch()
	_go(well, well.POUR + 5.0)
	suite.check(not well.full and well.asleep(), "another touch tips it out again")
	well.touch()
	_go(well, 1.0)
	well.settle()
	suite.check(not well.full and absf(well._bucket.position.y - rest) < 0.01, "left halfway, it is simply up again")
	Settings.set_value("reduced_motion", true)
	well.touch()
	suite.check(well.full and not well.is_processing(), "with less motion it is full at once")
	Settings.set_value("reduced_motion", false)
	well.morning()
	suite.check(not well.full, "and empty again in the morning")


static func _boats(suite: Node, boats: Node3D, village: Region) -> void:
	var fish: Node3D = village.find_children("FountainFish", "", false, false)[0]
	suite.check(fish.visible and not boats.visible, "in summer the fountain is the golden fish's")
	for season: Array in [[10, "blossom"], [82, "leaves"]]:
		Days.start_day(season[0])
		Invitations.pending_id = ""
		suite.check(boats.visible and not fish.visible, "on day %d %s sail there instead" % season)
	var was: Vector2 = boats.boats[0].at
	var to: Vector2 = was.normalized() * 1.0
	boats._wave(to.rotated(0.3), 1.0)
	_go(boats, 1.5)
	suite.check(boats.boats[0].at.distance_to(was) > 0.08, "a wave pushes the nearest one off")
	for i in 12:
		boats._wave(Vector2.from_angle(i * 1.7) * 1.1, 1.0)
		_go(boats, 0.7)
	suite.check(boats.boats.all(func(b: RefCounted) -> bool: return b.at.length() >= boats.NEAREST - 0.01 and b.at.length() <= boats.FARTHEST + 0.01), "none is ever washed over the rim or into the stone")
	boats._near = false
	_go(boats, 3.0)
	suite.check(boats.asleep(), "with nobody near they lie still")
	Settings.set_value("reduced_motion", true)
	was = boats.boats[0].at
	boats.touch()
	suite.check(boats.boats[0].at == was and not boats.is_processing(), "with less motion the water only shows its ring")
	Settings.set_value("reduced_motion", false)


static func _leaves(suite: Node, world: World, drift: Node3D) -> void:
	Days.start_day(60)
	suite.check(not drift.visible and not drift.use.enabled, "no leaves along the fence in summer")
	var first := 61
	while str(Content.get_day(first).get("season", "")) != "Autumn":
		first += 1
	Days.start_day(first)
	var few: int = drift.showing()
	Days.start_day(first + 9)
	Invitations.pending_id = ""
	suite.check(drift.visible and drift.showing() > few and few > 10, "in autumn they gather, more every few days (%d, then %d)" % [few, drift.showing()])
	drift._kick(drift.middle, 0.7, 1.0)
	var loose: int = drift._loose.size()
	suite.check(loose > 3, "touched, some of them fly up (%d)" % loose)
	_go(drift, 0.3)
	suite.check(drift._loose.keys().any(func(i: int) -> bool: return drift._at[i].y > 0.2), "well off the ground")
	_go(drift, 8.0)
	suite.check(drift._loose.is_empty() and drift.asleep(), "and settle again")
	var beyond := 0
	for at: Vector3 in drift._at:
		if at.x > drift.from.x or at.x < drift.from.x - 1.4:
			beyond += 1
	suite.check(beyond == 0, "all on their own side of the fence")
	# Somebody walks through.
	var hops: int = drift.hops
	drift._inside = true
	for i in 90:
		world.player.global_position = drift.to_global(drift.from + drift.side * 0.3).lerp(drift.to_global(drift.to + drift.side * 0.3), i / 90.0)
		drift.step(STEP * 2.0)
	drift._inside = false
	suite.check(drift.hops - hops > 15, "feet make them hop too (%d)" % (drift.hops - hops))
	hops = drift.hops
	drift._inside = true
	for i in 30:
		drift.step(STEP)
	drift._inside = false
	suite.check(drift.hops == hops, "but not the feet of a child who stands still")
	drift.settle()
	Settings.set_value("reduced_motion", true)
	drift.touch()
	suite.check(drift._loose.is_empty(), "with less motion they only rustle")
	Settings.set_value("reduced_motion", false)


static func _drips(suite: Node, world: World) -> void:
	var weather := world.weather
	var eaves: MultiMeshInstance3D = weather._eaves
	weather.apply(true, world.environment.sky.sky_material)
	var after := 0
	var dry := 0
	for d in range(40, 130):
		if after == 0 and not Days.raining(d) and Days.raining(d - 1):
			after = d
		if dry == 0 and not Days.raining(d) and not Days.raining(d - 1):
			dry = d
	Days.start_day(after)
	weather.apply(true, world.environment.sky.sky_material)
	suite.check(eaves.visible and eaves._slow, "the morning after rain the eaves still drip (day %d)" % after)
	weather.apply(false, world.environment.sky.sky_material)
	suite.check(not eaves.visible, "not indoors")
	Settings.set_value("reduced_motion", true)
	weather.apply(true, world.environment.sky.sky_material)
	suite.check(not eaves.visible, "nor with less motion")
	Settings.set_value("reduced_motion", false)
	Days.start_day(dry)
	weather.apply(true, world.environment.sky.sky_material)
	suite.check(not eaves.visible, "and on an ordinary day everything is dry (day %d)" % dry)
	Days.start_day(after - 1)
	weather.apply(true, world.environment.sky.sky_material)
	suite.check(eaves.visible and not eaves._slow, "in the rain itself they run as before")


## Every one of them can be used from somewhere a child can stand.
static func _reach(suite: Node, world: World) -> void:
	var space := world.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.1
	body.shape = capsule
	body.collision_mask = MeshKit.LAYER_OBSTACLE
	var village: Region = world.regions.village
	for it: Node3D in [village.get_node("AnsweringBells"), village.get_node("WellBucket"), village.get_node("FountainBoats"), world.regions.garden.get_node("LeafDrift")]:
		var middle: Vector3 = it.to_global(it.middle)
		var free := 0
		for k in 16:
			var at: Vector3 = middle + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * (it.use.reach - 0.15)
			at.y = 0.75
			body.transform = Transform3D(Basis.IDENTITY, at)
			if space.intersect_shape(body, 1).is_empty():
				free += 1
		suite.check(free >= 5, "a child can stand by %s (%d of 16 places)" % [it.name, free])


## The owl, the hedgehog and the frogs: no longer a handful of plain balls,
## and still cheap.
static func _sculpted(suite: Node, world: World) -> void:
	for kind: String in ["owl", "hedgehog", "frogs"]:
		var it: Node3D = load("res://scripts/world/finds/%s.gd" % kind).new()
		world.add_child(it)
		var corners := 0
		var meshes := it.find_children("*", "MeshInstance3D", true, false)
		for m: MeshInstance3D in meshes:
			for s in m.mesh.get_surface_count():
				var arrays := m.mesh.surface_get_arrays(s)
				corners += arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] else arrays[Mesh.ARRAY_VERTEX].size()
		print("  %s: %d triangles in %d meshes" % [kind, corners / 3, meshes.size()])
		suite.check(corners / 3 > 600 and corners / 3 < 10000, "the %s is modelled, within reason (%d triangles)" % [kind, corners / 3])
		it.free()


	# What is drawn ahead is what the scripts draw today.
	const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
	var library: MeshLibrary = load(Sculpt.BAKED)
	for kind: String in ["owl", "hedgehog", "frogs"]:
		var pieces: Dictionary = load("res://scripts/world/finds/%s.gd" % kind).pieces()
		var stale := []
		for key: String in pieces:
			var item := library.find_item_by_name(key)
			if item < 0 or _print(library.get_item_mesh(item)) != _print(pieces[key].call().mesh()):
				stale.append(key)
		suite.check(stale.is_empty(), "the %s in assets/sculpts.res is up to date %s (run tools/bake_sculpts.tscn)" % [kind, stale])
	var washing: Dictionary = load("res://scripts/world/wonders/washing.gd").drawn()
	for key: String in washing:
		var item := library.find_item_by_name(key)
		suite.check(item >= 0 and _print(library.get_item_mesh(item)) == _print(washing[key].call()), "%s is up to date there too" % key)
	suite.check(Sculpt._made.keys().any(func(key: String) -> bool: return key.begins_with("washing")) \
		and Sculpt._made.keys().all(func(key: String) -> bool: return library.find_item_by_name(key) >= 0), "and nothing had to be drawn while somebody played")


## Tells one mesh from another, whatever was rounded when it was saved.
static func _print(mesh: ArrayMesh) -> String:
	var arrays := mesh.surface_get_arrays(0)
	var sum := Vector3.ZERO
	var far := 0.0
	var dye := Vector3.ZERO
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		sum += p
		far += p.length()
	for c: Color in arrays[Mesh.ARRAY_COLOR]:
		dye += Vector3(roundf(c.r * 255.0), roundf(c.g * 255.0), roundf(c.b * 255.0))
	return "%d %d %s %s %s" % [arrays[Mesh.ARRAY_VERTEX].size(), arrays[Mesh.ARRAY_INDEX].size(), sum.snappedf(0.01), snappedf(far, 0.01), (dye / 255.0).snappedf(1.0)]


static func _sacks(suite: Node, world: World) -> void:
	var there := Node3D.new()
	world.add_child(there)
	var sack := Sack.flour_sack(there, Vector3.ZERO)
	var white := 0.0
	var all := 0.0
	for m: MeshInstance3D in sack.find_children("*", "MeshInstance3D", true, false):
		var size := m.get_aabb().get_volume()
		all += size
		if m.material_override == Palette.mat("cloth_cream"):
			white += size
	suite.check(white < all * 0.1, "a sack of flour is sacking, not a white ball")
	suite.check(sack.get_child_count() > 12, "with a neck, a string and the mill's mark")
	there.free()
