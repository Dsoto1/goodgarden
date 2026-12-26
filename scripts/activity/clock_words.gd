extends RefCounted
## The time as people say it, and as it is written. Times are minutes after
## twelve on the face of a clock (0 to 719).

const ROUND := 720


## "3:30" or "15:30" -> minutes on the face.
static func read(written: String) -> int:
	return posmod(int(written.get_slice(":", 0)) * 60 + int(written.get_slice(":", 1)), ROUND)


static func figures(at: int) -> String:
	at = posmod(at, ROUND)
	return "%d:%02d" % [12 if at < 60 else at / 60, at % 60]


static func _hour(h: int) -> String:
	h = posmod(h, 12)
	return ActivityStep.number_word(12 if h == 0 else h)


## "half past three", "ten to four", "three o'clock".
static func say(at: int) -> String:
	at = posmod(at, ROUND)
	var h := at / 60
	var m := at % 60
	if m == 0:
		return TranslationServer.translate("%s o'clock") % _hour(h)
	if m == 30:
		return TranslationServer.translate("half past %s") % _hour(h)
	if m == 15:
		return TranslationServer.translate("quarter past %s") % _hour(h)
	if m == 45:
		return TranslationServer.translate("quarter to %s") % _hour(h + 1)
	if m % 5 != 0:
		return TranslationServer.translate("%s minutes past %s") % [ActivityStep.number_word(m), _hour(h)]
	if m < 30:
		return TranslationServer.translate("%s past %s") % [ActivityStep.number_word(m), _hour(h)]
	return TranslationServer.translate("%s to %s") % [ActivityStep.number_word(60 - m), _hour(h + 1)]


## How long: "45 minutes", "1 hour", "2 hours and 15 minutes".
static func lasting(minutes: int) -> String:
	var h := minutes / 60
	var m := minutes % 60
	var hours: String = TranslationServer.translate("1 hour") if h == 1 else TranslationServer.translate("%d hours") % h
	if h == 0:
		return TranslationServer.translate("%d minutes") % m
	return hours if m == 0 else TranslationServer.translate("%s and %d minutes") % [hours, m]
