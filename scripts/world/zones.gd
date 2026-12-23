class_name Zone
extends Area3D
## Trigger volume the avatar walks into. Regions use zones to mark discovery,
## interiors (hide roofs, change ambience/mood) and camera framing changes.

signal player_entered
signal player_exited

var inside := false


static func create(parent: Node3D, center: Vector3, size: Vector3) -> Zone:
	var z := Zone.new()
	z.position = center
	parent.add_child(z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	z.add_child(shape)
	return z


## Extends the zone with another box (centre in the parent's space), for
## rooms that are not one rectangle. Entering any part counts as entering.
func add_box(center: Vector3, size: Vector3) -> Zone:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center - position
	add_child(shape)
	return self


func _ready() -> void:
	collision_layer = MeshKit.LAYER_TRIGGER
	collision_mask = MeshKit.LAYER_PLAYER
	monitorable = false
	add_to_group(&"zones")
	body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			cross(true))
	body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			cross(false))


## The child is in here now, or no longer. Told twice, it answers once.
func cross(now: bool) -> void:
	if inside == now:
		return
	inside = now
	(player_entered if now else player_exited).emit()


## Whether this point lies in it (see World.settle).
func holds(point: Vector3) -> bool:
	for shape in get_children():
		if shape is CollisionShape3D and shape.shape is BoxShape3D:
			if AABB(shape.shape.size * -0.5, shape.shape.size).has_point(shape.to_local(point)):
				return true
	return false
