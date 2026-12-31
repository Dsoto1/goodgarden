extends RefCounted

const Budget := preload("res://scripts/world/frame_budget.gd")


static func run(suite: Node) -> void:
	var panel := Vector2i(2732, 2048)
	var base := Quality.render_scale(panel, "medium", 0)
	suite.check(base * base * panel.x * panel.y <= 1280001, "Balanced limits 3D pixel cost on Retina tablets")
	suite.eq(Quality.render_scale(panel, "high", 0), 1.0, "Full keeps native resolution")
	suite.eq(Quality.render_scale(Vector2i(800, 600), "medium", 0), 0.85, "small screens stay sharp")
	var budget := Budget.new()
	for i in 12:
		budget.sample(1.0 / 11)
	budget.sample(1.5)
	for i in 100:
		budget.sample(1.0 / 30)
	suite.eq(budget.level, 0, "a slow load and normal 30 fps play do not drop detail")
	for i in 45:
		budget.sample(1.0 / 20)
	suite.eq(budget.level, 1, "persistent slow frames lower render cost")
	for i in 42:
		budget.sample(1.0 / 18)
	suite.eq(budget.level, 2, "a struggling tablet can skip the shadow pass")
	for i in 300:
		budget.sample(1.0 / 60)
	suite.eq(budget.level, 2, "a short easy scene will not cause repeated switching")
	for i in 760:
		budget.sample(1.0 / 60)
	suite.eq(budget.level, 0, "a sustained recovery restores detail")
	var older := SaveService.snapshot()
	var later := older.duplicate(true)
	later["revision"] = 10
	older["revision"] = 9
	suite.eq(SaveService._choose_snapshot(older, later), later, "a quick close can leave IndexedDB one write behind")
	suite.eq(SaveService._choose_snapshot(later, older), later, "an older browser copy cannot roll back a newer file")
	suite.eq(SaveService._choose_snapshot({}, later), later, "the first garden can reopen before IndexedDB syncs")
	suite.eq(SaveService._choose_snapshot(older, {"revision": 22, "schema_version": 2}), older, "a broken recovery copy cannot replace a complete file")
	suite.check(SaveService._choose_snapshot(older, {"schema_version": 99}).is_empty(), "do not overwrite a newer game format")
	var legacy := SaveService.snapshot()
	suite.eq(SaveService._choose_snapshot(legacy, {}), legacy, "older browsers can still use their existing garden")


# Run each assertion after the work queued by this action, before the next
# world or physics update can make an independent discovery. Counting all
# writes over two rendered frames can include unrelated village events.
class CheckpointBatch:
	signal flushed

	func finish() -> void:
		emit_signal.call_deferred("flushed")
		await flushed


static func checkpoints(suite: Node, main: Main) -> void:
	_same_light(suite, main.world)
	var batch := CheckpointBatch.new()
	await suite.frames(2)
	await batch.finish()
	var writes := []
	var count_save := func(slot: String) -> void: writes.append(slot)
	SaveService.saved.connect(count_save)
	var original := SaveService.snapshot()
	WorldState.set_fact("test.free_play", "done")
	WorldState.set_fact("test.free_play.day", Days.current_day)
	Discovery.discover("test.field")
	Journal.add("found", "A flower", "test.flower")
	suite.check(main._checkpoint_pending and writes.is_empty(), "a discovery queues the whole action before writing")
	await batch.finish()
	suite.eq(writes.size(), 1, "a burst of free-play changes makes a single checkpoint")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.check(data.world.get("test.free_play") == "done" and data.discovery.has("test.field") and data.journal.back().ref == "test.flower", "the file includes every effect of the discovery")
	Journal.mark_tried(Journal.entries().back(), true)
	await batch.finish()
	data = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.check(data.journal.back().tried and writes.size() == 2, "journal ticks save even without a new fact")
	WorldState.set_fact("test.free_play", "another")
	SaveService.autosave()
	await batch.finish()
	suite.eq(writes.size(), 3, "a direct save supersedes a queued checkpoint")
	SaveService.saved.disconnect(count_save)
	SaveService.restore(original)
	SaveService.autosave()
	await suite.frames()


## Without the shadow pass sun and sky are mixed in one go, which is darker
## on screen (by 28% on open ground). A struggling tablet may lose the shadows
## but not the daylight.
static func _same_light(suite: Node, world: World) -> void:
	var level: int = world._budget.level
	var evening := world.evening
	var worst := 0.0
	var shadow_error := 0.0
	suite.check(not world.player._quiet_outdoors(true), "the floor piano keeps the player's attention")
	var was_parading := world.player.on_parade
	world.player.on_parade = true
	suite.check(not world.player._quiet_outdoors(false), "the parade owns the pose even when standing still")
	world.player.on_parade = was_parading
	var contact := world.get_node_or_null("ContactShade") as MeshInstance3D
	for dusk: float in [0.0, 0.5, 1.0]:
		world._budget.level = 0
		world._shadow_quality()
		world.set_evening(dusk)
		var with := _on_the_ground(world, 0.8)
		var dark := _on_the_ground(world, 0.0)
		world._budget.level = 2
		world._shadow_quality()
		var without := _on_the_ground(world, 0.8)
		var shaded := _on_the_ground(world, 0.0)
		for i in 3:
			worst = maxf(worst, absf(without[i] / with[i] - 1.0))
			shadow_error = maxf(shadow_error, absf(shaded[i] / dark[i] - 1.0))
	suite.check(shadow_error < 0.01, "the tablet fallback preserves the sky fill on surfaces facing away from the sun")
	suite.check(contact != null and contact.is_visible_in_tree() and contact.mesh.get_surface_count() == 1
		and contact.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"contact shading remains a single non-shadow-casting surface without the shadow map")
	suite.check(not world.sun.shadow_enabled and worst < 0.15, "a struggling tablet keeps its daylight when the shadows go (%.1f%% off at most)" % (worst * 100.0))
	if contact:
		var tags: PackedVector2Array = contact.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var leaves := 0
		for tag in tags:
			if tag.x < 0. and tag.y < 0.:
				leaves += 1
		suite.check(leaves >= 6 and leaves < tags.size() and leaves % 6 == 0, "only the tree footprints carry canopy marks")
	world._budget.level = 1
	world._shadow_quality()
	world.set_evening(0.0)
	suite.check(world.sun.shadow_enabled and is_equal_approx(world.sun.light_color.r, World.SUN_DAY.r) and world.environment.ambient_light_energy < 0.5, "and has the ordinary sun and sky again when they come back")
	world._budget.level = level
	world._shadow_quality()
	world.set_evening(evening)


## Model the two rendering paths in screen space, at either end of the light ramp.
static func _on_the_ground(world: World, lit: float) -> Color:
	var sun := world.sun.light_color.srgb_to_linear() * world.sun.light_energy * lit
	var fill := world._shade_color() * (1.0 - lit)
	var sky := world.environment.ambient_light_color.srgb_to_linear() * world.environment.ambient_light_energy
	var out := Color.BLACK
	for i in 3:
		var shade := fill[i]
		if world.sun.shadow_enabled: # two layers, one added over the other
			out[i] = pow(sky[i], 1.0 / 2.2) + pow(sun[i] + shade, 1.0 / 2.2)
		else:
			out[i] = pow(sky[i] + sun[i] + shade, 1.0 / 2.2)
	return out
