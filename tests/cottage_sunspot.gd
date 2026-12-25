extends RefCounted
## The amber drop by the cottage window, its light on the rug, and the cat that
## can't leave it alone (docs/design/CURIOSITY_AT_HOME.md). Called from
## tests/pets.gd in the same disposable garden. Fingers are real presses; the
## longer scenes are stepped by hand, so they take no time.

const Sunspot := preload("res://scripts/world/sunspot.gd")
const Kitten := preload("res://scripts/world/sunspot_kitten.gd")
const Joints := preload("res://scripts/world/kitten_joints.gd")
const TICK := 1.0 / 30.0
const WAKES := Vector3(-0.4, 0.1, 1.1) # where the child stands in the morning
const CHASE := ["notice", "down", "after", "crouch", "wiggle", "leap", "caught", "peek", "wonder", "amble", "rest", "loaf", "doze", "rise", "along", ""]


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var day := Days.current_day
	var evening := world.evening
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	Pets.mark_met("cat") # a first pat would open its card
	Days.current_day = _day(func() -> bool: return not Days.raining() and Days.snow() < 0.1)
	world.set_evening(0.0)
	_coats(suite)
	await _fingers(suite, world)
	await _taps_of_others(suite, world)
	await _morning(suite, world)
	await _in_its_basket(suite, world)
	await _chase(suite, world)
	await _again(suite, world)
	await _outside(suite, world)
	await _for_a_drink(suite, world)
	await _at_the_heels(suite, world)
	await _broken_off(suite, world)
	await _petted(suite, world)
	await _rain_and_dusk(suite, world)
	await _less_motion(suite, world)
	await _asleep(suite, world)
	Pets.set_walking("")
	Days.current_day = day
	world.set_evening(evening)
	Settings.set_value("reduced_motion", still)
	Days.day_started.emit(day)
	await suite.frames(3)


# --- Helpers ---------------------------------------------------------------------

static func _day(fits: Callable) -> int:
	var today := Days.current_day
	for day in range(1, 366):
		Days.current_day = day
		if fits.call():
			Days.current_day = today
			return day
	Days.current_day = today
	return today


static func _spot(world: World) -> Sunspot:
	return world.regions.home.sunspot


static func _home_cat(world: World) -> Wanderer:
	return _spot(world).kitten._home_cat


## Everywhere one could see a cat of the family.
static func _cats(world: World) -> Array:
	var cats := world.get_tree().get_nodes_in_group("home_pets").filter(func(w: Node) -> bool: return str(w.get_meta(&"pet_kind", "")) == "cat")
	var follower := world.get_node("PetFollower") as PetFollower
	if follower.kind == "cat":
		cats.append(follower)
	return cats.filter(func(w: Node3D) -> bool: return w.is_visible_in_tree())


## A new day: the child by the bed, the cat in its basket.
static func _wake(suite: Node, world: World) -> void:
	world.move_player_to_anchor("home_spawn")
	Days.day_started.emit(Days.current_day)
	await suite.frames(4)


## The home cat potters about the yard, as it does all day.
static func _cat_in_yard(world: World) -> void:
	var follower := world.get_node("PetFollower") as PetFollower
	if follower._way_out:
		follower._way_out.kill()
	_spot(world).kitten.drop()
	var cat := _home_cat(world)
	cat.set_process(true)
	cat.relocate(world.regions.home.to_global(Vector3(1.8, 0, 5.2)), 1.2)


## Lets the light, the cat and its walk go on without waiting. Stops early once
## `until` says so. Returns how many seconds went by.
static func _let(world: World, seconds: float, each := Callable(), until := Callable()) -> float:
	var spot := _spot(world)
	var follower := world.get_node("PetFollower") as PetFollower
	var t := 0.0
	while t < seconds:
		t += TICK
		if spot.is_processing():
			spot._process(TICK)
		if follower._way_out and follower._way_out.is_valid() and follower._way_out.is_running():
			follower._way_out.custom_step(TICK)
		if each.is_valid():
			each.call()
		if until.is_valid() and until.call():
			break
	return t


static func _until(world: World, phase: String) -> bool:
	var kitten := _spot(world).kitten
	_let(world, 20.0, Callable(), func() -> bool: return kitten.phase == phase)
	return kitten.phase == phase


