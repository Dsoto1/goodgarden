extends Node
## Generate the mirror's choice buttons from the game models. This lets
## a new reader match a silhouette without running 21 live viewports.
## Run res://tools/gardener_choices.tscn with a display, then import the PNG.
const Profile := preload("res://scripts/child_profile.gd")
const SIZE := 144


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_CLEAR_COLOR
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("fff4e3")
	cam.environment.ambient_light_energy = 0.68
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31, -22, 0)
	sun.light_energy = 0.94
	view.add_child(sun)
	var sheet := Image.create(7 * SIZE, 4 * SIZE, false, Image.FORMAT_RGBA8)
	var i := 0
	# The Christmas hat came later, so its picture is the last one.
	for row: Array in [["gender", Profile.CHOICES.gender], ["hair_style", Profile.CHOICES.hair_style],
			["hat", Profile.CHOICES.hat.slice(0, -1)], ["outfit", Profile.CHOICES.outfit], ["hat", ["bobble"]]]:
		var key: String = row[0]
		for value: String in row[1]:
			var data := Profile.defaults()
			data.skin = ["skin_1", "skin_3", "skin_peach", "skin_2", "skin_umber", "skin_deep"][i % 6]
			data.hair = ["hair_red", "hair_black", "hair_brown", "hair_blond", "hair_dark"][i % 5]
			data.eyes = ["iris_green", "iris_brown", "iris_blue"][i % 3]
			data.outfit = "play"
			data.shirt = ["cloth_green", "cloth_gold", "cloth_blue"][i % 3]
			data.backpack = ""
			data.hair_style = ["braid", "curly", "tousled", "long"][i % 4]
			data.gender = "girl" if i % 2 == 0 else "boy"
			data[key] = value
			if key == "outfit":
				data.pants = "cloth_blue" if value in ["overalls", "dress"] else "cloth_brown"
				data.shirt = "cloth_cream" if value == "explorer" else "cloth_red"
				data.hair_style = "cropped"
			var child := CharacterModel.new().build(Profile.look(data))
			view.add_child(child)
			child.position.x = 1000
			child.rotation.y = PI - 0.12
			child.animate(0.03, 0, true)
			cam.size = 0.85 if key != "outfit" else 1.34
			cam.position = Vector3(1000, child.eye_height() + 0.025 if key != "outfit" else 0.64, 3.2)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.fix_alpha_edges()
			sheet.blit_rect(img, Rect2i(0, 0, SIZE, SIZE), Vector2i(i % 7, i / 7) * SIZE)
			child.free()
			i += 1
	var to := "res://assets/gardener_choices.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			to = arg.substr(6)
	var result := sheet.save_png(to)
	get_tree().quit(result)
