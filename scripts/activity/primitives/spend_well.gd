extends ActivityStep
## A purse and a market stall. There is so much to spend, some things are needed,
## and the rest is the child's own choice. Then comes the written part: what it
## costs together, or what is left in the purse.
##
## Control of error: the purse. If the basket costs more than there is, something
## goes back on the stall; which one is up to the child.
##
## Config:
##   purse: int                      what there is to spend
##   goods: [{"item": kind, "name": String, "price": int}]     up to eight
##   need: [kind]                    what has to be in the basket
##   at_least: int                   how many things altogether (default: those needed)
##   show_sum: bool                  say what the basket costs so far (default true)
##   write: "cost" | "left" | ""     what is written down at the end (default "left")
## Feedback keys: "missing", "few", "too_much", "write", "write_wrong", "all_good";
## "{cost}", "{left}", "{over}", "{purse}", "{item}" are filled in.
## Result: {"cost": int, "left": int, "items": [kind]}

const Tiles := preload("res://scripts/activity/number_tiles.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const PAPER := Rect2(40, 8, 560, 92)
const STALL := Rect2(30, 118, 600, 288)
const BASKET := Rect2(662, 118, 308, 288)
const BOX := Rect2(36, 432, 928, 112)
const THING := Vector2(84, 84)

var goods: Array = []
var pieces: Array[DragPiece] = []
var basket: DropSlot
var tiles: Tiles
var _writing := false
var _was_wrong := false


func _build() -> void:
	goods = config.get("goods", [])
	basket = DropSlot.create("", BASKET.size)
	basket.position = BASKET.position
	basket.capacity = 12
	basket.show_outline = false
	add_child(basket)
	var per_row := ceili(goods.size() / 2.0) if goods.size() > 4 else goods.size()
	var rows := ceili(goods.size() / float(per_row))
	for i in goods.size():
		var p := DragPiece.create(str(goods[i].item), THING, {"index": i, "plain": true})
		p.home = STALL.position + Vector2((i % per_row + .5) * STALL.size.x / per_row, STALL.size.y * ((i / per_row + .5) / rows) - 20) - THING / 2.0
		p.position = p.home
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		p.tapped.connect(_on_tapped)
		add_child(p)
		pieces.append(p)
	_offer()
	queue_redraw()


func purse() -> int:
	return int(config.get("purse", 20))


func price(p: DragPiece) -> int:
	return int(goods[p.data.index].price)


func cost() -> int:
	return basket.contents.reduce(func(sum: int, p: DragPiece) -> int: return sum + price(p), 0)


func _offer() -> void:
	actions_changed.emit([] if _writing or is_done else [{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}])


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		basket.take(p)
		_tidy()
	queue_redraw()


## One tap puts it in the basket, another takes it out again.
func _on_tapped(p: DragPiece) -> void:
	if is_done or _writing:
		return
	p.stop_move()
	if p.placed_in is DropSlot:
		basket.take(p)
		tween_to(p, p.home)
		_tidy()
		queue_redraw()
	else:
		_put(p)


func _on_dropped(p: DragPiece) -> void:
	if basket.near(p.center(), snap_tolerance * .6) and not _writing:
		_put(p)
	else:
		tween_to(p, p.home)
	queue_redraw()


func _put(p: DragPiece) -> void:
	basket.put(p)
	_tidy()
	AudioService.play("place")
	AudioService.narrate("%s, %d" % [tr(str(goods[p.data.index].name)), price(p)])
	queue_redraw()


func _tidy() -> void:
	var n := basket.contents.size()
	var per_row := 3 if n > 4 else 2
	for i in n:
		if basket.contents[i].dragging:
			continue
		var rows := ceili(n / float(per_row))
		var across := mini(per_row, n - i / per_row * per_row)
		var at := BASKET.get_center() + Vector2((i % per_row - (across - 1) / 2.0) * 88.0, (i / per_row - (rows - 1) / 2.0) * 84.0 - 6)
		tween_to(basket.contents[i], at - THING / 2.0, .15)


## The Done button.
func check() -> void:
	if is_done or _writing:
		return
	var inside := basket.contents.map(func(p: DragPiece) -> String: return p.kind)
	for kind: Variant in config.get("need", []):
		if not kind in inside:
			_slip()
			for good: Dictionary in goods:
				if good.item == kind:
					say_fill("missing", "The list says {item}, too.", tr(str(good.name)))
			return
	if inside.size() < maxi(1, int(config.get("at_least", config.get("need", []).size()))):
		_slip()
		say_fill("few", "There is still room in the basket. Choose one thing more.")
		return
	if cost() > purse():
		_slip()
		say_fill("too_much", "That costs {cost}, and there are only {purse} in the purse. What could go back?")
		return
	if str(config.get("write", "left")).is_empty():
		_finish()
	else:
		_ask()


func _slip() -> void:
	_was_wrong = true
	observed.emit("over_budget" if cost() > purse() else "short_basket", {"step": config.get("id", "")})
	AudioService.play("return")


func answer() -> int:
	return cost() if config.get("write", "left") == "cost" else purse() - cost()


func _ask() -> void:
	_writing = true
	for p in pieces:
		p.draggable = false
	AudioService.play("step")
	_offer()
	tiles = Tiles.new()
	tiles.lay(self, str(answer()).length(), Vector2(_blanks_at(), PAPER.get_center().y), BOX)
	tiles.written.connect(_on_written)
	say_fill("write", "What does it cost altogether?" if config.get("write", "left") == "cost" else "How much is left in the purse?")
	queue_redraw()


func _on_written(n: int) -> void:
	if n == answer():
		tiles.keep()
		_finish()
		return
	_was_wrong = true
	observed.emit("miscount", {"step": config.get("id", "")})
	AudioService.play("return")
	tiles.wipe()
	say_fill("write_wrong", "Not quite. Add the prices up one after the other.")
	queue_redraw()


func _finish() -> void:
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	say_fill("all_good", "Well chosen: {cost} spent, and {left} left in the purse.")
	AudioService.play("step")
	actions_changed.emit([])
	queue_redraw()
	finish({"cost": cost(), "left": purse() - cost(), "items": basket.contents.map(func(p: DragPiece) -> String: return p.kind)})


func say_fill(key: String, fallback: String, item := "") -> void:
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))).replace("{cost}", str(cost())).replace("{left}", str(purse() - cost())) \
		.replace("{over}", str(cost() - purse())).replace("{purse}", str(purse())).replace("{item}", item))


