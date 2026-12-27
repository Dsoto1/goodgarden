extends RefCounted
## Work that is done once and shared, and pictures that rest while nobody can
## see them. Found with tools/guardian_probe.tscn, see docs/TABLETS.md.

const Profile := preload("res://scripts/child_profile.gd")
const Portrait := preload("res://scripts/ui/gardener_portrait.gd")


static func run(suite: Node, main: Main) -> void:
	_clothes(suite, main.world)
	await _portrait(suite, main)
	await _mirror(suite, main)
	await _rooms(suite, main.world)
	await _planted(suite, main.world)
	await _paintings(suite, main)


static func _meshes(person: CharacterModel) -> Array:
	return [person._crown, person._wear].map(func(holder: Node3D) -> Mesh: return (holder.get_node("Batched") as MeshInstance3D).mesh)


static func _clothes(suite: Node, world: World) -> void:
	var look := {"person": "tobias", "hat": "straw", "shirt": "cloth_blue", "hair_style": "short", "scarf": "cloth_red"}
	var one := CharacterModel.new().build(look)
	var two := CharacterModel.new().build(look.duplicate())
	var other := look.duplicate()
	other.hat = "cap"
	var three := CharacterModel.new().build(other)
	suite.check(_meshes(one) == _meshes(two), "two people with one look share their hair, hat and scarf")
	suite.check(_meshes(one)[0] != _meshes(three)[0], "another hat is another hat")
	suite.check(one._crown.get_node("Batched").material_override != two._crown.get_node("Batched").material_override, "each keeps a material of their own")
	suite.check(is_equal_approx(one.perch_position().y, two.perch_position().y), "a bird sits as high on either")
	var kept: WeakRef = weakref(_meshes(one)[0])
	one.free()
	suite.check(kept.get_ref() != null, "the clothes stay while somebody wears them")
	two.free()
	three.free()
	suite.check(kept.get_ref() == null, "and go with the last one")
	var people := world.get_tree().get_nodes_in_group(&"wardrobe").filter(func(p: Node) -> bool: return world.is_ancestor_of(p))
	var pieces := {}
	for p: CharacterModel in people:
		pieces[_meshes(p)[0]] = true
	suite.check(pieces.size() < people.size() * 0.75, "the valley's %d people share %d heads of hair" % [people.size(), pieces.size()])


## The pause page and the scrapbook show the child just as they are.
static func _portrait(suite: Node, main: Main) -> void:
	var child := main.world.player.model as CharacterModel
	var face := Portrait.new()
	face.snapshot = true
	main.add_child(face)
	face.show_child(Profile.read())
	var body := func(m: CharacterModel) -> Mesh: return (m._skeleton.get_node("Body") as MeshInstance3D).mesh
	suite.check(body.call(face.model) == body.call(child) and _meshes(face.model) == _meshes(child), "a portrait of the child isn't sewn again")
	suite.check(face.model._face_ink != child._face_ink, "but has a face of its own to smile with")
	face.free()
	await suite.frames()


static func _mirror(suite: Node, main: Main) -> void:
	var view := main.get_viewport()
	var asleep := view.disable_3d
	main.open_mirror()
	await suite.frames()
	suite.check(view.disable_3d and not main.creator.preview._stage.disable_3d, "the garden isn't drawn behind the mirror, and the child in it is")
	main.creator.close()
	suite.check(view.disable_3d == asleep, "it is back in the moment the mirror closes")
	await suite.frames()
	suite.check(GameState.is_exploring() and view.disable_3d == asleep, "and stays")
	view.disable_3d = true # a painted page is already resting it
	main.open_mirror()
	main.creator.close()
	suite.check(view.disable_3d, "the mirror never wakes what somebody else put to sleep")
	view.disable_3d = asleep
	await suite.frames()


## A sheet of pictures was unpacked again at every other door.
static func _rooms(suite: Node, world: World) -> void:
	var door := "outside_5"
	for number: int in [5, 7]:
		world.visits.enter(number)
		await suite.frames(3)
	world.move_player_to_anchor(door)
	world.visits.enter(1)
	await suite.frames(3) # both rooms are gone now
	for sheet: String in ["visit_art", "country_views"]:
		suite.check(ResourceLoader.has_cached("res://assets/storybook/%s.webp" % sheet), "%s is still there for the next room" % sheet)
	world.move_player_to_anchor("home_spawn")
	await suite.frames(3)
	var last := world.visits.active # as on the first morning, for the tests to come
	world.regions.erase(last.region_id)
	last.free()
	world.visits.active = null


