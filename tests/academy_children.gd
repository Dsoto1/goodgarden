extends RefCounted
## Three made-up children for the Parent Academy's tests and its preview.
## Nobody's garden is read. The first one is the open (throwaway) garden.

const Family := preload("res://scripts/academy/academy_family.gd")
const Store := preload("res://scripts/academy/academy_store.gd")
const Dates := preload("res://scripts/academy/academy_dates.gd")
const TODAY := "2026-09-14" # a Monday


static func move_in(folder: String) -> void:
	Store.folder = folder
	clear()
	Dates.today_override = TODAY
	WorldState.set_fact("player.name", "Anna")
	WorldState.set_fact("family.settings.work_level", "younger")
	Family.roster = func() -> Array: return [
		{"slot": 1, "open": true, "data": SaveService.snapshot()},
		{"slot": 2, "open": false, "data": ben()},
		{"slot": 3, "open": false, "data": {"world": {"player.name": "Clara", "family.branch": "c"}, "days": {"current_day": 3}}},
	]


static func move_out() -> void:
	clear()
	Store.folder = "user://academy"
	Dates.today_override = ""
	Family.roster = Callable()
	Family.evidence = null


static func clear() -> void:
	if DirAccess.dir_exists_absolute(Store.folder):
		for file in DirAccess.get_files_at(Store.folder):
			DirAccess.remove_absolute(Store.folder.path_join(file))


static func ben() -> Dictionary:
	var world := {"player.name": "Ben", "family.branch": "b", "family.settings.work_level": "older"}
	for id: String in ["harvest_flour", "mill_flour", "share_seeds", "good_samaritan"]:
		world["activity.%s.completed" % id] = 2
		world["activity.%s.last_day" % id] = 60
	return {"world": world, "days": {"current_day": 64}, "journal": [{"kind": "invitation", "text": "x", "day": 1}], "observations": [
		{"kind": "activity_started", "activity": "mill_flour"}, {"kind": "help_requested", "activity": "mill_flour"}, {"kind": "activity_completed", "activity": "mill_flour"},
		{"kind": "activity_started", "activity": "harvest_flour"}, {"kind": "activity_completed", "activity": "harvest_flour"},
		{"kind": "activity_set_aside", "activity": "share_seeds"},
		{"kind": "activity_completed", "activity": "good_samaritan"}, {"kind": "help_requested", "activity": "good_samaritan"},
	]}
