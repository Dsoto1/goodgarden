extends ActivityStep
## Selling primitive: the child minds a stall. A customer buys something and
## pays with coins on the dish; the child counts the change back out of the
## cash box onto the counter and presses "Give change". Counting on from the
## price ("three... four, five") is the way in: younger children are paid
## with one 5-coin and give back 1-coins; older ones take bigger coins and
## give change in 1s, 2s and 5s.
##
## Control of error: the customer counts the change as they take it. Too
## little and they say what is still missing; too much and they hand it back.
##
## Honesty (optional, "mistaken_pay"): on the last sale the customer pays one
## coin too many by mistake. The customer says what they meant to give, and
## the child is asked to count the dish; noticing and giving the extra coin
## back is thanked warmly, never scored.
##
## The customer's own lines ("short", "too_much", "right", "honest") are
## shown under "The customer", not under the stall keeper's name.
##
## Config:
##   sales: [{"item": String, "price": int, "paid": [int], "icon"?: String}]
##   cash: [int]               coins in the cash box (default ten 1-coins)
##   mistaken_pay: bool        (default false)
## Feedback keys: "short", "too_much", "right", "honest", "all_good"; "{n}" and
## "{item}" are filled in.
## Result: {"sales": int, "honest": bool}

const MarketArt := preload("res://scripts/activity/market_art.gd")
const DISH := Vector2(608, 133)
const COUNTER := Vector2(703, 324)
const CASH := Rect2(140, 420, 720, 110)

var sales: Array = []
var sale_index := -1
var cash: Array[DragPiece] = []
var counter: DropSlot
var honest := false
var _paid: Array[int] = []
var _awaiting_honesty := false
var _counting_change := false


func _build() -> void:
	sales = config.get("sales", [{"item": "bun", "price": 3, "paid": [5]}])
	counter = DropSlot.create("coin_any", Vector2(260, 110))
	counter.capacity = 99
	counter.show_outline = false
	counter.set_center(COUNTER)
	add_child(counter)
	var box: Array = config.get("cash", [1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	for v: Variant in box:
		_add_coin(int(v))
	_lay_cash()
	for c in cash:
		c.position = c.home
	_next_sale()


func _add_coin(value: int) -> DragPiece:
	var c := DragPiece.create("coin:%d" % value, BoardArt.coin_size(value), {"value": value})
	add_child(c)
	cash.append(c)
	c.dropped.connect(_on_dropped)
	c.grabbed.connect(_on_grabbed)
	c.tapped.connect(func(_p: DragPiece) -> void: AudioService.narrate(tr("one coin") if value == 1 else tr("a %d-coin") % value, true))
	return c


## Coins left in the cash box sit in a row, smallest first.
func _lay_cash() -> void:
	var loose: Array[DragPiece] = []
	for c in cash:
		if c.placed_in == null:
			loose.append(c)
	loose.sort_custom(func(a: DragPiece, b: DragPiece) -> bool: return int(a.data["value"]) < int(b.data["value"]))
	var gap := minf(72.0, (CASH.size.x - 40) / maxf(loose.size(), 1))
	for i in loose.size():
		loose[i].home = CASH.get_center() + Vector2((i - (loose.size() - 1) * 0.5) * gap, 0) - loose[i].size / 2.0
		if not loose[i].dragging:
			tween_to(loose[i], loose[i].home, 0.15)


func current() -> Dictionary:
	return sales[sale_index] if sale_index >= 0 and sale_index < sales.size() else {}


func price() -> int:
	return int(current().get("price", 0))


func paid() -> int:
	var n := 0
	for v in _paid:
		n += v
	return n


## What the child has counted out onto the counter.
func on_counter() -> int:
	var n := 0
	for c in counter.contents:
		n += int(c.data["value"])
	return n


func change_due() -> int:
	return paid() - price()


func _next_sale() -> void:
	sale_index += 1
	_paid.clear()
	queue_redraw()
	if sale_index >= sales.size():
		speaker_changed.emit("")
		say("all_good", "Every customer has their change, counted right. Thank you for minding the stall!")
		AudioService.play("step")
		actions_changed.emit([])
		finish({"sales": sales.size(), "honest": honest})
		return
	for v: Variant in current().get("paid", [5]):
		_paid.append(int(v))
	var mistake: bool = sale_index == sales.size() - 1 and config.get("mistaken_pay", false)
	if mistake:
		# The customer gives one coin too many without noticing, after saying
		# what they meant to give, so the child can check it.
		var meant := paid()
		_paid.append(1)
		_awaiting_honesty = true
		queue_redraw()
		speaker_changed.emit("")
		prompt_changed.emit(tr("The %s costs %d. The customer says: \"Here's %d.\" Count the coins on the dish. Is it %d?") % [tr(str(current()["item"])), price(), meant, meant])
		actions_changed.emit([
			{"label": tr("Yes, it's right"), "callback": func() -> void: _check_paid(false)},
			{"label": tr("That's one too many"), "callback": func() -> void: _check_paid(true)},
		])
		return
	_ask_for_change()


func _ask_for_change() -> void:
	_counting_change = true
	speaker_changed.emit("")
	var item := tr(str(current()["item"]))
	prompt_changed.emit(tr(str(config.get("prompt", "The {item} costs {price}. The customer gave you {paid}. Count the change onto the counter, then press Give change."))).replace("{item}", item).replace("{price}", str(price())).replace("{paid}", str(paid())))
	AudioService.narrate(tr("The %s costs %d. Here is %d.") % [item, price(), paid()])
	actions_changed.emit([{"label": tr("Give change"), "primary": true, "icon": "yes", "callback": give_change}])


func _check_paid(said_too_many: bool) -> void:
	if not _awaiting_honesty:
		return
	_awaiting_honesty = false
	_paid.pop_back()
	queue_redraw()
	if said_too_many:
		honest = true
		speaker_changed.emit(tr("The customer"))
		say("honest", "Oh, I gave you one too many! Thank you for telling me. That's honest of you.")
	else:
		speaker_changed.emit("")
		say("count_again", "Let's count it together... one too many! Let's give that one back.")
	actions_changed.emit([])
	await get_tree().create_timer(2.4).timeout
	if is_inside_tree():
		_ask_for_change()


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)
		_lay_counter()


func _on_dropped(p: DragPiece) -> void:
	if counter.near(p.center(), snap_tolerance * 0.6):
		counter.put(p)
		AudioService.play("place")
		_lay_counter()
		AudioService.narrate(str(price() + on_counter()))
	else:
		_lay_cash()
		tween_to(p, p.home)
	queue_redraw()


func _lay_counter() -> void:
	var count := counter.contents.size()
	var cols := maxi(5, ceili(count / 2.0))
	var gap := minf(56.0, 280.0 / cols)
	for i in counter.contents.size():
		var c := counter.contents[i]
		var row := i / cols
		var in_row := mini(cols, count - row * cols)
		var spot := Vector2((i % cols - (in_row - 1) * 0.5) * gap, 10 if count <= cols else -14 + row * 52)
		tween_to(c, COUNTER + spot - c.size / 2.0, 0.12)


## The "Give change" button: the customer counts it as they take it.
func give_change() -> void:
	if not _counting_change:
		return
	var given := on_counter()
	var due := change_due()
	if given < due:
		observed.emit("short_change", {"step": config.get("id", "")})
		say_fill("short", "Let's count on from {price}... That's not quite enough. I need {n} more.", due - given)
		return
	if given > due:
		observed.emit("too_much_change", {"step": config.get("id", "")})
		say_fill("too_much", "That's too much! I only need {n} back. Here, you keep the rest.", due)
		for c in counter.contents.duplicate():
			counter.take(c)
		_lay_cash()
		return
	# Right: the change goes to the customer, the payment into the cash box.
	_counting_change = false
	for c in counter.contents.duplicate():
		counter.take(c)
		cash.erase(c)
		c.queue_free()
	for v in _paid:
		_add_coin(v).position = DISH
	_paid.clear()
	_lay_cash()
	say_fill("right", "{n} back. That's just right, thank you!", due)
	AudioService.play("step")
	actions_changed.emit([])
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		_next_sale()


## A line the customer says as they count their change.
func say_fill(key: String, fallback: String, n: int) -> void:
	speaker_changed.emit(tr("The customer"))
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))).replace("{n}", str(n)).replace("{price}", str(price())).replace("{item}", tr(str(current().get("item", "")))))


