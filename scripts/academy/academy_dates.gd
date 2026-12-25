extends RefCounted
## Real calendar days for the Parent Academy, as "2026-12-28" strings.
##
## A garden day is something else: a child may play three of them in one
## afternoon, or spread one over a week. Nothing here ever turns one into the
## other; where both appear, a garden day is always called "garden day 12".

const SECONDS := 86400
const WEEKDAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

## Tests and the preview set a fixed date; otherwise the device's calendar counts.
static var today_override := ""


static func today() -> String:
	return today_override if not today_override.is_empty() else Time.get_date_string_from_system()


## Checked by hand: the engine reports an error for a date that doesn't exist.
static func valid(value: Variant) -> bool:
	if not value is String or value.length() != 10 or value[4] != "-" or value[7] != "-":
		return false
	var parts: PackedStringArray = value.split("-")
	if parts.size() != 3 or not (parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int()):
		return false
	var year := int(parts[0])
	var month := int(parts[1])
	return year >= 2000 and year < 2200 and month >= 1 and month <= 12 and int(parts[2]) >= 1 and int(parts[2]) <= days_in(year, month)


static func days_in(year: int, month: int) -> int:
	if month == 2:
		return 29 if (year % 4 == 0 and year % 100 != 0) or year % 400 == 0 else 28
	return 30 if month in [4, 6, 9, 11] else 31


static func _number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date)) / SECONDS


static func add(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time((_number(date) + days) * SECONDS)


## How many days from `a` to `b` (negative when `b` is earlier).
static func between(a: String, b: String) -> int:
	return _number(b) - _number(a)


## 0 is Monday, 6 is Sunday.
static func weekday(date: String) -> int:
	return posmod(_number(date) + 3, 7) # 1 January 1970 was a Thursday


## The first day of the week `date` is in, for weeks that begin on `first`.
static func week_start(date: String, first := 0) -> String:
	return add(date, -posmod(weekday(date) - first, 7))


static func month_start(date: String) -> String:
	return date.left(8) + "01"


static func add_months(date: String, months: int) -> String:
	var n := int(date.left(4)) * 12 + int(date.substr(5, 2)) - 1 + months
	return "%04d-%02d-01" % [n / 12, n % 12 + 1]


## "Monday 28 December"
static func words(date: String) -> String:
	return "%s %d %s" % [WEEKDAYS[weekday(date)], int(date.right(2)), MONTHS[int(date.substr(5, 2)) - 1]]


## "28 Dec"
static func short(date: String) -> String:
	return "%d %s" % [int(date.right(2)), MONTHS[int(date.substr(5, 2)) - 1].left(3)]


static func month_words(date: String) -> String:
	return "%s %s" % [MONTHS[int(date.substr(5, 2)) - 1], date.left(4)]