func reset_step() -> void:
	if tiles:
		tiles.clear()
		tiles = null
	_writing = false
	for p in pieces:
		basket.take(p)
		p.draggable = true
		tween_to(p, p.home)
	_offer()
	prompt_changed.emit(_initial_prompt())
	queue_redraw()


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	var prices := basket.contents.map(func(p: DragPiece) -> String: return str(price(p)))
	if _writing:
		var steps: Array[String] = []
		var so_far := 0 if config.get("write", "left") == "cost" else purse()
		if config.get("write", "left") != "cost":
			steps.append(str(so_far))
		for p in basket.contents:
			so_far += price(p) if config.get("write", "left") == "cost" else -price(p)
			steps.append(str(so_far))
		steps.pop_back()
		prompt_changed.emit(tr("Go one step at a time: %s… What comes last?") % ", ".join(steps) if steps.size() > 1 else tr("Look at the price and at the purse."))
	elif prices.size() > 1:
		prompt_changed.emit(tr("In the basket: %s. Together that is %d.") % [" + ".join(prices), cost()])
	else:
		prompt_changed.emit(tr("Start with what is on the list. Then see what the purse still allows."))


# --- Drawing ----------------------------------------------------------------------------------

func _sum() -> String:
	var prices := basket.contents.map(func(p: DragPiece) -> String: return str(price(p)))
	return "%s =" % " + ".join(prices) if config.get("write", "left") == "cost" else "%d − %d =" % [purse(), cost()]


