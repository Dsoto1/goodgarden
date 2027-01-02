extends ActivityStep
## Count/group primitive: put exactly N pieces into each of several places
## (seeds into holes, apples into baskets, coins into purses).
##
## Control of error: each place shows N little dimples. A piece dropped into a
## full place rolls back to the supply, and spare pieces are left over at the
## end, so the child can see when something went astray.
##
## Config:
##   per_slot: int           pieces each place needs (default 3)
##   counts: [int]           or a different number for each place, shown as a
##                           numeral on it (reading numbers in a real job)
##   slots: int              number of places, or
##   slots_from: step id     reuse "count"/"positions" from an earlier step
##   piece: kind             piece kind (default "bean_seed")
##   container: how the places look: "hole" (in soil, the default), "plant"
##              (a bean plant growing from its hole), "basket" or "trough"
##   supply_label: text      name beside the supply (default "seed bowl")
##   spare: int              extra pieces in the supply (default 2)
##   show_dimples: bool      default true; false for children ready for less support
##   ask: "count" | "sum" | "times"    afterwards the child writes how many there
##                           are altogether; the paper says 6 + 6 + 6 or 3 × 6
## Feedback keys: "full" and "all_good"; "{n}" in them becomes the place's
## count. Number words fit both levels: "{each}" (pieces in each place),
## "{places}", "{total}" and "{skip}" (counting on by each place: "five, ten,
## fifteen"); "{Each}" and the rest start a sentence. "write" asks for the sum.
## Result: {"slots": int, "per_slot": int, "pieces": int} (+ "counts" when given)

const Garden := preload("res://scripts/activity/garden_table.gd")
const Flock := preload("res://scripts/activity/flock_table.gd")

var holes: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var _per_slot := 3
var _counts: Array[int] = [] # pieces each place needs, by place
var _row_y := 300.0
var _from := 80.0
var _to := 940.0
var _bowl := Vector2(500, 470)
var _hint_slot: DropSlot
var _rejected := {}
var _watering := false
var _pots := false
var _wheat := false
var _tray := false
var _flock: Flock


func _build() -> void:
	_per_slot = int(config.get("per_slot", 3))
	_watering = config.get("piece") == "water_drop"
	_pots = context.get("activity_id") == "abbey_sow_pots"
	_wheat = _container() == "plant" and config.get("piece") == "sheaf"
	_tray = _wheat or _pots or context.get("activity_id", "") in ["garden_bean_row", "spring_bean_row", "grove_acorns"]
	var positions: Array = []
	if config.has("slots_from"):
		var prior: Dictionary = context.get(str(config["slots_from"]), {})
		positions = prior.get("positions", [])
	if positions.is_empty():
		var n := int(config.get("slots", config.get("counts", []).size() if config.has("counts") else 4))
		for i in n:
			positions.append((i + 1.0) / (n + 1.0))
	for i in positions.size():
		var given: Array = config.get("counts", [])
		_counts.append(int(given[i]) if i < given.size() else _per_slot)
	var total := _needed() + int(config.get("spare", 2))
	var kind := str(config.get("piece", "bean_seed"))
	if context.get("activity_id", "") in Flock.LESSONS:
		_flock = Flock.new(kind, positions.size(), _per_slot, total)
	for i in positions.size():
		var f: float = positions[i]
		var hole := DropSlot.create("hole", Vector2(70, 70) if not _baskets() else Vector2(130, 100))
		hole.capacity = _counts[i]
		hole.show_outline = false
		hole.set_center(Vector2(lerpf(_from, _to, float(f)), _row_y))
		if _flock:
			_flock.prepare(hole, i)
		elif _watering:
			hole.label_area = Rect2(hole.center() + Vector2(-81, -235), Vector2(162, 293))
		elif _wheat:
			hole.label_area = Rect2(hole.center() + Vector2(-68, -58), Vector2(136, 102))
		elif _pots:
			hole.label_area = Rect2(hole.center() + Vector2(-57, -45), Vector2(114, 110))
		add_child(hole)
		holes.append(hole)
	for i in total:
		# Rolls and hay bundles are a little bigger than seeds and drops.
		var p := DragPiece.create(kind, Vector2(40, 30) if _baskets() else Vector2(30, 22), {"plain": _counts.max() > 5})
		if _flock:
			_flock.supply(p, i, total)
		elif _watering:
			p.reshape(Vector2(46, 55))
			p.data["plain"] = true
			p.home = Garden.tray_home(i, total, 565., 75.) - p.size * .5
		elif _tray:
			p.reshape(Vector2(48, 57) if _wheat else Vector2(42, 41))
			p.data["plain"] = true
			if _wheat:
				p.data["painting"] = "tied_sheaf"
			p.home = Garden.tray_home(i, total, 576., 62. if _wheat else 52.) - p.size * .5
		else:
			p.home = _bowl + _bowl_offset(i, total) - p.size * .5
		p.position = p.home
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		add_child(p)
		pieces.append(p)
	queue_redraw()


