extends RefCounted
## Which real days a family learns on. Monday to Friday until they say
## otherwise; any day can be kept free. A free day never blocks anything: it
## only tells the planner where not to put things by itself.

const Dates := preload("res://scripts/academy/academy_dates.gd")

var learning: Array = [0, 1, 2, 3, 4] # weekdays, 0 = Monday
var free: Array = [] # dates kept free: holidays, birthdays, a day at the sea
var first := 0 # the day a week begins on: 0 Monday, 6 Sunday


func is_learning(date: String) -> bool:
	return Dates.weekday(date) in learning and not date in free


## `date` itself or the first learning day after it. After a year without
## one (every weekday is switched off) the date stays as it is.
func next(date: String) -> String:
	for n in 366:
		var day := Dates.add(date, n)
		if is_learning(day):
			return day
	return date


func set_weekday(day: int, on: bool) -> void:
	if on and not day in learning:
		learning.append(day)
		learning.sort()
	elif not on:
		learning.erase(day)


func set_free(date: String, on: bool) -> void:
	if on and not date in free:
		free.append(date)
		free.sort()
	elif not on:
		free.erase(date)


func week_of(date: String) -> Array:
	var start := Dates.week_start(date, first)
	return range(7).map(func(n: int) -> String: return Dates.add(start, n))