func _sum_size() -> int:
	var big := 44
	while big > 24 and UiStyle.font().get_string_size(_sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > PAPER.size.x - 60 - Tiles.width(str(answer()).length()):
		big -= 1
	return big


func _blanks_at() -> float:
	var wide := UiStyle.font().get_string_size(_sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, _sum_size()).x + 14.0
	return PAPER.get_center().x - (wide + Tiles.width(str(answer()).length())) / 2.0 + wide


func _draw() -> void:
	var font := UiStyle.font()
	LiteracyArt.panel(self, PAPER, 8, Color("fbf3dc"), Color("cdb68a"), 2.0)
	if _writing:
		var big := _sum_size()
		draw_string(font, Vector2(_blanks_at() - font.get_string_size(_sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x - 14, PAPER.get_center().y + big * .34), _sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, big, PieceArt.INK)
	else:
		var names: Array[String] = []
		for kind: Variant in config.get("need", []):
			for good: Dictionary in goods:
				if good.item == kind:
					names.append(tr(str(good.name)))
		var more := int(config.get("at_least", names.size())) - names.size()
		if more > 0:
			names.append(tr("one thing you like") if more == 1 else tr("%s things you like") % number_word(more))
		var list := ", ".join(names)
		var size_ := 29
		while size_ > 18 and font.get_multiline_string_size(list, HORIZONTAL_ALIGNMENT_CENTER, PAPER.size.x - 40, size_).y > PAPER.size.y - 14:
			size_ -= 1
		var high := font.get_multiline_string_size(list, HORIZONTAL_ALIGNMENT_CENTER, PAPER.size.x - 40, size_).y
		draw_multiline_string(font, Vector2(PAPER.position.x + 20, PAPER.get_center().y - high / 2.0 + font.get_ascent(size_)), list, HORIZONTAL_ALIGNMENT_CENTER, PAPER.size.x - 40, size_, -1, PieceArt.INK)
	# The purse.
	var c := Vector2(BASKET.get_center().x, PAPER.get_center().y)
	draw_colored_polygon(BoardArt._ellipse(c + Vector2(3, 9), Vector2(96, 41)), Color(0, 0, 0, .18))
	draw_colored_polygon(BoardArt._ellipse(c + Vector2(0, 3), Vector2(96, 41)), Color("8f5630"))
	draw_colored_polygon(BoardArt._ellipse(c + Vector2(0, 1), Vector2(88, 34)), Color("a96a3d"))
	draw_circle(c - Vector2(40, 0), 25, Color("8a6420"), true, -1, true)
	draw_circle(c - Vector2(40, 1), 23, Color("e3b95c"), true, -1, true)
	draw_arc(c - Vector2(40, 1), 17, 0, TAU, 28, Color("b98d35"), 2.0, true)
	draw_string(font, c + Vector2(-8, 17), str(purse()), HORIZONTAL_ALIGNMENT_CENTER, 90, 46, Color("fff3d6"))
	# The stall, with a price on everything.
	BoardArt.wood_box(self, STALL)
	for p in pieces:
		var good: Dictionary = goods[p.data.index]
		var at := p.home + THING / 2.0
		var gone := p.placed_in is DropSlot
		var ink := Color(PieceArt.INK, .4 if gone else 1.0)
		draw_string(font, at + Vector2(-72, 61), tr(str(good.name)), HORIZONTAL_ALIGNMENT_CENTER, 144, 21, ink)
		var tag := Rect2(at + Vector2(24, -52), Vector2(50, 32))
		LiteracyArt.panel(self, tag, 6, Color("fff6df"), Color("b98a4a"), 2.0)
		draw_string(font, tag.position + Vector2(0, 25), str(int(good.price)), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 25, ink)
	BoardArt.basket(self, BASKET.grow(-4))
	if config.get("show_sum", true) and basket.contents.size() > 0 and not _writing:
		draw_string(font, Vector2(BASKET.position.x, BOX.position.y + 22), tr("In the basket: %d") % cost(), HORIZONTAL_ALIGNMENT_CENTER, BASKET.size.x, 27, Color("9c2f22") if cost() > purse() else Color("4a2f1c"))
	if _writing:
		tiles.draw(self)
