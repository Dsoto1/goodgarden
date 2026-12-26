extends "res://scripts/ui/academy/academy_page.gd"
## What the next morning letter makes of the plan. The game brings it by
## itself; a parent only looks. args: id (one thing, whenever it is planned).

const Link := preload("res://scripts/academy/garden_link.gd")


func build() -> void:
	title = "Morning letter"
	var alone: bool = args.has("id")
	var told: Array = Link.told(child.facts)
	var item: Dictionary = plan.items.get(args.id, {}) if alone else Letter.next(plan, Dates.today(), told.slice(1))
	if item.is_empty():
		small(card(), "Nothing from the schedule is waiting for the next letter.")
		return
	var says := card("Added to the letter")
	own_words(says, Letter.words(item), "LetterLabel").name = "LetterWords"
	foot("Preview letter", _see.bind(item), "See")
	small(says, tr("%s has seen this today.") % child.name if item.state == "planned" and item.id in told else _when(item) if alone else tr("%s sees this in the next letter. Other lessons for the day follow one at a time.") % child.name).name = "When"


func _see(item: Dictionary) -> void:
	var letter: InvitationCard = desk.storybook(InvitationCard.new())
	desk.add_child(letter)
	letter.show_preview(Letter.letter_from(child.day), item)


func _when(item: Dictionary) -> String:
	if item.date.is_empty():
		return tr("Unscheduled lessons don’t appear in a letter.")
	if item.how == "suggested" and plan.mode == "village":
		return tr("With Free play, optional lessons don’t appear in a letter. Choose Assigned or Together.")
	if item.state != "planned":
		return tr("This is already completed or skipped.")
	return tr("Can appear in a letter from %s.") % Dates.words(item.date)
