extends SubViewport
## What fingers have left on a flat thing: a small picture painted off the
## screen, black where nobody has been, and red where the flour is pushed
## aside or the mist is wiped away. Only what is new is painted, all in one
## go, on top of what is there, and at most thirty times a second. In between
## it costs nothing, and no picture is ever sent to the tablet.
##
## Everything is made of one round spot, soft at the edge: a finger leaves a
## row of them, a hand has a good two dozen, and a long flat one with nothing
## in it takes the others away.
##
## Places are in metres from the middle of the thing, x to the right and y up.

const PIXELS := 512 # across; one is 3 mm of a table
const RATE := 1.0 / 30.0
const CELL := 0.05 # metres: how exactly it is known where something is
const LASTS := 60 # times it can fade a little before a place is as good as new
enum {NOTHING, LINE, HAND}

const SIDES := 12
const RED := Color(1, 0, 0)

## The pads of a right hand as they lie on a table, fingers up, one long: where
## (x, y) and how large.
const PALM := [Vector3(-0.12, 0.12, 0.16), Vector3(0.07, 0.12, 0.16), Vector3(0.16, 0.00, 0.14), Vector3(0.12, -0.14, 0.15), Vector3(-0.05, -0.18, 0.16), Vector3(-0.17, -0.05, 0.16), Vector3(0.0, -0.03, 0.17)]
## And the fingers: from, to (x, y each), how thick. The first is the thumb.
const FINGERS := [
	[Vector2(-0.30, -0.03), Vector2(-0.44, 0.15), 0.082],
	[Vector2(-0.19, 0.34), Vector2(-0.23, 0.57), 0.076],
	[Vector2(-0.05, 0.38), Vector2(-0.05, 0.66), 0.079],
	[Vector2(0.09, 0.36), Vector2(0.12, 0.60), 0.076],
	[Vector2(0.21, 0.27), Vector2(0.28, 0.46), 0.068],
]

static var _spot := PackedVector2Array() # its middle, a ring, and the soft edge
static var _index := PackedInt32Array() # for as many as were ever painted at once
static var _paints := {} # a colour -> the same for every point of a spot

var extent := Vector2.ONE
## Lines and hands since it was last untouched.
var marks := 0

var _ink := Node2D.new()
var _cells := PackedByteArray()
var _since_when := PackedInt32Array()
var _faded := 0
var _grid := Vector2i.ONE
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _due := false
var _asked := false
var _wet := false # painted, and not yet on the picture
var _since := 1.0
var _thick := 0.02
var _finger := Vector2.INF # where it was last
var _tip := Vector2.INF # and how far the line has come
var _carry := 0.0 # metres since the last spot


func _init(surface := Vector2.ONE, pixels := PIXELS) -> void:
	name = "Slate"
	extent = surface
	size = Vector2i(pixels, roundi(pixels * surface.y / surface.x))
	disable_3d = true
	gui_disable_input = true
	transparent_bg = true # nothing is nothing, not grey
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_grid = Vector2i((surface / CELL).ceil())
	_cells.resize(_grid.x * _grid.y)
	_since_when.resize(_cells.size())
	_ink.draw.connect(_paint)
	add_child(_ink)
	set_process(false)
	if _spot.is_empty():
		_spot.append(Vector2.ZERO)
		for ring: float in [0.62, 1.3]:
			for k in SIDES:
				_spot.append(Vector2.from_angle(TAU * k / SIDES) * ring)


# --- Lines ----------------------------------------------------------------------

## A finger comes down.
func begin(at: Vector2, thick: float) -> void:
	marks += 1
	_thick = thick
	_finger = at
	_tip = at
	_carry = 0.0
	_put(at, 0.0, Vector2(thick, thick), Color(RED, 0.75))
	_note(at, LINE)


## And goes on to `at`, in a curve: the few places a slow tablet knows of are
## the corners of its way.
func go_on(at: Vector2) -> void:
	if _finger == Vector2.INF or at.distance_to(_finger) < 0.002:
		return
	var half := (_finger + at) * 0.5
	_bend(_tip, _finger, half)
	_tip = half
	_finger = at


## The line comes right up to the finger, which rests or is lifted.
func finish() -> void:
	if _finger != Vector2.INF and _tip != _finger:
		_bend(_tip, (_tip + _finger) * 0.5, _finger)
	_finger = Vector2.INF


func _bend(from: Vector2, over: Vector2, to: Vector2) -> void:
	var step := _thick * 0.34
	var parts := clampi(ceili((from.distance_to(over) + over.distance_to(to)) / step), 1, 300)
	var paint := Color(RED, 0.5)
	var at := from
	for k in range(1, parts + 1):
		var t := float(k) / parts
		var next := from.lerp(over, t).lerp(over.lerp(to, t), t)
		_carry += at.distance_to(next)
		at = next
		if _carry >= step * 0.99:
			_carry = 0.0
			_put(at, 0.0, Vector2(_thick, _thick), paint)
			_note(at, LINE)


## A drop of water has got as far as `at`. Nobody counts it as drawn.
func trickle(at: Vector2, thick: float) -> void:
	_put(at, 0.0, Vector2(thick, thick), Color(RED, 0.7))


# --- Hands ----------------------------------------------------------------------

