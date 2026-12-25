extends RefCounted
## The contract between a parent's plan and the child's morning letter.
##
## The letter, its three jobs and the garden's own days stay as they are. A
## plan may add one thing: a little note from home, in the parent's own words.
##
##   today(plan, date) -> {next, also}
##     next   the one invitation to offer now, or {}
##     also   what else there is today, for a child who asks
##   words(item) -> String      exactly what the parent wrote, or a plain line
##   offer(item, child) -> bool puts it into the existing notes from home
##
## Rules it keeps, whoever calls it:
##  - One invitation at a time. The rest waits behind a question.
##  - Nothing about work left over from another day. No counts, no "still".
##  - In Village Life the plan says nothing to the child by itself.
##  - A day kept free is free: whatever stands on it is only a suggestion.
##
## `offer` uses family_letters.gd, which is in the game today: the note comes
## with the next weekday letter the child opens. That is a garden day, not a
## date, so a parent sends it by hand. For a letter that follows the calendar
## by itself, the letter card would ask `today` when it opens; see "Morning
## letter" in docs/design/PARENT_ACADEMY.md.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Letters := preload("res://scripts/family_letters.gd")
const Paths := preload("res://scripts/family_controls/learning_paths.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

## How many other things a child is shown at once.
const ALSO := 3


static func today(plan: Plan, date: String, free := false) -> Dictionary:
	var out := {"next": {}, "also": []}
	if plan.mode == "village":
		return out
	var ahead := plan.on(date).filter(func(i: Dictionary) -> bool: return i.state == "planned")
	if not free:
		for item: Dictionary in ahead:
			if item.how != "suggested":
				out.next = item
				break
	if out.next.is_empty() and not ahead.is_empty():
		out.next = ahead[0]
	out.also = ahead.filter(func(i: Dictionary) -> bool: return i.id != out.next.id).slice(0, ALSO)
	return out


static func words(item: Dictionary) -> String:
	if not item.words.is_empty():
		return item.words
	var together: bool = item.how == "guided"
	if item.lesson.is_empty():
		return ("Come find me when you're ready: %s" if together else "If you like, today: %s") % item.title
	if Registry.lesson(item.lesson).get("quiet", false):
		return ("Shall we look at “%s” together?" if together else "“%s” is on the shelf in the chapel, if you like.") % item.title
	return ("Come find me when you're ready for “%s”. We'll do it together." if together else "If you like, try “%s” today.") % item.title


## Why this can't go into the letter now, in words for the parent. "" if it can.
static func why_not(item: Dictionary, child: Dictionary) -> String:
	if not child.open:
		return "Open %s’s garden first. A note can only be put into the letter of the garden that is open." % child.name
	if words(item).length() > Letters.LENGTH:
		return "These words are too long for a letter."
	if Letters.pending().size() >= Letters.LIMIT or Letters.next_day(Letters.pending().size()) == 0:
		return "There is no letter free for another note."
	if words(item) in Letters.pending():
		return "This note is already waiting for the next letter."
	if item.how != "guided" and item.words.is_empty() and not item.lesson.is_empty() and not findable(item.lesson):
		return "This work isn’t waiting in the valley today, so a child who went looking wouldn’t find it. Write your own words for it, choose “With me”, or do it together from here."
	return ""


## Whether the child could walk to this work now in the open garden.
static func findable(lesson: String) -> bool:
	var day := Days.current_day
	return Paths._pool(day).any(func(e: Dictionary) -> bool: return e.id == lesson and e.day == day) or (Registry.lesson(lesson).get("quiet", false) and lesson in Days.definition().get("chapel", []))


## Adds the words to the open garden's notes from home, letter for letter.
static func offer(item: Dictionary, child: Dictionary) -> bool:
	return why_not(item, child).is_empty() and Letters.write(words(item))
