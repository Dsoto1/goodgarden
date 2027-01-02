extends ModalPanel
## Looking closely is a little game in its own right. It can be left
## after any touch. Only the work in the actual bed changes its growth.
const Story := preload("res://scripts/ui/storybook.gd")
const Picture := preload("res://scripts/ui/garden_picture.gd")
const Glove := preload("res://scripts/ui/gesture_guide.gd")
const PROMPTS := [
	"Tap the drops to wake the seeds.",
	"Brush away the clouds for sunshine.",
	"Lead the bee to each flower.",
]
const FINDINGS := [
	"A tiny root grows down to find water.",
	"Leaves use sunlight to make food.",
	"Bees carry pollen from flower to flower.",
]
const FROM_FLOWER := {
	"pumpkin": "A tiny pumpkin forms behind the flower.",
	"strawberry": "A white flower can grow into a red berry.",
	"bean": "A bean pod grows where a flower was.",
	"rose": "A rose can make a fruit called a hip.",
	"sunflower": "One sunflower holds many tiny flowers!",
	"lavender": "A bee sips sweet nectar from lavender.",
	"sweetpea": "Sweet pea flowers are for looking at.",
	"poppy": "Bees visit poppies to gather pollen.",
	"thrift": "Sea pinks can grow near salty waves.",
}
const TARGETS := ["Raindrop", "Cloud", "Flower"]
var field := Picture.new()
var spots: Array[Button] = []
var _title: Label
var _words: Label
var _done: Button
var _again: Button
var _stage := 0
var _visited := 0
var _line := ""
var _crop := ""


func begin(kind: String, stage: int, crop: String, stamp: String) -> void:
	name = "GardenWindow"
	_stage = stage
	open_surface()
	var sky := Story.Board.new()
	sky.texture = Story.art("meadow")
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Story.place(self, sky, 0, 0, 1, 1)
	field.kind = kind
	field.stamp = stamp
	field.stage = stage
	field.still = Settings.get_value("reduced_motion")
	add_child(field)
	_crop = crop.capitalize()
	_title = Story.caption(field, _crop, 40)
	_title.add_theme_color_override("font_color", Color("1b5846"))
	_words = Story.caption(field, "", 34)
	for i in 3:
		var b := Story.hit(tr(TARGETS[stage]))
		b.name = "Find%d" % i
		b.set_meta(&"spoken", b.tooltip_text)
		b.tooltip_text = ""
		b.pressed.connect(_touch.bind(i))
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		field.add_child(b)
		spots.append(b)
	_again = UiStyle.story_button(tr("Again"), false, "restart")
	_again.pressed.connect(_start)
	field.add_child(_again)
	_done = UiStyle.story_button(tr("All done"), true, "yes")
	_done.pressed.connect(close)
	field.add_child(_done)
	resized.connect(_layout)
	_layout()
	_start()


func _layout() -> void:
	# Use extra tablet height for the sky and the underground view.
	# The spacing of the plants and all their touch boxes changes together.
	var scale_by := minf(size.y / 720., size.x / 1040.)
	field.scale = Vector2.ONE * scale_by
	field.size = size / scale_by
	var w := field.size.x
	var h := field.size.y
	for i in 3:
		var box := Vector2(206, 194)
		spots[i].size = box
		spots[i].position = field.target(i) - box * .5
	_done.size = Vector2(260, 86).max(_done.get_combined_minimum_size())
	_done.position = Vector2(w - _done.size.x - 30, h - _done.size.y - 26)
	_again.size = Vector2(226, 84).max(_again.get_combined_minimum_size())
	_again.position = Vector2(w * .5 - _again.size.x * .5, h - _again.size.y - 26)
	_fit(_title, _title.text, 40, 53)
	_fit(_words, _line, 34, 107)
	field.queue_redraw()


func _fit(label: Label, line: String, base: int, y: float) -> void:
	var px := mini(roundi(base * UiStyle.text_scale()), 47)
	var x := field.size.x * .5
	while px > 23 and UiStyle.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 686:
		px -= 1
	label.add_theme_font_size_override("font_size", px)
	label.text = line
	label.size = Vector2(694, 64)
	label.position = Vector2(x - 347 + 32, y - 32)


func _start() -> void:
	_again.hide()
	_visited = 0
	_fit(_title, _crop, 40, 53)
	_line = tr(PROMPTS[_stage])
	_fit(_words, _line, 34, 107)
	field.reset()
	for b in spots:
		b.disabled = false
		b.show()
	AudioService.narrate(_line)
	Glove.offer(field, "garden_peek", func() -> PackedVector2Array:
		return PackedVector2Array([field.target(0)]))


func _touch(i: int) -> void:
	if spots[i].disabled or is_queued_for_deletion():
		return
	var on_keys := spots[i].has_focus()
	spots[i].disabled = true
	spots[i].hide()
	_visited += 1
	field.show_find(i, _visited)
	if _visited == 3:
		AudioService.play("complete")
		var next := ["Sprouts tomorrow!", "Buds tomorrow!", "Ready to pick tomorrow!"]
		_fit(_title, tr(next[_stage]), 40, 53)
		_line = tr(FROM_FLOWER.get(field.kind, FINDINGS[2]) if _stage == 2 else FINDINGS[_stage])
		_fit(_words, _line, 34, 107)
		AudioService.narrate(_line)
		_again.show()
		if on_keys:
			_done.grab_focus()
	else:
		AudioService.play("place")
		if on_keys:
			for b in spots:
				if not b.disabled:
					b.grab_focus()
					break


## Children can also sweep straight across the pictures. No stored
## pointer, captured drag or release to lose when Safari interrupts.
func _input(event: InputEvent) -> void:
	if _visited == 3 or is_queued_for_deletion():
		return
	if not (event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		return
	var point: Vector2 = field.get_global_transform_with_canvas().affine_inverse() * event.position
	for i in spots.size():
		if not spots[i].disabled and spots[i].get_rect().has_point(point):
			_touch(i)
			get_viewport().set_input_as_handled()
			break