## A print `long` metres long, turned by `turn` radians (to the left).
func hand(at: Vector2, turn: float, long: float, right := true) -> void:
	marks += 1
	var side := Vector2(1.0 if right else -1.0, 1.0) * long
	for pad: Vector3 in PALM:
		_put(at + (Vector2(pad.x, pad.y) * side).rotated(turn), 0.0, Vector2.ONE * pad.z * long, Color(RED, 0.62))
	for one: Array in FINGERS:
		for k in 5: # a little thicker at each joint
			var pad: Vector2 = (one[0] as Vector2).lerp(one[1], k / 4.0)
			_put(at + (pad * side).rotated(turn), 0.0, Vector2.ONE * one[2] * long * (1.0 + 0.10 * sin(k * 1.57)), Color(RED, 0.53))
	for y in 5:
		for x in 4:
			_note(at + (Vector2(-0.33 + 0.2 * x, -0.28 + 0.22 * y) * side).rotated(turn), HAND)


# --- Away with it ---------------------------------------------------------------

## Something `half` a metre each way comes by, and nothing is left under it. With
## a share below 1 there is, but fainter.
func wipe(at: Vector2, turn: float, half: Vector2, share := 1.0) -> void:
	_put(at, turn, half, Color(Color.BLACK, share))
	for i in _round_about(at, maxf(half.x, half.y)):
		var away := (_middle(i) - at).rotated(-turn).abs()
		if away.x < half.x and away.y < half.y:
			_cells[i] = NOTHING


## All of it a little fainter, by a share from 0 to 1.
func fade(share: float) -> void:
	_faded += 1
	_put(Vector2.ZERO, 0.0, extent * 20.0, Color(Color.BLACK, share))


func clear() -> void:
	_points.clear()
	_colors.clear()
	forget()
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_ask()


## Nothing is known any more of what was drawn: it has faded by itself.
func forget() -> void:
	marks = 0
	_faded = 0
	_cells.fill(NOTHING)
	_finger = Vector2.INF


# --- What is where --------------------------------------------------------------

func _middle(cell: int) -> Vector2:
	return (Vector2(cell % _grid.x, cell / _grid.x) + Vector2(0.5, 0.5)) * CELL - extent * 0.5


## The touched cells no farther than `near` to each side of `at`.
func _round_about(at: Vector2, near: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var from := Vector2i(((at - Vector2(near, near) + extent * 0.5) / CELL).floor()).clamp(Vector2i.ZERO, _grid)
	var to := Vector2i(((at + Vector2(near, near) + extent * 0.5) / CELL).ceil()).clamp(Vector2i.ZERO, _grid)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var cell := y * _grid.x + x
			if _cells[cell] != NOTHING and _faded - _since_when[cell] < LASTS:
				found.append(cell)
	return found


func _note(at: Vector2, what: int) -> void:
	var c := Vector2i(((at + extent * 0.5) / CELL).floor())
	if c.x >= 0 and c.y >= 0 and c.x < _grid.x and c.y < _grid.y:
		_cells[c.y * _grid.x + c.x] = what
		_since_when[c.y * _grid.x + c.x] = _faded


## Whether there is `what` (or anything) within `near` metres of `at`.
func has_near(at: Vector2, near: float, what := NOTHING) -> bool:
	for i in _round_about(at, near):
		if (what == NOTHING or _cells[i] == what) and _middle(i).distance_to(at) < near:
			return true
	return false


## How much of it has been touched, from 0 to 1.
func touched() -> float:
	return 1.0 - float(_cells.count(NOTHING)) / _cells.size()


# --- Painting -------------------------------------------------------------------

## One spot, `half` its width and height.
func _put(at: Vector2, turn: float, half: Vector2, paint: Color) -> void:
	var out := at.abs() - extent * 0.5
	if out.x > maxf(half.x, half.y) * 1.3 or out.y > maxf(half.x, half.y) * 1.3:
		return
	if not _paints.has(paint):
		var each := PackedColorArray([paint])
		for ring: float in [0.86, 0.0]:
			for k in SIDES:
				each.append(Color(paint, paint.a * ring))
		_paints[paint] = each
	var where := Vector2(at.x / extent.x + 0.5, 0.5 - at.y / extent.y) * Vector2(size)
	_points.append_array(Transform2D(-turn, half * size.x / extent.x, 0.0, where) * _spot)
	_colors.append_array(_paints[paint])
	_ask()


func _ask() -> void:
	_due = true
	set_process(true)


func _process(delta: float) -> void:
	_since += delta
	if _since < RATE or _wet:
		return
	if not _due:
		set_process(false)
		return
	_since = 0.0
	_due = false
	_asked = true
	_ink.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	if DisplayServer.get_name() != "headless":
		# A frame may be left out, but not a piece of a line.
		_wet = true
		RenderingServer.frame_post_draw.connect(_dry, CONNECT_ONE_SHOT)


func _dry() -> void:
	_wet = false


func _paint() -> void:
	if not _asked: # joining the scene it is drawn of its own accord
		return
	_asked = false
	if _points.is_empty():
		return
	var each := _spot.size()
	var count := _points.size() / each
	var corners := 9 * SIDES
	for spot in range(_index.size() / corners, count):
		var first := spot * each
		for k in SIDES:
			var a := first + 1 + k
			var b := first + 1 + (k + 1) % SIDES
			_index.append_array([first, a, b, a, a + SIDES, b + SIDES, a, b + SIDES, b])
	RenderingServer.canvas_item_add_triangle_array(_ink.get_canvas_item(), _index.slice(0, count * corners), _points, _colors)
	_points.clear()
	_colors.clear()
