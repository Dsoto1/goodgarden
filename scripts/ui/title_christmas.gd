extends Control
## The title screen in Christmas Mode: the same valley at dusk under snow, a
## string of lights across the top, and snow falling (not with "Less motion").
## The picture is drawn here from its few kilobytes of vector text, so it adds
## next to nothing to the download.

const PICTURE := "res://content/pictures/title_christmas.svg.txt"
const COLOURS: Array[Color] = [Color("ff6a5c"), Color("ffd257"), Color("6fb2ff"), Color("7ed88f")]
const FLAKES := 90

var _wire: Control
var _glows: Array[Control] = [] # two sets of bulbs that shine by turns
var _snow: CPUParticles2D
var _time := 0.0


static func picture() -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(FileAccess.get_file_as_string(PICTURE)) != OK or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var still := bool(Settings.get_value("reduced_motion"))
	if not still:
		_snow = CPUParticles2D.new()
		_snow.amount = FLAKES
		_snow.texture = _flake()
		_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_snow.direction = Vector2(0.25, 1)
		_snow.spread = 12.0
		_snow.gravity = Vector2.ZERO
		_snow.scale_amount_min = 0.22
		_snow.scale_amount_max = 0.75
		_snow.initial_velocity_min = 38.0
		_snow.initial_velocity_max = 78.0
		add_child(_snow)
	_wire = Control.new()
	_wire.draw.connect(_draw_wire)
	for k in 2:
		var set_of := Control.new()
		set_of.draw.connect(_draw_glows.bind(set_of, k))
		_glows.append(set_of)
	for part: Control in _glows + [_wire]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	resized.connect(_fit)
	_fit()
	set_process(not still)


## Bulbs shine by turns, slowly.
func _process(delta: float) -> void:
	_time += delta
	for k in 2:
		_glows[k].modulate.a = 0.62 + 0.38 * sin(_time * 1.5 + PI * k)


func _fit() -> void:
	if _snow:
		_snow.position = Vector2(size.x * 0.44, -20)
		_snow.emission_rect_extents = Vector2(size.x * 0.6, 4)
		_snow.lifetime = (size.y + 60.0) / 55.0
		_snow.preprocess = _snow.lifetime
		_snow.restart()
	_wire.queue_redraw()
	for set_of in _glows:
		set_of.queue_redraw()


## Loops of about 260 pixels from corner to corner, a bulb every 44 or so.
func _loops() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var count := maxi(2, roundi(size.x / 260.0))
	var wide := size.x / count
	for i in count:
		var loop := PackedVector2Array()
		for k in 19:
			var t := k / 18.0
			loop.append(Vector2((i + t) * wide, 7.0 + 46.0 * 4.0 * t * (1.0 - t)))
		out.append(loop)
	return out


func _draw_wire() -> void:
	for loop in _loops():
		_wire.draw_polyline(loop, Color("2c5a49"), 3.0, true)
	for bulb: Array in _bulbs():
		var at: Vector2 = bulb[0]
		_wire.draw_circle(at + Vector2(0, 2), 4.5, Color("2c5a49"))
		_wire.draw_circle(at + Vector2(0, 10), 7.5, bulb[1])
		_wire.draw_circle(at + Vector2(-2.2, 7.5), 2.2, Color(1, 1, 1, 0.75))


func _draw_glows(on: Control, which: int) -> void:
	var k := 0
	for bulb: Array in _bulbs():
		if k % 2 == which:
			for ring: Array in [[25.0, 0.10], [18.0, 0.16], [12.0, 0.26]]:
				on.draw_circle((bulb[0] as Vector2) + Vector2(0, 10), ring[0], Color(bulb[1] as Color, ring[1]))
		k += 1


## Every bulb as [where, colour].
func _bulbs() -> Array:
	var out := []
	for loop in _loops():
		for k in [1, 4, 7, 11, 14, 17]:
			out.append([loop[k], COLOURS[out.size() % COLOURS.size()]])
	return out


static func _flake() -> Texture2D:
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 0.95))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.gradient.set_offset(0, 0.35)
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 16
	soft.height = 16
	return soft
