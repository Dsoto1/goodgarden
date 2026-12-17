extends ActivityStep
## Money primitive: buying at a stall. Each thing to buy sits on the counter
## with its price; the child counts coins from their purse onto the dish and
## presses Pay. Younger children have only 1-coins and count them out one by
## one; older children have 1-, 2- and 5-coins, may pay with more and count
## the change they get back.
##
## Control of error: Pay with too little and the shopkeeper says what is
## still needed; too much and the change comes back, counted aloud.
##
## Honesty (optional, "mistaken_change"): on the last purchase the shopkeeper
## gives back one coin too many, and asks the child to check. Saying so is
## thanked warmly; it is a moment to practise honesty, never scored.
##
## Config:
##   buy: [{"item": String, "price": int, "icon"?: String}]
##   purse: [int]            coin values in the purse (default enough 1s)
##   mistaken_change: bool   (default false)
## Feedback keys: "short", "change", "paid", "honest", "all_good"; "{n}" and
## "{item}" are filled in.
## Result: {"bought": [String], "spent": int, "honest": bool}

const MarketArt := preload("res://scripts/activity/market_art.gd")
const DISH := Vector2(696, 197)
const PURSE := Rect2(140, 400, 720, 120)

var buy: Array = []
var buy_index := -1
var coins: Array[DragPiece] = []
var dish: DropSlot
var spent := 0
var bought: Array[String] = []
var honest := false
var _awaiting_honesty := false


func _build() -> void:
	buy = config.get("buy", [{"item": "bun", "price": 3}])
	dish = DropSlot.create("coin_any", Vector2(244, 244))
	dish.capacity = 99
	dish.show_outline = false
	dish.set_center(DISH)
	add_child(dish)
	var purse: Array = config.get("purse", [])
	if purse.is_empty():
		var total := 0
		for b: Dictionary in buy:
			total += int(b["price"])
		for i in total + 2:
			purse.append(1)
	for v: Variant in purse:
		_add_coin(int(v))
	_next_item()


func _add_coin(value: int) -> DragPiece:
	var c := DragPiece.create("coin:%d" % value, BoardArt.coin_size(value), {"value": value})
	add_child(c)
	coins.append(c)
	c.dropped.connect(_on_dropped)
	c.grabbed.connect(_on_grabbed)
	c.tapped.connect(func(_p: DragPiece) -> void: AudioService.narrate(_coin_name(value), true))
	_lay_purse()
	c.position = c.home
	return c


func _coin_name(value: int) -> String:
	return tr("one coin") if value == 1 else tr("a %d-coin") % value


## Coins in the purse sit in a neat row (left to right, smallest first).
func _lay_purse() -> void:
	var loose: Array[DragPiece] = []
	for c in coins:
		if c.placed_in == null and c.draggable:
			loose.append(c)
	loose.sort_custom(func(a: DragPiece, b: DragPiece) -> bool: return int(a.data["value"]) < int(b.data["value"]))
	var gap := minf(82.0, (PURSE.size.x - 40) / maxf(loose.size(), 1))
	for i in loose.size():
		loose[i].home = PURSE.get_center() + Vector2((i - (loose.size() - 1) * 0.5) * gap, 0) - loose[i].size / 2.0
		if not loose[i].dragging:
			tween_to(loose[i], loose[i].home, 0.15)


func current() -> Dictionary:
	return buy[buy_index] if buy_index >= 0 and buy_index < buy.size() else {}


func price() -> int:
	return int(current().get("price", 0))


func on_dish() -> int:
	var n := 0
	for c in dish.contents:
		n += int(c.data["value"])
	return n


func _next_item() -> void:
	buy_index += 1
	queue_redraw()
	if buy_index >= buy.size():
		say("all_good", "You bought everything, and counted every coin.")
		AudioService.play("step")
		actions_changed.emit([])
		finish({"bought": bought.duplicate(), "spent": spent, "honest": honest})
		return
	var item := str(current()["item"])
	prompt_changed.emit(tr(str(config.get("prompt", "The {item} costs {n}. Put that many coins on the dish, then press Pay."))).replace("{item}", tr(item)).replace("{n}", str(price())))
	AudioService.narrate(tr("The %s costs %d.") % [tr(item), price()])
	actions_changed.emit([{"label": tr("Pay"), "primary": true, "icon": "yes", "callback": pay}])


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)
		_lay_dish()
	queue_redraw()


func _on_dropped(p: DragPiece) -> void:
	if dish.near(p.center(), snap_tolerance * 0.6):
		dish.put(p)
		AudioService.play("place")
		_lay_dish()
		AudioService.narrate(str(on_dish()))
	else:
		_lay_purse()
		tween_to(p, p.home)
	queue_redraw()


