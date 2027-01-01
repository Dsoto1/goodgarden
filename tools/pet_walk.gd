extends Control
## Screenshot the pet book with fictional animals, never loading a garden.
## Use a fresh XDG_DATA_HOME, a graphical renderer and --resolution 1280x720
## or 1280x960. PET_OUT=/tmp/pets PET_SCALE=1.6 godot res://tools/pet_walk.tscn
## Also accepts -- --out=/tmp/pets --large. PET_ONLY=empty,friends,looks
## limits which pictures are saved.

var out := OS.get_environment("PET_OUT")
var only := OS.get_environment("PET_ONLY").split(",", false)
var failed := false


func _ready() -> void:
	var scale_text := OS.get_environment("PET_SCALE")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		if arg == "--large":
			scale_text = "1.6"
	if out.is_empty() or DirAccess.make_dir_recursive_absolute(out) != OK or DisplayServer.get_name() == "headless":
		push_error("Pet walk needs a graphical display and a writable PET_OUT directory.")
		get_tree().quit(1)
		return
	Settings.persist = false
	SaveService.path = "user://pet_walk/disposable.json"
	SaveService.new_game()
	Settings.set_value("reduced_motion", true)
	Settings.set_value("read_aloud", false)
	Settings.set_value("pets_follow", true)
	Settings.set_value("guide_bird", true)
	Settings.set_value(Christmas.KEY, false)
	Settings.set_value("work_level", "older") # No extra text scaling from the youngest age band.
	Settings.set_value("text_scale", 1.0 if scale_text.is_empty() else scale_text.to_float())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.build_theme(UiStyle.text_scale())
	await get_tree().process_frame
	var card := PetCard.new()
	add_child(card)
	card.show_all()
	await _shot("empty")
	card._tiles["bunny"].pressed.emit()
	await _shot("meet", 13)
	for k: String in Pets.PEN_KINDS:
		Pets.invite(k)
	for i in Pets.KINDS.size():
		Pets.set_picture_name(Pets.KINDS[i], Pets.PICTURE_NAMES[i][0])
	Pets.set_look("cat", "coat", "grey")
	Pets.set_look("cat", "marks", "tabby")
	Pets.set_look("cat", "extra", "cloth_red")
	Pets.set_look("bunny", "extra", "flower_pink")
	Pets.set_look("bird", "coat", "robin")
	Pets.set_look("puppy", "coat", "brown")
	Pets.set_look("puppy", "marks", "socks")
	Pets.set_look("foal", "coat", "gold")
	Pets.set_walking("cat")
	card.go("all")
	await _shot("friends")
	for page: String in ["pet", "looks", "name", "letters"]:
		card.go(page, "cat")
		if page == "letters":
			for letter: String in "Dandelion":
				card.write(letter)
		await _shot(page)
	for k: String in ["puppy", "bird", "bunny", "lamb", "piglet", "calf", "foal"]:
		card.go("pet", k)
		await _shot(k)
	card.go("pet", Pets.GUIDE)
	await _shot("guide")
	card.go("looks", Pets.GUIDE)
	await _shot("guide-looks")
	get_tree().quit(1 if failed else 0)


func _shot(label: String, frames := 6) -> void:
	if not only.is_empty() and label not in only:
		return
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path := out.path_join(label + ".png")
	var image := get_viewport().get_texture().get_image()
	if image == null or image.save_png(path) != OK:
		push_error("Cannot save " + path)
		failed = true
	else:
		print("PET ", image.get_size(), " ", path)
