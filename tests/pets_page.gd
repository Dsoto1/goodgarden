extends RefCounted
## "My pets", the pages (scripts/ui/pet_card.gd): the overview with its eight
## cards and the hints to friends still to meet, the way back and the way out
## of every page, walking on and off, keys and gamepad, and the layout on a
## computer and a tablet with very large text. Uses the running garden and
## restores every fact it touches.

const PetTiles := preload("res://scripts/ui/pet_tiles.gd")
const Preview := preload("res://scripts/ui/pet_preview.gd")
const PAGES := ["pet", "name", "letters", "looks"]
const LONG := "Wigglemaggie" # twelve letters


static func run(suite: Node, main: Main) -> void:
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	var heard: Array[String] = []
	var listen := func(line: String) -> void: heard.append(line)
	AudioService.asked_to_narrate.connect(listen)
	_clear()
	_live_portraits(suite)
	await _overview(suite, main, heard)
	_hints_are_true(suite, main.world)
	await _turns(suite, main)
	await _way_out(suite, main)
	await _walk(suite, main)
	await _letters(suite, main)
	await _keys(suite, main)
	await _eight(suite, main, heard)
	await _layout(suite)
	AudioService.asked_to_narrate.disconnect(listen)
	_clear()
	SaveService.restore(before)
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)


static func _clear() -> void:
	for id in _facts():
		WorldState.clear_fact(id)


static func _facts() -> Dictionary:
	var out := {"pets.walking": WorldState.get_fact("pets.walking")}
	for kind: String in Pets.KINDS:
		for part: String in ["name", "coat", "marks", "extra", "met", "since"]:
			var id := "pets.%s.%s" % [kind, part]
			out[id] = WorldState.get_fact(id)
	return out


## Compare the nine default models with the geometry cost before the art pass.
## The guide bird alone keeps its wings separate so they can flap.
static func _live_portraits(suite: Node) -> void:
	var triangles := 0
	for kind: String in Pets.KINDS + [Pets.GUIDE]:
		var look := Pets.look(kind)
		look.erase("ribbon") # the budget is for an ordinary day
		if kind == Pets.GUIDE: # the guide's choices survive clearing the pen
			for part: String in look:
				look[part] = Pets.choices(kind, part)[0][0]
		var pet := Preview.pose(kind, look)
		var framed := true
		var surfaces := 0
		var painted := true
		var eyes := false
		var coat := false
		for piece: MeshInstance3D in pet.find_children("*", "MeshInstance3D", true, false):
			if not piece.visible or piece.mesh == null:
				continue
			for surface in piece.mesh.get_surface_count():
				surfaces += 1
				var mat := piece.get_active_material(surface) as ShaderMaterial
				if mat == null or mat.shader == null or mat.shader.resource_path != "res://shaders/pet_coat.gdshader" \
						or not mat.get_shader_parameter("fleece") is Texture2D or mat.get_shader_parameter("stays_whole") != true:
					painted = false
				var arrays := piece.mesh.surface_get_arrays(surface)
				framed = framed and _turn_fits(pet, piece, arrays[Mesh.ARRAY_VERTEX])
				var indices: Variant = arrays[Mesh.ARRAY_INDEX]
				var corners: int = arrays[Mesh.ARRAY_VERTEX].size() if indices == null else indices.size()
				triangles += corners / 3
				if arrays[Mesh.ARRAY_TEX_UV2] != null:
					for tag: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
						eyes = eyes or tag.x == 15.0
						coat = coat or (tag.x >= 11.0 and tag.x <= 14.0)
						if eyes and coat:
							break
		suite.check(framed, "%s has room for both nose and tail through a full turn" % kind)
		suite.eq(surfaces, 3 if kind == Pets.GUIDE else 1, "%s stays within its surface budget" % kind)
		suite.check(painted and surfaces > 0, "%s wears the coat shader and fleece texture and stays whole" % kind)
		suite.check(eyes, "%s has eyes marked in the merged mesh" % kind)
		suite.check(coat, "%s has coat or feather markings in the merged mesh" % kind)
		pet.free()
	suite.check(triangles <= 31430, "nine default pets fit the original 31,430 triangles (%d)" % triangles)


