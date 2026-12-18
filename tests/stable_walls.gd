extends RefCounted
## A still image can miss depth ties. Check the trim before batching,
## when each rectangular piece still has its own colour.

const Cottage := preload("res://scripts/world/regions/cottage.gd")
const Room := preload("res://scripts/world/regions/cottage_room.gd")
const Chapel := preload("res://scripts/world/regions/chapel_art.gd")
const Village := preload("res://scripts/world/village_art.gd")


static func run(suite: Node) -> void:
	var shell := Node3D.new()
	var roof := Node3D.new()
	shell.add_child(roof)
	# The smoke disconnects its motion preference when it leaves the tree.
	suite.add_child(shell)
	Cottage.build(shell, roof)
	suite.check(_clear_faces(shell), "cottage beams, stone, window sills and eaves have distinct faces")
	shell.free()
	var chapel := Node3D.new()
	Chapel.window(chapel, Vector3.ZERO)
	suite.check(_clear_faces(chapel), "chapel window trim clears the stone surround")
	chapel.free()
	var house := Node3D.new()
	Village._window(house, Vector3(0, 1.52, 0), 0.81, 0.98)
	Village._window_box(house, Vector3(0, 0.83, 0.13), "flower_pink")
	suite.check(_clear_faces(house), "a village window box clears the sill and glazing")
	house.free()
	var floor_piece := Node3D.new()
	Room._rug(floor_piece)
	# The top projects to one ellipse. Stacked discs cover it repeatedly.
	var area := 0.0
	for part: MeshInstance3D in floor_piece.get_children():
		if part.mesh.get_aabb().size.x < 0.2:
			continue # stitched diamonds
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := part.transform * faces[i]
			var b := part.transform * faces[i + 1]
			var c := part.transform * faces[i + 2]
			area += maxf(0.0, (c - a).cross(b - a).y) / 2.0
	suite.check(absf(area - PI * 1.67 * 1.67 * 0.695) < 0.04, "the braided rug covers the floor exactly once")
	floor_piece.free()


## Compare parallel box faces in the same plane. Ignore undersides and
## bevels at oblique angles. A shared edge has no area and is fine.
static func _clear_faces(root: Node3D) -> bool:
	var planes := {}
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not piece.mesh is BoxMesh:
			continue
		var xf := piece.transform
		var parent := piece.get_parent()
		while parent != root:
			xf = (parent as Node3D).transform * xf
			parent = parent.get_parent()
		if not xf.basis.is_equal_approx(Basis(xf.basis.x.round(), xf.basis.y.round(), xf.basis.z.round())):
			continue
		var box := xf * piece.mesh.get_aabb()
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var rect := Rect2(box.position[u], box.position[v], box.size[u], box.size[v])
			for positive in [true, false]:
				if axis == 1 and not positive:
					continue
				var pos := box.end[axis] if positive else box.position[axis]
				var key := Vector3i(axis, int(positive), roundi(pos * 1000))
				if not planes.has(key):
					planes[key] = []
				for other: Dictionary in planes[key]:
					if piece.material_override != other.material and rect.intersection(other.rect).get_area() > 0.0001:
						return false
				planes[key].append({"rect": rect, "material": piece.material_override})
	return true
