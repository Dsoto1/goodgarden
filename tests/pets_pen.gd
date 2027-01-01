extends RefCounted
## "My pets", step 3 of the build order: the pen in the west yard, the
## one-tap invite, the mended and painted pen sign, the bird on her head
## and moment 1 (welcome home). Uses the running garden and restores it.


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	_clear()
	PetInvite.reset()
	var world := main.world
	var pen := world.get_tree().get_first_node_in_group("pet_pen") as PetPen
	suite.check(pen != null, "the pets' pen is in the yard from the first day")
	if pen == null:
		return
	suite.check(pen.pets.is_empty() and pen._houses.values().all(func(h: Node3D) -> bool: return not h.visible), "empty at first: who will live here?")
	var fence: Node3D = main.world.regions["home"].get_node("PetPenYard")
	var live := fence.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null)
	suite.check(live.size() <= 2, "its fence is drawn with the rest of the yard (%s)" % [live.map(func(m: MeshInstance3D) -> String: return str(fence.get_path_to(m)))])
	suite.check(fence.find_children("*", "StaticBody3D", true, false).size() >= 5, "a fence on every side, with a gap for a gate")
	await _invite(suite, main, pen)
	await _pen_pets(suite, main, pen)
	await _sign(suite, main)
	await _perch(suite, main)
	await _welcome(suite, main, pen)
	await _new_friends(suite, main, pen)
	_clear()
	await suite.frames(2)
	suite.check(pen.pets.is_empty(), "a save without pet facts has an empty pen")
	PetInvite.reset()
	SaveService.restore(before)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)


static func _clear() -> void:
	for kind: String in Pets.KINDS:
		for part: String in ["name", "coat", "marks", "extra", "met", "since"]:
			WorldState.clear_fact("pets.%s.%s" % [kind, part])
	WorldState.clear_fact("pets.walking")
	WorldState.clear_fact("pens.pets.sign")
	WorldState.clear_fact("pens.pets.sign_color")
	WorldState.clear_fact(ActivityRunner.completion_fact("pen_sign_pets"))


static func _pat_for(world: World, prompt: String, region: String) -> Interactable:
	for it in world.regions[region].find_children("*", "Interactable", true, false):
		if (it as Interactable).prompt == prompt and it.get_parent() is Wanderer:
			return it
	return null


