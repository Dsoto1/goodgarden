class_name Almanac
extends RefCounted
## What the child's calendar knows about each day: which season it falls in
## and how far through, what is happening, and how many sleeps away it is.
## CalendarPanel and the wall calendar in the cottage both draw from here.
##
## The calendar looks ahead only to the end of next week. This week's days
## are named, next week's are a faint picture of what is coming, and nothing
## later is hinted at. A place the child can't visit yet is mentioned only
## when its road is about to open, and by name only in the week it does.
## Nothing here is a task or a score: a day that passed is never "missed".

const Route := preload("res://scripts/world/parade_route.gd")
const Company := preload("res://scripts/world/parade_company.gd")

const WEEK := 7
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
## A small flower or leaf for a day that left nothing in the journal.
const KEEPSAKES := {"Spring": "flower", "Summer": "sun", "Autumn": "leaf", "Winter": "snowflake"}
## Pictures a day's own "event" may use, beside the ones a job may use.
const EVENT_ICONS := ["lantern", "picnic", "kite", "snowman", "chapel"]
const SHORT_NAMES := {"monday": "Mon", "tuesday": "Tue", "wednesday": "Wed", "thursday": "Thu", "friday": "Fri", "saturday": "Sat", "sunday": "Sun"}

enum { PAST, TODAY, AHEAD, NEXT_WEEK, HIDDEN }


# --- Which days, and when ------------------------------------------------------

static func monday(day: int) -> int:
	return day - (day - 1) % WEEK


static func this_week() -> Array[int]:
	return _week_from(monday(Days.current_day))


static func next_week() -> Array[int]:
	return _week_from(monday(Days.current_day) + WEEK)


static func _week_from(first: int) -> Array[int]:
	var out: Array[int] = []
	for k in WEEK:
		out.append(first + k)
	return out


## Where a day stands from today: PAST, TODAY, AHEAD (later this week),
## NEXT_WEEK or HIDDEN (further off, so the calendar doesn't show it).
static func when(day: int) -> int:
	if day < Days.current_day:
		return PAST
	if day == Days.current_day:
		return TODAY
	var end := monday(Days.current_day) + WEEK * 2 - 1
	if day > end:
		return HIDDEN
	return NEXT_WEEK if day > end - WEEK else AHEAD


## A child counts in sleeps: the season moves on only when they rest.
static func sleeps(day: int) -> int:
	return maxi(0, day - Days.current_day)


static func short_name(day: int) -> String:
	return TranslationServer.translate(SHORT_NAMES[Days.weekday(day)])


# --- The seasons ---------------------------------------------------------------

static func season(day: int) -> String:
	return str(Content.get_day(day).get("season", "Spring"))


## How far round the year `day` is, from 0 (the first day of spring) to 4
## (the last of winter). Each season is as long as its own run of days.
static func year_position(day: int) -> float:
	var name := season(day)
	var index := maxi(0, SEASONS.find(name))
	if not Content.days.has(day):
		# Past the written days it stays spring: drift slowly on.
		return index + fmod(maxf(0.0, day - _last_written() - 1.0), 84.0) / 84.0
	var first := day
	while Content.days.has(first - 1) and first > 1 and season(first - 1) == name:
		first -= 1
	var last := day
	while Content.days.has(last + 1) and season(last + 1) == name:
		last += 1
	return index + (day - first + 0.5) / float(last - first + 1)


static func _last_written() -> int:
	var last := 0
	for d: int in Content.days:
		last = maxi(last, d)
	return last


# --- What is happening ---------------------------------------------------------

## "rain", "snowflake" or "" (the pictures the weather uses).
static func weather(day: int) -> String:
	if Christmas.on() or bool(Content.get_day(day).get("snowfall", false)):
		return "snowflake"
	return "rain" if Days.raining(day) else ""


