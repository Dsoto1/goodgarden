extends Control
## The family tree as a picture: the child at the foot of the trunk, each
## relative a round leaf (or a blossom, for someone remembered) on the
## branch of the person they were added beside. Older generations sit
## higher in the crown. A tap opens that person's page. Nothing is counted.
##
## Layout (see `arrange`, which tests call directly):
## - Generation from the role, relative to the anchor ("of"): Parent and
##   Guardian +1, Grandparent +2, Great-grandparent +3, Aunt and Uncle +1,
##   Sibling, Cousin and Other relative +0. The child is generation 0.
## - A generation is one tier; a tier with more people than fit across
##   wraps onto further lines above it.
## - Each person wants to sit above the relative they were added beside
##   (lineages stay together); the child's own parents go to the two
##   outsides, so one parent's family grows on the left and the other's on
##   the right. People then slide apart just enough not to overlap.

signal chosen(person: Dictionary)

const GEN := {"Parent": 1, "Guardian": 1, "Grandparent": 2, "Great-grandparent": 3,
	"Aunt": 1, "Uncle": 1, "Sibling": 0, "Cousin": 0, "Other relative": 0}
const ME := ""
const TRUNK := "|" # keeps the trunk clear on a crowded low branch
const WOOD := Color("825136")
const WOOD_DARK := Color("6a4029")
const MARGIN := 10.0
const ME_HIGH := 150.0 # height of the child's line at the foot of the tree
const GROUND := 34.0

var people: Array = []
var _scale := 1.0
var _layout := {}
var _medallions := {} # id -> Medallion
var _portrait: Control
var _time := 0.0
var _still := true
var _last_width := -1.0


## Sizes that follow the text size, so names stay readable at 1.6.
static func metrics(text_scale: float) -> Dictionary:
	var font_px := roundi(23 * text_scale)
	var disc := 66.0
	var slot := maxf(124.0, 54.0 + font_px * 3.0)
	return {"font": font_px, "disc": disc, "slot": slot, "gap": 10.0,
		"button": Vector2(slot, disc + 8.0 + font_px * 2.3),
		"line": disc + 8.0 + font_px * 2.3 + 26.0}


static func generations(rows: Array) -> Dictionary:
	var by_id := {}
	for p in rows:
		by_id[p.id] = p
	var gen := {ME: 0}
	for p in rows:
		_gen_of(p.id, by_id, gen, {})
	return gen


static func _gen_of(id: String, by_id: Dictionary, gen: Dictionary, seen: Dictionary) -> int:
	if gen.has(id):
		return gen[id]
	if not by_id.has(id) or seen.has(id):
		return 0
	seen[id] = true
	var p: Dictionary = by_id[id]
	var anchor := str(p.of) if by_id.has(p.of) else ME
	gen[id] = _gen_of(anchor, by_id, gen, seen) + int(GEN.get(p.role, 0))
	return gen[id]


## The anchor a person hangs from, or ME when theirs is missing.
static func anchor_of(p: Dictionary, by_id: Dictionary) -> String:
	return str(p.of) if by_id.has(p.of) else ME


