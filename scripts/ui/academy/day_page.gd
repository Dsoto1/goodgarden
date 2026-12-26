extends "res://scripts/ui/academy/academy_page.gd"
## Which day? args: title, month, then.

func build() -> void:
	title = args.title
	var top := HBoxContainer.new()
	add_child(top)
	turner(top, Dates.month_words(args.month), turn_month.bind(-1), turn_month.bind(1))
	month(args.month, func(date: String) -> String: return tr("Off") if date in papers.rest.free else "", func(date: String) -> void: desk.answer(args.then, date))
