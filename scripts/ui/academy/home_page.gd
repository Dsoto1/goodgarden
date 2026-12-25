extends "res://scripts/ui/academy/academy_page.gd"
## What a parent sees first: today, what is still open, and where a child has
## been. Nothing here says a child is behind.

const MODES := {
	"village": "Village Life: %s chooses from the letter and the valley. Nothing here needs planning.",
	"guided": "Guided Garden: ideas from the subjects you chose, beside ordinary village life.",
	"homeschool": "Homeschool: you put the days together, as closely or as loosely as you like.",
}


func build() -> void:
	if child.is_empty():
		words(self, "There is no garden yet.", "HeadingLabel")
		words(self, "Start a garden for your child first. Then their plan and records can live here.")
		return
	_notice()
	var today := Dates.today()
	var due := plan.on(today)
	var box := card()
	head(box, tr("Today, %s") % Dates.words(today))
	words(box, tr(MODES[plan.mode]) % child.name if plan.mode == "village" else tr(MODES[plan.mode]), "SmallLabel")
	if due.is_empty():
		words(box, "Nothing is planned for today." if papers.rest.is_learning(today) else "A day kept free.")
	for item in due.slice(0, 4):
		item_row(box, item, false)
	if due.size() > 4:
		words(box, tr("And %d more.") % (due.size() - 4), "SmallLabel")
	var next := flow(box)
	tap(next, "Open the plan", "calendar", func() -> void:
		desk.day = today
		desk.go("plan"), true)
	tap(next, "Look for a lesson", "lens", func() -> void: desk.go("lessons"))
	if plan.mode != "village" and not due.is_empty():
		tap(next, tr("What %s would see") % child.name, "letter", func() -> void: desk.go("letter"))
	_still_open(today)
	_ideas()
	_been()


func _notice() -> void:
	var said := {
		"restored": "The newest copy of these papers couldn’t be read, so the one before it was opened. Please look whether the last change is there.",
		"damaged": "These papers couldn’t be read. The garden itself is fine. A new plan begins here.",
		"newer": "These papers were written by a newer version of the game. They can’t be changed here, so they stay safe.",
	}
	for status: String in [plan.status, papers.status]:
		if said.has(status):
			words(card(self, Color("fff0b8")), said[status])
			return


func _still_open(today: String) -> void:
	var old := plan.left_over(today)
	if old.is_empty():
		return
	var box := card()
	head(box, "Still open from another day")
	words(box, "Plans change, and that is fine. %s isn’t told about any of this." % child.name, "SmallLabel")
	for item in old.slice(0, 3):
		item_row(box, item, false)
	if old.size() > 3:
		words(box, tr("And %d more.") % (old.size() - 3), "SmallLabel")
	var next := flow(box)
	tap(next, tr("Move to %s") % day_words(papers.rest.next(today)), "next", func() -> void:
		plan.carry_on(today, papers.rest)
		desk.keep(plan, "Moved.")
		desk.redraw()).name = "CarryOn"
	tap(next, "Leave them open, without a day", "box", func() -> void:
		plan.leave_open(today)
		desk.keep(plan, "They wait in the open list.")
		desk.redraw()).name = "LeaveOpen"


func _ideas() -> void:
	if plan.mode == "village":
		return
	var some := ideas()
	if some.is_empty():
		return
	var box := card()
	head(box, tr("Ideas for %s") % child.name)
	words(box, "From the story ahead and work not tried yet, in the subjects you chose." if not plan.priorities.is_empty() else "From the story ahead and work not tried yet. Choose subjects under Choices.", "SmallLabel")
	for lesson in some:
		lesson_row(box, lesson)


func _been() -> void:
	var box := card()
	head(box, tr("Where %s has been") % child.name)
	words(box, "Lessons explored in the garden so far. Exploring something once isn’t the same as knowing it.", "SmallLabel")
	var g := grid(2, box)
	for s: Array in Registry.SUBJECTS:
		var n := Registry.find({"subject": s[0], "seen": "explored"}, child.progress).size()
		var b := tap(g, "%s\n%s" % [tr(s[1]), tr("%d explored") % n if n > 0 else tr("still ahead")], s[2], func() -> void: desk.go("lessons", {"find": {"subject": s[0]}}))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var again := Registry.find({"seen": "again"}, child.progress)
	if not again.is_empty():
		words(box, "Perhaps worth another visit: set aside, or finished after asking to be shown.", "SmallLabel")
		for lesson in again.slice(0, 2):
			lesson_row(box, lesson)