## Positions for everyone at a given width. Returns {"at": {id: centre of
## the disc}, "lines": [[ids left to right], ...] bottom line first,
## "height", "gen", "trunk_top"}.
static func arrange(rows: Array, width: float, m: Dictionary) -> Dictionary:
	var by_id := {}
	for p in rows:
		by_id[p.id] = p
	var gen := generations(rows)
	# Depth-first order from the child: lineages stay next to each other.
	var kids := {}
	for p in rows:
		var a := anchor_of(p, by_id)
		if not kids.has(a):
			kids[a] = []
		kids[a].append(p.id)
	var mine: Array = kids.get(ME, [])
	var parents := mine.filter(func(id: String) -> bool: return by_id[id].role in ["Parent", "Guardian"])
	var others := mine.filter(func(id: String) -> bool: return not id in parents)
	if parents.size() >= 2:
		# One parent's family on the left, the other's on the right.
		kids[ME] = [parents[0]] + others + parents.slice(1)
	var order := {}
	var visit := func(self_ref: Callable, id: String) -> void:
		order[id] = order.size()
		for k: String in kids.get(id, []):
			if not order.has(k):
				self_ref.call(self_ref, k)
	visit.call(visit, ME)
	for p in rows:
		if not order.has(p.id):
			order[p.id] = order.size()
	var top_gen := 0
	for id in gen:
		top_gen = maxi(top_gen, gen[id])
	var step: float = m.slot + m.gap
	var room := maxf(step, width - 2.0 * MARGIN)
	var cap := maxi(1, int((room + m.gap) / step))
	var cx := width / 2.0
	var at := {}
	var lines: Array = []
	for g in top_gen + 1:
		var tier: Array = []
		for p in rows:
			if gen[p.id] == g:
				tier.append(p.id)
		if g == 0:
			tier.append(ME)
		if tier.is_empty():
			continue
		tier.sort_custom(func(a: String, b: String) -> bool: return order[a] < order[b])
		if g == 0:
			# The child stands in the middle, brothers and sisters either side.
			tier.erase(ME)
			var first := mini(tier.size(), cap - 1)
			var half := first / 2
			var line0: Array = tier.slice(0, half) + [ME] + tier.slice(half, first)
			var rest := tier.slice(first)
			lines.append(line0)
			tier = rest
			# More brothers, sisters and cousins sit either side of the
			# trunk on the next branch up, never on it.
			var side_cap := maxi(1, cap - 1)
			while not tier.is_empty():
				var chunk := tier.slice(0, side_cap)
				tier = tier.slice(side_cap)
				var mid := (chunk.size() + 1) / 2
				lines.append(chunk.slice(0, mid) + [TRUNK] + chunk.slice(mid))
			continue
		var count := ceili(float(tier.size()) / cap)
		var per := ceili(float(tier.size()) / count)
		for k in count:
			lines.append(tier.slice(k * per, mini(tier.size(), (k + 1) * per)))
	# Lines from the bottom: the child's line is taller (their picture).
	var ys: Array = []
	var y := 0.0
	for i in lines.size():
		var h: float = maxf(ME_HIGH, m.line) if ME in lines[i] else m.line
		ys.append(y + h * 0.5)
		y += h
	var height := y + 46.0 + GROUND
	for i in lines.size():
		var line: Array = lines[i]
		var want: Array = []
		var weight: Array = []
		for id: String in line:
			if id == ME or id == TRUNK:
				want.append(cx)
				weight.append(1000.0)
				continue
			var a := anchor_of(by_id[id], by_id)
			while a != ME and not at.has(a):
				a = anchor_of(by_id[a], by_id)
			want.append(cx if a == ME else at[a].x)
			weight.append(1.0)
		var xs := spread(want, weight, step, MARGIN + m.slot / 2.0, width - MARGIN - m.slot / 2.0)
		for k in line.size():
			if line[k] == TRUNK:
				continue
			at[line[k]] = Vector2(xs[k], height - GROUND - ys[i] + (14.0 if line[k] == ME else 0.0))
	var trunk_top: float = at[ME].y - 60.0
	for p in rows:
		if anchor_of(p, by_id) == ME:
			trunk_top = minf(trunk_top, under(at[p.id], m) if gen[p.id] > 0 else at[p.id].y - m.disc / 2.0 - 14.0)
	lines = lines.map(func(line: Array) -> Array: return line.filter(func(id: String) -> bool: return id != TRUNK))
	return {"at": at, "lines": lines, "height": height, "gen": gen, "trunk_top": trunk_top}


## Just below a person's name tag, where a branch can run sideways
## without crossing anyone's name.
static func under(c: Vector2, m: Dictionary) -> float:
	return c.y - m.disc / 2.0 + m.button.y + 6.0


## Places items in order, at least `step` apart, as near as they can be to
## where each wants to be (weighted), inside [lo, hi]: isotonic regression.
static func spread(want: Array, weight: Array, step: float, lo: float, hi: float) -> Array:
	var n := want.size()
	var blocks: Array = [] # [sum_w, sum_wv, count]
	for i in n:
		blocks.append([weight[i], weight[i] * (want[i] - i * step), 1])
		while blocks.size() > 1 and blocks[-2][1] / blocks[-2][0] > blocks[-1][1] / blocks[-1][0]:
			var b: Array = blocks.pop_back()
			blocks[-1] = [blocks[-1][0] + b[0], blocks[-1][1] + b[1], blocks[-1][2] + b[2]]
	var xs: Array = []
	var top := maxf(lo, hi - (n - 1) * step)
	for b: Array in blocks:
		var v := clampf(b[1] / b[0], lo, top)
		for k in b[2]:
			xs.append(v + xs.size() * step)
	# Too wide for the room (very large text): centre what there is.
	if n > 0 and xs[-1] > hi + 0.5:
		var shift: float = ((lo + hi) - (xs[0] + xs[-1])) / 2.0
		for k in n:
			xs[k] += shift
	return xs


