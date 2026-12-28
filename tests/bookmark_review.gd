extends RefCounted
## The chapel shelf follows this garden's reading and borrows the real stitching.

const Pages := preload("res://scripts/ui/visit_pages.gd")


static func run(suite: Node) -> void:
	SaveService.new_game()
	var shelf := BookPanel.new()
	suite.add_child(shelf)
	shelf.show_shelf()
	var books := shelf._books
	suite.check(shelf.find_child("Bookmark", true, false) == null, "no tabs on an unread shelf")
	shelf.open_book(books[0])
	var mark := shelf.find_child("Bookmark", true, false) as BookPanel.Bookmark
	suite.check(mark != null and mark.design.is_empty(), "plain ribbon before sewing")
	shelf.turn(2)
	shelf.open_book(books[1])
	suite.eq(shelf.page(), 0, "a second book has its own place")
	shelf.turn(1)
	shelf.close()
	await suite.frames()
	var colours := [0, 3, 4, 1, 5, 2]
	Pages.remember(57, colours)
	suite.check(SaveService.save_game(), "save two places and one piece of sewing")
	SaveService.new_game()
	suite.check(BookPanel._place(books[0]) == 0 and BookPanel._stitches().is_empty(), "a fresh garden has neither the place nor the stitching")
	suite.check(SaveService.load_game(), "load the child's garden")
	shelf = BookPanel.new()
	suite.add_child(shelf)
	shelf.show_shelf()
	suite.eq(shelf.find_children("Bookmark", "", true, false).size(), 2, "the two unfinished books carry tabs")
	var cover := shelf.find_child("Book_" + str(books[0].id), true, false) as Button
	mark = cover.find_child("Bookmark", true, false) as BookPanel.Bookmark
	suite.check(mark != null and mark.mouse_filter == Control.MOUSE_FILTER_IGNORE and mark.design == colours, "the child's own tab leaves the book tappable")
	cover.pressed.emit()
	await suite.frames(3)
	mark = shelf.find_child("Bookmark", true, false) as BookPanel.Bookmark
	suite.check(shelf.page() == 2 and mark != null and not mark.small and mark.design == colours, "the same thread colours hang beside the saved words")
	(shelf.find_child("StartOver", true, false) as Button).pressed.emit()
	await suite.frames()
	suite.check(shelf.page() == 0 and BookPanel._place(books[1]) == 1, "start over leaves the second book alone")
	shelf.open_book(books[1])
	shelf.turn(shelf.page_count())
	(shelf.find_child("Next", true, false) as Button).pressed.emit()
	await suite.frames()
	suite.check(shelf.find_child("Bookmark", true, false) == null and BookPanel._place(books[1]) == 0, "The end returns the book without a tab")
	suite.check(Journal.entries().size() == 1 and Observations.entries().is_empty(), "only the sewing has a journal entry and the reading is private")
	shelf.close()
	await suite.frames()
	WorldState.set_fact(BookPanel.PLACE + str(books[0].id), 999)
	Pages.remember(57, [0, 1, 2, 3, 4, -1])
	suite.check(BookPanel._place(books[0]) == 0 and BookPanel._stitches().is_empty(), "stale pages and incomplete sewing use page one and plain cloth")
