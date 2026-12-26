extends "res://scripts/ui/academy/academy_page.gd"
## What the game is, for a grown-up who sees it for the first time.

func build() -> void:
	title = "About"
	var box := card("The Good Garden")
	for line in ParentPanel.about_lines():
		words(box, line)
	var bible := card("Bible text")
	words(bible, "The stories are retellings. Gold words on the felt and red words in the books are from the CSB. Choose the Bible beside a story to read the passage.")
	small(bible, str(Content.get_world("scripture").license))
