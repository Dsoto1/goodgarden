extends RefCounted
## An optional daily playtime limit for one child, kept in their own garden
## (WorldState "family.controls.*"), so siblings each have their own. Off by
## default. Time counts per calendar day on this device; a grown-up can add
## a little more for today only.

const LIMIT := "family.controls.limit_minutes"
const PLAYED := "family.controls.played_today" # {"date": "YYYY-MM-DD", "seconds": float}
const EXTRA := "family.controls.extra_today" # {"date": "YYYY-MM-DD", "minutes": int}
const OPTIONS := [0, 20, 30, 45, 60, 90]
const EXTENSIONS := [10, 20]

## Tests set a fixed date; the game uses the device's own calendar.
static var date_override := ""


## WorldState compares a new value with the old one, which fails when a
## damaged save holds another type. Clear it first so the choice still sticks.
static func store(key: String, value: Variant) -> void:
	if WorldState.has_fact(key) and typeof(WorldState.get_fact(key)) != typeof(value):
		WorldState.clear_fact(key)
	WorldState.set_fact(key, value)


static func today() -> String:
	return date_override if not date_override.is_empty() else Time.get_date_string_from_system()


static func limit_minutes() -> int:
	var raw: Variant = WorldState.get_fact(LIMIT, 0)
	var m := int(raw) if (raw is int or raw is float) else 0
	return m if m in OPTIONS else 0


static func set_limit(minutes: int) -> void:
	if minutes in OPTIONS and minutes != limit_minutes():
		store(LIMIT, minutes)


static func is_on() -> bool:
	return limit_minutes() > 0


static func _for_today(key: String, field: String) -> float:
	var saved: Variant = WorldState.get_fact(key, {})
	if saved is Dictionary and str(saved.get("date", "")) == today():
		return maxf(0.0, float(saved.get(field, 0)))
	return 0.0


static func played_seconds() -> float:
	return _for_today(PLAYED, "seconds")


static func add_played(seconds: float) -> void:
	if seconds <= 0.0:
		return
	store(PLAYED, {"date": today(), "seconds": snappedf(played_seconds() + seconds, 0.1)})


static func extra_minutes() -> int:
	return int(_for_today(EXTRA, "minutes"))


static func grant_extra(minutes: int) -> void:
	if minutes > 0:
		store(EXTRA, {"date": today(), "minutes": extra_minutes() + minutes})


## Seconds left today (INF with no limit). `unsaved` is time counted but not
## yet written to the garden.
static func remaining_seconds(unsaved := 0.0) -> float:
	if not is_on():
		return INF
	return (limit_minutes() + extra_minutes()) * 60.0 - played_seconds() - unsaved


## How long before the end the child is told time is nearly up.
static func warning_lead() -> float:
	return 120.0 if limit_minutes() + extra_minutes() <= 20 else 300.0


## True when the gentle rest reminder would only repeat the limit's own
## warning: both are on and the reminder would come at or after it.
static func covers_rest_reminder(session_minutes: int) -> bool:
	if not is_on() or session_minutes <= 0:
		return false
	return session_minutes * 60.0 >= (limit_minutes() + extra_minutes()) * 60.0 - warning_lead()


## For the grown-ups' page: "12 of 30 minutes played today".
static func summary() -> String:
	if not is_on():
		return TranslationServer.translate("No limit: play time is not counted.")
	var total := limit_minutes() + extra_minutes()
	var used := mini(total, int(played_seconds() / 60.0))
	var line := TranslationServer.translate("%d of %d minutes played today.") % [used, total]
	if extra_minutes() > 0:
		line += " " + TranslationServer.translate("Includes %d extra minutes.") % extra_minutes()
	return line
