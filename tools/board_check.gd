extends RefCounted
## Can this board be solved at all? The validator asks it for every step at
## every level, so that a wrong number in a file is found before a child is.
## Returns what is wrong, or nothing.

const Clock := preload("res://scripts/activity/clock_words.gd")
const Fractions := preload("res://scripts/activity/fractions.gd")


static func problem(cfg: Dictionary) -> String:
	match str(cfg.get("primitive", "")):
		"count_into_slots": return _counting(cfg)
		"share_equally":
			var left := int(cfg.get("total", 12)) % int(cfg.get("plates", 3))
			if left and not cfg.get("leftover", false):
				return "%d can't be shared by %d" % [cfg.total, cfg.plates]
			var names: Array = cfg.get("names", [])
			if not names.is_empty() and names.size() != int(cfg.get("plates", 3)):
				return "%d names for %d plates" % [names.size(), cfg.plates]
		"give_change": return _change(cfg)
		"tens_and_ones": return _tens(cfg)
		"set_clock": return _clock(cfg)
		"share_loaf": return _loaf(cfg)
		"plant_rows":
			if not cfg.has("total"):
				return "" if int(cfg.get("rows", 2)) in range(1, 11) and int(cfg.get("each", 5)) in range(1, 11) else "more than ten rows, or ten in a row"
			var ways := range(1, 11).filter(func(n: int) -> bool: return int(cfg.total) % n == 0 and int(cfg.total) / n <= 10).size()
			if ways < int(cfg.get("ways", 1)):
				return "%d stand in equal rows in only %d ways" % [cfg.total, ways]
		"cut_timber":
			var snap := int(cfg.get("snap", 5))
			var used := 0
			for cut: Variant in cfg.get("cuts", []):
				used += int(cut)
				if int(cut) % snap:
					return "the saw can't rest at %d" % cut
			if used == 0 or used >= int(cfg.get("length", 60)):
				return "the board isn't long enough"
			if cfg.get("names", []).size() not in [0, cfg.cuts.size()]:
				return "a name for each piece"
		"read_and_find": return _reading(cfg)
		"spend_well": return _purse(cfg)
	return ""


static func _counting(cfg: Dictionary) -> String:
	if not str(cfg.get("ask", "count")) in ["count", "sum", "times"]:
		return "unknown ask '%s'" % cfg.ask
	if cfg.get("ask", "") == "times" and cfg.has("counts"):
		return "'times' needs the same number in every place"
	for n: Variant in cfg.get("counts", [cfg.get("per_slot", 3)]):
		if int(n) < 1 or int(n) > 10:
			return "%d don't fit into one place" % n
	return ""


## Every amount up to the change has a coin that helps on, so it can be laid.
static func _change(cfg: Dictionary) -> String:
	for sale: Dictionary in cfg.get("sales", []):
		var due: int = sale.get("paid", [5]).reduce(func(sum: int, coin: Variant) -> int: return sum + int(coin), 0) - int(sale.price)
		var can := {0: true}
		for coin: Variant in cfg.get("cash", []):
			for sum: int in can.keys():
				can[sum + int(coin)] = true
		if due < 1 or not can.has(due):
			return "%d can't be given back for the %s" % [due, sale.item]
	return ""


static func _tens(cfg: Dictionary) -> String:
	var number := int(cfg.get("number", 0))
	var by := int(cfg.get("by", 0))
	match str(cfg.get("mode", "count")):
		"count": return "" if number in range(1, 31) else "too many to lay one by one"
		"make": return "" if number in range(1, 100) else "no such number"
		"add": return "" if by > 0 and number > 0 and number + by < 100 else "more than nine bundles"
		"take": return "" if by > 0 and number < 100 and by < number else "there aren't that many"
	return "unknown mode '%s'" % cfg.mode


static func _clock(cfg: Dictionary) -> String:
	var rest := int(cfg.get("step", 30))
	if not rest in [60, 30, 15, 5]:
		return "the long hand can't rest every %d minutes" % rest
	var mode := str(cfg.get("mode", "set"))
	if not mode in ["set", "later", "read", "long"]:
		return "unknown mode '%s'" % mode
	var at := Clock.read(str(cfg.get("start", cfg.get("from", "12:00"))))
	var to := Clock.read(str(cfg.get("time", "")))
	if mode == "later":
		to = at + int(cfg.get("minutes", 0))
	if to < 0 or at < 0 or to % rest:
		return "the hands can't reach that time"
	if mode == "read" and not str(cfg.time) in cfg.get("choices", []):
		return "the right time isn't among the choices"
	if mode == "long" and not posmod(to - at, 720) in cfg.get("choices", []).map(func(n: Variant) -> int: return int(n)):
		return "the right answer (%d minutes) isn't among the choices" % posmod(to - at, 720)
	return ""


static func _loaf(cfg: Dictionary) -> String:
	var parts: Array = cfg.get("orders", []).map(func(order: Dictionary) -> Vector2i: return Fractions.read(str(order.part)))
	for cut: Variant in cfg.get("cuts", [cfg.get("parts", 4)]):
		var left := int(cut)
		var fits := true
		for part: Vector2i in parts:
			fits = fits and int(cut) * part.x % part.y == 0
			left -= int(cut) * part.x / part.y
		if not fits or left < 0:
			continue
		if not cfg.has("left"):
			return ""
		var right: Array = cfg.left.filter(func(choice: String) -> bool: return Fractions.same(Fractions.read(choice), Vector2i(left, int(cut))))
		return "" if right.size() == 1 else "%d/%d is left, and one choice must say so" % [left, cut]
	return "no cut gives every order its part"


static func _reading(cfg: Dictionary) -> String:
	var lines: int = cfg.get("lines", []).size() if cfg.has("lines") else cfg.get("rows", []).size() - 1
	for row: Array in cfg.get("rows", []):
		if row.size() != cfg.rows[0].size():
			return "a row with a different number of columns"
	if cfg.get("questions", []).is_empty():
		return "no question"
	for question: Dictionary in cfg.questions:
		if int(question.get("line", 0)) not in range(lines):
			return "'%s' points to a line that isn't there" % question.ask
		if question.has("choices") and int(question.get("answer", -1)) not in range(question.choices.size()):
			return "'%s' has no right answer" % question.ask
		if not question.has("choices") and not question.has("line"):
			return "'%s' has no answer" % question.ask
	return ""


static func _purse(cfg: Dictionary) -> String:
	var need: Array = cfg.get("need", [])
	var cost := 0
	var rest := []
	for thing: Dictionary in cfg.get("goods", []):
		if thing.item in need:
			cost += int(thing.price)
		else:
			rest.append(int(thing.price))
	if need.any(func(kind: String) -> bool: return not cfg.goods.any(func(thing: Dictionary) -> bool: return thing.item == kind)):
		return "something that is needed isn't on the stall"
	rest.sort()
	for i in maxi(0, int(cfg.get("at_least", need.size())) - need.size()):
		cost += rest[i] if i < rest.size() else 999
	return "" if cost <= int(cfg.get("purse", 20)) else "the purse isn't big enough"
