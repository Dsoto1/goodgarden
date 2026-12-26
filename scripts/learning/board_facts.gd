extends RefCounted
## What one board asks, read from its own settings: how many groups, whether
## the dots are drawn, whether the letters are shown. The rules in
## content/curriculum/boards.json turn these into skills, so a changed number
## or a new level needs no second edit.

## Every fact a rule may use, by board. The checker compares rules with this.
const KNOWN := {
	"count_into_slots": ["groups", "per_group", "uneven", "total", "largest", "dots", "tells_total", "counts_in_steps", "asks"],
	"share_equally": ["total", "shares", "left", "asks"],
	"fill_order": ["lines", "largest", "pictures"],
	"build_word": ["words", "letters_shown", "longest", "pairs"],
	"label_pictures": ["words", "first_sound"],
	"compose_letter": ["choices", "to_someone"],
	"continue_pattern": ["repeat", "length", "decorates"],
	"fit_shapes": ["pieces", "must_turn"],
	"match_to_outline": ["pieces", "figures"],
	"follow_directions": ["legs", "arrows"],
	"balance_scale": ["weight", "mixed"],
	"measure_with_units": ["things", "tallest", "asks_difference"],
	"space_along_line": ["markers"],
	"pour_to_line": ["glasses", "named_parts"],
	"sequence_cards": ["cards", "by_size"],
	"sort_into_bins": ["bins", "pieces", "by_group"],
	"look_closely": ["questions"],
	"pay_with_coins": ["things", "highest_price", "mixed"],
	"give_change": ["sales", "highest_price", "paid"],
	"tens_and_ones": ["mode", "number", "by", "changes"],
	"set_clock": ["mode", "rests"],
	"share_loaf": ["parts", "orders", "chooses_cut", "asks_left"],
	"plant_rows": ["rows", "each", "total", "finds_rows", "writes"],
	"cut_timber": ["pieces", "length", "writes"],
	"spend_well": ["purse", "needs", "writes"],
	"read_and_find": ["questions", "table"],
	"story_figures": ["parts"],
}


