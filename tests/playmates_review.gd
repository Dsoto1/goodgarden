extends RefCounted

const Parade := preload("res://scripts/world/playmates.gd")


static func run(suite: Node, main: Main) -> void:
	var game := main.world.get_node_or_null("Playmates") as Parade
	suite.check(game != null, "the children's parade belongs to this world")
	if not game:
		return
	var player := main.world.player
	var before := player.global_transform
	var day := Days.current_day
	Days.start_day(1)
	player.teleport(game.to_global(Vector3(0, 0, 6.2)), 0)
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	suite.check(game.steps[0].is_available() and not game.leading, "walking into the square only offers a parade")
	Interaction.interact(game.steps[0])
	suite.check(game.leading and game.square._ask.is_available(), "only choosing to lead starts it, and Rosie can still play hide-and-seek")
	var tom := game.square.friends[2]
	var start := tom.position
	for i: int in [0, 2, 1]:
		player.teleport(game.to_global(Parade.PICTURES[i]), 0)
		await suite.get_tree().physics_frame
		await suite.get_tree().physics_frame
	suite.check(tom.position.distance_to(start) > 0.01, "Tom follows the child's footsteps")
	suite.check(Journal.has_entry("work", "parade_1"), "the child can visit the chalk pictures in either order")
	player.teleport(game.to_global(Vector3(0, 0, 8.5)), 0)
	await suite.get_tree().physics_frame
	await suite.get_tree().physics_frame
	suite.check(not game.leading and tom.is_processing() and player.model.position.y == 0.0, "walking away releases the children and resets hops")
	for d: int in [6, 7, 27, 110]:
		Days.start_day(d)
		suite.check(not game.steps[0].is_available(), "chalk stays away on weekends and wet or snowy days (%d)" % d)
	player.teleport(before.origin, before.basis.get_euler().y)
	Days.start_day(day)
	await suite.get_tree().physics_frame