## A turning vertex traces a circle. Compare its radius to the distance
## from its centre to the side of the camera frustum at that height. Use
## only 94% of the view, leaving a small border at either edge.
static func _turn_fits(pet: Node3D, piece: MeshInstance3D, points: PackedVector3Array) -> bool:
	var place := piece.transform
	var parent := piece.get_parent()
	while parent != pet:
		place = (parent as Node3D).transform * place
		parent = parent.get_parent()
	var back := Preview.AIM.direction_to(Preview.EYE)
	var slope := 0.94 * tan(deg_to_rad(Preview.FIELD * 0.5))
	var factor := slope / sqrt(1.0 + slope * slope * back.z * back.z)
	for point: Vector3 in pet.transform * place * points:
		var depth := back.dot(Preview.EYE - Vector3.UP * point.y)
		if Vector2(point.x, point.z).length() > depth * factor:
			return false
	return true


## Opens it as the backpack does (or as a first pat does, with a kind).
static func _open(suite: Node, main: Main, kind := "") -> PetCard:
	main.open_pets(kind)
	await suite.frames(3)
	return suite._find(main, PetCard) as PetCard


static func _buttons(card: PetCard) -> Array[Node]:
	return card.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).is_visible_in_tree() and not b.is_queued_for_deletion())


static func _press(card: PetCard, action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	card._input(ev)
	card._unhandled_input(ev)


static func _overview(suite: Node, main: Main, heard: Array[String]) -> void:
	var facts := _facts()
	var card := await _open(suite, main)
	suite.check(card != null and card.page == "all" and card.kind == "cat", "the backpack's Pets opens 'My pets'")
	if card == null:
		return
	await suite.frames(10)
	var tiles: Array = card._tiles.values()
	suite.eq(tiles.map(func(t: PetTiles.PetTile) -> String: return t.caption), ["Your cat", "Meet a bunny", "Meet a bird", "Meet a lamb", "Meet a puppy", "Meet a piglet", "Meet a calf", "Meet a foal"], "an old garden: the cat at home, and seven friends to meet")
	suite.check(tiles.all(func(t: PetTiles.PetTile) -> bool: return t.at_home == (t.kind == "cat") and t.picture != null and t.picture.region.size.x > 0.0), "all eight faces are visible, only the cat is at home")
	var told := 0
	for kind: String in Pets.PEN_KINDS:
		heard.clear()
		(card._tiles[kind] as Button).pressed.emit()
		var before_monday := kind in ["foal", "calf", "piglet"] and not Roads.place_open("farmlands")
		var expected: String = "The farm road opens next Monday!" if before_monday else PetCard.MEET[kind][1]
		if card._hint.text == expected and heard == [expected]:
			told += 1
	suite.eq(told, 7, "a tap on a question mark says where to meet that friend, on the page and aloud")
	suite.eq(tiles.filter(func(t: PetTiles.PetTile) -> bool: return t.selected), [card._tiles["foal"]], "the last clue has the only highlighted picture")
	suite.check(card.page == "all" and _facts() == facts, "and neither that nor opening the page changes the garden")
	var pictures: WeakRef = weakref(card._pictures)
	suite.check(card.find_children("*", "SubViewport", true, false).is_empty(), "the gallery builds no live stage")
	var faces := {}
	var sheets := {}
	for kind: String in Pets.KINDS:
		for o: Array in Pets.choices(kind, "coat"):
			var face := card._pictures.portrait(kind, o[0])
			if Rect2(Vector2.ZERO, face.atlas.get_size()).encloses(face.region):
				faces[[face.atlas, face.region]] = true
				sheets[face.atlas] = true
	suite.eq(faces.size(), 32, "one distinct in-bounds painting for every animal and coat")
	suite.eq(sheets.size(), 2, "all 32 portraits share two textures")
	card.close()
	await suite.frames(2)
	suite.check(pictures.get_ref() == null and GameState.is_exploring(), "closing it hands the garden back and drops the pictures")


## The hints name real places: they are checked against where each kind is met.
static func _hints_are_true(suite: Node, world: World) -> void:
	var home: Region = world.regions["home"]
	var village: Vector3 = world.anchor("village_plaza").global_position
	suite.check(preload("res://scripts/world/meadow_friends.gd").CLOVER.distance_to(home.to_global(PetFollower.DOORSTEP)) < 4.5, "the rabbit's clover is by her door")
	var nest := world.find_child("NestingBirds", true, false) as Node3D
	var bridge := world.anchor("bridge") if world.has_method("anchor") else null
	suite.check(nest != null and (bridge == null or nest.global_position.distance_to(bridge.global_position) < 14.0), "the bluebirds nest by the bridge")
	suite.check(_met_at(world, "Pet the lamb").any(func(at: Vector3) -> bool: return at.distance_to(village) < 30.0), "lambs are petted by the village")
	suite.check(_met_at(world, "Pet the dog").any(func(at: Vector3) -> bool: return at.distance_to(village) < 14.0), "the little dog is in the village")
	var farm := world.regions["farmlands"] as FarRegion
	for prompt: String in ["Pet the pig", "Pet the cow", "Pet the horse"]:
		var friends := _met_at(farm, prompt)
		var meadow := farm.area
		var in_farm := func(at: Vector3) -> bool:
			var spot := farm.to_local(at)
			return meadow.has_point(Vector2(spot.x, spot.z))
		suite.check(not friends.is_empty() and friends.all(in_farm) and _met_at(world.regions.valley, prompt).is_empty(), prompt + " only at Mrs. Hannah’s farm")


static func _met_at(place: Node, prompt: String) -> Array:
	return place.find_children("*", "Interactable", true, false).filter(func(it: Interactable) -> bool: return it.prompt == prompt).map(func(it: Interactable) -> Vector3: return it.global_position)


## A press must leave its receiving button in the tree through the end of
## dispatch. Check both transitions seen in the browser and the way back.
static func _turns(suite: Node, main: Main) -> void:
	var card := await _open(suite, main)
	for target: String in ["pet", "looks", "pet"]:
		var button: Button
		for b in _buttons(card):
			if (b is PetTiles.PetTile and b.kind == "cat") or (b is PetTiles.Doorway and b.caption == "Looks") or b is PetTiles.BackArrow:
				button = b
				break
		var safe := false
		if button:
			button.pressed.emit()
			safe = button.is_inside_tree()
		await suite.frames(2)
		suite.check(safe and card.page == target, "the button stays attached through the press that opens " + target)
	card.close()
	await suite.frames(2)


static func _way_out(suite: Node, main: Main) -> void:
	var up := 0
	var out := 0
	var frame := {}
	for page: String in PAGES:
		var card := await _open(suite, main)
		card.go(page, "cat")
		await suite.frames(2)
		var home := card._left.get_child(0) as Button
		frame[[home.get_global_rect(), card._preview.get_global_rect(), card._title.get_global_rect(), card._done.get_global_rect()]] = page
		home.pressed.emit()
		up += int(card.page == "all")
		card.go(page, "cat")
		card._done.pressed.emit()
		await suite.frames(2)
		out += int(suite._find(main, PetCard) == null and GameState.is_exploring())
	suite.eq(up, PAGES.size(), "'My pets' goes back to the overview from every page")
	suite.eq(out, PAGES.size(), "'All done' closes every page")
	suite.eq(frame.size(), 1, "the picture, the name and both buttons stay in one place on every page")
	# Esc, the gamepad's B and the little arrow go one step up.
	var card := await _open(suite, main)
	card.go("pet", "cat")
	card.go("name")
	card.go("letters")
	var steps: Array[String] = []
	for action: StringName in [&"ui_cancel", &"pause", &"ui_cancel"]:
		_press(card, action)
		steps.append(card.page)
	suite.eq(steps, ["name", "pet", "all"] as Array[String], "Esc goes back one page at a time")
	_press(card, &"ui_cancel")
	await suite.frames(2)
	suite.check(suite._find(main, PetCard) == null, "and closes from 'My pets'")
	card = await _open(suite, main, "cat")
	suite.eq(card.page, "name", "a first pat still goes straight to naming")
	_press(card, &"ui_cancel")
	await suite.frames(2)
	suite.check(suite._find(main, PetCard) == null, "where Esc closes at once, as before")


static func _walk(suite: Node, main: Main) -> void:
	var card := await _open(suite, main)
	card.go("pet", "cat")
	var walk := _walk_button(card)
	suite.check(walk != null and walk.words() == "Walk with me" and not walk.button_pressed, "the cat waits at home")
	if walk == null:
		card.close()
		return
	walk.button_pressed = true
	walk.pressed.emit()
	await suite.frames(2)
	suite.check(Pets.walking() == "cat" and walk.words() == "Walking with me" and card._preview._corner.visible, "one tap, and it walks along: footprints on its picture")
	suite.check(card._preview._viewport.render_target_update_mode in [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_ONCE], "a still pet does not need continuous redraws")
	var portrait := card._preview
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	for still in [true, false]:
		Settings.set_value("reduced_motion", still)
		tap.pressed = true
		portrait._gui_input(tap)
		tap.pressed = false
		portrait._gui_input(tap)
		portrait._process(0.2)
		var smiling := bool(portrait._face.get_shader_parameter("smile"))
		suite.check(smiling != still and (portrait._stage.position.y > 0) != still, "only a moving portrait hops and smiles")
		portrait._process(0.3)
		suite.check(portrait._stage.transform == Transform3D.IDENTITY and not portrait._face.get_shader_parameter("smile"), "the tap leaves no pose behind")
	Settings.set_value("reduced_motion", true)
	card.go("all")
	suite.check((card._tiles["cat"] as PetTiles.PetTile).walking, "and on its card in 'My pets'")
	card.go("pet", "cat")
	walk = _walk_button(card)
	suite.check(walk.button_pressed, "the button still shows it")
	walk.button_pressed = false
	walk.pressed.emit()
	await suite.frames(2)
	suite.check(Pets.walking().is_empty() and walk.words() == "Walk with me" and not card._preview._corner.visible, "a second tap, and it stays home")
	card.close()
	await suite.frames(2)


static func _walk_button(card: PetCard) -> PetTiles.WalkButton:
	for b in _buttons(card):
		if b is PetTiles.WalkButton:
			return b
	return null


## A real keyboard writes on the letters page without looking for the field.
static func _letters(suite: Node, main: Main) -> void:
	Pets.set_picture_name("cat", "honey")
	var card := await _open(suite, main)
	card.go("letters", "cat")
	for key: Key in [KEY_P, KEY_I, KEY_P]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.unicode = key + 32
		ev.pressed = true
		card._unhandled_input(ev)
	suite.check(card.page == "letters" and Pets.typed_name("cat") == "Pip" and card._field.text == "Pip", "typing P writes a P, it does not pause")
	for i in 3:
		card.rub_out()
	suite.check(Pets.picture_name("cat") == "honey" and card._title.text == "Honey", "with every letter rubbed out, its picture name is back")
	card.close()
	Pets.clear_name("cat")
	await suite.frames(2)


## Arrows and gamepad reach every button of a page and never leave it.
static func _keys(suite: Node, main: Main) -> void:
	var card := await _open(suite, main)
	suite.check(card.get_viewport().gui_get_focus_owner() == null, "a finger sees no ring round the first card")
	_press(card, &"ui_down")
	suite.check(card.get_viewport().gui_get_focus_owner() == card._tiles["cat"], "the first key press starts at the cat")
	var missed := []
	for page: String in ["all"] + PAGES:
		if page != "all":
			card.go(page, "cat")
			await suite.frames(3)
		var at := card.get_viewport().gui_get_focus_owner()
		var seen: Array[Control] = [at]
		var i := 0
		while at and i < seen.size():
			for side in 4:
				var next := seen[i].find_valid_focus_neighbor(side)
				if next and not next in seen:
					seen.append(next)
			i += 1
		for b in _buttons(card):
			if not b in seen:
				missed.append("%s: %s" % [page, SpokenButton.words(b)])
		for c in seen:
			if c == null or not card.is_ancestor_of(c):
				missed.append("%s left the page" % page)
	suite.eq(missed, [], "keys and gamepad reach every button of every page, and stay on it")
	card.go("name")
	card.go("pet")
	await suite.frames(3)
	var back := card.get_viewport().gui_get_focus_owner()
	suite.check(back is PetTiles.Doorway and (back as PetTiles.Doorway).caption == "Name", "going back lands on the button it came from")
	card.close()
	await suite.frames(2)


static func _eight(suite: Node, main: Main, heard: Array[String]) -> void:
	for kind: String in Pets.PEN_KINDS:
		WorldState.set_fact("pets.%s.since" % kind, 1)
	for kind: String in Pets.KINDS:
		Pets.set_typed_name(kind, LONG)
	heard.clear()
	var card := await _open(suite, main)
	var tiles: Array = card._tiles.values()
	suite.check(tiles.all(func(t: PetTiles.PetTile) -> bool: return t.at_home and t.caption == LONG and not SpokenButton.words(t).contains(LONG)), "eight friends at home: their own names to see, 'your lamb' to hear")
	suite.check(not Pets.has_met("lamb"), "looking at them all is not a first pat")
	var homes := []
	var fits := true
	for kind: String in Pets.KINDS:
		card.go("pet", kind)
		await suite.frames(1)
		if _buttons(card).any(func(b: Node) -> bool: return b is ParentPanel.HoldButton):
			homes.append(kind)
		fits = fits and card._title.text == LONG and card._title.size.x <= PetCard.SIDE + 1.0
	suite.eq(homes, Pets.PEN_KINDS, "only the seven who had a first home can go back to it")
	suite.check(fits, "twelve letters fit under the picture")
	card.go("looks", "lamb")
	var choices := _buttons(card).filter(func(b: Node) -> bool: return b is PetTiles.Choice)
	suite.eq(choices.map(func(b: PetTiles.Choice) -> String: return b.caption), ["Snow", "Toffee", "Mist", "Cocoa", "Plain", "Socks", "Blaze", "Patches", "No collar", "Red", "Blue", "Green", "Purple", "Pink"], "four coats, four markings and the familiar collar row")
	suite.eq(choices.filter(func(b: PetTiles.Choice) -> bool: return b.portrait != null).size(), 4, "the coat choices have painted previews")
	suite.eq(choices.filter(func(b: PetTiles.Choice) -> bool: return b.picture != null).size(), 6, "every collar has its own stamp")
	suite.eq(choices.filter(func(b: PetTiles.Choice) -> bool: return b.crossed_out).size(), 1, "only the no-collar picture is crossed out")
	card.go("looks", "bunny")
	suite.check(_buttons(card).any(func(b: Node) -> bool: return b is PetTiles.Choice and (b as PetTiles.Choice).caption == "No ribbon"), "the bunny's is a ribbon")
	card.go("pet", "piglet")
	for b in _buttons(card):
		if b is ParentPanel.HoldButton:
			(b as ParentPanel.HoldButton).held.emit()
	await suite.frames(2)
	suite.check(not Pets.is_home("piglet") and card.page == "all" and not (card._tiles["piglet"] as PetTiles.PetTile).at_home, "held, the piglet goes back, and 'My pets' says where to meet it again")
	suite.check(heard.size() > 5 and heard.all(func(line: String) -> bool: return not line.contains(LONG)), "no typed name is spoken on any page")
	card.close()
	_clear()
	await suite.frames(2)


## Every page on a computer's and a tablet's screen, with normal and with the
## largest text: nothing leaves the paper, everything is big enough to touch.
static func _layout(suite: Node) -> void:
	var text: float = Settings.get_value("text_scale")
	for kind: String in Pets.PEN_KINDS:
		WorldState.set_fact("pets.%s.since" % kind, 1)
		Pets.mark_met(kind)
	for kind: String in Pets.KINDS:
		Pets.set_typed_name(kind, LONG)
	for big: float in [1.0, 1.6]:
		Settings.set_value("text_scale", big)
		var wrong: Array[String] = []
		for screen: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 960)]:
			var view := SubViewport.new()
			view.size = screen
			view.gui_disable_input = false
			suite.add_child(view)
			var root := Control.new()
			root.theme = UiStyle.build_theme(UiStyle.text_scale())
			view.add_child(root)
			root.size = screen
			var card := PetCard.new()
			root.add_child(card)
			card.show_all()
			for where: Array in [["all", "cat"], ["pet", "cat"], ["pet", "lamb"], ["name", "cat"], ["letters", "lamb"], ["looks", "cat"], ["looks", "bird"], ["looks", "lamb"], ["looks", "calf"], ["looks", "foal"]]:
				if where[0] != "all":
					card.go(where[0], where[1])
				await suite.frames(3)
				wrong.append_array(_misplaced(card, "%s %s %s" % [where[0], where[1], screen]))
			card.close()
			await suite.frames(1)
			view.free()
		suite.eq(wrong, [] as Array[String], "every page fits, with fingers in mind, at text size %.1f" % big)
	Settings.set_value("text_scale", text)
	await suite.frames(2)


