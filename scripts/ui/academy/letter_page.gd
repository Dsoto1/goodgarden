extends "res://scripts/ui/academy/academy_page.gd"
## What the child would hear of today's plan, and the button that puts it into
## the next morning letter. args: id (one thing instead of today's).

const DayPlanCard := preload("res://scripts/ui/academy/day_plan_card.gd")


func build() -> void:
	title = "The morning letter"
	icon = "letter"
	var today := Dates.today()
	var plans := Letter.today(plan, today, not papers.rest.is_learning(today))
	if args.has("id"):
		plans = {"next": plan.items.get(args.id, {}), "also": []}
	if plans.next.is_empty():
		words(self, tr("%s hears nothing from the plan today. The letter from the valley comes as always.") % child.name)
		return
	words(self, "A child gets one invitation. The rest waits until they ask, and nothing is ever counted or missed.", "SmallLabel")
	var note := card(self, Color("e9f2df"))
	words(note, "A little note from home", "SmallLabel")
	own_words(note, Letter.words(plans.next), "LetterLabel").name = "LetterWords"
	var do := flow()
	tap(do, tr("See it as %s would") % child.name, child.icon, func() -> void:
		var seen := DayPlanCard.new()
		desk.add_child(seen)
		seen.show_plan(plans)).name = "See"
	var no := Letter.why_not(plans.next, child)
	var send := tap(do, "Put it in the next letter", "letter", func() -> void:
		desk.say(tr("It comes with the next weekday letter %s opens.") % child.name if Letter.offer(plans.next, child) else tr("This couldn’t go into the letter."))
		desk.redraw(), true)
	send.name = "Send"
	send.disabled = not no.is_empty()
	if not no.is_empty():
		words(self, no, "SmallLabel").name = "WhyNot"
	else:
		words(self, "It comes with the next weekday letter in the garden, whichever real day that is. You can change it under Letters in the Parent Garden.", "SmallLabel")