## Everything the calendar can say about a day, the most special first, each
## {"icon", "text", "big"}. A "big" one gets bunting: a festival, a new road,
## Saturday with friends.
static func happenings(day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if when(day) == HIDDEN:
		return out
	var def := Content.get_day(day)
	var event: Dictionary = def.get("event", {})
	if not event.is_empty():
		out.append(_one(str(event.get("icon", "flag")), TranslationServer.translate(str(event.get("name", ""))), true))
	var road := opening(day)
	if not road.is_empty():
		var named := TranslationServer.translate("The road to %s opens!") % place_name(road)
		out.append(_one("road", TranslationServer.translate("A new road opens!") if when(day) == NEXT_WEEK else named, true))
	var prize := Route.prize(day)
	if not prize.is_empty():
		if not World.is_open(prize):
			out.append(_one("flag", TranslationServer.translate("A parade that can open a new road"), true))
		elif when(day) == TODAY:
			out.append(_one("road", TranslationServer.translate("The road to %s is open!") % place_name(prize), true))
	match Days.weekday(day):
		"saturday":
			_saturday(day, out)
		"sunday":
			# The long table is only laid on a dry Sunday (see SundayLunch).
			var words := "Chapel, and a quiet rest" if Days.raining(day) else "Chapel, and lunch together"
			out.append(_one("chapel", TranslationServer.translate(words), false))
		_:
			var job := main_job(day)
			if not job.is_empty() and event.is_empty():
				out.append(_one(str(job["icon"]), _with_place(job), false))
			elif out.is_empty():
				out.append(_one("sun", TranslationServer.translate("A free day"), false))
	return out


static func _saturday(day: int, out: Array[Dictionary]) -> void:
	match SaturdayFun.event_for(day):
		"picnic":
			out.append(_one("picnic", TranslationServer.translate("A picnic by the pond"), true))
		"kites":
			out.append(_one("kite", TranslationServer.translate("Kites on the hill"), true))
		"snowman":
			out.append(_one("snowman", TranslationServer.translate("A snowman to build"), true))
		_:
			if day in Company.FEASTS:
				out.append(_one("flag", TranslationServer.translate("The big festival parade"), true))
			else:
				out.append(_one("sun", TranslationServer.translate("A free day to play"), false))


static func _one(icon: String, text: String, big: bool) -> Dictionary:
	return {"icon": icon, "text": text, "big": big}


## The letter's main job on `day` ({} when there is no letter with work).
static func main_job(day: int) -> Dictionary:
	if not Content.days.has(day):
		return {}
	var letter := Content.get_invitation(str(Content.get_day(day).get("invitation", "")))
	var tasks: Array = letter.get("tasks", [])
	return tasks[0] if not tasks.is_empty() else {}


## "Plant beans, in Miss Miriam's garden", without the travel advice some
## places carry ("(take the map)").
static func _with_place(job: Dictionary) -> String:
	var words := TranslationServer.translate(str(job.get("text", "")))
	var place := str(job.get("where", "")).get_slice(" (", 0).strip_edges()
	return words if place.is_empty() else words + ", " + TranslationServer.translate(place)


## The place beyond the valley whose road opens on the morning of `day` ({}
## for none). A road a parade already opened isn't announced again.
static func opening(day: int) -> Dictionary:
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if entry.get("world_map", false) and opening_day(entry) == day and not World.earned_road(entry):
			return entry
	return {}


## "the Lake" for the middle of a sentence, "Bellhaven" as it is.
static func place_name(entry: Dictionary) -> String:
	var name := TranslationServer.translate(str(entry.get("name", "")))
	return "the " + name.substr(4) if name.begins_with("The ") else name


## The day a place opens (0 when it isn't set by the calendar).
static func opening_day(entry: Dictionary) -> int:
	var conditions: Array = entry.get("open_when", [])
	if conditions.size() != 1 or not entry.get("reachable", true):
		return 0
	return int((conditions[0] as Dictionary).get("day_at_least", 0))


## True for a closed place whose road opens within the weeks the calendar
## shows, so the map may show it faintly too.
static func opens_soon(entry: Dictionary) -> bool:
	return when(opening_day(entry)) in [AHEAD, NEXT_WEEK]


## A day worth looking forward to.
static func is_big(day: int) -> bool:
	return happenings(day).any(func(h: Dictionary) -> bool: return h["big"])


## The next treat the calendar shows, this week or next (0 for none).
static func next_treat() -> int:
	for day in this_week() + next_week():
		if day > Days.current_day and is_big(day):
			return day
	return 0


# --- What the child did --------------------------------------------------------

## The pictures of what the child did on `day`, from the journal: the stamps
## the work left, then anything found, each picture once.
static func stamps(day: int) -> Array[String]:
	var out: Array[String] = []
	for wanted: String in ["work", "found"]:
		for e in Journal.entries_for_day(day):
			if e.get("kind") != wanted:
				continue
			var details: Variant = e.get("details")
			var icon := str(details["stamp"]) if details is Dictionary and details.has("stamp") else JournalPanel.postcard_icon(e)
			if not icon in out:
				out.append(icon)
	return out


## Two lines of the child's own journal for `day`, in their own voice.
static func memories(day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wanted: String in ["work", "found"]:
		for e in Journal.entries_for_day(day):
			if e.get("kind") == wanted and out.size() < 2:
				var details: Variant = e.get("details")
				var icon := str(details["stamp"]) if details is Dictionary and details.has("stamp") else JournalPanel.postcard_icon(e)
				out.append(_one(icon, DoneSeal.first_sentence(str(e["text"])), false))
	return out


# --- What the calendar shows and says --------------------------------------------

## The day's picture on its square.
static func picture(day: int) -> String:
	if when(day) == PAST:
		var kept := stamps(day)
		return kept[0] if not kept.is_empty() else str(KEEPSAKES.get(season(day), "flower"))
	var list := happenings(day)
	return str(list[0]["icon"]) if not list.is_empty() else ""


static func heading(day: int) -> String:
	var name := Days.weekday_name(day)
	match when(day):
		PAST:
			return TranslationServer.translate("What I did on %s") % name
		TODAY:
			return TranslationServer.translate("Today is %s") % name
		AHEAD:
			if sleeps(day) == 1:
				return TranslationServer.translate("Tomorrow is %s") % name
			return TranslationServer.translate("%s is %d sleeps away") % [name, sleeps(day)]
		NEXT_WEEK:
			if sleeps(day) == 1:
				return TranslationServer.translate("Tomorrow is %s") % name
			return TranslationServer.translate("Next %s is %d sleeps away") % [name, sleeps(day)]
	return ""


## The lines under the heading, three at most, each {"icon", "text"}.
static func lines(day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match when(day):
		HIDDEN:
			return out
		PAST:
			out = memories(day)
			if out.is_empty():
				out.append(_one(str(KEEPSAKES.get(season(day), "flower")), TranslationServer.translate("A quiet day in the garden."), false))
			return out
		TODAY:
			var next := TodaysWork.next_in(TodaysWork.today())
			if Invitations.has_unread():
				out.append(_one("letter", TranslationServer.translate("A letter is waiting by the door."), false))
			elif TodaysWork.all_done():
				out.append(_one("yes", TranslationServer.translate("Today's work is done. Time to play!"), false))
			elif not next.is_empty():
				out.append(_one(str(next["icon"]), _with_place(next), false))
			# The letter has the day's work, so beside it name only the treats.
			var working := not out.is_empty() and Days.weekday(day) not in ["saturday", "sunday"]
			for h in happenings(day):
				if h["big"] or not working:
					out.append(h)
		_:
			out = happenings(day)
	var sky := weather(day)
	if not sky.is_empty() and out.size() < 3:
		var words := {"rain": ["Rain is falling today.", "Rain is on its way."], "snowflake": ["Snow is falling today.", "Snow is on its way."]}
		out.append(_one(sky, TranslationServer.translate(str(words[sky][0 if when(day) == TODAY else 1])), false))
	return out.slice(0, 3)


## The same, as one thing to read aloud.
static func spoken(day: int) -> String:
	var parts := PackedStringArray([heading(day) + "."])
	for line in lines(day):
		var words := str(line["text"])
		parts.append(words if words.right(1) in [".", "!", "?"] else words + ".")
	return " ".join(parts)
