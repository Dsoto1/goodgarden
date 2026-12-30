extends RefCounted
## A mirror edits one garden's child. Use a separate save for the real controls.

const Profile := preload("res://scripts/child_profile.gd")
const CHILD := {
	"name": "Zoé-Anne", "gender": "girl", "skin": "skin_deep", "eyes": "iris_green",
	"hair": "hair_dirty_blond", "hair_style": "braid", "glasses": true, "freckles": true,
	"outfit": "dress", "shirt": "cloth_purple", "pants": "cloth_blue", "shoes": "cloth_red",
	"hat": "bow", "backpack": "",
}


static func run(suite: Node, main: Main) -> void:
	var path := SaveService.path
	var before := SaveService.snapshot()
	before.player = SaveService.loaded_player
	var still: bool = Settings.get_value("reduced_motion")
	var scale: float = Settings.get_value("text_scale")
	SaveService.path = path + ".mirror"
	SaveService.delete_save()
	Settings.set_value("reduced_motion", true)
	Settings.set_value("text_scale", UiStyle.MAX_TEXT)
	_profile(suite)
	main.world.player.refresh_look()
	await suite.frames()
	await _mirror(suite, main)
	suite.check(Settings.get_value("reduced_motion") and Settings.get_value("text_scale") == UiStyle.MAX_TEXT, "the child's choices leave device settings alone")
	SaveService.restore(before)
	main.world.player.refresh_look()
	Settings.set_value("text_scale", scale)
	Settings.set_value("reduced_motion", still)
	SaveService.delete_save()
	SaveService.path = path
	await suite.frames()


static func _clear_child() -> void:
	for key: String in Profile.defaults():
		WorldState.clear_fact("player." + key)


static func _profile(suite: Node) -> void:
	_clear_child()
	suite.eq(Profile.read(), Profile.defaults(), "an untouched garden uses the original explorer")
	suite.eq(Profile.nickname(), "", "a nickname is optional")
	suite.eq(Profile.clean(" —D’Ána-Róse!?\n12 "), "D’Ána-Róse", "letters and internal punctuation survive, controls and digits do not")
	suite.eq(Profile.clean("abcdefghijklmnop"), "abcdefghijklmn", "names fit the fourteen-letter field")
	suite.eq(Profile.clean("![]<>-'"), "", "punctuation alone gives no nickname")
	var original := World.look_for("player").duplicate(true)
	for hair: String in ["hair_blond", "hair_dirty_blond", "hair_red", "hair_brown", "hair_dark", "hair_black"]:
		suite.eq(Profile.look({"hair": hair}).hair, hair, "the model keeps " + hair)
	var bad := {"name": 42, "hair": "missing", "eyes": [], "hat": true, "freckles": "false", "glasses": 1}
	for key: String in bad:
		WorldState.set_fact("player." + key, bad[key])
	suite.eq(Profile.read(), Profile.defaults(), "unknown colours and mistyped facts use safe choices")
	suite.eq(Profile.nickname(), "", "a damaged name never appears in a greeting")
	Profile.apply(CHILD)
	suite.eq(Profile.read(), CHILD, "saving a new outfit repairs malformed facts")
	var look := Player.current_look()
	suite.check(look.get("skirt") == CHILD.pants and look.get("hat") == "bow" and not look.has("vest") and not look.has("backpack"), "the dress, bow and empty shoulders reach the walking child")
	suite.eq(World.look_for("player"), original, "dressing one child leaves the original explorer unchanged")
	Profile.apply({"name": "  [] "})
	suite.check(not WorldState.has_fact("player.name"), "clearing a name removes it from saves")
	# Before the mirror the clothes peg stored just these two choices.
	_clear_child()
	WorldState.set_fact("player.shirt", "cloth_green")
	WorldState.set_fact("player.hat", "straw")
	var old := Profile.defaults()
	old.shirt = "cloth_green"
	old.hat = "straw"
	suite.eq(Profile.read(), old, "an older garden keeps the peg's clothes")
	suite.check(not SaveService.has_save(), "reading and applying choices alone never saves the garden")