func reset_step() -> void:
	for c in counter.contents.duplicate():
		counter.take(c)
	_lay_cash()


func show_hint() -> void:
	if _awaiting_honesty:
		prompt_changed.emit(tr("Count the coins on the dish. Do they add up to %d?") % (paid() - 1))
		return
	if not _counting_change:
		return
	# Count on from the price to what was paid, one coin at a time.
	var words: Array[String] = [str(price())]
	if change_due() <= 9:
		for k in range(price() + 1, paid() + 1):
			words.append(str(k))
	else: # to the next ten first, then in tens
		var k := price()
		while k < paid():
			k = mini(paid(), (k / 10 + 1) * 10)
			words.append(str(k))
	speaker_changed.emit("")
	prompt_changed.emit(tr("Count on from the price: %s. That's %d back.") % [", ".join(words), change_due()])


func supports_hint() -> bool:
	return _awaiting_honesty or _counting_change


func _draw() -> void:
	MarketArt.display(self, current())
	MarketArt.tray(self, CASH)
	MarketArt.dish(self, DISH, 99)
	BoardArt._fill(self, BoardArt._round_rect(Rect2(COUNTER - Vector2(154, 72), Vector2(308, 144)), 12), Color("f6e0af"))
	var font := UiStyle.font()
	draw_string(font, Vector2(COUNTER.x - 150, COUNTER.y - 44), tr("change"), HORIZONTAL_ALIGNMENT_CENTER, 300, 28, Color("593921"))
	draw_string(font, Vector2(DISH.x + 119, DISH.y + 8), tr("the customer paid"), HORIZONTAL_ALIGNMENT_LEFT, 265, 28, Color("392317"))
	# The customer's coins on the dish, drawn (they aren't the child's to move).
	for i in _paid.size():
		var value := _paid[i]
		var coin_size := BoardArt.coin_size(value)
		var at := DISH + Vector2(-(_paid.size() - 1) * 30 + i * 60, 0)
		PieceArt.draw_at(self, "coin:%d" % value, Rect2(at - coin_size / 2.0, coin_size))
