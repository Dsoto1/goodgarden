extends RefCounted
## A single shared skin and face for each species. Paddock babies are
## optional friends and stay out of the farm's calls and task counters.

const Young := preload("res://scripts/world/pasture_young.gd")
const Farm := preload("res://scripts/world/lives/farm_life.gd")


static func run(suite: Node, main: Main) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	GameState.push_mode(GameState.Mode.EXPLORE)
	_coats(suite)
	_lamb(suite, main.world)
	_meadows(suite, main.world)
	GameState.pop_mode(GameState.Mode.EXPLORE)
	Settings.set_value("reduced_motion", still)


static func _coats(suite: Node) -> void:
	var vertices := 0
	var surfaces := 0
	var painted := true
	var shapes := {}
	for kind: String in FarmAnimal.KINDS:
		var animal := AnimalModel.make(kind) as FarmAnimal
		shapes[kind] = animal._cheeks.mesh
		for mesh: MeshInstance3D in animal.find_children("*", "MeshInstance3D", true, false):
			surfaces += mesh.mesh.get_surface_count()
			vertices += mesh.mesh.surface_get_array_len(0)
			var coat := mesh.material_override as ShaderMaterial
			painted = painted and coat.shader == preload("res://shaders/pet_coat.gdshader")
			painted = painted and coat.get_shader_parameter("stays_whole") == (kind not in ["horse", "cow"])
		animal.free()
	suite.check(painted and shapes.sheep == shapes.lamb, "shared fleece and faces, with camera cutaways only for the tall adults")
	suite.check(surfaces == 12 and vertices < 10000, "all six farm kinds keep two surfaces apiece and fewer than 10,000 vertices together")
	var left := FarmAnimal.make("pig")
	var right := FarmAnimal.make("pig")
	suite.add_child(left)
	suite.add_child(right)
	left.grin()
	left._grin.custom_step(.15)
	suite.check(left._cheeks.mesh == right._cheeks.mesh and left._cheeks.material_override.get_shader_parameter("smile") > .9 and right._cheeks.material_override.get_shader_parameter("smile") == 0.0, "only the pig that was patted closes its eyes")
	left.free()
	right.free()


static func _lamb(suite: Node, world: World) -> void:
	var lamb: Wanderer = world.lives._of("valley", "lamb")[0].who
	var life := Farm.new()
	life.pen = AnimalLives.FOLD
	life.begin(world.lives, lamb)
	var before := lamb.position
	var ewe := life._ewe
	var at := ewe.position
	lamb.position = Vector3(28, 0, -22)
	ewe.position = Vector3(25, 0, -22)
	for i in 50:
		life._catch_up(.1)
	var gap := lamb.position.distance_to(ewe.position)
	suite.check(gap > 1.0 and gap < 1.26 and not life._trailing, "a lamb catches up and grazes just beside its own ewe")
	lamb.pause_for(2.0)
	suite.check(not life.live(.1) and life.doing == "", "a pat comes before the ewe")
	life.finish()
	lamb.position = before
	ewe.position = at


static func _meadows(suite: Node, world: World) -> void:
	var farm: FarmRegion = world.regions.farmlands
	var hidden := true
	var inside := true
	var followed := true
	var quiet := true
	var stopped := true
	var single := true
	var child := world.player.global_position
	var all: Array[Young] = []
	for kind: String in ["calf", "foal", "piglet"]:
		var baby := farm.get_node("Young_" + kind) as Young
		all.append(baby)
		hidden = hidden and not baby.model
		world.player.global_position = baby.global_position
		baby._wake()
		baby._process(.02)
		var model := baby.model.get_node("Batched") as MeshInstance3D
		single = single and model.mesh.get_surface_count() == 1 and model.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var before := baby.mother.position
		baby.mother.position.x -= 1.5
		var start := baby.position
		for i in 50:
			baby._follow(.1)
		followed = followed and baby.position.distance_to(start) > 1.2 and not baby._walking
		baby.mother.position = Vector3(100, 0, -100)
		var at := baby.destination()
		inside = inside and baby.pen.grow(.01).has_point(Vector2(at.x, at.z))
		baby.mother.position = before
		quiet = quiet and baby.touch._parts.size() == 1 and baby.touch.leaves_room and not baby.touch.from_afar and baby.touch.guide_jobs.is_empty()
		baby._sleep()
		stopped = stopped and not baby.is_processing() and not baby.model.visible and not baby.touch.visible
	suite.check(hidden and stopped, "no young models to build on arrival at home, no stepping or tapping outside their view")
	suite.check(single and quiet, "one shadowless surface per little one, with no extra guiding, distant glow or task prompt")
	suite.check(followed and inside, "all three keep up and stay inside the safe part of each pen if their mother is called to a gate")
	var calf := all[0]
	world.player.global_position = calf.global_position
	calf._wake()
	calf._process(.01)
	Settings.set_value("reduced_motion", true)
	var old := calf.position
	var at := calf.mother.position
	calf.mother.position.x -= 1.5
	calf._follow(.1)
	calf.mother.position = at
	suite.check(old == calf.position and not calf._walking, "less motion skips the little trot")
	PetInvite.reset()
	calf.touch.trigger()
	suite.check(not calf.model.is_hopping() and calf.touch.prompt == PetInvite.PROMPT and not Pets.is_home("calf"), "a pat offers the usual invitation, without a hop in less motion")
	calf.touch.trigger()
	calf._sleep()
	calf._wake()
	calf._process(.01)
	suite.check(Pets.is_home("calf") and not calf.model.visible and not calf.touch.visible, "the invited calf is at home on the next visit, never in both places")
	Pets.send_back("calf")
	calf._process(.5)
	suite.check(calf.model.visible and calf.touch.visible, "a calf sent back to the farm can be patted again")
	PetInvite.reset()
	world.player.global_position = child