## Baskets and troughs are wide and lined up on a shelf or the ground;
## holes and plants sit in a row of soil.
func _baskets() -> bool:
	return config.get("container", "hole") in ["basket", "trough"]


func _container() -> String:
	return str(config.get("container", "hole"))


func _needed() -> int:
	var n := 0
	for c in _counts:
		n += c
	return n


func _count_of(h: DropSlot) -> int:
	return _counts[holes.find(h)]


func _bowl_offset(i: int, total: int) -> Vector2:
	# Spread beans in a golden-angle spiral across the whole dish.
	if config.get("piece", "bean_seed") == "bean_seed":
		var angle := i * 2.4
		return Vector2.from_angle(angle) * 49.0 * sqrt(float(i) / maxf(total - 1, 1))
	var ring := i % 7
	var layer := i / 7
	return Vector2(cos(ring * TAU / 7.0 + layer) * (22 + layer * 18), sin(ring * TAU / 7.0 + layer) * (10 + layer * 6))


func reset_step() -> void:
	clear_pick()
	_hint_slot = null
	clear_sum()
	for h in holes:
		h.contents.clear()
		h.queue_redraw()
	for p in pieces:
		p.placed_in = null
		p.draggable = true
		if _flock:
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			_flock.unplace(p)
		elif _watering:
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.reshape(Vector2(46, 55))
		elif _tray:
			p.reshape(Vector2(48, 57) if _wheat else Vector2(42, 41))
		p.show()
		tween_to(p, p.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))
	queue_redraw()


func show_hint() -> void:
	if hint_sum():
		return
	super.show_hint()
	for h in holes:
		if h.contents.size() < _count_of(h):
			_hint_slot = h
			break
	queue_redraw()


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		var previous := p.placed_in as DropSlot
		previous.take(p)
		_layout_hole_contents(previous)
		if _flock:
			_flock.unplace(p)
	if _tray:
		p.reshape(Vector2(48, 57) if _wheat else Vector2(42, 41))
	queue_redraw()


func _on_dropped(p: DragPiece) -> void:
	var target: DropSlot = null
	for h in holes:
		if h.near(p.center(), snap_tolerance * 0.6):
			# Neighbouring pens can share a finger's reach on a small tablet.
			if not target or p.center().distance_squared_to(h.center()) < p.center().distance_squared_to(target.center()):
				target = h
			if not _flock:
				break
	if target == null:
		tween_to(p, p.home)
		return
	if target.is_full():
		# The dimples are all used: the seed rolls back to the bowl.
		_rejected[p] = true
		observed.emit("overfilled", {"step": config.get("id", "")})
		say_count("full", "That hole already has its seeds. Each hole gets {n}.", _count_of(target))
		reject(p, p.home)
		return
	if _rejected.has(p):
		_rejected.erase(p)
		observed.emit("self_correction", {"step": config.get("id", "")})
	target.put(p)
	if _flock:
		_flock.put(target, reduced_motion)
	elif _watering:
		# A drink stays with its plant. A tap on this very drop can
		# still give the next drink to a thirsty plant.
		p.draggable = false
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.reshape(Vector2(29, 32))
		if target.is_full() and not reduced_motion:
			Sparkle.burst(self, target.center() + Vector2(0, -172))
	elif _tray:
		p.reshape(Vector2(37, 41) if _wheat else Vector2(30, 24))
	AudioService.play("place")
	# Count along out loud: "one", "two", "three"...
	AudioService.narrate(count_word(target.contents.size()))
	_hint_slot = null
	_layout_hole_contents(target, target.contents.size() - 1)
	queue_redraw()
	_check()


## Never restart the tweens for the whole flock when one lamb settles.
func _layout_hole_contents(h: DropSlot, start := 0) -> void:
	for i in range(start, h.contents.size()):
		var at := _dimple(i, _count_of(h))
		if _flock:
			_flock.settle(h.contents[i], i, h.capacity, at)
		tween_to(h.contents[i], h.center() + at - h.contents[i].size / 2.0, 0.15)


## Where the i-th of n pieces sits in a place: round a small circle, or in
## two rows across a basket.
func _dimple(i: int, n: int) -> Vector2:
	if _flock:
		return _flock.dimple(i, n)
	if _watering:
		return Vector2((i - (n - 1) * .5) * 34., 1.)
	if _wheat:
		if n == 3:
			return Vector2((i - 1) * 38, -7.)
		return Vector2(26 * (1 if i % 2 else -1), -29 if i < 2 else 13)
	if _pots:
		return Vector2((i - (n - 1) * .5) * 27., 1.)
	if _baskets():
		var per_row := ceili(n / 2.0)
		var row := i / per_row
		var in_row := mini(per_row, n - row * per_row)
		var gap := minf(38.0, 110.0 / maxf(per_row - 1, 1))
		return Vector2((i % per_row - (in_row - 1) / 2.0) * gap, -10.0 + row * 32.0)
	if n == 1:
		return Vector2.ZERO
	var a := -PI / 2.0 + TAU * i / n
	return Vector2(cos(a), sin(a)) * 17.0


