extends RefCounted
## From a playtest: gold gems over everything felt jarring, the hens still
## looked hungry after she fed them, and a flower at the picnic brought every
## friend's marker back. Things on offer now glow softly; only the one in
## reach shows a picture; anything done today goes quiet until tomorrow.


static func run(suite: Node) -> void:
	var room := Node3D.new()
	room.position = Vector3(-400, 300, 400)
	suite.add_child(room)
	var camera := Camera3D.new()
	room.add_child(camera)
	camera.position = Vector3(0, 5, 8)
	camera.look_at(room.global_position, Vector3.UP)
	camera.current = true
	var today := Days.current_day
	var saved := {}
	for key: String in ["home.hens_fed_day", "animals.cat.petted_day", Gifts.FACT, Gifts.GIVEN, "play.gift_day", "play.hello.test_rosie", "play.hello.test_tom", "activity.garden_bean_row.last_day"]:
		saved[key] = WorldState.get_fact(key, null)
		WorldState.clear_fact(key)

	# --- Soft glow instead of gems ------------------------------------------
	var hens: Array[Wanderer] = []
	var bin := AnimalMoments.grain_bin(room, Vector3(1.0, 0, 0), Vector3(0.5, 0, 1.5), hens)
	var chick := Wanderer.new().setup(AnimalModel.make("chicken"), 3)
	chick.position = Vector3(-1.0, 0, 0)
	room.add_child(chick)
	var pet_chick := AnimalMoments.pettable(chick, "Pet the chick", ["Peep!"], "")
	var kitten := Wanderer.new().setup(AnimalModel.make("cat"), 4)
	kitten.position = Vector3(-2.0, 0, 0.5)
	room.add_child(kitten)
	var pet_kitten := AnimalMoments.pettable(kitten, "Pet the kitten", ["Purr."], "")
	await suite.frames()
	suite.check(bin.find_children("*", "MeshInstance3D", true, false).is_empty(), "no gem is built over anything any more")
	Interaction._update_nearby(room.global_position)
	suite.check(bin.is_marked() and pet_chick.is_marked() and pet_kitten.is_marked(), "the grain bin, the chick and the kitten all glow")
	suite.check(bin._halo != null and bin._halo.visible, "the grain bin, part of the scenery, glows from a soft light behind it")
	var chick_meshes := pet_chick._glow_meshes.duplicate()
	suite.check(not chick_meshes.is_empty() and chick_meshes.size() <= Interactable.GLOW_MESHES_MAX, "the chick glows along its own outline, on a few meshes at most")
	suite.check(chick_meshes.all(func(m: GeometryInstance3D) -> bool: return m.material_overlay == chick_meshes[0].material_overlay), "with one shared glow material")
	suite.check(pet_kitten._glow_meshes[0].material_overlay == chick_meshes[0].material_overlay, "shared by every glowing animal")
	suite.check(pet_chick._halo == null, "an animal needs no halo")
	var walker := Wanderer.new().setup(CharacterModel.new().build(World.look_for("miriam")), 5)
	walker.position = Vector3(3.0, 0, 0.5)
	room.add_child(walker)
	var hello := Interactable.create(walker, Vector3.ZERO, "Say hello to Miriam", func() -> void: pass, 0.7, 1.95)
	await suite.frames()
	hello.set_nearby(true)
	suite.check(hello.is_marked() and hello._glow_meshes.is_empty() and hello._halo != null and hello._halo.visible, "a person glows from a soft light behind them (their outline is thousands of triangles)")
	var greet := Interactable.create(walker, Vector3(4.0, 0, 0), "Say hello to Miriam", func() -> void: pass, 0.7, 1.95)
	greet.set_nearby(true)
	suite.check(hello._halo.mesh == bin._halo.mesh and hello._halo.material_override == greet._halo.material_override, "every soft light shares one square, and those behind people one material")
	greet.free()
	hello.set_nearby(false)
	suite.check(not hello.is_marked() and not hello._halo.visible, "and it goes out when the person is out of reach")

	# --- What she stands beside glows itself, and a tap on it counts --------
	var feeder := Interactable.create(room, Vector3(5.0, 0, 1.0), "Fill the bird feeders", func() -> void: pass, 0.6, 1.4)
	feeder.round_thing(Vector3(5.0, 1.45, 0.2), Vector2(0.5, 0.65))
	feeder.set_nearby(true)
	suite.check(feeder._halo.global_position.distance_to(room.global_position + Vector3(5.0, 0, 0.2)) < 0.01, "the light stands at the feeder, not over the spot to stand on")
	suite.check(feeder._halo.material_override == bin._halo.material_override and feeder._halo.material_override != hello._halo.material_override, "things share one material too, a little stronger than behind a person")
	var over := feeder.marker_position() - room.global_position
	suite.check(Vector2(over.x, over.z).distance_to(Vector2(5.0, 0.2)) < 0.01 and over.y > 1.78, "and its picture floats over the roof")
	var blanket := Interactable.create(room, Vector3(-5.0, 0, 1.0), "Join the picnic", func() -> void: pass, 0.6, 1.2)
	blanket.round_thing(Vector3(-5.0, 0.12, -1.0), Vector2(2.6, 0.24), false)
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	var tapped := func(at: Vector3) -> Object:
		var eye := camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + (room.global_position + at - eye) * 3.0, MeshKit.LAYER_INTERACTABLE)
		ray.collide_with_areas = true
		return room.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")
	suite.eq(tapped.call(Vector3(5.0, 1.6, 0.2)), feeder, "a tap on the feeder's roof fills it (the ground behind is metres away)")
	suite.eq(tapped.call(Vector3(-4.2, 0.12, -1.0)), null, "a picnic blanket leaves taps to the friends sitting on it")
	feeder.free()
	blanket.free()

	# --- One picture, over the thing in reach -------------------------------
	var badge := FocusBadge.new()
	suite.add_child(badge)
	GameState.push_mode(GameState.Mode.EXPLORE)
	Interaction.update_focus(room.global_position + Vector3(1.0, 0, 0.6), Vector3.FORWARD)
	suite.eq(Interaction.focused, bin, "the grain bin is in reach")
	await suite.frames(3)
	suite.eq(badge.shown_for(), bin, "only the thing in reach shows a picture")
	suite.eq(badge.shown_icon(), "hen", "a hen: tapping feeds the hens")

	var no_picture := []
	for spot: Dictionary in Content.get_world("job_spots").get("spots", []):
		if PromptIcons.for_prompt(str(spot["prompt"])) in ["hand", "door"]:
			no_picture.append(spot["prompt"])
	suite.eq(no_picture, [], "every job in the valley has a picture that says what it is")

	# --- Bug: the hens still looked hungry after feeding --------------------
	bin.trigger()
	suite.check(WorldState.get_fact("home.hens_fed_day") == today, "scattering grain feeds the hens")
	suite.check(bin.is_available() and not bin.is_offered(), "fed today: still usable, but no longer offered")
	suite.check(not bin.is_marked(), "so its glow goes at once")
	await suite.frames(12)
	suite.eq(badge.shown_for(), null, "and so does its picture")
	suite.check(bin.finished_today(), "and the big button at the bottom rests")
	Interaction.update_focus(room.global_position + Vector3(0.0, 0, 0.3), Vector3.ZERO)
	suite.eq(Interaction.focused, pet_chick, "beside the finished bin, what is still to do comes first")
	bin._used.clear() # as after reloading the garden later the same day
	suite.check(bin.done_today() and not bin.is_offered(), "the day's fact keeps it quiet after a reload, too")
	Interaction._update_nearby(room.global_position)
	suite.check(bin not in Interaction.nearby(), "a done thing leaves room for something new to glow")
	WorldState.set_fact("home.hens_fed_day", today - 1)
	suite.check(bin.is_offered(), "tomorrow the hens are hungry again")

	# --- Petting: as often as you like, the glow goes after the first -------
	Interaction.clear_focus()
	Interaction._update_nearby(room.global_position)
	suite.check(pet_chick.is_marked(), "the chick glows before it is petted")
	# Animals live behind fences: a rail in between must not put the light out.
	var penned := Wanderer.new().setup(AnimalModel.make("chicken"), 5)
	penned.position = Vector3(-4.0, 0, -4.0)
	room.add_child(penned)
	var pet_penned := AnimalMoments.pettable(penned, "Pet the hen", ["Cluck!"], "")
	for barrier: Array in [[1.2, true, "a hen behind a fence glows"], [2.6, false, "one behind a house wall doesn't"]]:
		var solid := MeshKit.solid(room, Vector3(3.0, barrier[0], 0.2), Vector3(-2.0, barrier[0] / 2.0, -2.0), PI / 4.0)
		await suite.get_tree().physics_frame
		await suite.get_tree().physics_frame
		Interaction._update_nearby(room.global_position)
		suite.eq(pet_penned.is_marked(), barrier[1], barrier[2])
		solid.free()
	penned.free()
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	Interaction._update_nearby(room.global_position)
	for k in 12:
		pet_chick.trigger()
	suite.check(pet_chick.is_available(), "a chick can be petted again and again")
	suite.check(not pet_chick.is_offered() and not pet_chick.is_marked(), "but stops glowing after the first pet today")
	suite.check(pet_chick._glow_meshes.is_empty() and chick_meshes.all(func(m: GeometryInstance3D) -> bool: return m.material_overlay == null), "its meshes lose the glow")
	suite.check(not pet_chick.finished_today(), "its button stays, for petting again and again")
	suite.check(pet_kitten.is_offered(), "another animal still glows (the fact for its kind is shared)")
	WorldState.set_fact("animals.%s.petted_day" % AnimalMoments.kind_of(chick), today)
	var again := AnimalMoments.pettable(chick, "Pet the chick", ["Peep!"], "")
	suite.check(again.is_available() and not again.is_offered(), "the garden opened again the same day remembers the chick was petted")
	again.free()
	# For a moment it may say something else ("Come home with me").
	pet_chick.prompt = PetInvite.PROMPT
	suite.check(pet_chick.is_offered(), "an invitation glows, though the chick was petted")
	pet_chick.trigger()
	pet_chick.prompt = "Pet the chick"
	suite.check(not pet_chick.is_offered(), "and afterwards it still remembers its pat")
	suite.check(HeartPuffs.pool_size() <= HeartPuffs.POOL_MAX, "a dozen pets make at most %d hearts" % HeartPuffs.POOL_MAX)
	var still: Variant = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	var hearts := HeartPuffs.burst(room, room.global_position + Vector3.UP, "heart", 3)
	Settings.set_value("reduced_motion", still)
	suite.eq(HeartPuffs.burst(room, room.global_position + Vector3.UP, "heart", 3).size(), 1 if still else 3, "with Less motion, one heart rises")
	suite.check(hearts.size() == 3 and hearts.all(func(h: MeshInstance3D) -> bool: return h.visible), "hearts puff up from the pool")
	suite.check(hearts[0].mesh == hearts[1].mesh and hearts[0].material_override == hearts[1].material_override, "each heart is one shared mesh and material")
	suite.check(HeartPuffs._larger(room, camera.global_position + Vector3(0, 0, -8.35)) > 1.8 and is_equal_approx(HeartPuffs._larger(room, camera.global_position + Vector3(0, 0, -3.0)), 1.0), "from the play camera hearts are made larger, close up they keep their size")

	# --- Bug: a flower brought every friend's marker back -------------------
	var rosie := Interactable.create(room, Vector3(0, 0, -1.5), "Say hello to Rosie", func() -> void: pass, 0.6, 1.4)
	rosie.gift_name = "Rosie"
	rosie.once_a_day = "play.hello.test_rosie"
	var tom := Interactable.create(room, Vector3(1.2, 0, -1.5), "Say hello to Tom", func() -> void: pass, 0.6, 1.4)
	tom.gift_name = "Tom"
	tom.once_a_day = "play.hello.test_tom"
	await suite.frames()
	rosie.trigger()
	tom.trigger()
	suite.check(not rosie.is_offered() and not tom.is_offered(), "friends greeted today don't glow")
	WorldState.set_fact(Gifts.FACT, 2)
	suite.check(rosie.is_available() and tom.is_available(), "holding flowers, any friend can be given them")
	suite.check(rosie.is_offered() and tom.is_offered(), "and friends without flowers today glow")
	# As Gifts.give records it (without writing to the journal here).
	WorldState.set_fact(Gifts.GIVEN, {"Tom": 1})
	WorldState.set_fact("play.gift_day", today)
	WorldState.set_fact(Gifts.FACT, 1)
	suite.check(not tom.is_offered() and tom.is_available(), "Tom has his flower: he stops glowing, though more is welcome")
	suite.check(rosie.is_offered(), "Rosie, still without one, glows")
	WorldState.set_fact(Gifts.FACT, 0)
	suite.check(not rosie.is_offered() and not tom.is_offered(), "with empty hands, greeted friends stay quiet")

	# The picnic itself: joined, it no longer glows, and a tap between it
	# and a friend goes to the friend.
	var join := Interactable.create(room, Vector3(0.6, 0, -1.5), "Join the picnic", func() -> void: pass, 0.8, 1.2)
	await suite.frames()
	join.trigger()
	suite.check(not join.is_offered(), "after joining, the picnic stops glowing")
	WorldState.set_fact(Gifts.FACT, 1)
	var mid := camera.unproject_position(room.global_position + Vector3(0.3, 0.6, -1.5))
	suite.eq(Interaction.near_tap(camera, mid, room.global_position + Vector3(0.3, 0, -1.5)), rosie, "a tap between the picnic and Rosie gives Rosie the flower")
	WorldState.set_fact(Gifts.FACT, 0)
	var fun := SaturdayFun.new()
	suite.eq(fun.picnic_lines().size(), SaturdayFun.PICNIC_LINES.size(), "the first picnic of the day is the whole chat")
	suite.eq(fun.picnic_lines().size(), 1, "sitting down again later is one happy line, not the picnic over again")
	fun.free()

	# --- Activities count when finished, not when opened --------------------
	var bed := Interactable.create(room, Vector3(-1.5, 0, -1.5), "Plant the beans", func() -> void: pass, 0.6, 1.0)
	bed.set_meta(&"activity", "garden_bean_row")
	bed.trigger()
	suite.check(not bed.done_today(), "opening an activity and going back doesn't count as done")
	WorldState.set_fact("activity.garden_bean_row.last_day", today)
	suite.check(bed.done_today(), "finishing it today does")

	# --- The camera's see-through leaves small animals whole ----------------
	# (It took the head off the hen being petted, right in front of the child.)
	var whole := func(model: Node3D) -> bool:
		var drawn := model.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null)
		var ok := not drawn.is_empty() and drawn.all(func(m: MeshInstance3D) -> bool: return Style.stays_whole(m))
		model.free()
		return ok
	for kind: String in ["chicken", "cat", "bird", "sheep", "lamb", "pig", "dog"]:
		suite.check(whole.call(AnimalModel.make(kind)), "the camera never cuts into a small animal (%s)" % kind)
	for kind: String in AnimalModel.BIG:
		suite.check(not whole.call(AnimalModel.make(kind)), "but looks through a big one to find the child (%s)" % kind)
	for kind: String in Pets.KINDS:
		suite.check(whole.call(PetModel.make(kind, {"extra": "cloth_red"})), "nor into a pet or its collar (%s)" % kind)
	suite.check(pet_kitten._glow_meshes.is_empty() or (pet_kitten._glow_meshes[0] as MeshInstance3D).material_overlay.get_shader_parameter("stays_whole") == true, "and its glow stays with it")

	# --- A hen is not a cat -------------------------------------------------
	var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 6)
	hen.set_meta(&"animal_kind", "hen")
	room.add_child(hen)
	var pet_hen := AnimalMoments.pettable(hen, "Pet Hetty", ["Cluck."], "")
	WorldState.clear_fact("animals.cat.petted_day")
	pet_hen.trigger()
	suite.check(WorldState.get_fact("animals.hen.petted_day") == today and not WorldState.has_fact("animals.cat.petted_day"), "petting a hen doesn't tick off petting the cat")
	WorldState.clear_fact("animals.hen.petted_day")

	GameState.pop_mode(GameState.Mode.EXPLORE)
	Interaction.clear_focus()
	badge.queue_free()
	room.queue_free()
	for key: String in saved:
		if saved[key] == null:
			WorldState.clear_fact(key)
		else:
			WorldState.set_fact(key, saved[key])
	await suite.frames()
