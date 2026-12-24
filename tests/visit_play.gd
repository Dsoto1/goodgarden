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
		var scarf: MeshInstance3D = toy.get_node("Sewn5")
		suite.check(scarf.visible and scarf.mesh.get_surface_count() == 1 and toy.has_node("Stand"), "the real scarf hangs in the wool cottage")
		var count := Journal.entries().size()
		var before: Array = page.details.design.duplicate()
		var cloth := scarf.mesh
		await suite.get_tree().create_timer(.58).timeout
		suite.check(game._showing and game.field.has_node("Home") and game.field.get_node("Scrapbook").size.x < game.field.get_node("Home").size.x / 3.0, "the way back to the room comes first, the scrapbook is a small extra")
		game._again()
		suite.check(game.design == before, "changing the colours starts from the scarf as it is")
		game._spools[4].pressed.emit()
		game.buttons[0].pressed.emit()
		suite.check(game.design[0] == 4 and game._undo.visible, "a new thread colours the part that is touched")
		game._undo.pressed.emit()
		suite.check(game.design == before and not game._undo.visible, "Undo puts the last colour back")
		game.buttons[0].pressed.emit()
		game._done.pressed.emit()
		suite.check(JSON.parse_string(Journal.save_text()).back().details.design.map(func(v): return int(v)) == page.details.design,"save the new colours immediately")
		suite.check(Journal.entries().size()==count and page.details.design!=before, "replay replaces the scarf without duplicates")
		suite.check(scarf.mesh != cloth and toy.find_children("Sewn*", "", false, false).size() == 1, "and the scarf in the room is the new one")
	game.close()
	await suite.frames(2)


## Plays on as a careful child would; `only` stops after that many taps.
static func _solve(game: Play, only := 99) -> void:
	match game.mode:
		"basket":
			for i in game.pieces.size():
				if only > 0 and game._missing(game.pieces[i]) > 0 and i not in game.picked:
					game.buttons[i].pressed.emit()
					only -= 1
		"bells":
			while not game.finished and only > 0:
				game.buttons[game.pieces.find(game.targets[game.picked.size()])].pressed.emit()
				only -= 1
		"pairs":
			for target in game.targets:
				game.buttons[game.pieces.find(target)].pressed.emit()
				game.buttons[game.pieces.rfind(target)].pressed.emit()
		"peek":
			for i in game.pieces.size():
				if only > 0 and not game.pieces[i].is_empty() and i not in game.picked:
					game.buttons[i].pressed.emit()
					only -= 1
		"mill":
			for i in 4:
				game.buttons[0].pressed.emit()
		"quiet":
			game.buttons[0].pressed.emit()
		"trail","sew":
			for i in game.buttons.size():
				if game.mode == "sew":
					game._spools[(i + game.number) % 6].pressed.emit()
				if only > 0 and i not in game.picked:
					game.buttons[i].pressed.emit()
					only -= 1
			if game._done.visible:
				game._done.pressed.emit()
