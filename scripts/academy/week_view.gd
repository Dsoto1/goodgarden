extends RefCounted
## One child's week in the garden, for the grown-ups' overview: days played,
## work finished, letters read. Counts only, never a score, and a Bible story
## or a prayer is only named, never counted as work.
##
## It works from a journal and a garden day, so it can tell of a child whose
## garden is closed as well (academy_family.gd reads that without opening it).


## The garden week `today` is in: its first day and today.
static func span(today: int) -> Vector2i:
	return Vector2i(((today - 1) / 7) * 7 + 1, today)


static func stats(entries: Array, today: int) -> Dictionary:
	var days := span(today)
	var played := {}
	var out := {"week": (days.x - 1) / 7 + 1, "of_days": days.y - days.x + 1, "work": 0, "letters": 0, "found": 0, "favourite": ""}
	var stories := PackedStringArray()
	var kinds := {}
	for e: Dictionary in entries:
		var d := int(e.get("day", 0))
		if d < days.x or d > days.y:
			continue
		played[d] = true
		var ref := str(e.get("ref", ""))
		match str(e.get("kind", "")):
			"invitation":
				out.letters += 1
			"work":
				var def := Content.get_activity(ref)
				if def != null and def.ends_quietly():
					if def.is_reflection() and not stories.has(def.title):
						stories.append(def.title)
					continue
				out.work += 1
				if def != null:
					kinds[ref] = int(kinds.get(ref, 0)) + 1
			"found":
				if not ref.begins_with("star_"):
					out.found += 1
	out["days"] = played.size()
	out["stories"] = stories
	var best := 0
	for id: String in kinds:
		if int(kinds[id]) > best:
			best = int(kinds[id])
			out.favourite = Content.get_activity(id).title
	return out


## Every lesson a child has finished, the last one first, as ids.
## `progress` is academy_family.gd's.
static func finished(progress: Dictionary) -> Array:
	var done := progress.keys().filter(func(id: String) -> bool: return int(progress[id].get("times", 0)) > 0)
	done.sort_custom(func(a: String, b: String) -> bool:
		var x := int(progress[a].get("last_day", 0))
		var y := int(progress[b].get("last_day", 0))
		return x > y if x != y else a < b)
	return done
