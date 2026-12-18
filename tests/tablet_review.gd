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
