class_name WalkMesh
extends RefCounted
## The walking map that a tap follows (Player.walk_to), kept to the ground a
## child can really get to.
##
## Baking takes every level bit of ground it finds: the floor inside a solid
## house, the top of a hedge or a table, the land on the far side of a road's
## invisible verge. Nobody can walk there, but a tap beside one of them was sent
## to it: past the end of the verge, fifty metres back to the valley. Without
## them, the nearest walkable spot to a tap is one the child can reach.


## Leaves out every polygon that `drop` (its middle -> bool) says to, and then
## each patch of ground that isn't joined to the largest one. `patches` keeps
## all patches of at least that many square metres instead: a road is cut into
## several by the places it leads through.
static func tidy(mesh: NavigationMesh, patches := INF, drop := Callable()) -> void:
	var points := mesh.get_vertices()
	var polygons: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		var polygon := mesh.get_polygon(i)
		if drop.is_valid():
			var middle := Vector3.ZERO
			for p in polygon:
				middle += points[p]
			if drop.call(middle / polygon.size()):
				continue
		polygons.append(polygon)
	# Polygons that share an edge belong together.
	var patch := PackedInt32Array(range(polygons.size()))
	var edges := {}
	for i in polygons.size():
		var polygon := polygons[i]
		for k in polygon.size():
			var a := polygon[k]
			var b := polygon[(k + 1) % polygon.size()]
			var edge := Vector2i(mini(a, b), maxi(a, b))
			if edges.has(edge):
				patch[_first(patch, i)] = _first(patch, edges[edge])
			else:
				edges[edge] = i
	var areas := {}
	var largest := -1
	for i in polygons.size():
		var root := _first(patch, i)
		areas[root] = float(areas.get(root, 0.0)) + _area(points, polygons[i])
		if largest < 0 or areas[root] > areas[largest]:
			largest = root
	mesh.clear_polygons()
	for i in polygons.size():
		var root := _first(patch, i)
		if root == largest or areas[root] >= patches:
			mesh.add_polygon(polygons[i])


static func _first(patch: PackedInt32Array, i: int) -> int:
	while patch[i] != i:
		i = patch[i]
	return i


static func _area(points: PackedVector3Array, polygon: PackedInt32Array) -> float:
	var area := 0.0
	for k in range(2, polygon.size()):
		area += (points[polygon[k - 1]] - points[polygon[0]]).cross(points[polygon[k]] - points[polygon[0]]).length() / 2.0
	return area