static func _misplaced(card: PetCard, where: String) -> Array[String]:
	var out: Array[String] = []
	var screen := card.get_viewport_rect()
	var paper := (card.content.get_parent() as Control).get_global_rect()
	if not screen.encloses(paper) or paper.size.x < 900.0:
		out.append("%s: the paper is %s" % [where, paper])
	var inside := card.content.get_global_rect().grow(1.0)
	for c: Control in _buttons(card) + [card._hint if card._hint else card._title]:
		var r := c.get_global_rect()
		if not inside.encloses(r):
			out.append("%s: '%s' leaves the paper %s" % [where, SpokenButton.words(c) if c is BaseButton else (c as Label).text, r])
		if c is Button and (r.size.x < 63.9 or r.size.y < 63.9):
			out.append("%s: '%s' is only %s" % [where, SpokenButton.words(c), r.size])
		if c is Button and c.mouse_filter != Control.MOUSE_FILTER_STOP:
			out.append("%s: '%s' lets a sliding finger scroll instead of pressing it" % [where, SpokenButton.words(c)])
	var room := card.find_child("Room", true, false) as ScrollContainer
	if room and room.get_child(0).get_combined_minimum_size().y > room.size.y + 1.0:
		out.append("%s: %d of %d has to scroll" % [where, room.get_child(0).get_combined_minimum_size().y, room.size.y])
	return out
