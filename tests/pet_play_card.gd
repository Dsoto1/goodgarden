extends RefCounted
## The book asks before leaving a room. Only Play can start the game.
const Tiles := preload("res://scripts/ui/pet_tiles.gd")


## Observe the exact handoff to the walker. The world tests exercise the
## running games separately, with their own staging and clear sight lines.
class Listener:
	extends PetFollower
	var calls: Array[String] = []

	func _ready() -> void:
		set_process(false)
		add_to_group("pet_follower")

	func play_hint() -> String:
		return ""

	func play_with(friend: String) -> void:
		calls.append(friend if GameState.is_exploring() else "too soon")


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var may_walk := Pets.may_walk()
	Settings.set_value("pets_follow", true)
	for k: String in Pets.PEN_KINDS:
		Pets.invite(k)
	main.open_pets()
	var card := suite._find(main, PetCard) as PetCard
	for k: String in Pets.KINDS:
		card.go("pet", k)
		await suite.frames(3)
		var play := suite._find(card, Tiles.PlayButton) as Tiles.PlayButton
		var walk := suite._find(card, Tiles.WalkButton) as Tiles.WalkButton
		var fit := play and walk and play.size.x >= 150 and play.size.y >= 120 and not play.get_global_rect().intersects(walk.get_global_rect())
		suite.check(fit and play.kind == k and SpokenButton.words(play) == "Play", "a separate illustrated Play button for the " + k)
	card.go("pet", Pets.GUIDE)
	suite.check(suite._find(card, Tiles.PlayButton) == null, "the wayfinder stays a guide")
	Settings.set_value("pets_follow", false)
	card.go("pet", "cat")
	suite.check(suite._find(card, Tiles.PlayButton) == null and suite._find(card, Tiles.WalkButton) == null, "the parent walking switch also covers playing")
	Settings.set_value("pets_follow", true)
	var world := main.world
	var previous := world.mood
	var walker := world.get_node("PetFollower") as PetFollower
	var chosen := Pets.chosen_walker()
	world.set_mood("home")
	card.go("pet", "puppy")
	await suite.frames(3)
	var button := suite._find(card, Tiles.PlayButton) as Tiles.PlayButton
	button.pressed.emit()
	await suite.frames(3)
	suite.check(is_instance_valid(button) and button.hint == walker.play_hint() and not button.hint.is_empty() and not GameState.is_exploring(), "inside the house, a hint leaves the pet page open")
	suite.check(suite._find(card, PetCard.Homeward) != null and Pets.chosen_walker() == chosen, "the hint leaves the home button and walking choice alone")
	world.set_mood(previous)
	walker.remove_from_group("pet_follower")
	var listener := Listener.new()
	suite.add_child(listener)
	button.pressed.emit()
	suite.check(button.is_inside_tree() and listener.calls.is_empty(), "finish the touch release before turning the page")
	await suite.frames(3)
	suite.check(not is_instance_valid(card) and listener.calls == ["puppy"], "the book closes into exploration before inviting one pet")
	listener.free()
	walker.add_to_group("pet_follower")
	Settings.set_value("pets_follow", may_walk)
	SaveService.restore(before)
	await suite.frames(3)
