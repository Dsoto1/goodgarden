extends RefCounted
## An ordinary walk in a throwaway garden, including its interruptions.
const Bond := preload("res://scripts/world/pet_bond.gd")
const Finds := preload("res://scripts/world/pet_finds.gd")
const Prints := preload("res://scripts/world/snow_prints.gd")


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	var world := main.world
	var w := world.get_node("PetFollower") as PetFollower
	var child := world.player
	var home: Region = world.regions.home
	suite.check(not Bond.share("puppy", "pat") and not Bond.share("cat", "guide"), "no trust for a pet still at the farm or a different friend's action")
	suite.check(Bond.share("cat", "pat") and not Bond.share("cat", "pat") and not Bond.familiar("cat"), "tapping the kitten over and over cannot hurry it")
	Bond.share(Pets.GUIDE, "guide")
	Days.current_day += 1
	Bond.share(Pets.GUIDE, "guide")
	suite.eq(Bond.favorite(Pets.GUIDE), "guide", "the guide remembers showing the way on two days")
	suite.check(Bond.share("cat", "pat") and Bond.familiar("cat") and Bond.favorite("cat") == "pat", "the kitten remembers gentle hands on another day")
	Days.current_day -= 1
	var memory := SaveService.snapshot()
	memory.player = SaveService.loaded_player
	WorldState.clear_fact("bond.cat")
	SaveService.restore(JSON.parse_string(JSON.stringify(memory)))
	suite.eq(Bond.favorite("cat"), "pat", "the favorite persists through the JSON save format")
	WorldState.set_fact("bond.lamb", {"trust": "no", "habit": 2})
	suite.check(not Bond.familiar("lamb") and Bond.favorite("lamb").is_empty(), "strange data stays harmless")
	WorldState.clear_fact("bond.lamb")
	for kind: String in ["puppy", "lamb", "bunny"]:
		Pets.mark_met(kind)
		Pets.invite(kind)
	Pets.set_walking("puppy")
	Settings.set_value("reduced_motion", true)
	child.teleport(home.to_global(Vector3(-2, 0, 6.5)), 0.0)
	await suite.frames(3)
	w._use.action.call()
	suite.check(not Bond.familiar("puppy") and not Bond.memory("puppy").is_empty(), "a real pat starts the puppy's own memory")
	w.set_process(false)
	world.set_mood("outdoor")
	w._outing.reset(w)
	w._outing.follow(w, w.kind, world, 0.1)
	child.global_position.z += 8.0
	w._outing.follow(w, w.kind, world, 0.1)
	suite.check(not Bond.familiar("puppy"), "a map jump is no walk")
	_stroll(w, world)
	suite.check(Bond.familiar("puppy") and not Bond.familiar("bunny"), "a pat and walk build trust for just this pet")
	suite.check(w.model.get_meta(&"offering", "") == "gift", "in Less motion the puppy holds a still stick")
	suite.check(Bond.answer(w, ["Hello"]).contains("stick"), "a pat can tell what the puppy has found")
	var leave := child.rise
	Interaction.begin_play(leave, [])
	w._outing.follow(w, w.kind, world, 0.1)
	suite.check(not w.model.has_meta(&"offering"), "the gift gets out of the way for another game")
	Interaction.end_play(leave)
	_stroll(w, world)
	suite.check(not w.model.has_meta(&"offering"), "no second stick or flutter in Less motion")
	Settings.set_value("reduced_motion", false)
	_stroll(w, world)
	suite.check(w.model.get_meta(&"offering", "") == "butterfly", "a sunny second pause has a visitor")
	child.global_position.z += 0.3
	w._outing.follow(w, w.kind, world, 0.15)
	suite.check(Bond.answer(w, ["Hello"]).contains("butterfly"), "a step closer for a pat leaves the butterfly on the nose")
	w._outing.follow(w, w.kind, world, 6.1)
	suite.check(not w.model.has_meta(&"offering"), "the visitor leaves without needing a tap")
	# The stamping path is shared with boots, but the companion has its own small buffer.
	w.global_position = Vector3(180, Terrain.height(180, 46), 46)
	w._outing._foot = w.global_position + Vector3.LEFT * 0.41
	w._outing._step(w, w.kind, false)
	var prints := w._outing._prints
	suite.check(prints and prints.shape == Prints.Shape.PAW and prints.multimesh.visible_instance_count == 1, "the puppy leaves just one paw print on sand")
	Pets.set_walking("lamb")
	suite.check(prints and prints.multimesh.visible_instance_count == 0, "changing companions clears the trail")
	w._outing._foot = w.global_position + Vector3.RIGHT * 0.41
	w._outing._step(w, w.kind, false)
	suite.check(prints and prints.shape == Prints.Shape.HOOF, "a lamb prints a cloven hoof")
	Settings.set_value("reduced_motion", true)
	suite.check(prints and prints.multimesh.visible_instance_count == 0, "Less motion clears the last hoof print")
	Bond.share("lamb", "pat")
	child.teleport(home.to_global(Vector3(-2, 0, 6.5)), 0.0)
	w.appear_behind(true)
	w._face_player = 0.0
	w.set_process(true)
	child.settle_at(child.global_position + Vector3.UP * 0.45, 0.0, false)
	GameState.push_mode(GameState.Mode.REFLECTION)
	await suite.wait(1.5)
	var paint := (w.model.get_node("Batched") as MeshInstance3D).material_override as ShaderMaterial
	suite.check(w._curled and Bond.familiar("lamb") and paint.get_shader_parameter("smile") == 1.0, "a trusting lamb falls asleep beside a seated child")
	GameState.pop_mode(GameState.Mode.REFLECTION)
	child.rise()
	await suite.frames(3)
	suite.eq(paint.get_shader_parameter("smile"), 0.0, "the lamb opens its eyes on the way up")
	Pets.send_back("puppy")
	suite.check(Bond.memory("puppy").is_empty() and Bond.familiar("lamb"), "saying goodbye forgets only this pet")
	for k: String in Finds.MOUTH:
		var pet := PetModel.make(k)
		var piece := Finds.bring(pet, k, false)
		var mesh := piece.get_child(0) as MeshInstance3D
		suite.check(mesh.mesh.get_surface_count() == 1 and mesh.mesh == Finds._gift(k) and
			(k == "bunny" or (piece as BoneAttachment3D).bone_name == "head"), "one reusable find at the mouth of the %s" % k)
		pet.free()
	Pets.mark_met("bird")
	Pets.invite("bird")
	Pets.set_walking("bird")
	world.set_mood("chapel")
	child.settle_at(child.global_position + Vector3.UP * 0.45, 0.0, false)
	w._process(0.1)
	suite.check(Bond.memory("bird").is_empty(), "waiting outside while the child sits in chapel is not a shared rest")
	world.set_mood("outdoor")
	w._process(0.1)
	suite.check(Bond.memory("bird").has("rest"), "a bird on the child's hat can share a quiet moment")
	child.rise()
	Pets.set_walking("")
	SaveService.restore(before)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)


static func _stroll(w: PetFollower, world: World) -> void:
	for i in 11:
		world.player.global_position.z -= 0.5
		w.global_position = world.player.global_position + Vector3.BACK
		w._outing.follow(w, w.kind, world, 0.2)
	w._outing.follow(w, w.kind, world, 1.6)