## The words on a person's page and in their spoken name.
## `anchor_name` is "" when they hang from the child.
static func relation(p: Dictionary, anchor_name: String) -> String:
	if anchor_name.is_empty():
		return "My " + str(p.role).to_lower()
	return "%s of %s" % [p.role, anchor_name]


func _init(rows: Array = []) -> void:
	people = rows
	mouse_filter = MOUSE_FILTER_PASS
	size_flags_horizontal = SIZE_EXPAND_FILL
	clip_contents = true


func _ready() -> void:
	_scale = UiStyle.text_scale()
	_still = Settings.get_value("reduced_motion")
	set_process(not _still)
	_build_medallions()
	_arrange()
	resized.connect(_arrange)
	if WorldState.has_fact("player.gender") or WorldState.has_fact("player.skin"):
		_portrait = preload("res://scripts/ui/gardener_portrait.gd").new()
		_portrait.mouse_filter = MOUSE_FILTER_IGNORE
		_portrait.size = Vector2(92, 115)
		add_child(_portrait)
		_portrait.show_child(preload("res://scripts/child_profile.gd").read())
		_place_portrait()
		_freeze_portrait()


## The gardener is drawn once, then stays still: one picture, no live stage.
func _freeze_portrait() -> void:
	for i in 4:
		await get_tree().process_frame
	if is_instance_valid(_portrait):
		_portrait.set_process(false)
		_portrait.get("_stage").render_target_update_mode = SubViewport.UPDATE_ONCE


func _build_medallions() -> void:
	var names := {}
	for p in people:
		names[p.id] = p.name
	var m := metrics(_scale)
	for p in people:
		var b := Medallion.new()
		b.person = p
		b.font_px = m.font
		b.disc = m.disc
		b.size = m.button
		b.custom_minimum_size = m.button
		var words := "%s. %s" % [p.name, relation(p, names.get(p.of, ""))]
		if p.remembered:
			words += ". In loving memory"
		b.set_meta(&"spoken", words)
		b.tooltip_text = ""
		b.pressed.connect(func() -> void: chosen.emit(p), CONNECT_DEFERRED)
		add_child(b)
		_medallions[p.id] = b


func medallion(id: String) -> Button:
	return _medallions.get(id)


func layout() -> Dictionary:
	return _layout


func _arrange() -> void:
	var width := size.x if size.x > 0 else 760.0
	if is_equal_approx(width, _last_width) and not _layout.is_empty():
		return
	_last_width = width
	var m := metrics(_scale)
	_layout = arrange(people, width, m)
	custom_minimum_size.y = _layout.height
	for id: String in _medallions:
		var b: Button = _medallions[id]
		var c: Vector2 = _layout.at[id]
		b.position = Vector2(c.x - m.button.x / 2.0, c.y - m.disc / 2.0)
	_link_focus()
	_place_portrait()
	queue_redraw()


## Arrow keys and a controller move along a line and between lines; Tab
## goes from the foot of the tree upward.
func _link_focus() -> void:
	var lines: Array = []
	for line: Array in _layout.lines:
		var row := line.filter(func(id: String) -> bool: return _medallions.has(id))
		if not row.is_empty():
			lines.append(row)
	var chain: Array = []
	for i in lines.size():
		var row: Array = lines[i]
		for k in row.size():
			var b: Button = _medallions[row[k]]
			chain.append(b)
			b.focus_neighbor_left = _medallions[row[k - 1]].get_path() if k > 0 else NodePath()
			b.focus_neighbor_right = _medallions[row[k + 1]].get_path() if k + 1 < row.size() else NodePath()
			b.focus_neighbor_top = _nearest(lines[i + 1], b) if i + 1 < lines.size() else b.get_path()
			b.focus_neighbor_bottom = _nearest(lines[i - 1], b) if i > 0 else NodePath()
	for k in chain.size():
		var b: Button = chain[k]
		b.focus_next = chain[k + 1].get_path() if k + 1 < chain.size() else NodePath()
		b.focus_previous = chain[k - 1].get_path() if k > 0 else NodePath()


func _nearest(row: Array, from: Button) -> NodePath:
	var best: Button
	for id: String in row:
		var b: Button = _medallions[id]
		if best == null or absf(b.position.x - from.position.x) < absf(best.position.x - from.position.x):
			best = b
	return best.get_path()