func count_word(n: int) -> String:
	return number_word(n)


func say_count(key: String, fallback: String, n: int) -> void:
	var text := tr(str(config.get("feedback", {}).get(key, fallback))).replace("{n}", str(n))
	prompt_changed.emit(put_number_words(text, number_values()))


## The step's numbers for "{each}", "{places}", "{total}" and "{skip}".
func number_values() -> Dictionary:
	var steps := PackedStringArray()
	for i in holes.size():
		steps.append(number_word(_per_slot * (i + 1)))
	return {"each": _per_slot, "places": holes.size(), "total": _needed(), "skip": ", ".join(steps)}


func _check() -> void:
	for h in holes:
		if h.contents.size() != _count_of(h):
			return
	for p in pieces:
		p.draggable = false
	if config.has("ask") and sum == null:
		_ask()
	else:
		_finish()


## How many is that? The box of numbers lies where the pieces came from.
func _ask() -> void:
	for p in pieces:
		if p.placed_in == null:
			p.hide()
	var numbers := PackedStringArray(_counts.map(func(n: int) -> String: return str(n)))
	var so_far := 0
	var on := PackedStringArray()
	for n in _counts:
		so_far += n
		on.append(str(so_far))
	on.resize(maxi(1, on.size() - 1)) # the last one is for the child
	var parts: Array = [tr("Altogether:"), _needed()]
	match str(config.ask):
		"sum": parts = [" + ".join(numbers) + " =", _needed()]
		"times": parts = ["%d × %d =" % [_counts.size(), _per_slot], _needed()]
	# Leave all the faces and the child's groups visible above the sum.
	var tall := _container() == "plant" or _flock != null
	ask_sum(parts, Rect2(170, 352, 660, 84) if tall else Rect2(170, 8, 660, 92), Rect2(36, 444, 928, 112) if tall else Rect2(36, 410, 928, 134), "How many are there altogether? Write it on the paper.", \
		tr("Count on, one after the other: %s…") % ", ".join(on), _finish)


func _finish() -> void:
	say_count("all_good", "Every hole has {n} seeds.", _per_slot)
	AudioService.play("step")
	var result := {"slots": holes.size(), "per_slot": _per_slot, "pieces": _needed()}
	if config.has("counts"):
		result["counts"] = _counts.duplicate()
	finish(result)


## Soil heaped over each sown hole, like a blanket (0 none, 1 covered).
var _cover := 0.0


func tuck_in() -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_cover = v
		for h in holes:
			for p: DragPiece in h.contents:
				p.modulate.a = 1.0 - v
		queue_redraw(), 0.0, 1.0, 0.2 if reduced_motion else 1.2)


