extends Node3D
## Two little beds flank the bench. A flower has no assigned meaning.
## The save holds only the colours currently growing in the beds.

const FACT := "chapel.flowers"
const COLOURS := ["flower_white", "flower_pink", "flower_blue", "flower_yellow"]
const SITES := [
	Vector3(-0.98, 0.56, 0.89), Vector3(1.03, 0.44, 0.99),
	Vector3(0.72, 0.52, 0.73), Vector3(-1.32, 0.38, 0.70),
	Vector3(1.41, 0.61, 0.78), Vector3(-0.70, 0.4, 0.58),
	Vector3(-1.24, 0.48, 1.19), Vector3(0.71, 0.33, 1.19),
]

@onready var world := get_parent() as World
var _flowers: Array[Node3D] = []
var _colours := []
var _visits := preload("res://scripts/world/bloom_visits.gd").new()


func _ready() -> void:
	name = "PrayerGarden"
	add_child(_visits)
	position = world.regions.chapel.position + Vector3(5.54, 0, 3.25)
	var seat := Interactable.create(self, Vector3(0, 0, 0.3), "Visit the prayer garden", _visit, 0.76, 1.4)
	seat.icon = "flower"
	var beds := Node3D.new()
	add_child(beds)
	for side: float in [-1.0, 1.0]:
		var centre := Vector3(side * 1.05, 0.01, 0.86)
		MeshKit.sphere(beds, 0.63, centre, "soil", Vector3(1, 0.18, 0.84), 14)
		for i in 13:
			var a := TAU * i / 13
			var rim := centre + Vector3(0.62 * cos(a), 0.04, 0.51 * sin(a))
			MeshKit.sphere(beds, 0.112, rim, "stone" if i % 3 else "stone_dark", Vector3(1.2, 0.9, 1))
		CraftedProps.flower_pot(beds, Vector3(1.26 * side, 0, 0.08), "flower_white", 1.18)
	StaticBatch.bake_accessories(beds)
	var saved: Variant = WorldState.get_fact(FACT)
	for i in SITES.size():
		_flowers.append(null)
		_colours.append("")
		if saved is Array and i < saved.size() and saved[i] in COLOURS:
			_bloom(i, saved[i])
	_invite_visitor()