## A finished job writes several facts. The orchard and the bean row were
## pulled up and planted again at each of them.
static func _planted(suite: Node, world: World) -> void:
	var garden: Region = world.regions.garden
	var valley: Region = world.regions.valley
	var facts := {}
	for key: String in ["harvest.apples", "garden.bed_spring", "garden.watered", "garden.measured", "garden.looked_closely_day", "orchard.planted", "grove.acorns", "grove.stone_path"]:
		facts[key] = WorldState.get_fact(key)
	var today := Days.current_day
	Days.current_day = 40
	WorldState.set_fact("garden.bed_spring", {"positions": [0.2, 0.5, 0.8], "planted_day": 39})
	WorldState.set_fact("garden.watered", 38)
	WorldState.set_fact("orchard.planted", 30)
	WorldState.set_fact("grove.acorns", {"day": 30, "positions": [0.3, 0.6]})
	WorldState.set_fact("grove.stone_path", ["stone_big", "stone_small"])
	await suite.frames()
	var beds := [garden._bed_1_plants, valley._orchard, valley._seedlings, valley._stones]
	var now := func() -> Array: return beds.map(func(b: Node) -> Array: return b.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()))
	var first: Array = now.call()
	suite.eq(first.map(func(b: Array) -> bool: return b.size() > 5), [true, true, true, true], "beans, apple trees, oaks and stones are out")
	# A tree and its seasonal layers now draw once apiece. Check the
	# blossom clusters in the mesh, rather than counting loose spheres.
	var bloom: Array = valley._blossoms.duplicate()
	var paired := func(m: MeshInstance3D) -> bool:
		# Two five-petalled flowers, three triangles per petal.
		return m.mesh.get_surface_count() == 1 and m.mesh.surface_get_array_len(0) == 24 * 2 * 5 * 3 * 3
	suite.check(bloom.size() == valley.ORCHARD.size() and bloom.all(paired), "each spring crown bears 24 pairs of blossoms in one draw")
	WorldState.set_fact("home.probe_day", 40)
	suite.check(now.call() == first, "something else that happened leaves every plant where it is")
	WorldState.clear_fact("home.probe_day")
	WorldState.set_fact("garden.watered", 40)
	var wet: Array = now.call()
	suite.check(wet[0] != first[0] and wet[0].size() == first[0].size() + 3 and wet.slice(1) == first.slice(1), "watering darkens the beans' own soil and touches nothing else")
	Days.current_day = 42
	garden.sync_with_world()
	suite.check(garden._bean_flowers.size() == 3 and garden._visits.perches.size() >= 3, "grown up, each has a flower a bee can find")
	Days.current_day = 43
	valley.sync_with_world()
	var trees: Array = now.call()[1]
	suite.check(trees.size() == valley.ORCHARD.size() and trees.all(func(m: MeshInstance3D) -> bool: return m in first[1] and m not in bloom) and valley._blossoms.is_empty(), "only the trees remain when blossom is over in summer")
	var distinct := {}
	var backed := true
	for tree: MeshInstance3D in trees:
		distinct[tree.mesh.get_aabb()] = true
		var look := tree.get_active_material(0) as ShaderMaterial
		if not look or look.shader != Style.shader("foliage") or look.get_shader_parameter("crown_reach") < 1.0 or tree.position not in valley.ORCHARD:
			backed = false
	suite.check(backed and distinct.size() == 3, "three distinct apple silhouettes step out of the camera at their own roots")
	WorldState.set_fact("grove.stone_path", ["stone_small"])
	suite.check(now.call()[3] != first[3] and now.call()[2] == first[2], "another pattern is another path")
	Days.current_day = 72
	WorldState.clear_fact("harvest.apples")
	valley.sync_with_world()
	var apples: Node3D = valley._apples
	suite.check(apples.visible and apples.get_child_count() == 3 and apples.get_children().all(func(m: MeshInstance3D) -> bool: return m.position in valley.ORCHARD and m.mesh.get_surface_count() == 1), "each tree bears its own batch of fruit at harvest")
	WorldState.set_fact("harvest.apples", true)
	suite.check(not apples.visible and now.call()[1] == trees, "picking takes the apples without rebuilding any tree")
	for key: String in facts:
		if facts[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, facts[key])
	Days.current_day = today
	valley.sync_with_world()
	garden.sync_with_world()
	suite.check((WorldState.has_fact("orchard.planted")) == not now.call()[1].is_empty(), "and all of it is this garden's again")
	await suite.frames()


## The journal and the boards find their paintings read before they need them.
static func _paintings(suite: Node, main: Main) -> void:
	const Story := preload("res://scripts/ui/storybook.gd")
	const Ahead := preload("res://scripts/activity/paintings_ahead.gd")
	Story.read_ahead()
	JournalPanel.read_ahead()
	var kept := Story._kept.size()
	main.open_journal()
	await suite.frames(3)
	suite.check(Story._kept.size() == kept, "opening the journal has nothing left to read")
	for page: Node in main._overlay_root.get_children():
		if page is JournalPanel:
			(page as JournalPanel).close()
	for sheet: String in Ahead.SHEETS:
		Story._kept.erase(sheet)
	var board := ActivityWorkspace.new()
	suite.add_child(board)
	Ahead.start(board)
	var reader: Node = board.get_child(-1)
	suite.check(not Story.is_read(Ahead.SHEETS[0]), "a board opens before its paintings are read")
	await suite.get_tree().create_timer(Ahead.SETTLED + 0.6).timeout
	suite.check(Ahead.SHEETS.all(Story.is_read) and not is_instance_valid(reader), "and while its opening words are up they all are")
	Story._kept.erase(Ahead.SHEETS[0])
	Ahead.start(board)
	reader = board.get_child(-1)
	board.step_index = 0
	await suite.get_tree().create_timer(Ahead.SETTLED + 0.1).timeout
	suite.check(not Story.is_read(Ahead.SHEETS[0]) and not is_instance_valid(reader), "but none once there are pieces to pick up")
	Ahead.start(board)
	board.free()
	Story.art(Ahead.SHEETS[0])
