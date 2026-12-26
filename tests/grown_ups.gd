extends RefCounted
## Opens the grown-ups' pages on the running garden, wherever a test keeps its
## save. Close them with `panel.academy.close()`.

const Family := preload("res://scripts/academy/academy_family.gd")


static func open(where: Node, page: String) -> ParentPanel:
	var before := Family.roster
	Family.roster = func() -> Array: return [{"slot": 1, "open": true, "data": SaveService.snapshot()}]
	var panel := ParentPanel.new()
	if where.has_method("add_overlay"):
		where.call("add_overlay", panel)
	else:
		where.add_child(panel)
	panel.tree_exited.connect(func() -> void: Family.roster = before)
	panel.show_gate()
	panel._show_page()
	panel.academy.go(page)
	return panel
