extends RefCounted
const Play := preload("res://scripts/ui/visit_play.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")


## The caller projects the real work surface to a tap and walks there.
## Finish through the same buttons used by the child, in shuffled order.
static func finish(suite: Node, world: World, n: int) -> void:
	var root := (world.get_tree().get_first_node_in_group("main") as Main)._overlay_root
	var game := root.get_child(-1) as Play if root.get_child_count() else null
	suite.check(game != null and game.number == n, "room %d opens its own game" % n)
	if not game:
		return
	var ref := Pages.REF + str(n)
	suite.check(not game.finished and Journal.find_entry("found",ref).is_empty(), "no reward just for entering room %d" % n)
	_solve(game)
	var page := Journal.find_entry("found",ref)
	suite.check(game.finished and not page.is_empty() and Pages.number(page)==n, "a picture for room %d" % n)
	if n == 5 and game.finished:
		var toy: Node3D = world.visits.active.toy
		suite.check(toy.get_node("Stitches/Batched").mesh.get_surface_count()==1,"wear the child's colours in the wool cottage")
		var count := Journal.entries().size()
		var before: Array = page.details.design.duplicate()
		await suite.get_tree().create_timer(.58).timeout
		suite.check(game._showing and game.field.has_node("Picture"), "a picture to take straight to the book")
		game._again()
		game.buttons[0].pressed.emit()
		_solve(game)
		suite.check(JSON.parse_string(Journal.save_text()).back().details.design.map(func(v): return int(v)) == page.details.design,"save the new colours immediately")
		suite.check(Journal.entries().size()==count and page.details.design!=before, "replay replaces the scarf without duplicates")
	game.close()
	await suite.frames(2)


static func _solve(game: Play) -> void:
	match game.mode:
		"basket", "bells":
			for target in game.targets:
				game.buttons[game.pieces.find(target)].pressed.emit()
		"pairs":
			for target in game.targets:
				game.buttons[game.pieces.find(target)].pressed.emit()
				game.buttons[game.pieces.rfind(target)].pressed.emit()
		"peek":
			for i in game.pieces.size():
				if not game.pieces[i].is_empty():
					game.buttons[i].pressed.emit()
		"mill":
			for i in 4:
				game.buttons[0].pressed.emit()
		"quiet":
			game.buttons[0].pressed.emit()
		"trail","sew":
			for b in game.buttons:
				b.pressed.emit()
			if game._done.visible:
				game._done.pressed.emit()
