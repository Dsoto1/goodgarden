extends RefCounted
## How a day draws to its end. Once the day's work is done there is free play:
## first in daylight, then the sun goes down, the evening stays golden for a
## while and the night comes slowly after it. Nothing closes and nobody is
## sent to bed; the light and a glow on the bed say it. A day without work is
## free play from the morning on.
##
## Only play counts: menus, boards and letters stop the clock. It is kept in
## the garden (PLAYED), so a child who comes back finds the same light.

const PLAYED := "valley.free_play" # {"day": int, "seconds": float}

## Seconds of play. (A free day has more of the day.)
const AFTERNOON := 240.0
const FREE_DAY := 420.0
const SUNSET := 80.0
const GOLDEN := 220.0
const NIGHTFALL := 200.0


static func daylight(free_day: bool) -> float:
	return FREE_DAY if free_day else AFTERNOON


## 0 by day, 1 in the golden evening and after it.
static func evening(played: float, free_day: bool) -> float:
	return smoothstep(0.0, 1.0, (played - daylight(free_day)) / SUNSET)


## 0 until the golden evening is over, 1 when the night is there.
static func night(played: float, free_day: bool) -> float:
	return smoothstep(0.0, 1.0, (played - golden_until(free_day)) / NIGHTFALL)


## How many of the lamps and windows are lit, from the first (0) to the last (1):
## they come on one by one while the evening is golden.
static func lamps(played: float, free_day: bool) -> float:
	return clampf((played - daylight(free_day) - SUNSET * 0.35) / (SUNSET + GOLDEN), 0.0, 1.0)


static func golden_from(free_day: bool) -> float:
	return daylight(free_day) + SUNSET


static func golden_until(free_day: bool) -> float:
	return golden_from(free_day) + GOLDEN


static func over(free_day: bool) -> float:
	return golden_until(free_day) + NIGHTFALL


## Free play kept for today, or -1 when none has begun.
static func kept(day: int) -> float:
	var value: Variant = WorldState.get_fact(PLAYED)
	if value is Dictionary and int(value.get("day", -1)) == day:
		return maxf(0.0, float(value.get("seconds", 0.0)))
	return -1.0


static func keep(day: int, seconds: float) -> void:
	WorldState.note_fact(PLAYED, {"day": day, "seconds": snappedf(seconds, 0.1)})