## The medallion nearest the foot of the tree, where keyboard focus starts.
func first() -> Button:
	for line: Array in _layout.get("lines", []):
		for id: String in line:
			if _medallions.has(id):
				return _medallions[id]
	return null


func _place_portrait() -> void:
	if _portrait and _layout.has("at"):
		var c: Vector2 = _layout.at[ME]
		_portrait.position = c - Vector2(46, 92)


func _process(delta: float) -> void:
	var before := int(_time * 8.0)
	_time += delta
	if int(_time * 8.0) != before:
		queue_redraw()


func _draw() -> void:
	if _layout.is_empty():
		return
	var w := size.x
	var h := size.y
	var m := metrics(_scale)
	var at: Dictionary = _layout.at
	var me: Vector2 = at[ME]
	var sky := UiStyle.card(Color("cfeae0"), 22)
	sky.border_color = Color("b4d9ce")
	sky.shadow_size = 0
	draw_style_box(sky, Rect2(Vector2.ZERO, Vector2(w, h)))
	draw_circle(Vector2(w * 0.1, 46), 26, Color("ffefab"))
	# The hill the tree grows on.
	var hill := PackedVector2Array()
	for i in 41:
		hill.append(Vector2(w * i / 40.0, h - GROUND - 22 - 16 * sin(i * PI / 40)))
	hill.append(Vector2(w, h))
	hill.append(Vector2(0, h))
	draw_colored_polygon(hill, Color("9ac36a"))
	var by_id := {}
	for p in people:
		by_id[p.id] = p
	var sway := 0.0 if _still else _time
	# Leaves behind every medallion, so the people make the crown.
	for id: String in at:
		if id == ME:
			continue
		var c: Vector2 = at[id]
		for k in 5:
			var a := TAU * k / 5.0 + id.hash() % 7
			var wob := Vector2(sin(sway * 1.3 + k), cos(sway * 1.1 + k)) * 1.5
			draw_circle(c + Vector2.from_angle(a) * m.disc * 0.62 + wob, m.disc * 0.42, Color("6fa257"))
	for id: String in at:
		if id == ME:
			continue
		var c: Vector2 = at[id]
		for k in 5:
			var a := TAU * k / 5.0 + 0.6 + id.hash() % 5
			var wob := Vector2(cos(sway * 1.7 + k), sin(sway * 1.2 + k)) * 1.5
			draw_circle(c + Vector2.from_angle(a) * m.disc * 0.5 + wob, m.disc * 0.3, Color("8fbf60"))
	# The trunk, from the child up to the lowest people who hang from it.
	var top: float = _layout.trunk_top
	var base := me.y - 24.0
	if top < base:
		var trunk := PackedVector2Array([Vector2(me.x - 30, base + 8), Vector2(me.x - 13, base - 18), Vector2(me.x - 8, top),
			Vector2(me.x + 8, top), Vector2(me.x + 13, base - 18), Vector2(me.x + 30, base + 8)])
		draw_colored_polygon(trunk, WOOD)
	else:
		# Just the child so far: a young sapling.
		draw_line(Vector2(me.x, base), Vector2(me.x, base - 70), WOOD, 9.0, true)
		for side in [-1, 1]:
			draw_line(Vector2(me.x, base - 44), Vector2(me.x + side * 34, base - 74), WOOD, 5.0, true)
			draw_circle(Vector2(me.x + side * 38, base - 84), 26, Color("7bb25f"))
		draw_circle(Vector2(me.x, base - 98), 32, Color("8fbf60"))
	# Branches: each person to the one they were added beside.
	for p in people:
		var c: Vector2 = at[p.id]
		var a := anchor_of(p, by_id)
		var gen: int = _layout.gen[p.id]
		if a == ME:
			var y: float = clampf(under(c, m), top, base - 30.0) if gen > 0 else c.y - m.disc / 2.0 - 14.0
			_branch(Vector2(me.x, y), c, y, 10.0 if gen > 0 else 7.0)
		elif _layout.gen[a] == gen:
			var o: Vector2 = at[a]
			var mid := (o + c) / 2.0 - Vector2(0, m.disc * 0.62)
			_branch_curve([o, mid, c], 6.0)
		else:
			var o: Vector2 = at[a]
			_branch(o, c, o.y - m.disc / 2.0 - 12.0, 7.0)
	# The child's spot at the foot of the tree.
	draw_circle(me + Vector2(0, 8), 40, Color("e9d9a8"))
	draw_arc(me + Vector2(0, 8), 40, 0, TAU, 40, Color("c9a675"), 3.0, true)
	if _portrait == null:
		Icon.draw(self, "seedling", Rect2(me - Vector2(30, 26), Vector2(60, 60)))
	var font := UiStyle.font()
	draw_string(font, me + Vector2(-60, 70), "me", HORIZONTAL_ALIGNMENT_CENTER, 120, m.font, UiStyle.INK)


