extends RefCounted
## The last shape makes the oven warm. The same matching board also puts
## away chapel figures, where the oven's finishing touch does not belong.

const Steam := preload("res://scripts/activity/fresh_bread.gd")


static func run(t: Node) -> void:
	for id in ["oven_bake", "harvest_loaves", "lantern_buns", "road_bread_trays"]:
		var cfg: Dictionary = Content.get_activity(id).at_level("younger").steps[0]
		var board: ActivityStep = t._make_step("match_to_outline", cfg)
		var results := []
		board.completed.connect(func(result: Dictionary) -> void: results.append(result))
		for slot: DropSlot in board.slots:
			if slot == board.slots.back():
				t.check(results.is_empty() and not board.get_child(0) is Steam, "%s waits for the last loaf" % id)
			for loaf: DragPiece in board.pieces:
				if loaf.placed_in == null and slot.fits(loaf):
					loaf.tapped.emit(loaf)
					board._place_at(slot.center())
					break
		t.check(results == [{"placed": board.slots.size()}], "%s gives credit on the final tap" % id)
		var steam := board.get_child(0) as Steam
		t.check(steam and steam._heat == 1. and steam._rounds.size() == 2 and steam._middle.is_finite(), "%s shows all three curls instantly with reduced motion" % id)
		t.check(board.pieces.all(func(p: DragPiece) -> bool:
			return not p.draggable and p.placed_in != null and p.data.get("plain", false) and p.get_index() > 0), "%s leaves every loaf above the steam in its place" % id)
		board.queue_free()
	var card: ActivityStep = t._make_step("match_to_outline", Content.get_activity("thank_you_card").steps[0])
	for i in card.slots.size():
		card.show_hint()
	t.check(card.is_done and not card.get_child(0) is Steam, "a finished card stays on the table without heat")
	card.queue_free()