static func _invite(suite: Node, main: Main, pen: PetPen) -> void:
	var world := main.world
	var lamb := _pat_for(world, "Pet the lamb", "valley")
	suite.check(lamb != null, "a lamb to pet in the sheepfold")
	if lamb == null:
		return
	world.player.teleport(lamb.global_position + Vector3(1, 0, 0), 0.0)
	await suite.frames(2)
	lamb.trigger()
	await suite.frames(2)
	var holder := lamb.get_parent() as Wanderer
	suite.check(holder.has_node("ComeHomeBubble"), "after a pat, a little picture bubble offers a home")
	suite.check(holder.get_node_or_null("ComeHomeBubble/Heart") is MeshInstance3D, "with a heart on the little cottage")
	suite.eq([lamb.prompt, lamb.icon], [PetInvite.PROMPT, "come_home"], "the same tap now says 'Come home with me', with the picture")
	# The bubble is flat: edge on, a child would never see the invitation.
	holder.set_process(false)
	holder.rotation.y += 1.6
	world.player.teleport(lamb.global_position + Vector3(0, 0, 0.6), 0.0) # right by this one, not its brother
	# Reproduce a sheep walking up behind the child at 30 FPS.
	var other := Interactable.create(world, world.to_local(world.player.global_position + Vector3(0, 0, 0.14)), "Pet the sheep", Callable())
	Interaction.update_focus(world.player.global_position, Vector3.FORWARD)
	suite.check(Interaction.focused == lamb, "a sheep underfoot cannot steal the invitation in front")
	Interaction.update_focus(world.player.global_position, Vector3.BACK)
	suite.check(Interaction.focused != lamb, "turning away releases the invitation")
	other.free()
	await suite.frames(12)
	var bubble := holder.get_node_or_null("ComeHomeBubble") as Node3D
	var lens := world.get_viewport().get_camera_3d().global_position
	if bubble:
		var turn := bubble.global_basis.z.slide(Vector3.UP).angle_to((lens - bubble.global_position).slide(Vector3.UP))
		suite.check(turn < 0.1, "the bubble faces the camera, whichever way the lamb stands (%.2f)" % turn)
	suite.check(Interaction.focused == lamb and main.hud._badge.shown_for() == null, "and is the only picture over it")
	holder.set_process(true)
	suite.check(suite._find(main, ModalPanel) == null and not Dialogue.is_active(), "no box and no conversation")
	lamb.trigger()
	await suite.frames(3)
	suite.check(Pets.is_home("lamb") and int(WorldState.get_fact("pets.lamb.since")) == Days.current_day, "one more tap invites the lamb home")
	suite.check(main.hud._caption_label.text.contains("shepherd says"), "with the shepherd's blessing in one caption")
	suite.eq(lamb.prompt, "Pet the lamb", "the lamb in the fold is still there to pet")
	suite.check(pen.pets.has("lamb") and pen._houses["lamb"].visible, "a lamb and a straw shelter appear in the pen")
	await suite.frames(2)
	var drawn := pen._built.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null)
	suite.check(drawn.size() >= 1 and drawn.size() <= 3, "the houses are one merged mesh (%d)" % drawn.size())
	lamb.trigger()
	await suite.frames(2)
	suite.check(lamb.prompt == "Pet the lamb", "a kind at home is never offered again")
	# Ignored, it fades and nothing changes; it doesn't nag in the same visit.
	Days.start_day(8)
	await suite.frames(2)
	var pig := _pat_for(world, "Pet the pig", "farmlands")
	suite.check(pig != null, "a pig to pet")
	if pig:
		pig.trigger()
		await suite.frames(2)
		suite.eq(pig.prompt, PetInvite.PROMPT, "the pig's offer")
		await suite.wait(PetInvite.SECONDS + 0.3)
		suite.check(pig.prompt == "Pet the pig" and not pig.get_parent().has_node("ComeHomeBubble") and not Pets.is_home("piglet"), "ignored, the bubble goes and nothing changes")
		pig.trigger()
		await suite.frames(2)
		suite.eq(pig.prompt, "Pet the pig", "and it doesn't offer twice in one visit")
		PetInvite._offered["piglet"] = [Days.current_day - 1, 0]
		pig.trigger()
		await suite.frames(2)
		suite.eq(pig.prompt, PetInvite.PROMPT, "another day it offers again")
		pig.trigger()
		await suite.frames(2)
		suite.check(Pets.is_home("piglet") and main.hud._caption_label.text.contains("piglet"), "a piglet comes home")
	# Animals without a pat of their own get a short-lived invite.
	var rabbit := world.get_node("MeadowFriends")._rabbit as Node3D
	suite.check(PetInvite.offer("bunny", rabbit, 0.4), "the bunny who sniffs her shoes can be invited")
	var use: Interactable = null
	for it in rabbit.find_children("*", "Interactable", false, false):
		use = it
	suite.check(use != null and use.prompt == PetInvite.PROMPT, "with its own 'Come home with me'")
	if use:
		use.trigger()
		await suite.frames(2)
		suite.check(Pets.is_home("bunny"), "one tap, and the bunny comes home")
	suite.check(not PetInvite.offer("cat", rabbit, 0.4) and not PetInvite.offer("horse", rabbit, 0.4), "only the seven pen kinds are invited")


