extends RefCounted
## What a board asks of a child, in the words a grown-up would use. Read from
## the board's own settings, so a job that is laid differently at another level
## also tells the parents something different.


## One line per board, each only once: ["multiplication: 6 × 4", …].
static func of(steps: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for cfg: Variant in steps:
		var line := said(cfg) if cfg is Dictionary else ""
		if not line.is_empty() and not line in out:
			out.append(line)
	return out


static func said(cfg: Dictionary) -> String:
	match str(cfg.get("primitive", "")):
		"count_into_slots":
			match str(cfg.get("ask", "")):
				"times": return "multiplication: %d × %d" % [int(cfg.get("slots", 4)), int(cfg.get("per_slot", 3))]
				"sum": return "adding equal groups"
				"count": return "writing how many altogether"
		"share_equally":
			if cfg.get("ask", false):
				return "division with some left over" if cfg.get("leftover", false) else "division: %d ÷ %d" % [int(cfg.get("total", 12)), int(cfg.get("plates", 3))]
		"give_change":
			var most := 0
			for sale: Dictionary in cfg.get("sales", []):
				most = maxi(most, int(sale.get("paid", [5]).reduce(func(sum: int, coin: Variant) -> int: return sum + int(coin), 0)))
			return "giving change from %d" % most
		"plant_rows":
			return "finding equal rows for %d" % int(cfg.total) if cfg.has("total") else "multiplication in rows: %d × %d" % [int(cfg.get("rows", 2)), int(cfg.get("each", 5))]
		"tens_and_ones":
			return {"count": "bundling tens and ones", "make": "tens and ones in a number", "add": "adding with tens and ones", "take": "taking away with tens and ones"}.get(cfg.get("mode", "count"), "")
		"set_clock":
			if str(cfg.get("mode", "set")) in ["later", "long"]:
				return "how much time has passed"
			return {60: "telling the hour", 30: "telling time to the half hour", 15: "telling time to the quarter hour"}.get(int(cfg.get("step", 30)), "telling time to five minutes")
		"share_loaf":
			return "fractions: how to cut, and what is left" if cfg.has("cuts") else "fractions of a whole"
		"cut_timber":
			return "measuring in inches, and what is left" if cfg.get("write", false) else "measuring in inches"
		"spend_well": return "planning what to buy with %d coins" % int(cfg.get("purse", 20))
		"read_and_find": return "reading a table to find an answer" if cfg.has("rows") else "reading a letter to find an answer"
	return ""