## Up from `from`, sideways at height `bend`, then up into `to`.
func _branch(from: Vector2, to: Vector2, bend: float, thick: float) -> void:
	if absf(from.x - to.x) < 4.0:
		_branch_curve([from, to], thick)
		return
	var turn := minf(28.0, absf(from.x - to.x) / 2.0) * signf(to.x - from.x)
	_branch_curve([from, Vector2(from.x, bend + 10.0), Vector2(from.x + turn, bend), Vector2(to.x - turn, bend), Vector2(to.x, bend - 10.0), to], thick)


func _branch_curve(pts: Array, thick: float) -> void:
	var curve := Curve2D.new()
	for i in pts.size():
		var p: Vector2 = pts[i]
		var handle := Vector2.ZERO
		if i > 0 and i < pts.size() - 1:
			handle = (pts[i + 1] - pts[i - 1]) * 0.25
		curve.add_point(p, -handle, handle)
	var line := curve.tessellate(4, 6)
	for i in line.size() - 1:
		var t := float(i) / maxf(1.0, line.size() - 1)
		draw_line(line[i], line[i + 1], WOOD, lerpf(thick, thick * 0.6, t), true)


## One person on the tree: a round leaf, or a blossom for someone
## remembered, with their name beneath. The whole thing is the tap target.
class Medallion:
	extends Button
	var person: Dictionary
	var font_px := 26
	var disc := 66.0

	func _init() -> void:
		flat = true
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var none := StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, none)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		auto_translate = false

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, disc / 2.0)
		var r := disc / 2.0
		var lifted := is_hovered() or has_focus()
		if person.get("remembered", false):
			# A blossom: soft petals round a cream heart, gently paler.
			for k in 6:
				var a := TAU * k / 6.0 - PI / 2.0
				draw_circle(c + Vector2.from_angle(a) * r * 0.62, r * 0.5, Color("f6d9e1"))
			draw_circle(c, r * 0.7, Color("fff8ee"))
			draw_arc(c, r * 0.7, 0, TAU, 40, Color("d9a3b4"), 3.0, true)
		else:
			# A leaf shape behind a round face.
			for side in [-1, 1]:
				var tip := c + Vector2(side * r * 1.05, -r * 0.55)
				draw_colored_polygon(PackedVector2Array([c + Vector2(side * r * 0.4, -r * 0.2), tip + Vector2(0, -r * 0.18), tip, c + Vector2(side * r * 0.5, r * 0.15)]), Color("4f7a3a"))
			draw_circle(c, r, Color("fffaf0"))
			draw_arc(c, r, 0, TAU, 44, Color("4f7a3a"), 4.0, true)
		var font := UiStyle.font()
		var initial := str(person.get("name", "?")).left(1).to_upper()
		var big := int(disc * 0.5)
		var ink := Color("7a5a6a") if person.get("remembered", false) else UiStyle.INK
		draw_string(font, Vector2(0, c.y + big * 0.36), initial, HORIZONTAL_ALIGNMENT_CENTER, size.x, big, ink)
		if lifted:
			draw_arc(c, r + 5.0, 0, TAU, 48, Color("f1cf55"), 5.0, true)
		# The name on a little paper tag, so it reads over the leaves.
		var name_text := str(person.get("name", ""))
		var fs := name_size(font, name_text, size.x - 18.0, font_px)
		var one := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tag_w := minf(size.x, one + 18.0)
		var lines := 1 if one <= size.x - 18.0 else 2
		var tag := Rect2((size.x - tag_w) / 2.0, disc + 2.0, tag_w, fs * 1.15 * lines + 6.0)
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("fdf6e3", 0.92) if not person.get("remembered", false) else Color("fbeef2", 0.94)
		paper.set_corner_radius_all(9)
		draw_style_box(paper, tag)
		draw_multiline_string(font, Vector2(9, disc + 2.0 + fs * 0.95), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 18.0, fs, 2, ink)

	## A long name gets a little smaller so all of it fits on two lines.
	static func name_size(font: Font, text: String, width: float, px: int) -> int:
		var fs := px
		while fs > roundi(px * 0.7) and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, fs).y > fs * 3.2:
			fs -= 1
		return fs