func _draw() -> void:
	if _flock:
		_flock.homes(self, holes, config.get("show_dimples", true), _hint_slot)
		if sum:
			draw_sum()
		else:
			_flock.tray(self, tr(str(config["supply_label"])))
		return
	var font := UiStyle.font()
	if _baskets():
		# A plain shelf with a woven basket for each household, its number on a tag.
		if _container() == "basket":
			BoardArt._fill(self, BoardArt._round_rect(Rect2(_from - 20, _row_y + 30, _to - _from + 40, 26), 6), Color("8a5a3a"))
		for h in holes:
			var c := h.center()
			if _container() == "trough":
				BoardArt.trough(self, c)
			else:
				_basket(c)
			if config.get("show_dimples", true):
				for i in _count_of(h):
					var filled := i < h.contents.size()
					if not filled:
						var dip := c + _dimple(i, _count_of(h))
						draw_circle(dip, 12, Color("50301d"))
						draw_circle(dip, 9, Color("fff4d6"))
			if config.has("counts"):
				draw_circle(c + Vector2(0, 62), 20, Color("f3e6d2"))
				draw_arc(c + Vector2(0, 62), 20, 0, TAU, 24, Color("8a5a3a"), 2.0)
				draw_string(font, c + Vector2(-20, 72), str(_count_of(h)), HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Color("3b3430"))
			if h == _hint_slot:
				draw_arc(c, 74, 0, TAU, 32, Color(1, 0.95, 0.7), 4.0)
	else:
		if not (_watering or _pots or _wheat):
			BoardArt.soil_row(self, Rect2(_from, _row_y - 40, _to - _from, 80))
		for h in holes:
			var c := h.center()
			if _watering:
				Garden.water_plant(self, c, h.contents.size(), _count_of(h))
			elif _pots:
				Garden.sowing_pot(self, c)
			elif _wheat:
				Garden.wheat(self, c)
			else:
				_hollow(c)
			if config.get("show_dimples", true) and _cover < 0.3:
				for i in _count_of(h):
					var filled := i < h.contents.size()
					var point := c + _dimple(i, _count_of(h))
					if _watering:
						if not filled:
							draw_circle(point, 11, Color("fff5d6"), true, -1., true)
							draw_circle(point, 14, Color("f8d98a"), false, 1.5, true)
					else:
						draw_arc(point, 9, 0, TAU, 14, Color("f3e6d2", 0.25 if filled else 0.7), 2.0)
			if h == _hint_slot:
				draw_arc(c, 42, 0, TAU, 32, Color(1, 0.95, 0.7), 4.0)
			if _cover > 0.0:
				_mound(c, _cover)
	draw_sum()
	if sum:
		return
	# The supply: a bowl of seeds, or a cloth-lined bread tray.
	if _tray:
		Garden.nursery_tray(self, tr(str(config.get("supply_label", "seeds"))), pieces.size(), _wheat)
		return
	if config.get("piece", "bean_seed") == "bean_seed" and not config.has("supply_color"):
		_seed_bowl()
	elif _watering:
		Garden.watering_can(self, tr(str(config.get("supply_label", "watering can"))), pieces.size())
		return
	else:
		BoardArt.bowl(self, _bowl, 74, Color(str(config.get("supply_color", "f3e6d2" if _baskets() else "a8774f"))))
	# The bowl reaches the lower edge of the board. Place the name beside it
	# so it stays visible, including against a light wooden table.
	var label := tr(str(config.get("supply_label", "seed bowl")))
	if not label.is_empty():
		var tag := Rect2(_bowl + Vector2(138 if _container() == "plant" else 104, -25), Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 36, 50))
		BoardArt._fill(self, BoardArt._round_rect(tag, 8), UiStyle.PAPER)
		draw_string(font, tag.position + Vector2(0, 34), label, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 28, Color("3b3430"))


## Unglazed earth inside the hollow, a broken ring of fresh crumbs on its rim.
func _hollow(c: Vector2) -> void:
	draw_circle(c, 36, Color("b47746"), true, -1, true)
	draw_circle(c - Vector2(0, 2), 34, Color("321d19"), true, -1, true)
	draw_circle(c + Vector2(0, 3), 29, Color("513020"), true, -1, true)
	for i in 13:
		var a := i * TAU / 13.0
		var crumb := c + Vector2.from_angle(a) * (36 + sin(c.x + i) * 2)
		var r := 2.8 + cos(i * 2.1)
		draw_circle(crumb, r, Color("744022"), true, -1, true)
		draw_circle(crumb - Vector2(1, 1), r * 0.65, Color("cc8e58"), true, -1, true)


## A glazed pottery dish. The light interior separates the red beans from the earth.
func _seed_bowl() -> void:
	draw_circle(_bowl + Vector2(4, 5), 79, Color("301b1455"), true, -1, true)
	draw_circle(_bowl, 78, Color("24474f"), true, -1, true)
	draw_circle(_bowl - Vector2(0, 3), 74, Color("47848a"), true, -1, true)
	draw_circle(_bowl - Vector2(0, 3), 63, Color("c79865"), true, -1, true)
	draw_circle(_bowl, 61, Color("ffedc3"), true, -1, true)
	for i in 32:
		var at := _bowl + Vector2.from_angle(i * TAU / 32.0) * 68 - Vector2(0, 3)
		draw_circle(at, 2.5, Color("ffebad"), true, -1, true)
	draw_arc(_bowl - Vector2(0, 3), 73, PI * 1.05, PI * 1.55, 32, Color("c5eeee"), 2.5, true)


## A little heap of soil over a sown hole, rising as `t` goes 0 to 1.
func _mound(c: Vector2, t: float) -> void:
	if t < 0.05:
		return # still flat: nothing to draw yet
	draw_circle(c, 36, Color("8e5938", t), true, -1, true)
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * 46.0, sin(a) * 40.0 * t + 22.0))
	draw_colored_polygon(pts, Color("9a6a46", t))
	draw_arc(c + Vector2(0, 22), 40 * maxf(t, 0.01), PI * 1.2, PI * 1.8, 12, Color("c49a6c", t), 4.0)
	for k in 5:
		draw_circle(c + Vector2(-24 + k * 12, 22 - (14 + (k % 2) * 8) * t), 2.5, Color("5a3a26", t * 0.8))


func _basket(c: Vector2) -> void:
	BoardArt.vessel(self, "handled_basket", Rect2(c + Vector2(-66, -70), Vector2(132, 118)))
