extends RefCounted
## The object the child can see and the one their finger touches should agree,
## even where the flowers in the near row stand in front of the far row.

static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var garden := world.get_node("SeedGarden") as SeedGarden
	var at := world.anchor("my_garden").global_position
	var camera := child.camera
	var uses: Array[Interactable] = []
	for bed in garden._plots:
		uses.append(bed.find_children("*", "Interactable", false, false)[0] as Interactable)
	world.travel_to("my_garden")
	await suite.frames(6)
	world.rig.snap()
	for stage in [-1, 0, 1, 2, 3]:
		for k in 8:
			WorldState.set_fact(garden._fact(k, "kind"), "sunflower" if stage >= 0 else "")
			WorldState.set_fact(garden._fact(k, "waters"), maxi(0, stage))
		garden.sync()
		await suite.frames(2)
		var missing := []
		var tall := PackedFloat32Array([.08, .626, .26, .52, 1.42])
		for k in 8:
			var target := uses[k]
			var p: Vector3 = target.global_position + Vector3.UP * tall[stage + 1]
			if child._thing_at(camera.unproject_position(p)) != target:
				missing.append(k)
		suite.check(missing.is_empty(), "a tap from the south path reaches every bed at stage %d, missed %s" % [stage, missing])
	for k in 8:
		WorldState.set_fact(garden._fact(k, "kind"), "")
	garden.sync()
	await suite.frames(2)
	var empty := uses.all(func(it: Interactable) -> bool: return it._parts.size() == 1 and it.get_node("PlantTap").disabled)
	suite.check(empty, "a picked sunflower leaves no invisible tap area above the soil")
	for k in 8:
		WorldState.set_fact(garden._fact(k, "kind"), "daisy")
		WorldState.set_fact(garden._fact(k, "waters"), 0)
	garden.sync()
	for k in 8:
		child.teleport(at, 0)
		await suite.frames(4)
		world.rig.snap()
		var target := uses[k]
		var tip := target.global_position + Vector3(0, .626, -.18)
		child._pointer_at(camera.unproject_position(tip))
		for i in 200:
			await suite.get_tree().physics_frame
			if not child.approaching():
				break
		await suite.frames(2)
		var badge := camera.unproject_position(target.marker_position() + Vector3.UP * FocusBadge.RISE)
		var same := Interaction.focused == target and child._thing_at(badge) == target
		var today: int = WorldState.get_fact(garden._fact(k, "watered_day"), -1)
		suite.check(today == Days.current_day and same, "one touch waters bed %d and keeps its badge tappable" % k)
