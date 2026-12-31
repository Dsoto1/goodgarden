class_name SaturdayPlan
extends RefCounted
## A child's choices, kept separately from letters, jobs and progress gates.
## Only a chosen stop has a guide. Between stops there is no clock to beat.

const KEY := "play.saturday_plan"
const MUSIC := "play.piano_day"
const FRIENDS := "play.saturday_day"
const IDEAS := {
	"home.hens_fed_day": ["Feed the hens", "at the coop by home", "hen"],
	"animals.lamb.petted_day": ["Pet a lamb", "in the pasture", "sheep"],
	"play.fished_day": ["Go fishing", "at the river", "fish"],
	MUSIC: ["Play music", "in your backpack", "piano"],
	"home.table_set_day": ["Set the table", "at home", "table"],
}
## Offer familiar stops until Monday's first trip. Children are still free
## to find the picnic, river and fold on their own.
const FIRST_SATURDAY := {
	"animals.dog.petted_day": ["Pet the dog", "in the village square", "dog"],
	"npc.miriam.greeted_day": ["Visit Miss Miriam", "in her garden", "seedling"],
	"animals.cat.petted_day": ["Pet the cat", "at home", "cat"],
	MUSIC: IDEAS[MUSIC],
	"home.hens_fed_day": IDEAS["home.hens_fed_day"],
	"home.table_set_day": IDEAS["home.table_set_day"],
}
const GAMES := {
	"picnic": ["Join the picnic", "by the pond", "picnic"],
	"kites": ["Fly a kite", "on the hill by the pond", "kite"],
	"snowman": ["Build a snowman", "by the pond", "snowman"],
}


static func available() -> bool:
	return Days.weekday() == "saturday" and not Invitations.has_unread() and TodaysWork.letter().is_empty()


static func ideas() -> Dictionary:
	if Days.current_day == 6:
		return FIRST_SATURDAY
	var list := {}
	var event := SaturdayFun.event_for(Days.current_day)
	if GAMES.has(event):
		list[FRIENDS] = GAMES[event]
	list.merge(IDEAS)
	return list


static func done(key: String) -> bool:
	return WorldState.matches([{"fact": key, "is_today": true}])


static func saved() -> Dictionary:
	if not available():
		return {}
	var data: Variant = WorldState.get_fact(KEY)
	if data is Dictionary and data.get("day") == Days.current_day and data.get("picks") is Array:
		return data
	return {}


static func picks() -> Array[String]:
	var selected: Array[String] = []
	var choices := ideas()
	for key: Variant in saved().get("picks", []):
		if key is String and choices.has(key) and key not in selected:
			selected.append(key)
			if selected.size() == 2:
				break
	return selected


static func choose(selected: Array[String], lead: String) -> void:
	if available():
		WorldState.set_fact(KEY, {"day": Days.current_day, "picks": selected.duplicate(), "lead": lead})
		SaveService.autosave()


## Day facts already survive reloads. A finished stop means free play until
## the child explicitly starts the next one, even after reopening the game.
static func current() -> Dictionary:
	var plan := saved()
	var key: Variant = plan.get("lead", "")
	if not key is String or key.is_empty() or key not in plan.picks or done(key):
		return {}
	var info: Array = ideas().get(key, [])
	if info.is_empty():
		return {}
	return {"fact": key, "text": info[0], "where": info[1], "icon": info[2]}