static func _pen_pets(suite: Node, main: Main, pen: PetPen) -> void:
	var lamb: Wanderer = pen.pets.get("lamb")
	suite.check(lamb != null and lamb.home.distance_to(Vector3(0, 0, PetPen.SIZE.y / 2.0 - 0.55)) < 0.7, "a new pet waits by the gate to be named")
	var bunny: Wanderer = pen.pets.get("bunny")
	suite.check(bunny != null and not Pets.has_met("bunny") and bunny.home.distance_to(lamb.home) > 0.5, "the bunny, waiting too, stands beside it, not inside it")
	suite.eq((pen._signs["lamb"] as Label3D).text, "lamb", "its sign says 'lamb' until it has a name")
	var pat: Interactable = lamb.find_children("*", "Interactable", false, false)[0]
	pat.trigger()
	await suite.wait(1.3)
	var card := suite._find(main, PetCard) as PetCard
	suite.check(card != null and card.kind == "lamb", "its first pat opens its card")
	if card == null:
		return
	card.go("all")
	suite.eq(card._tiles.values().filter(func(t: Control) -> bool: return t.at_home).map(func(t: Control) -> String: return t.kind), Pets.home_kinds(), "'My pets' has a picture of each pet at home")
	card.go("letters", "lamb")
	card._typed("Wigglemaggie")
	await suite.frames(2)
	var board := pen._signs["lamb"] as Label3D
	var wide := board.font.get_string_size(board.text, HORIZONTAL_ALIGNMENT_CENTER, -1, board.font_size).x * board.pixel_size
	suite.check(board.text == "Wigglemaggie" and wide < 0.4, "the longest name fits its board (%.2f of 0.44 m)" % wide)
	card._typed("Woolly")
	await suite.frames(2)
	suite.eq(board.text, "Woolly", "the typed name goes on its sign")
	suite.eq(board.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "never translated")
	# Letter shapes (TextMesh) can't fill this font's W and g: a label can.
	suite.check(board.is_visible_in_tree() and pen.find_children("*", "MeshInstance3D", true, false).all(func(m: MeshInstance3D) -> bool: return not m.mesh is TextMesh), "written with every letter, so she can read it")
	card.go("pet")
	suite.check(card.find_children("*", "", true, false).any(func(n: Node) -> bool: return n is ParentPanel.HoldButton), "it can go back to its first home, with a hold")
	var bare := ((pen.pets["lamb"] as Wanderer).model.get_node("Batched") as MeshInstance3D).mesh
	Pets.set_look("lamb", "extra", "cloth_blue")
	await suite.frames(2)
	var dressed := ((pen.pets["lamb"] as Wanderer).model.get_node("Batched") as MeshInstance3D).mesh
	suite.check(dressed != bare and dressed.get_faces().size() > bare.get_faces().size(), "the collar and bell are sewn into the lamb's one surface")
	card.close()
	await suite.frames(2)
	var named: Wanderer = pen.pets.get("lamb")
	suite.check(Pets.has_met("lamb") and named != null and named.home.distance_to(PetPen.door("lamb")) < 0.01, "once named, it leaves the gate for its own house")
	# The bunny wears its coat.
	Pets.set_look("bunny", "coat", "black")
	await suite.frames(2)
	suite.eq((pen.pets["bunny"] as Wanderer).get_meta(&"look").coat, "black", "the bunny's coat changes at once")
	# Back to its first home: gone from the pen, still in the world.
	Pets.send_back("piglet")
	await suite.frames(2)
	suite.check(not pen.pets.has("piglet") and not pen._houses["piglet"].visible, "a pet sent back leaves the pen")
	suite.check(_pat_for(main.world, "Pet the pig", "farmlands") != null, "and the pigs are still there to pet")


