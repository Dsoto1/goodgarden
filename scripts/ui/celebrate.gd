class_name Celebrate
extends RefCounted
## Little moments of delight: a puff of paper confetti and a bright chime
## when a job is ticked off, and a bigger shower when the whole day's work
## is done. With "Less motion" on there is only the chime.

const COLOURS := [Color("e8b33c"), Color("d9564a"), Color("6f9a52"), Color("4f8fd0"), Color("a46ac8"), Color("f3e3c0")]


## Confetti from screen point `at` over `parent` (a full-screen control).
## `big` showers the whole top of the screen instead.
static func burst(parent: Control, at: Vector2, big := false) -> void:
	chime(parent.get_tree(), big)
	if Settings.get_value("reduced_motion"):
		return
	for colour: Color in COLOURS:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = 10 if big else 4
		p.lifetime = 3.2 if big else 1.0
		p.z_index = 100 # over the notes and tiles
		p.position = at if not big else Vector2(parent.size.x / 2.0, -10.0)
		if big:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(parent.size.x / 2.0, 4.0)
			p.direction = Vector2(0, 1)
			p.spread = 25.0
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 110.0
		else:
			p.direction = Vector2(0, -1)
			p.spread = 180.0
			p.initial_velocity_min = 90.0
			p.initial_velocity_max = 200.0
		p.gravity = Vector2(0, 90 if big else 260)
		p.damping_min = 0.0
		p.damping_max = 30.0 if big else 0.0
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		p.scale_amount_min = 5.0
		p.scale_amount_max = 8.0
		p.color = colour
		p.texture = _square()
		parent.add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


## A happy little rising chime (a longer one for the day's end).
static func chime(tree: SceneTree, big := false) -> void:
	var notes := [72, 76, 79, 84] if big else [76, 81]
	for k in notes.size():
		var midi: int = notes[k]
		tree.create_timer(k * 0.09).timeout.connect(func() -> void: ToyPiano.play_note(tree, midi, "bells"))


## A small piece of paper for the confetti (scaled up by the particles).
static func _square() -> Texture2D:
	var img := Image.create(2, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


## Gives `control` a quick happy pop (grows a little and settles). Something
## large needs less: `grow` 1.1 is plenty for a sign.
static func pop(control: Control, grow := 1.35) -> void:
	if Settings.get_value("reduced_motion") or not control.is_inside_tree():
		return
	control.pivot_offset = control.size / 2.0
	var tw := control.create_tween()
	tw.tween_property(control, "scale", Vector2.ONE * grow, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(control, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
