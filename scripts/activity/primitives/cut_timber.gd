extends ActivityStep
## Measuring and cutting. A board lies along a ruler. The child moves the saw to
## the length on the paper and cuts; what is left moves up to the zero, and the
## next length is measured afresh. At the end one may ask how much is left.
##
## Control of error: a cut can't be undone, so nobody is let into a wrong one.
## The saw says what would come off, and one measures again.
##
## Config:
##   length: int          of the whole board (default 60)
##   cuts: [int]          the pieces that are needed, in any order
##   tick: int            the ruler has a number at every so many (default 10)
##   snap: int            the saw rests at every so many (default 5)
##   unit: String         (default "inches")
##   names: [String]      what each piece is for
##   write: bool          then write what is left (default false)
##   show_mark: bool      the saw says where it stands (default true)
## Feedback keys: "wrong", "cut", "write", "write_wrong", "all_good"; "{n}" is a
## number, "{unit}" the unit, "{left}" what is left.
## Result: {"left": int}

const Tiles := preload("res://scripts/activity/number_tiles.gd")
const Harvest := preload("res://scripts/activity/harvest_art.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const RULER := Rect2(60, 330, 880, 58)
const TIMBER := 92.0 # how broad the board is
const BENCH := Rect2(36, 408, 928, 136)
const PAPER := Rect2(60, 12, 880, 118)

var length := 60
var left := 60
var at := 0 # where the saw stands
var needed: Array[int] = []
var done: Array[int] = [] # what has been cut, in order
var tiles: Tiles
var _all: Array[int] = []
var _saw := Control.new()
var _held := false
var _writing := false
var _was_wrong := false


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	length = int(config.get("length", 60))
	_all.assign(config.get("cuts", [20]).map(func(n: Variant) -> int: return int(n)))
	_saw.size = Vector2(120, 170)
	_saw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saw.draw.connect(_draw_saw)
	add_child(_saw)
	_start()


func _start() -> void:
	left = length
	at = 0
	needed.assign(_all)
	done.clear()
	_writing = false
	_place_saw()
	_offer()
	queue_redraw()


func _offer() -> void:
	actions_changed.emit([] if _writing or is_done else [{"label": tr("Cut here"), "primary": true, "icon": "yes", "callback": cut}])


func unit() -> String:
	return tr(str(config.get("unit", "inches")))


## Where so many inches are on the ruler.
func _x(n: float) -> float:
	return RULER.position.x + RULER.size.x * n / length


func handle() -> Vector2:
	return Vector2(_x(at), RULER.position.y - TIMBER / 2.0)


func _place_saw() -> void:
	_saw.position = Vector2(_x(at) - _saw.size.x / 2.0, 168)
	_saw.queue_redraw()


# --- The saw --------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if is_done or _writing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.y > 150 and event.position.y < RULER.end.y + 20:
			_held = true
			_move(event.position.x)
		elif _held:
			_held = false
			AudioService.narrate(str(at))
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_move(event.position.x)
		accept_event()


func _move(x: float) -> void:
	var snap := int(config.get("snap", 5))
	var to := clampi(roundi((x - RULER.position.x) / RULER.size.x * length / snap) * snap, 0, left)
	if to != at:
		at = to
		AudioService.play("foot_wood")
		_place_saw()
		queue_redraw()


## The button. The next piece comes off, if it is one that is needed.
func cut() -> void:
	if is_done or _writing:
		return
	if not at in needed:
		_was_wrong = true
		observed.emit("measure_again", {"step": config.get("id", "")})
		AudioService.play("return")
		say_fill("wrong" if at > 0 else "start", "That would be {n} {unit}. Look at the paper, and measure once more." if at > 0 else "Move the saw along the ruler to the length on the paper.", at)
		return
	needed.erase(at)
	done.append(at)
	left -= at
	AudioService.play("step")
	Sparkle.burst(self, Vector2(_x(at), RULER.position.y - TIMBER / 2.0))
	var off := at
	at = 0
	_place_saw()
	queue_redraw()
	if not needed.is_empty():
		say_fill("cut", "{n} {unit}: cut! The rest of the board has moved up to the zero. Measure the next one.", off)
		return
	_saw.hide()
	if config.get("write", false):
		_ask()
	else:
		_finish()


func _ask() -> void:
	_writing = true
	_offer()
	tiles = Tiles.new()
	var digits := str(left).length()
	tiles.lay(self, digits, Vector2(_blanks_at(), PAPER.get_center().y), BENCH)
	tiles.written.connect(_on_written)
	say_fill("write", "How much of the board is left? Write it on the paper.", left)
	queue_redraw()


func _on_written(n: int) -> void:
	if n == left:
		tiles.keep()
		_finish()
		return
	_was_wrong = true
	observed.emit("measure_again", {"step": config.get("id", "")})
	AudioService.play("return")
	tiles.wipe()
	say_fill("write_wrong", "Not quite. Look where the board ends on the ruler.", n)
	queue_redraw()


func _finish() -> void:
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	say_fill("all_good", "Every piece has its right length. Measured well!", left)
	AudioService.play("step")
	finish({"left": left})
	actions_changed.emit([])
	queue_redraw()


func say_fill(key: String, fallback: String, n: int) -> void:
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))).replace("{n}", str(n)).replace("{unit}", unit()).replace("{left}", str(left)))


