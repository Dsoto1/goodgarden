extends RefCounted
## Little sound stories on the existing furniture. Use the free
## side of each room so a discovery never takes the place of a letter job.
## Object centre, a clear approach, prompt, icon, sounds and captions.
const Keepsake := preload("res://scripts/world/village_keepsake.gd")
const SPOTS := {
	"village_bakery": [Vector3(1.6,1,-2.04), Vector3(1.6,0,-1.05), "Listen for the oven bell", "bread",
		[67,71,72], ["Ding! The rolls are rising.", "Ding! The tops are golden.", "Ding! A warm roll for each of us."]],
	"village_workshop": [Vector3(1.53,.88,-2.4), Vector3(1.5,0,-1.48), "Tap the wood", "music",
		["place","place","drum"], ["Tap! A roof to keep out the rain.", "Tap, tap! A bluebird moved in!", "A perch for a little visitor."]],
	"farmhouse": [Vector3(.2,.56,-2.18), Vector3(.2,0,-1.24), "Stir the soup", "pot",
		["plop","plop","plop"], ["Plop! A carrot.", "In goes a potato.", "A little stir. Soup for two!"]],
	"shepherd_hut": [Vector3(1.8,2,-2.9), Vector3(1.55,0,-1.62), "Call the flock", "sheep",
		["whistle","sheep","sheep"], ["A whistle over the hill…", "Baa! A lamb calls back.", "And here comes its mother!"]],
	"scriptorium": [Vector3(3.6,1,1.8), Vector3(2.63,0,1.8), "Turn the pages", "book",
		["page","page","page"], ["A tiny seed sleeps in the soil.", "Rain taps on its little roof.", "Two green leaves reach for the sun."]],
	"ship_cabin": [Vector3(-3,2,-3.32), Vector3(-2.74,0,-2.02), "Look out to sea", "boat",
		["splash","splash","whistle"], ["A silver tail in the waves!", "A dolphin leaps beside the ship.", "A little one follows!"]],
}


static func build(world: World) -> void:
	for id: String in SPOTS:
		var room: Region = world.regions[id]
		var row: Array = SPOTS[id]
		var it := Interactable.create(room, row[1], row[2], _listen.bind(room), .39, 1.4)
		it.name = "SoundStory"
		it.icon = row[3]
		it.reach = 1.6
		it.round_thing(row[0], Vector2(1.16, .95))
		if id in ["village_bakery", "village_workshop"]:
			var bakery := id == "village_bakery"
			var at := Vector3(1.6,.87,-1.785) if bakery else Vector3(1.53,.84,-2.4)
			var step := posmod(int(WorldState.get_fact("discovery.room." + id, 0)), 3)
			Keepsake.place(it, at - it.position, "bakery" if bakery else "workshop", step)
			it.tap_box(at+Vector3.UP*(.26 if bakery else .664),Vector3(1.62,.83 if bakery else 1.42,1.07))


static func _listen(room: Region) -> void:
	var row: Array = SPOTS[room.region_id]
	var key := "discovery.room." + room.region_id
	var i := posmod(int(WorldState.get_fact(key, 0)), 3)
	var sound: Variant = row[4][i]
	if sound is int:
		ToyPiano.play_note(room.get_tree(), sound, "bells")
	else:
		ToyPiano.play_fun(room.get_tree(), sound)
	HeartPuffs.burst(room, room.to_global(row[0]), "heart" if i == 2 else "sparkle", i+1)
	var keepsake := room.get_node_or_null("SoundStory/Keepsake") as Keepsake
	if keepsake:
		keepsake.pose((i+1)%3, not Settings.get_value("reduced_motion"))
	room.get_tree().call_group("main", "show_caption", room.tr(row[5][i]), 2.7)
	WorldState.set_fact(key, (i+1)%3)
	SaveService.autosave()
