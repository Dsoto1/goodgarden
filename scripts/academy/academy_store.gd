extends RefCounted
## Reading values that may be damaged or come from another version. The papers
## themselves are kept by the garden (garden_link.gd); the Academy writes no
## files of its own.

## Written into every plan. Papers with a higher number are never written over.
const FORMAT := 1


static func newer(papers: Dictionary) -> bool:
	return number(papers.get("format"), 0, 1 << 30, 0) > FORMAT


static func text(value: Variant, limit: int) -> String:
	return value.strip_edges().left(limit) if value is String else ""


static func number(value: Variant, low: int, high: int, fallback: int) -> int:
	return clampi(int(value), low, high) if (value is int or (value is float and is_finite(value))) else fallback


static func one_of(value: Variant, choices: Array) -> String:
	return value if value is String and value in choices else choices[0]


static func strings(value: Variant, limit := 500) -> Array:
	var out := []
	for v: Variant in value if value is Array else []:
		if v is String and not v in out and out.size() < limit:
			out.append(v)
	return out


static func dictionaries(value: Variant) -> Array:
	return value.filter(func(v: Variant) -> bool: return v is Dictionary) if value is Array else []