func reset_step() -> void:
	if tiles:
		tiles.clear()
		tiles = null
	_saw.show()
	_start()
	prompt_changed.emit(_initial_prompt())


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	if _writing:
		prompt_changed.emit(tr("The board was %d. Take away %s.") % [length, tr(" and ").join(done.map(func(n: int) -> String: return str(n)))])
		return
	var tick := int(config.get("tick", 10))
	var goal := needed[0]
	if goal % tick == 0:
		prompt_changed.emit(tr("Move the saw to the %d on the ruler.") % goal)
	else:
		prompt_changed.emit(tr("%d lies between %d and %d on the ruler.") % [goal, goal / tick * tick, (goal / tick + 1) * tick])
	Sparkle.burst(self, Vector2(_x(goal), RULER.position.y + 10))


# --- Drawing ----------------------------------------------------------------------------------

func _sum() -> String:
	return "%d − %s =" % [length, " − ".join(done.map(func(n: int) -> String: return str(n)))]


func _blanks_at() -> float:
	var sum := UiStyle.font().get_string_size(_sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 16.0
	return PAPER.get_center().x - (sum + Tiles.width(str(left).length())) / 2.0 + sum


func _draw() -> void:
	var font := UiStyle.font()
	LiteracyArt.panel(self, PAPER, 8, Color("fbf3dc"), Color("cdb68a"), 2.0)
	if _writing:
		draw_string(font, Vector2(_blanks_at() - font.get_string_size(_sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x - 16, PAPER.get_center().y + 16), _sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, PieceArt.INK)
	else:
		_draw_orders()
	_draw_timber(Rect2(_x(0), RULER.position.y - TIMBER - 6, _x(left) - _x(0), TIMBER))
	_draw_ruler()
	if _writing:
		tiles.draw(self)
	else:
		_draw_bench()


func _draw_orders() -> void:
	var font := UiStyle.font()
	var names: Array = config.get("names", [])
	var wide := PAPER.size.x / _all.size()
	var cut_off := done.duplicate()
	for i in _all.size():
		var r := Rect2(PAPER.position.x + wide * i, PAPER.position.y, wide, PAPER.size.y)
		var ready := _all[i] in cut_off
		if ready:
			cut_off.erase(_all[i])
		var name := tr(str(names[i])) if i < names.size() else ""
		var ink := Color("2c6442") if ready else PieceArt.INK
		if not name.is_empty():
			draw_string(font, r.position + Vector2(6, 36), name, HORIZONTAL_ALIGNMENT_CENTER, wide - 12, 24, Color(ink, .85))
		draw_string(font, r.position + Vector2(6, 84 if not name.is_empty() else 74), "%d %s" % [_all[i], unit()], HORIZONTAL_ALIGNMENT_CENTER, wide - 12, 40, ink)
		if ready:
			var c := Vector2(r.get_center().x, r.end.y - 14)
			draw_polyline(PackedVector2Array([c + Vector2(-9, -3), c + Vector2(-2, 5), c + Vector2(11, -9)]), Color("3f8a55"), 4.5, true)
		if i > 0:
			draw_line(r.position + Vector2(0, 14), Vector2(r.position.x, r.end.y - 14), Color("cdb68a"), 2.0)


## Sawn wood: the grain runs along it, and the cut end is lighter.
func _draw_timber(r: Rect2) -> void:
	if r.size.x < 4.0:
		return
	draw_rect(Rect2(r.position + Vector2(4, 8), r.size), Color(0, 0, 0, .2))
	draw_rect(r, Color("d09a5c"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 9)), Color("e8bd84"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 7:
		var y := r.position.y + 18 + i * 10.5
		var pts := PackedVector2Array()
		var shift := rng.randf() * 9.0
		var x := 0.0
		while x <= r.size.x:
			pts.append(Vector2(r.position.x + x, y + sin(x * .013 + shift) * 3.0))
			x += 22.0
		if pts.size() > 1:
			draw_polyline(pts, Color("a9713a8c"), 1.6, true)
	for knot: float in [.17, .43, .78]:
		var c := Vector2(RULER.position.x + RULER.size.x * knot, r.position.y + 30 + 40 * fposmod(knot * 7.0, 1.0))
		if c.x < r.end.x - 20:
			draw_colored_polygon(BoardArt._ellipse(c, Vector2(13, 7)), Color("9b642f"))
			draw_colored_polygon(BoardArt._ellipse(c, Vector2(7, 3.6)), Color("7a4a20"))
	draw_rect(Rect2(r.end.x - 7, r.position.y, 7, r.size.y), Color("f1d3a2"))
	draw_rect(r, Color("7c4d25"), false, 2.5)


func _draw_ruler() -> void:
	var font := UiStyle.font()
	draw_rect(Rect2(RULER.position + Vector2(3, 6), RULER.size).grow_individual(14, 0, 14, 0), Color(0, 0, 0, .16))
	draw_rect(RULER.grow_individual(14, 0, 14, 0), Color("f3dc9a"))
	draw_rect(RULER.grow_individual(14, 0, 14, 0), Color("9a7432"), false, 2.0)
	var tick := int(config.get("tick", 10))
	var snap := int(config.get("snap", 5))
	for n in range(0, length + 1, snap):
		var big := n % tick == 0
		draw_line(Vector2(_x(n), RULER.position.y), Vector2(_x(n), RULER.position.y + (22 if big else 12)), PieceArt.INK, 3.0 if big else 1.8)
		if big:
			draw_string(font, Vector2(_x(n) - 30, RULER.position.y + 49), str(n), HORIZONTAL_ALIGNMENT_CENTER, 60, 25, PieceArt.INK)
	if at > 0 and not _writing:
		draw_line(Vector2(_x(at), RULER.position.y), Vector2(_x(at), RULER.end.y), Color("c8453a"), 4.0)


## The pieces that are ready lie on the bench below.
func _draw_bench() -> void:
	BoardArt.cloth(self, BENCH)
	var x := BENCH.position.x + 22.0
	for n: int in done:
		var wide := minf(RULER.size.x * n / length, 300.0)
		var r := Rect2(x, BENCH.get_center().y - 30, wide, 60)
		draw_rect(Rect2(r.position + Vector2(3, 6), r.size), Color(0, 0, 0, .18))
		draw_rect(r, Color("d8a567"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 7)), Color("edc891"))
		draw_rect(r, Color("7c4d25"), false, 2.5)
		draw_string(UiStyle.font(), Vector2(x, r.get_center().y + 11), str(n), HORIZONTAL_ALIGNMENT_CENTER, wide, 30, Color("4a2c12"))
		x += wide + 18.0


## The saw stands on its teeth right over the mark.
func _draw_saw() -> void:
	var mid := _saw.size.x / 2.0
	Harvest.turned(_saw, "saw", Vector2(mid, 66), Vector2(130, 130), PI * .25)
	_saw.draw_line(Vector2(mid, 118), Vector2(mid, 162), Color("c8453a"), 3.0, true)
	if at > 0 and config.get("show_mark", true):
		var tag := Rect2(mid + 18, 126, 58, 36)
		_saw.draw_rect(tag, Color("fff6df"))
		_saw.draw_rect(tag, Color("8a6446"), false, 2.0)
		_saw.draw_string(UiStyle.font(), tag.position + Vector2(0, 27), str(at), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 27, PieceArt.INK)