func _lay_dish() -> void:
	# Rows of three leave the numerals visible and the coins easy to pick up.
	var rows := ceili(dish.contents.size() / 3.0)
	for i in dish.contents.size():
		var c := dish.contents[i]
		var row := i / 3
		var cols := mini(3, dish.contents.size() - row * 3)
		var spot := DISH + Vector2(i % 3 - (cols - 1) * 0.5, row - (rows - 1) * 0.5) * 56.0
		tween_to(c, spot - c.size / 2.0, 0.12)


## The Pay button.
func pay() -> void:
	# The next item isn't for sale until the shopkeeper has finished speaking.
	if is_done or bought.size() > buy_index:
		return
	var given := on_dish()
	if given < price():
		observed.emit("short_payment", {"step": config.get("id", "")})
		say_fill("short", "That's {n} so far. The {item} costs more: count again and add some.", given)
		return
	var change := given - price()
	spent += price()
	bought.append(str(current()["item"]))
	actions_changed.emit([])
	# The coins are the shopkeeper's now.
	for c in dish.contents.duplicate():
		dish.take(c)
		coins.erase(c)
		c.queue_free()
	var last := buy_index == buy.size() - 1
	_awaiting_honesty = last and config.get("mistaken_change", false)
	AudioService.play("step")
	_give_change(change)
	if _awaiting_honesty:
		# Keep this change separate from the child's other coins. The extra
		# one must be a real, visible 1, even if two 1s would make a 2.
		var extra := _add_coin(1)
		extra.set_center(DISH)
		dish.put(extra)
		_lay_dish()
		for c in coins:
			c.draggable = false
		prompt_changed.emit(tr("You paid %d. The price was %d. Is the change on the dish right?") % [given, price()])
		actions_changed.emit([
			{"label": tr("Yes, it's right"), "callback": func() -> void: _check_change(false)},
			{"label": tr("That's one too many"), "callback": func() -> void: _check_change(true)},
		])
		return
	if change > 0:
		say_fill("change", "Thank you! That's {n} too many, so here are {n} back.", change)
	else:
		say_fill("paid", "Exactly right. Here is your {item}. Thank you!", 0)
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		_next_item()


## Change comes back as coins, largest first.
func _give_change(amount: int) -> void:
	var left := amount
	for v: int in [5, 2, 1]:
		while left >= v:
			left -= v
			var c := _add_coin(v)
			c.position = DISH - c.size / 2.0
			if _awaiting_honesty:
				dish.put(c)
			else:
				tween_to(c, c.home, 0.35)


func _check_change(said_too_many: bool) -> void:
	if not _awaiting_honesty:
		return
	_awaiting_honesty = false
	actions_changed.emit([])
	# Whichever answer the child chose, the shopkeeper takes the extra
	# coin back and the correct change goes into the purse.
	var extra := dish.contents.back() as DragPiece
	coins.erase(extra)
	extra.queue_free()
	for c in dish.contents.duplicate():
		dish.take(c)
	for c in coins:
		c.draggable = true
	_lay_purse()
	if said_too_many:
		honest = true
		say("honest", "Oh! You're right, I gave you one too many. Thank you for telling me. That's honest of you.")
	else:
		say("count_again", "Let's count it together. One too many! Thank you, I'll take that one back.")
	await get_tree().create_timer(2.4).timeout
	if is_inside_tree():
		_next_item()


func say_fill(key: String, fallback: String, n: int) -> void:
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))).replace("{n}", str(n)).replace("{item}", tr(str(current().get("item", "")))))


func reset_step() -> void:
	if not supports_reset():
		return
	for c in dish.contents.duplicate():
		dish.take(c)
	_lay_purse()
	queue_redraw()


func show_hint() -> void:
	if _awaiting_honesty:
		prompt_changed.emit(tr("Count up from %d to %d. How many should come back?") % [price(), price() + on_dish() - 1])
		return
	if bought.size() > buy_index:
		return
	var need := price() - on_dish()
	if need > 0:
		prompt_changed.emit(tr("The %s costs %d. You have %d on the dish. Put %d more.") % [tr(str(current()["item"])), price(), on_dish(), need])
	else:
		prompt_changed.emit(tr("That's enough. Press Pay."))


func supports_reset() -> bool:
	return bought.size() == buy_index


func supports_hint() -> bool:
	return _awaiting_honesty or supports_reset()


func _draw() -> void:
	MarketArt.display(self, current())
	MarketArt.tray(self, PURSE)
	MarketArt.dish(self, DISH, 143)
