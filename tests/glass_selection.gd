extends RefCounted
## The ring, the palette and the touch target all follow the same clockwise panes.

const Workshop := preload("res://scripts/ui/rose_window_panel.gd")


static func run(suite: Node) -> void:
	var panel := Workshop.new()
	suite.add_child(panel)
	panel.show_workshop()
	await suite.frames(3)
	var disc := panel._petals[0].get_parent() as Control
	var radius := disc.size.x / 2
	var centre := disc.get_global_rect().get_center()
	var expected := panel._draft.duplicate()
	for i in 8:
		var petal := panel._petals[i] as Workshop.Petal
		var outward := Vector2.UP.rotated(i * TAU / 8)
		# Sample the outline against the ellipse in rose_pattern.gdshaderinc.
		var ring := petal.outline()
		var aligned := ring.size() > 2 and ring[0] == ring[-1]
		for p in ring:
			var v := (petal.global_position + p - centre) / radius
			var q := Vector2(v.cross(outward) / 0.183, (v.dot(outward) - 0.575) / 0.33)
			aligned = aligned and is_equal_approx(q.length(), 1.0)
		suite.check(aligned, "the selection follows the glass on petal %d" % (i + 1))
		# Aim near the long tip, well beyond the short axis of the oval.
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = centre + outward * radius * 0.85
		tap.pressed = true
		panel.get_viewport().push_input(tap, true)
		tap.pressed = false
		panel.get_viewport().push_input(tap, true)
		expected[i] = "gold"
		var lit := panel._petals.filter(func(b: Workshop.Petal) -> bool: return b.highlighted)
		suite.check(lit == [petal] and petal.has_focus() and panel._draft == expected, "the touched tip selects and paints only petal %d" % (i + 1))
	panel.close()
	await suite.frames()
