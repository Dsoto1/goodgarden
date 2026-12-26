extends RefCounted
## A short reach makes sitting something a child can choose to discover.
## This is a normal tap target with no quest arrow, reward or journal entry.


static func offer(parent: Node3D, surface: Vector3, facing: float, prompt: String, aim: Vector3, distance: float, pitch: float, yaw: float, radius := 0.48) -> Interactable:
	var use := Interactable.create(parent, surface - Vector3.UP * 0.27, prompt, func() -> void:
		var seat := parent.to_global(surface)
		var near := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
		var cutaway := seat + Vector3.UP * 0.39 + near * 0.46
		parent.get_tree().call_group("main", "take_seat", seat, facing, false, parent.to_global(aim), distance, pitch, yaw, cutaway), radius, 0.98)
	use.reach = 1.04 if radius < 0.55 else 1.26
	use.is_seat = true
	use.add_to_group("seats")
	return use


## The wooden chair prop faces +Z. Stools have no back and face the desk.
static func furniture(parent: Node3D, id: String, at: Vector3, turn: float) -> Interactable:
	Props.place(parent, id, at, turn)
	var chair := id == "chair"
	var facing := turn + PI if chair else turn
	var forward := Vector3.FORWARD.rotated(Vector3.UP, facing)
	var surface := at + Vector3.UP * (0.375 if chair else 0.35)
	var tall := 0.85 if chair else 0.38
	var use := offer(parent, surface, facing, "Sit at the table" if chair else "Sit on the stool",
		at + forward * 0.38 + Vector3.UP * 0.71, 3.6, 27.0, 16.0 * forward.x)
	use.round_thing(at + Vector3.UP * tall / 2.0, Vector2(0.5, tall))
	return use


static func garden_bench(parent: Node3D, at: Vector3, facing: float) -> void:
	Props.place(parent, "garden_bench", at, facing)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, facing)
	offer(parent, at + Vector3.UP * 0.36, facing, "Sit on the bench",
		at + forward * 0.85 + Vector3.UP * 1.0, 3.85, 16.5, rad_to_deg(facing) - 24.0, 0.68).round_thing(at + Vector3.UP * 0.2, Vector2(1.5, 0.4))
