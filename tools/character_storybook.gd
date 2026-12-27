extends Node3D
## Compare identical casts under the looking glass lights. Run with a display:
## godot --resolution 1366x768 res://tools/character_storybook.tscn -- --out=/abs/dir
## Append --waves for 60 frames of the mirror greeting at 20 fps.
const Profile := preload("res://scripts/child_profile.gd")
var camera := Camera3D.new()
var out := "user://storybook_cast"
var failed := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Could not create " + out)
		get_tree().quit(1)
		return
	Settings.persist = false
	Settings.set_value("christmas_mode", false)
	seed(7381)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("f6e8cb")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ffefe0")
	camera.environment.ambient_light_energy = 0.68
	add_child(camera)
	_light(Vector3(-29, -24, 0), Color("fff4e4"), 0.94)
	_light(Vector3(-22, 147, 0), Color("ffe9be"), 0.54)
	var village: Dictionary = Content.get_world("characters").characters
	var girl := Profile.look(Profile.defaults().merged({
		"gender": "girl", "hair_style": "braid", "hair": "hair_red", "eyes": "iris_green",
		"skin": "skin_peach", "freckles": true, "outfit": "dress", "pants": "cloth_blue",
	}, true))
	var boy := Profile.look(Profile.defaults().merged({
		"hair_style": "curly", "hair": "hair_black", "skin": "skin_deep", "shirt": "cloth_gold",
		"outfit": "overalls", "pants": "cloth_blue",
	}, true))
	var glasses := Profile.look(Profile.defaults().merged({
		"gender": "girl", "hair_style": "bob", "hair": "hair_dirty_blond", "eyes": "iris_blue",
		"glasses": true, "shirt": "cloth_green", "outfit": "play",
	}, true))
	if "--waves" in OS.get_cmdline_user_args():
		await _mirror([girl, boy, glasses])
		get_tree().quit(1 if failed else 0)
		return
	var friends := [village.miriam.look, village.tobias.look, village.ruth.look]
	await _row("children", [girl, boy, glasses], [22, 0, -32], ["smile", "delighted", "smile"], 0.86)
	await _row("neighbours", friends, [12, -12, -25], ["smile", "smile", "smile"], 1.03)
	await _row("expressions", [girl, girl, girl], [0, 0, 0], ["concern", "wonder", "joy"], 0.84)
	await _row("profiles", [Profile.look(Profile.defaults()), boy, glasses], [0, 45, 90], ["smile", "joy", "smile"], 0.9)
	await _row("walk", [girl, friends[0], boy, friends[1], glasses], [33, 70, 12, 37, 90],
		["joy", "smile", "wonder", "smile", "smile"], 2.26, true)
	get_tree().quit(1 if failed else 0)


func _light(angles: Vector3, tone: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tone
	lamp.light_energy = energy
	add_child(lamp)


func _row(label: String, looks: Array, angles: Array, moods: Array, height: float, walk := false) -> void:
	camera.size = height
	camera.position = Vector3(1000, 1.02 if walk else 1.0, 3.2)
	var group := Node3D.new()
	add_child(group)
	var screen := get_viewport().get_visible_rect().size
	var step := height * screen.x / screen.y / looks.size()
	for i in looks.size():
		var m := CharacterModel.new().build(looks[i])
		group.add_child(m)
		m.position.x = camera.position.x + (i - (looks.size() - 1) * 0.5) * step
		if not walk:
			m.position.y = camera.position.y - m.eye_height() + 0.075
		m.rotation_degrees.y = 180.0 + float(angles[i])
		m.set_expression(moods[i])
		m.animate(0.2, 0.0, true)
		if walk:
			for frame in 9:
				m.animate(1.0 / 60.0, 2.6)
	for frame in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var view := get_viewport()
	print(label, " · visible primitives ", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" · draws ", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var path := out.path_join(label + ".png")
	if view.get_texture().get_image().save_png(path) != OK:
		push_error("Could not save " + path)
		failed = true
	group.free()


## Three copies of the actual mirror widget. The production UI uses just one.
func _mirror(looks: Array) -> void:
	Settings.set_value("reduced_motion", false)
	var screen := get_viewport().get_visible_rect().size
	var mirrors := []
	for i in looks.size():
		var mirror := preload("res://scripts/ui/gardener_portrait.gd").new()
		add_child(mirror)
		mirror.size = Vector2(screen.x / looks.size(), screen.y)
		mirror.position.x = i * mirror.size.x
		mirror.show_child(looks[i])
		mirror.set_process(false)
		mirror.close_up = true
		mirror._process(0.2)
		mirrors.append(mirror)
	for i in 3:
		await RenderingServer.frame_post_draw
	for frame in 60:
		for i in mirrors.size():
			var mirror = mirrors[i]
			if frame == 3 + i * 11:
				mirror.show_child(looks[i], true)
			mirror._process(0.05)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png(out.path_join("wave%02d.png" % frame)) != OK:
			failed = true
