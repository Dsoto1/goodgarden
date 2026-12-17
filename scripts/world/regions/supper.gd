extends Node3D
## A little result of today's kitchen work. Recreate it from the same
## calendar and daily facts as the activity, including after a reload.

var _last := Vector4i(-1, 0, 0, 0)


func sync(table_set: bool, eggs_collected: bool) -> void:
	var extra_roll := int(WorldState.get_fact("home.three_rolls_day", -1)) == Days.current_day
	var state := Vector4i(Days.current_day, int(table_set), int(eggs_collected), int(extra_roll))
	if state == _last:
		return
	_last = state
	for dish in get_children():
		dish.visible = false
	if table_set:
		_serve("home_set_table", extra_roll)
	if eggs_collected:
		_serve("home_eggs")


func _serve(job: String, extra_roll := false) -> void:
	var board := Content.get_activity(job).on_day(Days.current_day).at_level("older" if extra_roll else "younger")
	var dish := str(board.steps[0].get("supper", ""))
	if dish.is_empty():
		return
	var result := get_node_or_null(dish) as Node3D
	if result:
		result.visible = true
		return
	result = Node3D.new()
	result.name = dish
	add_child(result)
	match dish:
		"soup", "rolls", "three_rolls":
			for x: float in [1.18, 2.04]:
				var plate := Vector3(x, 0.899, -0.86)
				if dish == "soup":
					_soup(result, plate)
				else:
					_rolls(result, plate, dish == "three_rolls")
		"daisy":
			_daisy(result, Vector3(2.022, 0.883, -1.083))
		"apple_cake":
			# Back left remains clear even with a vase, glasses and groceries.
			_cake(result, Vector3(1.014, 0.864, -1.52))
	StaticBatch.merge(result, INF)


func _soup(parent: Node3D, at: Vector3) -> void:
	MeshKit.cylinder(parent, 0.119, 0.072, 0.082, at + Vector3.UP * 0.041, "cloth_blue", 20)
	MeshKit.cylinder(parent, 0.122, 0.12, 0.015, at + Vector3.UP * 0.088, "white", 20)
	MeshKit.cylinder(parent, 0.105, 0.105, 0.004, at + Vector3.UP * 0.096, "hair_red", 20)
	for i in 3:
		var a := TAU * i / 3
		var herb := at + Vector3(sin(a) * 0.024, 0.1, cos(a) * 0.024)
		MeshKit.sphere(parent, 0.014, herb, "leaf_light", Vector3(1, 0.35, 1.6)).rotation.y = a
	for side in [-1, 1]:
		MeshKit.box(parent, Vector3(0.027, 0.013, 0.023), at + Vector3(0.056 * side, 0.1, 0.028), "bread", false, side * 0.6)


func _rolls(parent: Node3D, at: Vector3, three: bool) -> void:
	var spots := [Vector3(-0.05, 0.035, -0.011), Vector3(0.05, 0.035, 0.011)]
	if three:
		spots.append(Vector3(0, 0.098, 0))
	for offset: Vector3 in spots:
		var c := at + offset
		MeshKit.sphere(parent, 0.048, c, "bread", Vector3(1, 0.83, 1.42), 12, 6)
		for i in range(-1, 2):
			MeshKit.sphere(parent, 0.007, c + Vector3(0, 0.038 - abs(i) * 0.004, 0.024 * i), "dough", Vector3(3.2, 0.7, 1)).rotation.y = 0.32


func _daisy(parent: Node3D, at: Vector3) -> void:
	MeshKit.sphere(parent, 0.026, at + Vector3(-0.077, -0.007, 0.01), "leaf", Vector3(2.05, 0.24, 1)).rotation.y = 0.45
	for i in 9:
		var a := TAU * i / 9
		var petal := at + Vector3(sin(a) * 0.043, 0, cos(a) * 0.043)
		MeshKit.sphere(parent, 0.016, petal, "flower_white", Vector3(1, 0.48, 1.95)).rotation.y = a
	MeshKit.sphere(parent, 0.026, at + Vector3.UP * 0.006, "gold", Vector3(1, 0.53, 1))


func _cake(parent: Node3D, at: Vector3) -> void:
	MeshKit.cylinder(parent, 0.144, 0.129, 0.017, at + Vector3.UP * 0.009, "felt_blue", 24)
	MeshKit.cylinder(parent, 0.132, 0.13, 0.009, at + Vector3.UP * 0.019, "white", 24)
	MeshKit.cylinder(parent, 0.119, 0.113, 0.084, at + Vector3.UP * 0.065, "bread", 24)
	MeshKit.cylinder(parent, 0.109, 0.12, 0.014, at + Vector3.UP * 0.113, "wood_dark", 24)
	# Arrange the slices skin-side out in a rosette.
	for i in 10:
		var a := TAU * i / 10
		var radial := Vector3(sin(a), 0, cos(a))
		var slice := at + radial * 0.068 + Vector3.UP * 0.121
		MeshKit.sphere(parent, 0.019, slice, "awning_red", Vector3(1, 0.52, 2.1)).rotation.y = a
		MeshKit.sphere(parent, 0.016, slice - radial * 0.006 + Vector3.UP * 0.005, "dough", Vector3(1, 0.51, 2.15)).rotation.y = a
	MeshKit.sphere(parent, 0.024, at + Vector3.UP * 0.126, "awning_red")
