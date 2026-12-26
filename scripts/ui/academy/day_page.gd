extends "res://scripts/ui/academy/academy_page.gd"
## Which day? args: title, month, then.

func build() -> void:
	title = args.title
	icon = "calendar"
	month(args.month, func(date: String) -> String: return tr("free") if date in papers.rest.free else "", func(date: String) -> void: desk.answer(args.then, date))