static func _sign(suite: Node, main: Main) -> void:
	var home: Region = main.world.regions["home"]
	var sign := home.get_node_or_null("PenSign_pets") as PenSign
	suite.check(sign != null, "the pen has a sign on its gate post")
	if sign == null:
		return
	var pen := home.get_tree().get_first_node_in_group("pet_pen") as PetPen
	var by := pen.to_local(sign.global_position)
	suite.check(absf(by.x) > PetPen.SIZE.x / 2.0 and by.z > PetPen.SIZE.y / 2.0, "it stands by a front corner post, beside the gate, not in front of the animals")
	suite.check(not sign.is_mended() and sign._board.rotation.z != 0.0, "it has fallen apart: a crooked board")
	suite.check(sign._letters.back().get_parent() == sign, "and a letter lying in the grass")
	suite.eq(sign.shown_word(), "PETS", "its letters spell the pen's word when put right")
	suite.check(sign._fix.is_available() and not sign._paint.is_available(), "'Mend the sign' is offered")
	suite.check(ActivityRunner.can_start("pen_sign_pets"), "the mending is a small word job")
	var def := Content.get_activity("pen_sign_pets")
	suite.check(def != null and def.steps[0].primitive == "build_word" and def.steps[0].words == ["pets"], "built from the same letters-in-order work as the animal signs")
	sign._fix.trigger()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.current.id == "pen_sign_pets", "tapping the sign starts it")
	if ActivityRunner.is_running():
		ActivityRunner.workspace.finished.emit({})
	# The camera lingers on the mended sign, then hands back control.
	await suite.wait(2.5)
	suite.check(GameState.is_exploring(), "and she can walk on")
	suite.eq(WorldState.get_fact("pens.pets.sign"), Days.current_day, "done, the sign is mended that day")
	suite.check(sign.is_mended() and sign._board.rotation == Vector3.ZERO, "mended, the board hangs straight")
	suite.check(sign._letters.all(func(l: Label3D) -> bool: return l.get_parent() == sign._board and l.rotation == Vector3.ZERO), "with every letter in its place")
	suite.check(sign._whole.visible and sign._whole.text == "PETS" and not sign._letters[0].visible, "drawn as one word")
	suite.check(not sign._fix.is_available() and sign._paint.is_available(), "then it can be painted")
	main.open_sign_paint(sign)
	await suite.frames(2)
	var card := suite._find(main, SignPaintCard) as SignPaintCard
	suite.check(card != null, "a card of colours")
	if card:
		var blue: Array = card.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Blue")
		suite.eq(blue.size(), 1, "a few colours to choose from")
		(blue[0] as Button).pressed.emit()
		await suite.frames(2)
		suite.eq(sign.paint(), "cloth_blue", "one tap paints the sign")
		suite.check(sign._shown == "true:cloth_blue" and sign._whole.modulate == PenSign.ink_on("cloth_blue"), "and the board is blue at once, its letters pale")
		var shown := card._board.get_theme_stylebox("panel") as StyleBoxFlat
		suite.check(shown != null and shown.bg_color == Palette.color("cloth_blue"), "and so is the little sign on the card")
		suite.eq(card._word.text, "PETS", "which says the pen's word")
		card.close()
	suite.check(not sign._paint.is_available(), "painted, it is the child's own")
	var saved := SaveService.snapshot()
	WorldState.clear_fact("pens.pets.sign_color")
	WorldState.clear_fact("pens.pets.sign")
	await suite.frames(2)
	SaveService.restore(saved)
	await suite.frames(2)
	suite.check(sign.is_mended() and sign.paint() == "cloth_blue", "the mended, painted sign comes back with the save")
	WorldState.set_fact("pens.pets.sign_color", "tartan")
	suite.eq(sign.paint(), "", "an unknown paint shows bare wood")


static func _perch(suite: Node, main: Main) -> void:
	var follower := main.world.get_node("PetFollower") as PetFollower
	var player := main.world.player
	WorldState.set_fact("pets.bird.since", Days.current_day)
	Pets.set_walking("bird")
	await suite.frames(3)
	suite.check(follower.kind == "bird", "the bird can come along")
	player.teleport(player.global_position + Vector3(3, 0, 0), 0.0)
	await suite.wait(0.2) # she lands against a fence, which moves her off it
	var perch := player.model.perch_position()
	suite.check(follower.global_position.distance_to(perch) < 0.25, "riding along on top of her head")
	suite.check(perch.y > player.model.global_position.y + player.model.eye_height() + 0.1, "where her hair can't hide it (%.2f above her eyes)" % (perch.y - player.model.global_position.y - player.model.eye_height()))
	Pets.set_walking("")
	await suite.frames(2)


