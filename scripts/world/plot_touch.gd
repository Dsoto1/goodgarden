extends RefCounted
## An empty bed catches a tap on its soil. Once a seed goes in, give the
## visible sprout, bud or flower a second aim point. A single tall rectangle
## over the whole stem makes a tap on the blossom favour the bed behind it.

static func fit(it: Interactable, kind: String, stage: int) -> void:
	var target := it.get_node("PlantTap") as CollisionShape3D
	var empty := kind.is_empty()
	target.set_deferred("disabled", empty)
	it._parts.resize(1) # the wooden planter's permanent patch
	if empty:
		it._marker.position.y = .43
		return

	var top := .97
	var middle := Vector3(0, .626, -.18)
	var across := .64
	match stage:
		1:
			top = .49
			middle = Vector3(0, .26, 0)
			across = 1.12
		2:
			top = .79
			middle = Vector3(0, .52, 0)
			across = 1.12
		3:
			middle = Vector3(0, .59, 0)
			across = .88
			match kind:
				"sunflower":
					top = 1.77
					middle = Vector3(0, 1.42, .05)
					across = .62
				"bean":
					top = 1.27
					middle.y = .88
					across = .5
				"strawberry", "pumpkin":
					top = .52
					middle.y = .2
	var box := target.shape as BoxShape3D
	box.size = Vector3(across, top, .57)
	target.position = Vector3(0, top * .5, middle.z)
	var size := Vector3(across, minf(top, .5), .48)
	it._parts.append(AABB(middle - size * .5, size))
	# A sunflower towers over the next row. Keep its badge along the
	# stem, below the blossom and out of the neighbour's way.
	it._marker.position.y = .49 if top > 1.5 else top
