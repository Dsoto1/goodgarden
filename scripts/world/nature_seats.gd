extends RefCounted
## An open patch among the flowers is a seat. All three share a little
## crescent of flowers, so a child can recognise another one from the path.


static func build(valley: Region) -> void:
	_grass(valley, Vector3(-22.0, 0, 10.25), "Sit by the pond", "flower_blue", 0.87, 24.0, 17.0)
	_grass(valley, Vector3(-23.86, 0, -40.35), "Sit by the bird feeders", "flower_pink", -0.36, -3.0, 16.0)
	_grass(valley, Vector3(20.55, 0, 9.3), "Sit by the wheat", "flower_yellow", -1.06, 5.0, 14.0)
	# The timber seat faces the river, with the bridge on the left.
	var bench := Vector3(11.5, 0.445, -9.46)
	var use := Interactable.create(valley, Vector3(11.5, 0, -9.4), "Sit by the river", func() -> void:
		_sit(valley, bench, false, 0.22, 43.0, 12.0), 0.62, 1.1)
	use.round_thing(Vector3(11.5, 0.24, -9.46), Vector2(1.5, 0.48))
	use.reach = 1.42
	use.is_seat = true


static func _grass(valley: Region, at: Vector3, prompt: String, colour: String, facing: float, yaw: float, pitch: float) -> void:
	valley.add_clearing(at, Vector2(1.9, 1.75))
	var use := Interactable.create(valley, at, prompt, func() -> void:
		_sit(valley, at, true, facing, yaw, pitch), 0.61, 0.88)
	use.round_thing(at + Vector3.UP * 0.1, Vector2(1.6, 0.2))
	use.reach = 1.25
	use.is_seat = true
	use.add_to_group("nature_seats")
	# Batched into the valley scenery with no collision or animation.
	var patch := Node3D.new()
	patch.position = at
	patch.rotation.y = facing
	valley.add_child(patch)
	# A clover-shaped tuft to sit on.
	for i in 4:
		var angle := PI * (0.25 + i * 0.5)
		var blade := MeshKit.sphere(patch, 0.46, Vector3(0.34, -0.025, 0).rotated(Vector3.UP, angle), "grass_dark", Vector3(1, 0.11, 0.82), 8, 3)
		blade.rotation.y = angle
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var pos := Vector3(side * [0.66, 0.74, 0.50][i], 0, -0.23 + i * 0.31)
			var high := 0.15 + 0.046 * posmod(i + int(side), 3)
			MeshKit.cylinder(patch, 0.012, 0.017, high, pos + Vector3.UP * high * 0.5, "leaf", 4)
			var leaf := MeshKit.sphere(patch, 0.13, pos + Vector3(side * 0.09, 0.068, 0), "leaf_light", Vector3(1, 0.20, 0.55), 5, 2)
			leaf.rotation.z = side * 0.52
			var centre := pos + Vector3.UP * high
			var tint := "flower_white" if i == 1 else colour
			for p in 5:
				var a := TAU * p / 5.0 + side
				var d := Vector3(cos(a), 0.0, -sin(a))
				var petal := MeshKit.sphere(patch, 0.058, centre + d * 0.055, tint, Vector3(1, 0.45, 0.66), 4, 2)
				petal.rotation.y = a
			MeshKit.sphere(patch, 0.04, centre + Vector3.UP * 0.016, "gold", Vector3.ONE, 5, 2)


static func _sit(valley: Region, at: Vector3, ground: bool, facing: float, yaw: float, pitch: float) -> void:
	var seat := valley.to_global(at)
	var toward_camera := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	var focus := seat + Vector3.UP * 0.53 - Vector3.BACK.rotated(Vector3.UP, facing) * 0.85
	# Stop at head height so foreground flowers remain visible below the child.
	var cutaway := seat + Vector3.UP * 0.93 + toward_camera * 0.44
	valley.get_tree().call_group("main", "take_seat", seat, facing, ground, focus, 3.75, pitch, yaw, cutaway)
