extends RefCounted
## The can and the glints are scenery. A second tap may replace them.

const Cue := preload("res://scripts/world/plot_feedback.gd")


static func run(suite: Node, main: Main) -> void:
	var garden := main.world.get_node("SeedGarden") as SeedGarden
	var plot := garden._plots[0]
	var plant := plot.get_node("Plant") as Node3D
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	var count := Interaction._all.size()
	Cue.plant(plot)
	await suite.frames(3)
	suite.check(plant.scale.y > 0. and plant.scale.y < 1., "the seed rises as soon as it is planted")
	Cue.water(plot)
	var pour := plot.get_node("LittleRain")
	suite.eq(plant.scale, Vector3.ONE, "an immediate drink interrupts the first spring cleanly")
	await suite.wait(.75)
	var can := pour.get_node("WateringCan") as MeshInstance3D
	var tip := can.transform * CraftedProps.CAN_TIP
	suite.check(tip.distance_to(Cue.TIP) < .001 and pour._rain.visible_instance_count > 4, "water falls from the brass spout")
	suite.check(pour.get_child_count() == 2 and can.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "only one can and one shower draw")
	suite.check(plant.scale.y < 1., "the drops make the leaves nod")
	Settings.set_value("reduced_motion", true)
	Cue.water(garden._plots[1])
	var quiet := garden._plots[1].get_node("LittleRain")
	var second := quiet.get_node("WateringCan") as MeshInstance3D
	suite.check(second.mesh == can.mesh and second.material_override == can.material_override and quiet._rain.mesh == pour._rain.mesh, "the next bed borrows the same tin and jewels")
	var bead: Transform3D = quiet._rain.get_instance_transform(0)
	Cue.picked(plot)
	suite.check(not is_instance_valid(pour) and plant.scale == Vector3.ONE and Interaction._all.size() == count, "picking clears the shower, leaving no extra tap target")
	await suite.frames(6)
	suite.check(quiet._rain.get_instance_transform(0) == bead and quiet._rain.visible_instance_count > 4, "Less motion keeps the pour still")
	await suite.wait(1.4)
	suite.check(not plot.has_node("LittleRain") and not garden._plots[1].has_node("LittleRain"), "the garden keeps no idle effects")
	Settings.set_value("reduced_motion", still)
