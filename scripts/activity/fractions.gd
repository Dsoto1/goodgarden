extends RefCounted
## Parts of a whole, in words and as they are written.

const NAMES := {2: ["half", "halves"], 3: ["third", "thirds"], 4: ["quarter", "quarters"], 5: ["fifth", "fifths"], 6: ["sixth", "sixths"], 8: ["eighth", "eighths"], 10: ["tenth", "tenths"], 12: ["twelfth", "twelfths"]}


## "3/4" -> (3, 4)
static func read(written: String) -> Vector2i:
	return Vector2i(int(written.get_slice("/", 0)), maxi(1, int(written.get_slice("/", 1))))


## "one half", "three quarters", "the whole"
static func say(part: Vector2i) -> String:
	if part.x == part.y:
		return TranslationServer.translate("the whole")
	if part.x == 0:
		return TranslationServer.translate("nothing")
	return "%s %s" % [ActivityStep.number_word(part.x), parts(part.y, part.x)]


## "quarter" for one, "quarters" for more.
static func parts(of: int, many := 2) -> String:
	return TranslationServer.translate(NAMES.get(of, ["part", "parts"])[0 if many == 1 else 1])


static func same(a: Vector2i, b: Vector2i) -> bool:
	return a.x * b.y == b.x * a.y


## One number over the other, with a line between, around `middle`.
static func draw(ci: CanvasItem, part: Vector2i, middle: Vector2, size: int, ink: Color) -> void:
	var font := UiStyle.font()
	var wide := maxf(font.get_string_size(str(part.x), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, font.get_string_size(str(part.y), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + 10.0
	ci.draw_string(font, middle + Vector2(-60, -size * .17), str(part.x), HORIZONTAL_ALIGNMENT_CENTER, 120, size, ink)
	ci.draw_string(font, middle + Vector2(-60, size * .85), str(part.y), HORIZONTAL_ALIGNMENT_CENTER, 120, size, ink)
	ci.draw_line(middle - Vector2(wide / 2.0, 0), middle + Vector2(wide / 2.0, 0), ink, maxf(2.0, size * .07), true)
