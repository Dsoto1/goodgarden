extends RefCounted
## Sight line, real target selection, replay, and an easy exit for each pet.
const Play := preload("res://scripts/world/pet_play.gd")
const Bond := preload("res://scripts/world/pet_bond.gd")
const Space := preload("res://scripts/world/pet_play_space.gd")


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var world := main.world
	var player := world.player
	var w := world.get_node("PetFollower") as PetFollower
	var still: bool = Settings.get_value("reduced_motion")
	var walks: bool = Settings.get_value("pets_follow")
	Settings.set_value("pets_follow", true)
	Settings.set_value("reduced_motion", false)
	for k: String in Pets.PEN_KINDS:
		Pets.invite(k)
		Pets.mark_met(k)
	Days.start_day(8)
	Pets.set_walking("cat")
	var start := Vector3(4.05, Terrain.height(4.05, 15.0), 15.0)
	player.teleport(start, 0.)
	world.set_mood("outdoor")
	await suite.wait(4.5)
	world.rig.snap()
	await suite.frames(2)
	w.appear_behind(true)
	var initial := Interaction._all.size()
	var board := (world.regions.home as Region).to_global(preload("res://scripts/world/cottage_garden.gd").SIGN)
	var clear := true
	for k: String in Pets.KINDS:
		Settings.set_value("reduced_motion", k in ["bird", "bunny", "foal"])
		w.play_with(k)
		var play := w._play
		suite.check(play and Interaction.playing() and w.kind == k and Pets.walking() == "cat", "one visiting %s, without changing the walker" % k)
		if not play:
			continue
		var aligned := play._places.size() == 2
		for i in play._places.size():
			var aim := play._places[i].global_position + Vector3.UP * .15
			clear = clear and aim.distance_squared_to(board) > 1.0
			var at := player.camera.unproject_position(aim)
			aligned = aligned and player._thing_at(at) == play._targets[i]
		suite.check(aligned, "both places are visible and tappable for " + k)
		var spot := play._targets[0]
		Interaction.interact(spot)
		Interaction.interact(spot)
		suite.check(play.phase == Play.Phase.GO, "a double tap sets off only one " + k)
		var out := false
		var finds := false
		var arcs := false
		for tick in 115:
			play.step(.08)
			out = out or w.global_position.distance_squared_to(play._start) > 2.25
			if k == "puppy" and play._toy.visible:
				arcs = arcs or play._toy.position.y > play._release.y + .2
			if play.phase == Play.Phase.HOME and w.model.get_meta(&"offering", "") == "gift":
				finds = true
			if play.phase == Play.Phase.READY:
				break
		suite.check(out and play.phase == Play.Phase.READY and play.rounds == 1 and w.global_position.distance_to(player.model.perch_position() if k == "bird" else play._start) < .1, "%s returns for another turn" % k)
		suite.check((k in Play.COLLECTS) == finds and (k == "puppy") == arcs, "only the right pet brings back a find, and the stick flies: " + k)
		suite.check(Bond.memory(k).get("play") == Days.current_day and not Bond.share(k, "play"), "only one play memory today for " + k)
		Interaction.interact(play._targets[-1])
		play.step(.08)
		suite.check(play.phase == Play.Phase.GO and not play._gift, "play again without the previous find: " + k)
		Interaction.leave_play()
		await suite.frames(2)
		suite.check(not Interaction.playing() and not w._play and w.kind == "cat" and not player.in_hand.is_valid() and Interaction._all.size() == initial, "Stop clears the toys, hands and taps for " + k)
	suite.check(clear, "the flowers and paw marks miss the garden sign")
	Settings.set_value("reduced_motion", false)
	Pets.set_walking("lamb")
	w.play_with("lamb")
	if w._play:
		var jump := w._play
		Interaction.interact(jump._targets[0])
		for tick in 65:
			jump.step(.05)
			if w.global_position.y > jump._floor_y + .23:
				break
		var up := w.global_position.y
		var soil := jump._floor_y
		Interaction.leave_play()
		suite.check(up > soil + .2 and is_equal_approx(w.global_position.y, soil), "Stop lands a jumping lamb")
	Pets.set_walking("puppy")
	w._offer_fetch(true)
	w._use.action.call()
	suite.check(w._play and w.kind == "puppy" and not w._fetch, "tap the offered stick to play from the path")
	Interaction.leave_play()
	Pets.set_walking("cat")
	w.play_with("puppy")
	player.global_position.x += 1.1
	await suite.frames(2)
	suite.check(not w._play and not Interaction.playing() and w.kind == "cat", "take a step to leave fetch")
	player.teleport(start, 0.)
	await suite.frames(3)
	w.play_with("calf")
	Settings.set_value("pets_follow", false)
	suite.check(not w._play and not Interaction.playing() and w.kind.is_empty(), "grown-up walking preference ends a visit")
	Settings.set_value("pets_follow", true)
	var leave := player.rise
	Interaction.begin_play(leave, [])
	w.play_with("piglet")
	suite.check(not w._play and Interaction._leave == leave, "a pet never takes over another game")
	Interaction.end_play(leave)
	world.set_mood("home")
	w.play_with("puppy")
	suite.check(not w._play and not w.play_hint().is_empty(), "no throwing indoors")
	world.set_mood("outdoor")
	Pets.set_walking("")
	SaveService.restore(before)
	Settings.set_value("pets_follow", walks)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)
