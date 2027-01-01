extends RefCounted
## One little place per friend, with no extra work for the child.


const Bed := preload("res://scripts/world/cat_bed.gd")
const Cat := preload("res://scripts/world/lives/cat_life.gd")


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var bed := main.world.regions.home.get_node("CatBasket") as Bed
	var pen := main.get_tree().get_first_node_in_group("pet_pen") as PetPen
	var wicker := bed.trim.mesh
	Pets.set_typed_name("cat", "Marigold")
	suite.check(bed.tag.text == "Marigold" and bed.trim.mesh == wicker, "a name stitches on without rebuilding the basket")
	var blanket := bed.quilt.material_override
	Pets.set_look("cat", "extra", "cloth_blue")
	suite.check(bed.trim.mesh != wicker and bed.thread == Palette.color("cloth_blue"), "the little bowl and wool pick up the kitten's collar")
	suite.check(bed.quilt.material_override == blanket, "dressing the cat keeps the child's chosen blanket")
	suite.check(bed.trim.mesh.get_surface_count() == 1 and bed.find_children("*", "Light3D", true, false).is_empty(), "the enamel stove shares the wicker draw with no dynamic light")
	suite.check(bed.find_children("*", "CollisionObject3D", true, false).is_empty(), "the cat's things do not block the way to the blanket")
	for kind: String in Pets.PEN_KINDS:
		Pets.mark_met(kind)
		Pets.invite(kind)
	await suite.frames(2)
	var all := pen._bedding.mesh
	suite.check(pen._threads.size() == Pets.PEN_KINDS.size() and all.get_surface_count() == 1, "seven pets share a single batch for the soft details")
	suite.check(pen._bedding.visibility_range_end == PetPen.FAR and pen._bedding.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "little details retire with the animals and cast no extra shadows")
	suite.check(pen._signs.values().all(func(l: Label3D) -> bool: return l.position.y >= .45), "names are up under the eaves, off the straw")
	Pets.set_typed_name("puppy", "Biscuit")
	suite.check(pen._signs.puppy.text == "Biscuit" and pen._bedding.mesh == all, "a name alone changes just the sign")
	var houses := pen._built
	Pets.set_look("puppy", "extra", "cloth_green")
	suite.check(pen._built == houses and pen._bedding.mesh != all and pen._threads.puppy == Palette.color("cloth_green"), "a new collar re-trims the bedding without rebuilding houses")
	Pets.set_look("bird", "coat", "robin")
	suite.check(pen._threads.bird != pen._threads.puppy and pen._threads.bird == PetPen.Comforts.thread("bird"), "the seed shelf follows the bird's plumage")
	for kind: String in Pets.PEN_KINDS:
		Pets.send_back(kind)
	await suite.frames(2)
	suite.check(pen._bedding == null and pen._threads.is_empty(), "the pen clears when the last friend goes back")
	_greeting(suite, main)
	SaveService.restore(before)
	await suite.frames(3)

## A spare model uses the real greeting and poses without commandeering the
## garden's kitten, which may already be playing with the sunspot.
static func _greeting(suite: Node, main: Main) -> void:
	var look := Pets.look("cat")
	var cat := Wanderer.new().setup(PetModel.make("cat", look), 3)
	main.world.add_child(cat)
	cat.set_meta(&"pet_kind", "cat")
	var life := Cat.new()
	life.look = look
	life.begin(main.world.lives, cat)
	cat.global_position = life.child().global_position + Vector3.FORWARD * .9
	life.start("greet", 1.05)
	life.still = false
	life._greet(.05)
	suite.check(life.joints._face.to.x == 0 and life.joints._gaze.z == 0, "a slow blink for new friends")
	WorldState.set_fact("bond.cat", {"trust": true})
	life._greet(.05)
	suite.check(life.joints._gaze.z > .3 and life.joints._head.to.x < 0, "the family's kitten leans a cheek into a familiar greeting")
	life.still = true
	life._greet(.05)
	suite.check(life.joints._gaze.z == 0 and life.joints._head.to.x == 0, "less motion keeps the slow blink without the nuzzle")
	life.finish()
	cat.queue_free()