static func _welcome(suite: Node, main: Main, pen: PetPen) -> void:
	var world := main.world
	var home: Region = world.regions["home"]
	Settings.set_value("reduced_motion", false)
	world.player.teleport(home.to_global(Vector3(0, 0, 40)), 0.0)
	await suite.wait(0.7)
	suite.check(pen._away, "far from the cottage, she is away")
	world.player.teleport(home.to_global(Vector3(-3, 0, 6)), 0.0)
	await suite.wait(0.7)
	suite.check(pen.pets.values().any(func(w: Wanderer) -> bool: return w.is_visiting()), "coming home, the pets trot to the fence")
	var spaced := true
	for kind: String in Pets.PEN_KINDS:
		var here: Vector3 = PetPen.HELLO[kind]
		for other: String in Pets.PEN_KINDS:
			if kind != other and here.distance_to(PetPen.HELLO[other]) < 0.91:
				spaced = false
		if pen.pets.has(kind) and pen.pets[kind].visible:
			var friend := pen.pets[kind] as Wanderer
			spaced = spaced and friend.home.is_equal_approx(here) and friend._somewhere().distance_to(here) <= 0.08
	suite.check(spaced, "seven greetings with room to see each friend, even as they potter")
	var hen := home.get_node_or_null(str(HomeSurprises.HENS[0])) as Wanderer
	suite.check(hen != null and hen.is_visiting(), "and the hens come too")
	var clear := true
	for name in HomeSurprises.HENS:
		var bird := home.get_node(str(name)) as Wanderer
		var side := signf(bird._usual_home.x - HomeSurprises.COOP.x)
		if not bird.is_visiting() or side * (bird.home.x - HomeSurprises.COOP.x) - bird.radius < 1.0:
			clear = false
	suite.check(clear, "each hen greets the child on her side of the coop, out of the door")
	world.player.teleport(home.to_global(Vector3(-2, 0, 7)), 0.0)
	await suite.wait(0.7)
	suite.check(not pen._away, "once per return")
	Settings.set_value("reduced_motion", true)

static func _new_friends(suite: Node, main: Main, pen: PetPen) -> void:
	for pair: Array in [["cow", "calf"], ["horse", "foal"]]:
		var kind := str(pair[1])
		var pat := _pat_for(main.world, "Pet the " + str(pair[0]), "farmlands")
		suite.check(pat != null, "meet the " + pair[0])
		if pat == null:
			continue
		pat.trigger()
		await suite.frames(2)
		suite.eq(pat.prompt, PetInvite.PROMPT, "petting offers a " + kind)
		pat.trigger()
		await suite.frames(2)
		suite.check(Pets.is_home(kind) and pen.pets.has(kind), "a " + kind + " has a stall at home")
		Pets.set_look(kind, "coat", "black")
		Pets.set_look(kind, "marks", "socks")
		Pets.set_look(kind, "extra", "cloth_blue")
		Pets.mark_met(kind)
		await suite.frames(2)
		var w := pen.pets[kind] as Wanderer
		var picture := PetModel.make(kind, Pets.look(kind), true)
		var body := w.model.get_node("Batched") as MeshInstance3D
		suite.check(w.get_meta(&"look").coat == "black" and w.get_meta(&"look").marks == "socks" and w.home.distance_to(PetPen.door(kind)) < 0.01, "the pet wears its look at its stall")
		suite.check(body.skin != null and body.mesh.get_surface_count() == 1 and body.mesh.get_aabb().is_equal_approx((picture.get_child(0) as MeshInstance3D).mesh.get_aabb()), "the portrait and walking mesh agree in one draw")
		picture.free()
		Pets.set_walking(kind)
		await suite.frames(2)
		suite.check(Pets.walking() == kind and not w.visible, "going for a walk leaves one " + kind)
		Pets.send_back(kind)
		await suite.frames(2)
		suite.check(Pets.walking().is_empty() and not pen.pets.has(kind) and not WorldState.has_fact("pets.%s.coat" % kind), "returning the pet clears its coat and walk")