func _visit() -> void:
	if not GameState.is_exploring():
		return
	var page := ModalPanel.new()
	page.name = "PrayerGardenPanel"
	get_tree().call_group("main", "add_overlay", page)
	var box := page.open(810, Color("fff6de"))
	var title := UiStyle.label(tr("The prayer garden"), "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var words := tr("You can thank God, ask for forgiveness, share a hope or remember someone you love. Plant a flower or sit quietly.")
	box.add_child(UiStyle.label(words))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var names := [tr("White"), tr("Pink"), tr("Blue"), tr("Gold")]
	for i in COLOURS.size():
		var flower := FlowerButton.new()
		flower.tint = Palette.color(COLOURS[i])
		flower.text = names[i]
		flower.set_meta(&"spoken", tr("Plant a %s flower") % names[i].to_lower())
		flower.custom_minimum_size = Vector2(110, 134)
		flower.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flower.pressed.connect(_sit.bind(page, COLOURS[i]))
		row.add_child(flower)
	var back := UiStyle.button(tr("Back"), false, "back")
	back.pressed.connect(page.close)
	var quiet := UiStyle.button(tr("Sit quietly"), true)
	quiet.pressed.connect(_sit.bind(page))
	page.add_buttons([back, quiet]).alignment = BoxContainer.ALIGNMENT_CENTER
	AudioService.narrate(words)


func _sit(page: ModalPanel, colour := "") -> void:
	page.close()
	world.player.stop()
	world.player.model.hide()
	Interaction.clear_focus()
	# Leave room above the bench for the cross once the sun is low.
	world.fireflies.at_bench = true
	var dusk := world.evening >= world.fireflies.DUSK
	var aim := Vector3(0, 1.24 if dusk else 0.56, 0.54)
	get_tree().call_group("main", "sit_quietly", to_global(aim),
		4.45 if dusk else 3.95, 19.0 if dusk else 24.0, 0.0, _stand, to_global(Vector3(0, 0.62, 1.35)))
	if colour.is_empty():
		return
	var i := _colours.find("")
	if i == -1:
		# Once full, tend one of the existing blooms. No progress counter.
		var options := []
		for slot in SITES.size():
			if _colours[slot] != colour:
				options.append(slot)
		i = options.pick_random() if not options.is_empty() else 0
	_bloom(i, colour)
	_invite_visitor(i)
	WorldState.set_fact(FACT, _colours.duplicate())
	SaveService.autosave()
	if not Settings.get_value("reduced_motion"):
		var flower := _flowers[i]
		flower.scale = Vector3.ONE * 0.05
		var rise := flower.create_tween()
		rise.tween_interval(0.45)
		rise.tween_property(flower, "scale", Vector3.ONE, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stand() -> void:
	world.fireflies.at_bench = false
	world.player.model.show()


## The flower unfolds as the child sits. The visitor circles down to that
## particular blossom first. No prayer, visit or thank-you is recorded.
func _invite_visitor(first := -1) -> void:
	var perches: Array[Vector3] = []
	for n in _flowers.size():
		var i := (maxi(first, 0) + n) % _flowers.size()
		if _flowers[i]:
			perches.append(_flowers[i].get_meta("nectar"))
	_visits.visit(perches, first >= 0)


func _bloom(i: int, colour: String) -> void:
	if _flowers[i]:
		_flowers[i].free()
	var root := Node3D.new()
	add_child(root)
	_flowers[i] = root
	_colours[i] = colour
	var at: Vector3 = SITES[i]
	root.position = Vector3(at.x, 0.07, at.z)
	root.rotation.y = 0.32 * sin(i * 5.0)
	MeshKit.cylinder(root, 0.014, 0.021, at.y, Vector3.UP * at.y * 0.5, "leaf")
	for side: float in [-1.0, 1.0]:
		var leaf := MeshKit.sphere(root, 0.12, Vector3(side * 0.087, at.y * (0.46 + 0.1 * side), 0), "leaf_light" if side > 0 else "leaf", Vector3(1, 0.34, 0.55))
		leaf.rotation.z = side * 0.64
	var head := Node3D.new()
	root.add_child(head)
	head.position.y = at.y
	head.rotation.x = -0.66
	for n in 7:
		var a := TAU * n / 7
		var petal := MeshKit.sphere(head, 0.107, Vector3(cos(a), sin(a), 0) * 0.11, colour, Vector3(1, 0.53, 0.38))
		petal.rotation.z = a
	MeshKit.sphere(head, 0.07, Vector3(0, 0, 0.03), "gold")
	root.set_meta("nectar", root.transform * (head.transform * Vector3(0, 0.026, 0.111)))
	StaticBatch.bake_accessories(root)


class FlowerButton extends Button:
	var tint: Color

	func _ready() -> void:
		for state in ["normal", "hover", "pressed", "focus"]:
			var style := UiStyle.card(Color("d5e9dd") if state in ["pressed", "hover"] else Color("f5ebcf"), 14)
			style.content_margin_top = 76
			style.border_color = Color("277056") if state == "focus" else Color("beac7e")
			style.set_border_width_all(4 if state == "focus" else 2)
			if state == "focus":
				style.draw_center = false
			add_theme_stylebox_override(state, style)

	func _draw() -> void:
		var c := Vector2(size.x / 2, 43)
		for n in 7:
			var a := TAU * n / 7
			draw_set_transform(c, a, Vector2(1, 0.6))
			draw_circle(Vector2(17, 0), 17, Color("947150"), true, -1, true)
			draw_circle(Vector2(17, 0), 15, tint, true, -1, true)
		draw_set_transform(Vector2.ZERO)
		draw_circle(c, 11, Color("926230"), true, -1, true)
		draw_circle(c, 9, Color("ffbd42"), true, -1, true)
