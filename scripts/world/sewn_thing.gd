extends MeshInstance3D
## Something the child sewed, out in the valley where it is used: always in
## the colours it has now. The scrapbook page is the only copy in the save.
## Until it is sewn there is nothing here (or `instead`, the plain one).

const Needlework := preload("res://scripts/ui/needlework.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")

var room: int
var width: float
var instead: Array = [] # nodes that show until the child has made one
var _shown := []


static func place(parent: Node3D, n: int, at: Transform3D, metres: float, plain := []) -> MeshInstance3D:
	var thing := new()
	thing.name = "Sewn%d" % n
	thing.room = n
	thing.width = metres
	thing.instead = plain
	thing.transform = at
	thing.material_override = StaticBatch.baked_material()
	parent.add_child(thing)
	return thing


## The six colours of room `n`'s work, or nothing if it is not finished.
static func design(n: int) -> Array:
	var out: Array = Journal.find_entry("found", Pages.REF + str(n)).get("details", {}).get("design", [])
	return out if out.size() == 6 else []


func _ready() -> void:
	refresh()
	Journal.changed.connect(refresh)


func refresh() -> void:
	var now := design(room)
	visible = not now.is_empty()
	for plain: Node3D in instead:
		if is_instance_valid(plain):
			plain.visible = not visible
	if visible and now != _shown:
		_shown = now.duplicate()
		mesh = Needlework.mesh(room, now, width)