## The cat as everybody knows it: its own mesh, no bones, and going about.
static func _is_itself(cat: Wanderer) -> bool:
	var body := cat.model.get_child(0) as MeshInstance3D
	var bones := cat.model.find_children("*", "Skeleton3D", false, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	return cat.is_processing() and body.skin == null and bones.is_empty() and body.mesh == (PetModel.make("cat", Pets.look("cat")).get_child(0) as MeshInstance3D).mesh


static func _press(at: Vector2, down: bool) -> InputEventMouseButton:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	return press


## A finger, down and up again.
static func _tap(child: Player, at: Vector2) -> void:
	child._unhandled_input(_press(at, true))
	child._input(_press(at, false))


static func _stand(world: World, at: Vector3) -> void:
	world.player.teleport(world.regions.home.to_global(at), PI)
	for i in 3:
		await world.get_tree().physics_frame
	world.rig.snap()
	world.rig.arrive()


static func _on_screen(world: World, at: Vector3) -> Vector2:
	return world.player.camera.unproject_position(at)


## The middle of the light, at least a hand's breadth inside the rug's border.
static func _on_blue(spot: Sunspot) -> bool:
	return Vector2((spot._place.x + 0.94) / 0.95, (spot._place.z - 0.83) / 0.6).length() < 1.0


## What the cat is walking through, if anything: its body is as long as this and
## a hand wide.
static func _furniture_at(cat: Node3D) -> String:
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = SphereShape3D.new()
	body.shape.radius = 0.05
	body.collision_mask = MeshKit.LAYER_OBSTACLE
	for along: float in [-0.24, -0.1, 0.05, 0.2]:
		body.transform.origin = cat.global_position + cat.global_basis.z * along + Vector3.UP * 0.15
		for hit: Dictionary in cat.get_world_3d().direct_space_state.intersect_shape(body, 1):
			return str((hit.collider as Node).get_parent().name)
	return ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- The same cat ------------------------------------------------------------------

## Hung on its joints the cat looks as it did: every corner in its place, in
## its colour, whatever the child chose. Only the lids of its shut eyes are new.
static func _coats(suite: Node) -> void:
	var wrong := PackedStringArray()
	var loose := PackedStringArray()
	for look: Dictionary in [{"coat": "ginger", "marks": "none", "extra": ""}, {"coat": "black", "marks": "socks", "extra": "cloth_red"}, {"coat": "cream", "marks": "bib", "extra": "flower_pink"}, {"coat": "grey", "marks": "tabby", "extra": "", "ribbon": "cloth_red"}]:
		var plain := PetModel.make("cat", look)
		var was: Array = ((plain.get_child(0) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
		var now := Joints.jointed(look).surface_get_arrays(0)
		plain.free()
		var ties: PackedInt32Array = now[Mesh.ARRAY_BONES]
		var shares: PackedFloat32Array = now[Mesh.ARRAY_WEIGHTS]
		var tied := {}
		var same := 0
		for i in ties.size() / 4:
			for k in 2:
				if shares[i * 4 + k] > 0.4:
					tied[ties[i * 4 + k]] = true
			if absf(shares[i * 4] + shares[i * 4 + 1] - 1.0) > 0.01:
				loose.append("%s corner %d" % [look, i])
			if ties[i * 4] in [Joints.LID_L, Joints.LID_R]:
				continue
			if same < was[Mesh.ARRAY_VERTEX].size() and now[Mesh.ARRAY_VERTEX][i].is_equal_approx(was[Mesh.ARRAY_VERTEX][same]) \
					and now[Mesh.ARRAY_COLOR][i].is_equal_approx(was[Mesh.ARRAY_COLOR][same]) and now[Mesh.ARRAY_NORMAL][i].dot(was[Mesh.ARRAY_NORMAL][same]) > 0.999:
				same += 1
			else:
				wrong.append("%s corner %d" % [look, i])
				break
		if same != was[Mesh.ARRAY_VERTEX].size():
			wrong.append("%s: %d of %d" % [look, same, was[Mesh.ARRAY_VERTEX].size()])
		for joint in Joints.TAIL + Joints.LINKS:
			if not tied.has(joint) and (joint != Joints.NECK or not look.extra.is_empty()):
				loose.append("%s joint %d" % [look, joint])
	suite.check(wrong.is_empty(), "the cat that plays is the same cat in the same coat %s" % wrong)
	suite.check(loose.is_empty(), "and its ears, eyes, paws and tail all have a joint of their own %s" % loose)


# --- Fingers -----------------------------------------------------------------------

static func _fingers(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var child := world.player
	var home: Node3D = world.regions.home
	_cat_in_yard(world)
	var missed := PackedStringArray()
	for from: Vector3 in [WAKES, Vector3(-2.3, 0.1, 0.4), Vector3(0.6, 0.1, 2.0), Vector3(0.7, 0.1, -1.4)]:
		await _stand(world, from)
		var here := child.global_position
		var amber := _on_screen(world, spot.use.middle())
		var tall := child.get_viewport().get_visible_rect().size.y
		for beside: Vector2 in [Vector2.ZERO, Vector2(-0.045, 0.0), Vector2(0.0, 0.05)]:
			var before := spot.touches
			_tap(child, amber + beside * tall)
			for i in 2:
				await child.get_tree().physics_frame
			if spot.touches != before + 1 or child.global_position.distance_to(here) > 0.05 or child.walk_goal() != null:
				missed.append("from %s, %s beside it" % [from, beside])
	suite.check(missed.is_empty(), "a finger on the amber, or near it, swings it from anywhere in the room with no walk first (%s)" % ", ".join(missed))
	suite.check(absf(spot._leaning) > 1.0 and spot._going < 1.0, "it swings and the light sets off at once")
	await _stand(world, WAKES)
	var amber := _on_screen(world, spot.use.middle())
	var touches := spot.touches
	child._unhandled_input(_press(amber, true))
	var drag := InputEventMouseMotion.new()
	drag.position = amber + Vector2(0, 70)
	child._input(drag)
	suite.check(child._steering, "a drag that begins on it steers the child")
	child._input(_press(drag.position, false))
	await child.get_tree().physics_frame
	suite.check(spot.touches == touches and child.walk_goal() == null, "and doesn't count as a touch")
	# The light is only light: a tap there walks there.
	_let(world, 4.0)
	var lit := spot.light_now()
	_tap(child, _on_screen(world, lit))
	var goal: Vector3 = child.walk_goal() if child.walk_goal() != null else Vector3.INF
	suite.check(_flat(goal, lit) < 0.3, "a tap on the light walks into it (%s, %s)" % [home.to_local(goal), home.to_local(lit)])
	for i in 90:
		await child.get_tree().physics_frame
		if child.walk_goal() == null:
			break
	suite.check(_flat(child.global_position, lit) < 0.35, "and nothing stands in the way")
	suite.check(spot.find_children("*", "CollisionObject3D", true, false).is_empty(), "there is nothing to bump into")


## What else one touches in the room is touched as before.
static func _taps_of_others(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var child := world.player
	var home: Node3D = world.regions.home
	var amber := spot.use
	_cat_in_yard(world)
	var cat := _home_cat(world)
	var turned := PackedStringArray()
	var far := PackedStringArray()
	var asked := {}
	for from: Vector3 in [WAKES, Vector3(-2.2, 0.1, 0.4), Vector3(0.4, 0.1, 2.0)]:
		# The cat in its basket and on the rug, where it plays.
		for lies: Vector3 in [PetFollower.BASKET + Vector3.UP * 0.366, Vector3(-1.5, 0.12, 0.55)]:
			cat.global_position = home.to_global(lies)
			await _stand(world, from)
			for it: Interactable in Interaction._all:
				if it != amber and home.is_ancestor_of(it) and it.is_available() and Sunspot.ROOM.grow(0.4).has_point(home.to_local(it.global_position)):
					var at := _on_screen(world, it.middle())
					amber.enabled = false
					var was := child._thing_at(at)
					amber.enabled = true
					asked[it.prompt] = true
					if child._thing_at(at) != was:
						turned.append("%s from %s" % [it.prompt, from])
		var tall := child.get_viewport().get_visible_rect().size.y
		var middle := _on_screen(world, amber.middle())
		for k in 16:
			if child._thing_at(middle + Vector2.from_angle(TAU * k / 16.0) * 0.1 * tall) == amber:
				far.append("%s, %d" % [from, k])
		for on_quilt: Vector3 in [Vector3(-3.0, 0.66, -1.7), Vector3(-2.6, 0.66, -1.2), Vector3(-3.4, 0.66, -1.5), Vector3(-3.0, 0.66, -1.15)]:
			if child._thing_at(_on_screen(world, home.to_global(on_quilt))) == amber:
				turned.append("the quilt at %s from %s" % [on_quilt, from])
	suite.check(turned.is_empty(), "the ornament takes no tap from anything else (%s)" % ", ".join(turned))
	var needed := ["Look in the mirror", "Choose a blanket", "Rest until morning", "Pet the cat"]
	suite.check(needed.all(func(prompt: String) -> bool: return asked.has(prompt)), "not from the mirror, the basket, the bed or the cat %s" % [asked.keys()])
	suite.check(far.is_empty(), "a finger well beside it means what is there (%s)" % ", ".join(far))
	# From where the child wakes, the button offers what it did.
	await _stand(world, WAKES)
	Interaction.update_focus(child.global_position, child.facing())
	Interaction._update_nearby(child.global_position)
	suite.check(Interaction.focused != amber and not amber.is_marked(), "it neither glows nor takes the button from the letter")
	await _stand(world, Vector3(-2.75, 0.1, 0.35))
	child.rotation.y = PI / 2.0
	Interaction.update_focus(child.global_position, child.facing())
	suite.check(Interaction.focused == amber, "only a child who stands by it is offered it")
	_cat_in_yard(world)


# --- Scenes ------------------------------------------------------------------------

## Nobody touches a thing: the cat stretches, one ear on the light, and lies in
## its basket until the child goes out.
static func _morning(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var home: Node3D = world.regions.home
	var cat := _home_cat(world)
	await _wake(suite, world)
	var kitten := spot.kitten
	suite.check(kitten.phase == "stay" and kitten.joints != null and kitten.joints._face.at.x < 0.3, "the cat wakes in its basket with its eyes still shut")
	var seen := {"ear": false, "off": 0.0, "low": INF, "held": false}
	var bed := cat.global_position
	var rug := home.to_global(PetFollower.DOORSTEP + PetFollower.PAST_DESK)
	var door := home.to_global(PetFollower.DOORSTEP)
	var watch := func() -> void:
		if kitten.joints:
			seen.ear = seen.ear or kitten.joints._ears.at.y > 0.6 or kitten.joints._ears.at.z > 0.6
		var here := Vector2(cat.global_position.x, cat.global_position.z)
		var off := INF
		for way: Array in [[bed, rug], [rug, door]]:
			off = minf(off, here.distance_to(Geometry2D.get_closest_point_to_segment(here, Vector2(way[0].x, way[0].z), Vector2(way[1].x, way[1].z))))
		seen.off = maxf(seen.off, off)
		seen.low = minf(seen.low, cat.global_position.y - home.global_position.y)
		seen.held = seen.held or not GameState.is_exploring()
	_let(world, 30.0, watch)
	suite.check(seen.ear, "it turns an ear to the light as it stretches")
	suite.check(cat.global_position == bed and kitten.phase == "stay" and not spot.is_processing(), "then it lies in its basket for as long as the child is in, and nothing runs meanwhile")
	spot.leave()
	var took := _let(world, 12.0, watch, func() -> bool: return cat.is_processing())
	suite.check(absf(took - 4.6) < 0.4 and seen.off < 0.02 and seen.low > -0.02, "it goes out when the child does, its usual way (%.1f s, %.2f m off)" % [took, seen.off])
	suite.check(cat.global_position.distance_to(door) < 0.05 and not seen.held, "the child has been free to go all the while")
	_let(world, 3.0)
	suite.check(_is_itself(cat) and not spot.is_processing(), "then the cat is as it always was, and the light rests")
	spot.come_in()


## What may happen to a cat that lies in its basket.
static func _in_its_basket(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var home: Node3D = world.regions.home
	var cat := _home_cat(world)
	var follower := world.get_node("PetFollower") as PetFollower
	var door := home.to_global(PetFollower.DOORSTEP)
	# The letter first, and then the light.
	await _wake(suite, world)
	var bed := cat.global_position
	_let(world, 5.0)
	GameState.push_mode(GameState.Mode.MENU)
	_let(world, 30.0)
	GameState.pop_mode(GameState.Mode.MENU)
	spot.touch()
	suite.check(kitten.phase == "notice" and _until(world, "caught"), "a child who reads the letter first still sees it pounce")
	_let(world, 40.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	suite.check(_is_itself(cat) and _flat(cat.global_position, door) < 0.05, "and it goes out after its nap")
	# A pat, and then the light again.
	await _wake(suite, world)
	_let(world, 5.0)
	var pat: Interactable = cat.find_children("*", "Interactable", false, false)[0]
	await _stand(world, Vector3(-2.2, 0.1, 1.2))
	pat.trigger()
	_let(world, 1.0)
	var pleased := kitten.joints._face.to.x == 0.0
	_let(world, 8.0)
	suite.check(pleased and kitten.phase == "stay" and cat._face_player <= 0.0 and cat.global_position == bed and not spot.is_processing(), "petted in its basket, it lies down again")
	spot.touch()
	suite.check(kitten.phase == "notice", "and still looks up at the light")
	# Another coat.
	await _wake(suite, world)
	_let(world, 5.0)
	Pets.set_look("cat", "coat", "grey")
	_let(world, 5.0)
	suite.check(kitten.phase == "stay" and kitten.joints != null and kitten.joints.model == cat.model and cat.global_position == bed and not spot.is_processing(), "in a new coat it lies there still")
	Pets.set_look("cat", "coat", "ginger")
	_let(world, 1.0)
	# Its bowl.
	WorldState.set_fact("home.cat_in_day", Days.current_day)
	world.regions.home.surprises.sync()
	_let(world, 1.0)
	suite.check(kitten.phase.is_empty() and _is_itself(cat) and cat.position.distance_to(cat.home) < 0.5 and home.to_local(cat.global_position).x > 1.0, "it gets up for a drink")
	WorldState.clear_fact("home.cat_in_day")
	world.regions.home.surprises.sync()
	# The child goes out before it has stretched.
	await _wake(suite, world)
	_let(world, 0.5)
	spot.leave()
	_let(world, 12.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	suite.check(_is_itself(cat) and _flat(cat.global_position, door) < 0.05, "a child in a hurry isn't kept, and the cat comes too")
	spot.come_in()
	# Walk with me.
	await _wake(suite, world)
	_let(world, 5.0)
	Pets.set_walking("cat")
	await suite.frames(3)
	_let(world, 1.0)
	suite.check(_cats(world) == [follower] and kitten.phase.is_empty() and follower.is_processing() and cat.is_processing(), "asked to walk along, it gets up, and there is still one cat")
	await _wake(suite, world)
	_let(world, 10.0)
	suite.check(_cats(world) == [follower] and _flat(follower.global_position, bed) < 0.05 and kitten.phase == "stay", "the cat that walks along sleeps in as well")
	world.player.teleport(home.to_global(Vector3(0.0, 0.05, 9.0)), 0.0)
	await suite.wait(0.2)
	_let(world, 12.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	await suite.wait(2.5)
	suite.check(not follower._waiting_at_door and _is_itself(follower) and _flat(follower.global_position, world.player.global_position) < 2.8, "and catches up with the child outside (%.1f m)" % _flat(follower.global_position, world.player.global_position))
	await _wake(suite, world)
	_let(world, 5.0)
	Pets.set_walking("")
	await suite.frames(3)
	_let(world, 1.0)
	suite.check(_cats(world) == [cat] and kitten.phase.is_empty() and _is_itself(cat), "and may stay at home after all")
	# Less motion.
	Settings.set_value("reduced_motion", true)
	await _wake(suite, world)
	_let(world, 5.0)
	var lies := kitten.phase == "stay" and kitten.joints.still and cat.global_position == bed and not spot.is_processing()
	spot.touch()
	var looks := kitten.phase == "attend"
	_let(world, 8.0)
	suite.check(lies and looks and kitten.phase == "stay" and cat.global_position == bed, "with Less motion it lies there, looks at the light and lies there still")
	spot.leave()
	_let(world, 2.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	suite.check(_is_itself(cat) and _flat(cat.global_position, door) < 0.05, "and is outside when the child is")
	Settings.set_value("reduced_motion", false)
	spot.come_in()


## The whole story, from the first tap to the doorstep.
static func _chase(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var home: Node3D = world.regions.home
	var cat := _home_cat(world)
	await _wake(suite, world)
	_let(world, 0.8)
	var model := cat.model
	var first := spot.light_goal()
	spot.touch()
	suite.check(kitten.phase == "notice" and kitten.cat == cat, "the family's own cat looks up at the first touch")
	suite.check(spot.light_goal().distance_to(first) > 0.4 and home.to_local(spot.light_goal()).x > home.to_local(first).x, "the light slips away over the rug")
	var seen: Array[String] = []
	var told := {"cats": 0, "room": true, "held": false, "apart": INF, "lifted": 0.0, "from": Vector3.ZERO, "warm": INF, "low": 1.0, "blue": true}
	var watch := func() -> void:
		if seen.is_empty() or seen[-1] != kitten.phase:
			seen.append(kitten.phase)
		told.cats = maxi(told.cats, _cats(world).size())
		told.held = told.held or not GameState.is_exploring()
		told.blue = told.blue and _on_blue(spot)
		if kitten.is_playing():
			told.room = told.room and spot.in_room(cat.global_position)
			told.low = minf(told.low, home.to_local(cat.global_position).y)
		if kitten.phase == "caught":
			told.apart = _flat((kitten.joints._planted[0] + kitten.joints._planted[1]) / 2.0, spot.light_now())
			told.from = spot.light_goal()
		elif kitten.phase == "peek":
			for paw in 2:
				told.lifted = maxf(told.lifted, kitten.joints._planted[paw].y - cat.global_position.y)
		elif kitten.phase == "doze":
			told.warm = _flat(cat.global_position, spot.light_now())
	_let(world, 40.0, watch, func() -> bool: return kitten.phase.is_empty())
	suite.eq(seen, CHASE as Array[String], "it hops down, crouches, wiggles, pounces, peeks and settles")
	suite.check(told.apart < 0.12, "both paws land on the light (%.2f m)" % told.apart)
	suite.check(told.lifted > 0.1 and _flat(told.from, spot.light_goal()) > 0.3, "it looks under one paw, and the light has slipped out (%.2f m up)" % told.lifted)
	suite.check(told.warm < 0.1, "it naps in the warm spot (%.2f m)" % told.warm)
	suite.check(told.blue and told.room and told.low > 0.09, "the light keeps to the blue of the rug and the cat to the room")
	suite.check(told.cats == 1 and cat.model == model and not told.held, "there is only ever one cat, and nobody has to wait for it")
	suite.check(cat.global_position.distance_to(home.to_global(PetFollower.DOORSTEP)) < 0.05 and _is_itself(cat), "then it goes out for the day as usual")


## Another touch sends the light the other way, and the cat tries its paws.
static func _again(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var cat := _home_cat(world)
	await _wake(suite, world)
	_let(world, 0.8)
	spot.touch()
	var one := signf(spot._leaning)
	var came := _until(world, "rest")
	var before := spot._place.x
	spot.touch()
	suite.check(came and signf(spot._leaning) == -one and spot._place.x < before + 0.01, "the second touch swings it the other way")
	var seen: Array[String] = []
	var skips := {}
	var blue := [true]
	var watch := func() -> void:
		blue[0] = blue[0] and _on_blue(spot)
		if seen.is_empty() or seen[-1] != kitten.phase:
			seen.append(kitten.phase)
		if kitten.phase == "dab":
			skips[spot._place.snapped(Vector3.ONE * 0.01)] = true
	_let(world, 12.0, watch, func() -> bool: return kitten.phase == "amble")
	suite.check("dab" in seen and not "wiggle" in seen and "peek" in seen, "and the cat pats after it before it springs %s" % [seen])
	suite.check(skips.size() >= 3 and blue[0], "the light skips aside from each paw, and stays on the blue (%d places)" % skips.size())
	# A child who can't stop tapping.
	var wild := {"lean": 0.0, "out": false, "cats": 0, "blue": true}
	watch = func() -> void:
		wild.lean = maxf(wild.lean, absf(spot._lean))
		wild.cats = maxi(wild.cats, _cats(world).size())
		wild.out = wild.out or not spot.in_room(cat.global_position)
		wild.blue = wild.blue and _on_blue(spot)
	for k in 40:
		spot.touch()
		_let(world, 0.07 + 0.05 * (k % 7), watch)
	suite.check(wild.lean < 1.4 and not wild.out and wild.cats == 1 and wild.blue, "forty quick touches end well (%.2f)" % wild.lean)
	_let(world, 40.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	suite.check(_is_itself(cat) and not spot.is_processing(), "and the cat still gets away to its day")


## With the cat outside the light plays by itself. Nobody is called in.
static func _outside(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var cat := _home_cat(world)
	await _wake(suite, world)
	_cat_in_yard(world)
	var at := cat.global_position
	var places := {}
	var noticed := {"cat": false}
	spot.touch()
	var watch := func() -> void:
		places[spot._place] = true
		noticed.cat = noticed.cat or spot.kitten.is_busy()
	_let(world, 9.0, watch, func() -> bool: return not spot.is_processing())
	suite.check(places.size() >= 3 and spot._place == Sunspot.REST, "alone, the light hops over the rug and comes back (%d places)" % places.size())
	suite.check(not noticed.cat and cat.global_position == at and cat.is_processing(), "the cat in the yard stays there")
	suite.check(not spot.is_processing(), "and then all is still")
	# Another pet at the child's heels isn't the cat.
	WorldState.set_fact("pets.puppy.since", 1)
	Pets.set_walking("puppy")
	await suite.frames(3)
	spot.touch()
	suite.check(not spot.kitten.is_busy(), "a puppy leaves it alone")
	_let(world, 9.0)
	Pets.set_walking("")
	WorldState.clear_fact("pets.puppy.since")
	await suite.frames(2)


## A cat that is in for a drink plays, and then has its drink.
static func _for_a_drink(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var cat := _home_cat(world)
	await _wake(suite, world)
	_cat_in_yard(world)
	WorldState.set_fact("home.cat_in_day", Days.current_day)
	world.regions.home.surprises.sync()
	var bowl := cat.home
	var near := cat.radius
	cat.position = bowl # the child stands right on its way to the light
	var child := world.player.global_position
	var gap := {"least": INF, "front": false}
	var watch := func() -> void:
		for part: float in [-0.2, 0.0, 0.2]:
			gap.least = minf(gap.least, _flat(cat.global_position + cat.global_basis.z * part, child))
		if absf(cat.global_position.x - child.x) < 0.1:
			gap.front = cat.global_position.z > child.z
	spot.touch()
	_let(world, 12.0, watch, func() -> bool: return spot.kitten.phase == "caught")
	var played := spot.kitten.phase == "caught"
	suite.check(gap.least > 0.4 and gap.front, "the cat goes round the child, on the side where they can see it (%.2f m)" % gap.least)
	_until(world, "rise")
	gap.least = INF
	_let(world, 12.0, watch, func() -> bool: return spot.kitten.phase.is_empty())
	suite.check(played and gap.least > 0.4 and cat.position.distance_to(bowl) < 0.3 and cat.home == bowl and cat.radius == near, "and round them again, back to its bowl (%.2f m, %.2f m)" % [gap.least, cat.position.distance_to(bowl)])
	suite.check(_is_itself(cat) and WorldState.get_fact("home.cat_in_day") == Days.current_day, "and its visit is not over")
	WorldState.clear_fact("home.cat_in_day")
	world.regions.home.surprises.sync()


## The cat that walks along plays too, and then walks along.
static func _at_the_heels(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var home: Node3D = world.regions.home
	var follower := world.get_node("PetFollower") as PetFollower
	var child := world.player
	await _wake(suite, world)
	_cat_in_yard(world)
	Pets.set_walking("cat")
	await suite.frames(3)
	follower._waiting_at_door = false
	follower.global_position = home.to_global(Vector3(0.4, 0.1, 1.6))
	spot.touch()
	suite.check(spot.kitten.cat == follower and not follower.is_processing() and _cats(world) == [follower], "the cat at the child's heels is the one that plays")
	suite.check(_until(world, "caught"), "it catches the light")
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
	suite.check(_is_itself(follower), "and is their companion again")
	# It may have lain curled up beside the chair a moment ago.
	var full := follower.model.scale
	PetMoments.curl_up(follower.model, "cat", 0.0, true, follower)
	var flat := follower.model.scale.y / full.y
	spot.touch()
	suite.check(flat < 0.8 and follower.model.scale.is_equal_approx(full), "a cat that lay curled up gets up for it")
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
	# From behind the supper table or the mirror it comes round, not through,
	# and not through a child who stands in the only gap. Where it starts right
	# beside the table it may brush it as it turns.
	var bumped := PackedStringArray()
	var trodden := PackedStringArray()
	var late := PackedStringArray()
	for places: Array in [[Vector3(2.9, 0.1, 1.5), Vector3(3.2, 0.1, 0.1)], [Vector3(2.1, 0.1, -0.96), Vector3(2.75, 0.1, -1.18)], [Vector3(2.6, 0.1, -0.96), Vector3(3.39, 0.1, -1.2)],
			[Vector3(1.1, 0.1, -0.96), Vector3(1.66, 0.1, -1.21)], [Vector3(-0.4, 0.1, -0.96), Vector3(-0.8, 0.1, -1.73)], [Vector3(3.1, 0.1, 0.96), Vector3(3.18, 0.1, -0.04)],
			[Vector3(3.1, 0.1, 0.48), Vector3(3.25, 0.1, -0.71)], [Vector3(2.6, 0.1, -0.96), Vector3(1.63, 0.1, -0.72)], [Vector3(1.04, 0.1, 0.96), Vector3(2.82, 0.1, 0.27)],
			[Vector3(2.45, 0.1, 1.3), Vector3(3.41, 0.1, 0.13)]]:
		_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
		child.teleport(home.to_global(places[0]), 0.0)
		follower.global_position = home.to_global(places[1])
		await child.get_tree().physics_frame
		var seen := {"in": "", "least": INF}
		var watch := func() -> void:
			seen.least = minf(seen.least, _flat(follower.global_position, child.global_position))
			if seen["in"].is_empty() and _flat(follower.global_position, home.to_global(places[1])) > 0.3:
				seen["in"] = _furniture_at(follower)
		spot.touch()
		_let(world, 5.5, watch, func() -> bool: return spot.kitten.phase == "crouch")
		if spot.kitten.phase != "crouch":
			late.append(str(places))
		if not seen["in"].is_empty():
			bumped.append("%s, %s" % [places, seen["in"]])
		if seen.least < 0.3:
			trodden.append("%s, %.2f m" % [places, seen.least])
	suite.check(late.is_empty(), "it finds its way from anywhere in the room (%s)" % "; ".join(late))
	suite.check(bumped.is_empty(), "round the furniture (%s)" % "; ".join(bumped))
	suite.check(trodden.is_empty(), "and round the child (%s)" % "; ".join(trodden))
	# A child who steps right in its way on purpose.
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
	child.teleport(home.to_global(Vector3(-2.4, 0.1, -0.4)), 0.0)
	follower.global_position = home.to_global(Vector3(2.4, 0.1, 1.9))
	await child.get_tree().physics_frame
	spot.touch()
	_let(world, 4.0, Callable(), func() -> bool: return _flat(follower.global_position, home.to_global(Vector3(2.4, 0.1, 1.9))) > 0.6)
	var ahead := -follower.global_basis.z * 0.75
	child.teleport(follower.global_position + ahead, 0.0)
	await child.get_tree().physics_frame
	var beside := {"least": INF}
	_let(world, 5.5, func() -> void: beside.least = minf(beside.least, _flat(follower.global_position, child.global_position)), func() -> bool: return spot.kitten.phase == "crouch")
	suite.check(spot.kitten.phase == "crouch" and beside.least > 0.45, "a child who steps in its way is walked round too (%.2f m)" % beside.least)
	# The child walks out in the middle of it.
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
	spot.touch()
	_until(world, "crouch")
	child.teleport(home.to_global(Vector3(0.0, 0.05, 6.0)), 0.0)
	await suite.wait(0.2)
	suite.check(not spot.kitten.is_playing() and not spot.at_home, "leaving ends the game at once")
	await suite.wait(3.0)
	suite.check(_flat(follower.global_position, child.global_position) < 2.8 and _is_itself(follower), "and the cat comes along (%.1f m)" % _flat(follower.global_position, child.global_position))
	# A morning when it is to walk along: it waits on the doorstep, game or not.
	await _wake(suite, world)
	_let(world, 1.0)
	spot.touch()
	_until(world, "peek")
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty())
	suite.check(follower._waiting_at_door and _flat(follower.global_position, home.to_global(PetFollower.DOORSTEP)) < 0.1, "after a game in the morning it still waits on the doorstep")
	Pets.set_walking("")
	await suite.frames(3)


## Whatever ends the game, at whatever moment, the cat is its own self again
## and goes on with its day.
static func _broken_off(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var home: Node3D = world.regions.home
	var cat := _home_cat(world)
	var ends := {
		"a menu": func() -> void:
			GameState.push_mode(GameState.Mode.MENU)
			GameState.pop_mode(GameState.Mode.MENU),
		"leaving": func() -> void:
			spot.leave()
			spot.come_in(),
		"Less motion": func() -> void:
			Settings.set_value("reduced_motion", true)
			Settings.set_value("reduced_motion", false),
		"another coat": func() -> void:
			Pets.set_look("cat", "coat", "grey" if Pets.look("cat").coat != "grey" else "cream"),
	}
	for what: String in ends:
		var wrong := PackedStringArray()
		for moment: String in ["down", "after", "wiggle", "leap", "caught", "peek", "doze"]:
			await _wake(suite, world)
			_let(world, 0.8)
			spot.touch()
			var there := _until(world, moment)
			if moment == "down":
				_let(world, 0.2) # out of its basket
			ends[what].call()
			_let(world, 0.1)
			if not there or kitten.is_playing():
				wrong.append("%s goes on" % moment)
			_let(world, 14.0, Callable(), func() -> bool: return kitten.phase.is_empty() and cat.is_processing())
			await suite.frames(1)
			if not _is_itself(cat) or _cats(world) != [cat] or cat.global_position.distance_to(home.to_global(PetFollower.DOORSTEP)) > 0.4:
				wrong.append("%s: %s" % [moment, home.to_local(cat.global_position)])
		suite.check(wrong.is_empty(), "%s ends it, and the cat goes out for the day (%s)" % [what, ", ".join(wrong)])
	Pets.set_look("cat", "coat", "ginger")
	# A new day, and the wish to be walked with.
	await _wake(suite, world)
	_let(world, 0.8)
	spot.touch()
	_until(world, "leap")
	await _wake(suite, world)
	suite.check(kitten.phase == "stay" and _flat(cat.global_position, home.to_global(PetFollower.BASKET)) < 0.05 and spot._place == Sunspot.REST and spot.touches == 0, "a new day begins in the basket, with the light in its first place")
	_let(world, 0.8)
	spot.touch()
	_until(world, "peek")
	Pets.set_walking("cat")
	await suite.frames(3)
	var follower := world.get_node("PetFollower") as PetFollower
	suite.check(_cats(world) == [follower] and not kitten.is_playing(), "Walk with me in the middle of it: there is still one cat")
	Pets.set_walking("")
	await suite.frames(3)
	suite.check(_cats(world) == [cat] and _is_itself(cat), "and it is still the same one at home")


## The child would sooner pet it, and it would sooner be petted.
static func _petted(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var home: Node3D = world.regions.home
	var child := world.player
	var cat := _home_cat(world)
	var pat: Interactable = cat.find_children("*", "Interactable", false, false)[0]
	await _wake(suite, world)
	_let(world, 0.8)
	spot.touch()
	_until(world, "crouch")
	await _stand(world, WAKES)
	var at := _on_screen(world, pat.middle())
	suite.check(child._thing_at(at) == pat, "a finger on the crouching cat means the cat")
	_tap(child, at)
	for i in 90:
		await child.get_tree().physics_frame
		if child.walk_goal() == null:
			break
	_let(world, 0.6)
	suite.check(kitten.phase == "petted" and kitten.joints._face.to.x == 0.0, "it leaves the light for the child and shuts its eyes")
	var there := cat.global_position
	_let(world, 2.0)
	suite.check(cat.global_position.distance_to(there) < 0.02 and cat._face_player > 1.0 and _flat(there, child.global_position) < pat.reach, "and stands still for it")
	_let(world, 20.0, Callable(), func() -> bool: return kitten.phase.is_empty())
	suite.check(_is_itself(cat) and cat.global_position.distance_to(home.to_global(PetFollower.DOORSTEP)) < 0.05, "then goes out as it meant to")


static func _rain_and_dusk(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var cat := _home_cat(world)
	var dry := Days.current_day
	Days.current_day = _day(func() -> bool: return Days.raining())
	await _wake(suite, world)
	_let(world, 0.8)
	var bed := cat.global_position
	spot.touch()
	var top := INF
	_let(world, 0.3)
	top = spot._bead.position.y
	suite.check(spot._bead.visible and not spot._pool.visible and not spot._star.visible, "in the rain a drop runs down the window, and there is no sun on the rug")
	_let(world, 1.0)
	suite.check(spot._bead.position.y < top - 0.4 and spot._bead.position.y >= Sunspot.SILL - 0.01, "all the way to the sill")
	suite.check(kitten.phase == "watch" and _flat(cat.global_position, bed) < 0.01, "the cat watches it from its basket")
	_let(world, 10.0, Callable(), func() -> bool: return not spot.is_processing())
	suite.check(kitten.phase == "stay" and _flat(cat.global_position, bed) < 0.01 and not spot._bead.visible, "and stays there, out of the wet")
	Days.current_day = dry
	# The sun goes down while all is still.
	await _wake(suite, world)
	_cat_in_yard(world)
	_let(world, 12.0, Callable(), func() -> bool: return not spot.is_processing())
	var asleep := not spot.is_processing() and spot._pool.visible
	world.get_tree().call_group("mood_listeners", "begin_evening")
	await suite.wait(3.0)
	suite.check(asleep and spot.is_processing() and world.evening > 0.0 and world.evening < 0.4, "the light on the rug wakes for the sunset (%.2f)" % world.evening)
	world._sunset.custom_step(60.0)
	_let(world, 2.5)
	suite.check(world.evening == 1.0 and not spot._pool.visible and not spot._strand.visible and not spot.is_processing(), "and goes with the sun")
	# And while the cat lies in it.
	world.set_evening(0.0)
	await _wake(suite, world)
	_let(world, 0.8)
	spot.touch()
	_until(world, "doze")
	var warm := spot._pool.visible
	world.set_evening(1.0)
	_let(world, 1.5)
	suite.check(warm and not spot._pool.visible and not kitten.phase in ["doze", "loaf", "rest"], "the cat gets up when its warm spot has gone")
	_let(world, 40.0, Callable(), func() -> bool: return kitten.phase.is_empty() and not spot.is_processing())
	spot.touch()
	_let(world, 0.4)
	suite.check(spot._star.visible and not spot._pool.visible and not spot._bead.visible, "in the evening the amber catches the lamp instead")
	_let(world, 8.0, Callable(), func() -> bool: return not spot.is_processing())
	suite.check(not spot._star.visible and not spot.is_processing(), "for a moment")
	world.set_evening(0.0)
	_let(world, 1.0)


## The same small event, standing still.
static func _less_motion(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var kitten := spot.kitten
	var cat := _home_cat(world)
	Settings.set_value("reduced_motion", true)
	await _wake(suite, world)
	_cat_in_yard(world)
	WorldState.set_fact("home.cat_in_day", Days.current_day)
	world.regions.home.surprises.sync()
	var first := spot._place
	spot.touch()
	_let(world, 0.5)
	suite.check(spot._star.visible and spot._place != first and spot._lies() == spot._place, "with Less motion the amber glints and the light is somewhere else")
	suite.check(spot._lean == 0.0 and spot._tilt == 0.0 and spot._twist == 0.0, "nothing swings")
	suite.check(kitten.phase == "attend" and kitten.joints.still, "the cat lies down and looks at it")
	var at := cat.global_transform
	var pose := range(Joints.TAIL + Joints.LINKS).map(func(k: int) -> Transform3D: return kitten.joints.bones.get_bone_pose(k))
	_let(world, 1.5)
	var after := range(Joints.TAIL + Joints.LINKS).map(func(k: int) -> Transform3D: return kitten.joints.bones.get_bone_pose(k))
	suite.check(cat.global_transform == at and pose == after, "without stirring")
	_let(world, 8.0, Callable(), func() -> bool: return kitten.phase.is_empty() and not spot.is_processing())
	suite.check(_is_itself(cat) and not spot.is_processing() and spot._pool.visible, "then it is as before, with the light where it was sent")
	WorldState.clear_fact("home.cat_in_day")
	world.regions.home.surprises.sync()
	Settings.set_value("reduced_motion", false)


## It keeps nothing, and costs nothing while nobody touches it.
static func _asleep(suite: Node, world: World) -> void:
	var spot := _spot(world)
	var home: Node3D = world.regions.home
	await _wake(suite, world)
	var facts := WorldState.to_save().duplicate(true)
	var pages := Journal.entries().size()
	var noted := JSON.stringify(Observations.to_save())
	for k in 3:
		spot.use.trigger()
		_let(world, 6.0)
	_let(world, 40.0, Callable(), func() -> bool: return spot.kitten.phase.is_empty() and not spot.is_processing())
	suite.check(WorldState.to_save() == facts and Journal.entries().size() == pages and JSON.stringify(Observations.to_save()) == noted, "playing leaves no record anywhere")
	suite.check(not spot.is_processing() and spot.use.enabled, "at rest it sleeps, ready for a touch")
	spot.touch()
	world.player.teleport(home.to_global(Vector3(0.0, 0.05, 6.0)), 0.0)
	await suite.wait(0.2)
	suite.check(not spot.is_processing() and not spot.use.enabled and not spot._cord.is_visible_in_tree() and not spot._pool.visible, "with the child outside it is put away")
	var room: Region = world.regions.values().filter(func(r: Region) -> bool: return r is RoomRegion)[0]
	world.player.teleport(room.to_global(Vector3(0, 0.1, 1)), 0.0)
	await suite.wait(0.2)
	suite.check(world.mood == "home" and not spot.at_home and not spot.is_processing(), "and in a friend's house it sleeps on")
	await _stand(world, WAKES)
	await suite.wait(0.1)
	suite.check(spot.at_home and spot.use.enabled and spot._pool.visible, "coming home finds it there")
	_let(world, 12.0)
