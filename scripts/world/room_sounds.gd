extends RefCounted
## Extra activities on the free side of six existing job rooms.
## Keep the object centre and the clear approach separate.
const Play := preload("res://scripts/ui/visit_play.gd")
const Pages := preload("res://scripts/ui/visit_pages.gd")
const Sewn := preload("res://scripts/world/sewn_thing.gd")
const Keepsake := preload("res://scripts/world/village_keepsake.gd")
const SPOTS := {
	"village_bakery": [Vector3(1.6,1,-2.04), Vector3(1.6,0,-1.05)],
	"village_workshop": [Vector3(1.53,.88,-2.4), Vector3(1.5,0,-1.48)],
	"farmhouse": [Vector3(.2,.56,-2.18), Vector3(.2,0,-1.24)],
	"shepherd_hut": [Vector3(1.8,2,-2.9), Vector3(1.55,0,-1.62)],
	"scriptorium": [Vector3(3.6,1,1.8), Vector3(2.63,0,1.8)],
	"ship_cabin": [Vector3(-3,2,-3.32), Vector3(-2.74,0,-2.02)],
}


static func build(world: World) -> void:
	for id: String in SPOTS:
		var room: Region = world.regions[id]
		var row: Array = SPOTS[id]
		var n := 53 + Pages.SPECIAL.find(id)
		var play := func() -> void: Play.start(room, n, _complete.bind(room), room.to_global(row[0]) + Vector3.UP*.6)
		var it := Interactable.create(room, row[1], Pages.ROOMS[n][2], play, .39, 1.4)
		it.name = "SoundStory"
		it.icon = Pages.ICON[Pages.ROOMS[n][0]]
		it.reach = 1.6
		it.round_thing(row[0], Vector2(1.16, .95))
		if id in ["village_bakery", "village_workshop"]:
			var bakery := id == "village_bakery"
			var at := Vector3(1.6,.87,-1.785) if bakery else Vector3(1.53,.84,-2.4)
			var step := posmod(int(WorldState.get_fact("discovery.room." + id, 0)), 3)
			Keepsake.place(it, at - it.position, "bakery" if bakery else "workshop", step)
			it.tap_box(at+Vector3.UP*(.26 if bakery else .664),Vector3(1.62,.83 if bakery else 1.42,1.07))


		if Pages.ROOMS[n][0] == "sew":
			# The bookmark lies on the sloping reading stand once it is made.
			var slope := Basis(Vector3.UP, -.4) * Basis(Vector3.RIGHT, -.72)
			Sewn.place(room, n, Transform3D(slope, row[0] + Vector3(0, .31, -.03) + slope.z*.02), .45)


static func _complete(room: Region) -> void:
	WorldState.set_fact("discovery.room." + room.region_id, 2)
	var keepsake := room.get_node_or_null("SoundStory/Keepsake") as Keepsake
	if keepsake:
		keepsake.pose(2,false)
