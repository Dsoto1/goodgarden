class_name HappeningHints
extends Control
## "Something's happening!" A small picture floats over something special
## going on today (the Saturday picnic, Sunday lunch, a guest or a hidden egg
## at home). When it is off screen the picture waits at the screen's edge with
## a little arrow pointing the way. Once the child has been there, its hint
## goes for the day. Only the nearest one shows, when the letter is quiet.

const GROUP := &"happenings"
const SEEN_DISTANCE := 5.0 # the child this close: seen for today
const FAR := 70.0 # farther than this, no hint
const MAX_SHOWN := 1
const EDGE := 56.0 # pixels kept clear at the screen's edge

var _hints := {} # instance id -> Hint
var _t := 0.0
var quiet := false


## Marks `it` as something happening today, shown with `icon`.
static func register(it: Interactable, icon: String) -> void:
	it.add_to_group(GROUP)
	it.set_meta(&"hint_icon", icon)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The hints showing now, as their pictures (for tests).
func shown() -> PackedStringArray:
	var out := PackedStringArray()
	for id: int in _hints:
		var h: Hint = _hints[id]
		if h.visible:
			out.append(h.icon.kind)
	return out


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	var world := get_tree().get_first_node_in_group("world")
	var player: Node3D = world.get("player") if world else null
	var wanted: Array = []
	if cam and player and GameState.is_exploring() and is_visible_in_tree():
		for n in get_tree().get_nodes_in_group(GROUP):
			var it := n as Interactable
			if it == null or not it.is_available():
				continue
			if int(it.get_meta(&"hint_seen_day", -1)) == Days.current_day:
				continue
			var d := Vector2(it.global_position.x - player.global_position.x, it.global_position.z - player.global_position.z).length()
			if d < SEEN_DISTANCE:
				it.set_meta(&"hint_seen_day", Days.current_day)
				continue
			# Still remember discoveries made while following the bird.
			if not quiet and d < FAR:
				wanted.append([d, it])
		wanted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		wanted = wanted.slice(0, MAX_SHOWN)
	var keep := {}
	for w: Array in wanted:
		var it: Interactable = w[1]
		var id := it.get_instance_id()
		keep[id] = true
		var h: Hint = _hints.get(id)
		if h == null:
			h = Hint.new(str(it.get_meta(&"hint_icon", "heart")))
			add_child(h)
			_hints[id] = h
			Celebrate.pop(h)
		_place(h, it, cam)
	for id: int in _hints.keys():
		if not keep.has(id):
			(_hints[id] as Hint).queue_free()
			_hints.erase(id)


func _place(h: Hint, it: Interactable, cam: Camera3D) -> void:
	h.visible = true
	var bob := 0.0 if Settings.get_value("reduced_motion") else sin(_t * 3.0 + float(it.get_instance_id() % 7)) * 6.0
	var above := it.global_position + Vector3(0, 2.4, 0)
	var area := Rect2(Vector2.ZERO, size).grow(-EDGE)
	var centre := size / 2.0
	var p: Vector2
	var on_screen := false
	if not cam.is_position_behind(above):
		p = cam.unproject_position(above)
		on_screen = area.has_point(p)
	else:
		# Behind the camera: point the way it lies, flipped to the front.
		var local := cam.global_transform.affine_inverse() * above
		p = centre + Vector2(local.x, -local.y).normalized() * size.length()
	if on_screen:
		h.arrow_angle = NAN
		h.position = p - h.size / 2.0 + Vector2(0, bob)
		return
	# Off screen: wait at the edge, the arrow pointing the way.
	var dir := (p - centre)
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	dir = dir.normalized()
	var half := area.size / 2.0
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var at := centre + dir * k
	h.arrow_angle = dir.angle()
	h.position = at - h.size / 2.0 + dir.orthogonal() * bob * 0.3


## One hint: a round picture in a soft gold ring, with an arrow when it
## points off screen.
class Hint:
	extends Control
	var icon: Icon.Glyph
	var arrow_angle := NAN:
		set(v):
			arrow_angle = v
			queue_redraw()

	func _init(kind: String) -> void:
		var edge := 58.0 * UiStyle.text_scale()
		custom_minimum_size = Vector2(edge, edge)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon = Icon.Glyph.new(kind, edge * 0.62)
		icon.position = Vector2(edge * 0.19, edge * 0.19)
		add_child(icon)

	func _ready() -> void:
		pivot_offset = size / 2.0

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.18))
		draw_circle(c, r, Color("fffaf0"))
		draw_arc(c, r - 2.0, 0.0, TAU, 40, Color("e0a93a"), 4.0, true)
		if not is_nan(arrow_angle):
			var d := Vector2.from_angle(arrow_angle)
			var tip := c + d * (r + 20.0)
			var side := d.orthogonal() * 14.0
			draw_colored_polygon(PackedVector2Array([tip, c + d * (r + 1.0) + side, c + d * (r + 1.0) - side]), Color("e0a93a"))