static func _mirror(suite: Node, main: Main) -> void:
	var old := Profile.read()
	var player := main.world.player
	var label: Label3D = main.world.regions.home._nickname
	var model_id := player.model.get_instance_id()
	main.open_mirror()
	await suite.frames()
	var editor := main.creator
	suite.check(is_instance_valid(editor) and not GameState.is_exploring(), "the mirror takes focus from walking")
	if not is_instance_valid(editor):
		return
	suite.eq(editor.draft, old, "the first preview wears the old hat and shirt")
	suite.check(not editor.has_node("StartingLevel") and not editor.find_child("LearningLevel", true, false), "the bedroom mirror has no access to learning settings")
	var keep := editor.find_child("Keep", true, false) as Button
	suite.check(keep and editor.get_viewport_rect().encloses(keep.get_global_rect()), "Keep stays on screen at the largest text size")
	var front := editor.preview.model.basis.z
	editor.preview.turn()
	await suite.frames()
	suite.check(is_zero_approx(front.dot(editor.preview.model.basis.z)), "Less motion turns the preview a quarter turn immediately")
	editor._next.pressed.emit()
	editor._options.hair_style.long.pressed.emit()
	editor._tabs[3].pressed.emit()
	editor._options.outfit.overalls.pressed.emit()
	await suite.frames()
	suite.check(editor.draft.hair_style == "long" and editor.draft.outfit == "overalls", "the child can try long hair and overalls together")
	suite.check(Profile.read() == old and player.model.get_instance_id() == model_id, "trying clothes leaves the walking child alone")
	editor.close()
	await suite.frames()
	suite.check(GameState.is_exploring() and not is_instance_valid(main.creator), "closing the mirror gives walking back")
	suite.check(Profile.read() == old and not SaveService.has_save(), "cancel discards the draft without saving")
	var mirror := main.get_tree().get_first_node_in_group("bedroom_mirror") as Interactable
	suite.check(mirror and mirror.is_available(), "the bedroom mirror is ready to use")
	if not mirror:
		return
	mirror.trigger()
	await suite.frames()
	editor = main.creator
	suite.check(is_instance_valid(editor) and editor.draft == old, "reopening from the bedroom starts from the kept look")
	if not is_instance_valid(editor):
		return
	editor._select("gender", "girl")
	suite.check(editor.draft.hair_style == old.hair_style and editor.draft.outfit == old.outfit and editor.draft.pants == old.pants, "changing gender in the mirror keeps previously saved styles")
	for key: String in CHILD:
		if key != "name":
			editor._select(key, CHILD[key])
	editor._name_input.text = CHILD.name
	editor._name_input.text_changed.emit(CHILD.name)
	await suite.frames()
	suite.check(not label.get_parent().visible, "typing a name leaves the letterbox untouched")
	var ink := editor.preview.model._face_ink
	suite.check(ink and ink.get_shader_parameter("freckles") and ink.get_shader_parameter("glasses"), "the mirror shows freckles and glasses before saving")
	editor._accept()
	await suite.frames()
	suite.check(GameState.is_exploring() and player.model.get_instance_id() != model_id, "keeping the new look refreshes the walking child")
	suite.eq(Profile.read(), CHILD, "the mirror keeps every choice")
	suite.eq(Profile.nickname(), CHILD.name, "the child's name is ready for greetings")
	suite.check(label.get_parent().visible and label.text == CHILD.name, "keeping a name puts it on the letterbox")
	suite.check(player.model._face_ink.get_shader_parameter("freckles") and player.model._face_ink.get_shader_parameter("glasses"), "the walking child has the same face as the preview")
	_clear_child()
	suite.check(SaveService.load_game(), "keeping a look saves immediately")
	suite.eq(Profile.read(), CHILD, "the outfit and nickname survive a reload")
	suite.eq(Player.current_look(), Profile.look(CHILD), "the saved look matches the mirror")
