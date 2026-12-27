extends ColorRect
## Optional stills on the existing story clock. No new timer, input or save.
const Story := preload("res://scripts/world/resurrection/easter_story.gd")
const Bar := preload("res://scripts/world/resurrection/easter_bar.gd")
const Scenes := preload("res://scripts/world/resurrection/easter_scenes.gd")
const PLATES := {
	"friday_burial": ["evening", 23.5, 30.0],
	"sunday_predawn": ["dawn", 14.0, 23.0],
	"sunday_news": ["news", 10.5, 19.0],
	"sunday_meeting": ["meeting", 29.0, 60.0], # until they have risen,
}

var picture := TextureRect.new()
var story: Story
var bar: Bar
var cue: Array = []


func build(source: Story, controls: Bar) -> void:
	story = source
	bar = controls
	color = Color("302136")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	resized.connect(_fit)
	bar.resized.connect(_fit)
	bar.visibility_changed.connect(_refresh)
	story.scene_changed.connect(_select)
	story.stopped.connect(_clear)
	story.tree_exiting.connect(queue_free)
	_clear()


func _fit() -> void:
	var top := bar.position.y + bar.size.y + 12.0
	var space := Vector2(size.x - 32, size.y - top - 16)
	if picture.texture == null or space.x <= 0 or space.y <= 0:
		return
	var image := picture.texture.get_size()
	picture.size = (image * minf(space.x / image.x, space.y / image.y)).floor()
	picture.position = (Vector2(16, top) + (space - picture.size) / 2).round()
	queue_redraw()


func _draw() -> void:
	if picture.texture:
		draw_rect(picture.get_rect().grow(5), Color("ce9955"), false, 2)


func _clear() -> void:
	set_process(false)
	hide()
	picture.texture = null
	cue = []


func _select(id: String) -> void:
	_clear()
	if not PLATES.has(id) or story.scene.kind != Scenes.WATCH:
		return
	cue = PLATES[id].duplicate()
	if id == "sunday_meeting" and not story.stay_with_women:
		cue[2] = 46.0 # as first timed (--first-ending)
	picture.texture = load("res://tools/easter_painted/%s.webp" % cue[0])
	_fit()
	set_process(true)


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	if cue.is_empty():
		return
	if story.time >= cue[2]:
		_clear()
		return
	visible = bar.visible and story.time >= cue[1] and picture.texture != null
	if visible:
		var edge := minf(story.time - float(cue[1]), float(cue[2]) - story.time)
		modulate.a = 1.0 if Settings.get_value("reduced_motion") else smoothstep(0, 0.45, edge)