## The facts for one step's settings, already merged for a level. `earlier`
## holds the facts of the steps before it by step id (a planted row reuses the
## holes measured first). "moves" counts what the child places, chooses or
## answers. It is a size, not a time: nothing in the garden is timed.
static func of(step: Dictionary, earlier := {}) -> Dictionary:
	var out := {}
	match str(step.get("primitive", "")):
		"count_into_slots":
			var counts: Array = step.get("counts", [])
			var each := int(step.get("per_slot", 3))
			var groups := int(step.get("slots", counts.size() if not counts.is_empty() else 4))
			if step.has("slots_from"):
				groups = int(earlier.get(str(step["slots_from"]), {}).get("markers", groups))
			var total := 0
			var largest := 0
			for i in groups:
				var n := int(counts[i]) if i < counts.size() else each
				total += n
				largest = maxi(largest, n)
			var words := str(step.get("feedback", {})).to_lower()
			out = {"groups": groups, "per_group": each if counts.is_empty() else 0, "uneven": not counts.is_empty(), "total": total, "largest": largest,
				"dots": bool(step.get("show_dimples", true)), "tells_total": words.contains("{total}"), "counts_in_steps": words.contains("{skip}"), "asks": str(step.get("ask", "")), "moves": total + (1 if step.has("ask") else 0)}
		"share_equally":
			var total := int(step.get("total", 12))
			var shares := int(step.get("plates", 3))
			out = {"total": total, "shares": shares, "left": total % maxi(shares, 1), "asks": bool(step.get("ask", false)), "moves": total + (1 if step.get("ask", false) else 0)}
		"fill_order":
			var lines: Array = step.get("order", [])
			var total := 0
			var largest := 0
			for line: Dictionary in lines:
				total += int(line.get("count", 1))
				largest = maxi(largest, int(line.get("count", 1)))
			out = {"lines": lines.size(), "largest": largest, "pictures": bool(step.get("pictures", true)), "moves": total}
		"build_word":
			var longest := 0
			var letters := 0
			var pairs := false
			for word: String in step.get("words", []):
				var sounds := word.split("-") if "-" in word else word.split("")
				longest = maxi(longest, sounds.size())
				letters += sounds.size()
				for sound in sounds:
					pairs = pairs or sound.length() > 1
			out = {"words": step.get("words", []).size(), "letters_shown": bool(step.get("show_letters", false)), "longest": longest, "pairs": pairs, "moves": letters}
		"label_pictures":
			var n: int = step.get("items", []).size()
			out = {"words": n, "first_sound": str(step.get("mode", "word")) == "first_sound", "moves": n}
		"compose_letter":
			var lines: Array = step.get("lines", [])
			var n: int = step.get("choices", {}).size()
			out = {"choices": n, "to_someone": not lines.is_empty() and str(lines[0]).begins_with("Dear"), "moves": n}
		"continue_pattern":
			var unit: Array = step.get("unit", [])
			var length := int(step.get("length", 10))
			out = {"repeat": unit.size(), "length": length, "decorates": str(step.get("look", "border")) in ["border", "bunting"], "moves": length - int(step.get("given", unit.size()))}
		"fit_shapes":
			var shapes: Array = step.get("shapes", [])
			# A square or a circle looks the same however it is turned.
			out = {"pieces": shapes.size(), "must_turn": shapes.any(func(s: Dictionary) -> bool: return str(s.get("kind", "")) not in ["shape_square", "shape_circle"]), "moves": shapes.size()}
		"match_to_outline":
			var slots: Array = step.get("slots", [])
			out = {"pieces": slots.size(), "figures": bool(step.get("pieces_from_previous", false)), "moves": slots.size()}
		"follow_directions":
			var n: int = step.get("steps", []).size()
			out = {"legs": n, "arrows": bool(step.get("arrows", true)), "moves": n}
		"balance_scale":
			var weight := int(step.get("weight", 4))
			var kinds := {}
			for scoop: Dictionary in step.get("scoops", []):
				kinds[int(scoop.get("weight", 1))] = true
			var biggest: int = 1 if kinds.is_empty() else kinds.keys().max()
			out = {"weight": weight, "mixed": kinds.size() > 1, "moves": ceili(weight / float(biggest))}
		"measure_with_units":
			var blocks := 0
			var tallest := 0
			for h: Variant in step.get("heights", []):
				blocks += int(h)
				tallest = maxi(tallest, int(h))
			out = {"things": step.get("heights", []).size(), "tallest": tallest, "asks_difference": str(step.get("question", "tallest")) == "difference", "moves": blocks + 1}
		"space_along_line":
			var n := int(step.get("markers", 4))
			out = {"markers": n, "moves": n}
		"pour_to_line":
			var lines: Array = step.get("lines", [0.6, 0.6, 0.6])
			var named := " ".join(PackedStringArray(step.get("labels", [])))
			out = {"glasses": lines.size(), "named_parts": named.contains("quarter") or named.contains("half"), "moves": lines.size()}
		"sequence_cards":
			var cards: Array = step.get("cards", [])
			out = {"cards": cards.size(), "by_size": not cards.is_empty() and str(cards[0]).begins_with("card_plank"), "moves": cards.size()}
		"sort_into_bins":
			var n := 0
			for piece: Dictionary in step.get("pieces", []):
				n += int(piece.get("count", 1))
			out = {"bins": step.get("bins", []).size(), "pieces": n, "by_group": step.has("groups"), "moves": n}
		"look_closely":
			var n: int = step.get("questions", []).size()
			out = {"questions": n, "moves": n}
		"pay_with_coins":
			var kinds := {}
			for coin: Variant in step.get("purse", []):
				kinds[int(coin)] = true
			var highest := 0
			var total := 0
			for thing: Dictionary in step.get("buy", []):
				highest = maxi(highest, int(thing.get("price", 0)))
				total += int(thing.get("price", 0))
			out = {"things": step.get("buy", []).size(), "highest_price": highest, "mixed": kinds.size() > 1, "moves": total}
		"give_change":
			var highest := 0
			var paid := 0
			var change := 0
			for sale: Dictionary in step.get("sales", []):
				var given := 0
				for coin: Variant in sale.get("paid", []):
					given += int(coin)
				highest = maxi(highest, int(sale.get("price", 0)))
				paid = maxi(paid, given)
				change += given - int(sale.get("price", 0))
			out = {"sales": step.get("sales", []).size(), "highest_price": highest, "paid": paid, "moves": change}
		"tens_and_ones":
			var number := int(step.get("number", 0))
			var by := int(step.get("by", 0))
			var mode := str(step.get("mode", "count"))
			var lay := {"count": number, "add": by}.get(mode, number / 10 + number % 10) as int
			out = {"mode": mode, "number": number, "by": by, "changes": mode in ["add", "take"], "moves": (lay if mode == "count" else lay / 10 + lay % 10) + 1}
		"set_clock":
			out = {"mode": str(step.get("mode", "set")), "rests": int(step.get("step", 30)), "moves": 1}
		"share_loaf":
			var orders: Array = step.get("orders", [])
			out = {"parts": int(step.get("cuts", [step.get("parts", 4)]).max()), "orders": orders.size(), "chooses_cut": step.has("cuts"), "asks_left": step.has("left"),
				"moves": orders.size() * 2 + (1 if step.has("cuts") else 0) + (1 if step.has("left") else 0)}
		"plant_rows":
			var rows := int(step.get("rows", 2))
			var each := int(step.get("each", 5))
			var finds := step.has("total")
			var ways := int(step.get("ways", 1))
			out = {"rows": 0 if finds else rows, "each": 0 if finds else each, "total": int(step.total) if finds else rows * each, "finds_rows": finds, "writes": not finds and bool(step.get("write", true)), "moves": ways if finds else 2}
		"cut_timber":
			var n: int = step.get("cuts", []).size()
			out = {"pieces": n, "length": int(step.get("length", 60)), "writes": bool(step.get("write", false)), "moves": n + (1 if step.get("write", false) else 0)}
		"spend_well":
			var n := maxi(int(step.get("at_least", 0)), step.get("need", []).size())
			var writes := not str(step.get("write", "left")).is_empty()
			out = {"purse": int(step.get("purse", 20)), "needs": step.get("need", []).size(), "writes": writes, "moves": n + (1 if writes else 0)}
		"read_and_find":
			var n: int = step.get("questions", []).size()
			out = {"questions": n, "table": step.has("rows"), "moves": n}
		"story_figures":
			var n: int = step.get("segments", []).size()
			out = {"parts": n, "moves": n}
	return out


## Whether a rule's "when" fits these facts.
static func fits(when: Dictionary, facts: Dictionary) -> bool:
	for key: String in when:
		if not facts.has(key):
			return false
		var want: Variant = when[key]
		var is_value: Variant = facts[key]
		if want is Dictionary:
			if want.has("at_least") and float(is_value) < float(want["at_least"]):
				return false
			if want.has("at_most") and float(is_value) > float(want["at_most"]):
				return false
		elif want is bool or is_value is bool:
			if not (want is bool and is_value is bool and want == is_value):
				return false
		elif want != is_value and not (want is float and is_value is int and int(want) == is_value):
			return false
	return true
