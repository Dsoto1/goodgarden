class_name Wildflowers
extends Node3D
## Clumps of wildflowers in the valley's meadows that the child may pick, one
## flower at a time (see Gifts). A clump that has been picked rests until the
## next day. In winter there are none to pick.

## Where the clumps grow (world x/z, all on the valley floor).
const CLUMPS := [
	Vector2(-7.5, 8.5), Vector2(9.0, 10.5), Vector2(-17.0, -3.0), Vector2(22.0, 8.0), Vector2(-27.0, 7.0),
	Vector2(29.0, -4.0), Vector2(-12.0, 11.0), Vector2(-22.0, 4.0), Vector2(-28.4, 9.6), Vector2(27.4, 10.9),
]

var _clumps: Array[Node3D] = []


func build() -> void:
	for k in CLUMPS.size():
		var at: Vector2 = CLUMPS[k]
		var root := Node3D.new()
		root.name = "Clump%d" % k
		root.position = Vector3(at.x, Terrain.height(at.x, at.y), at.y)
		add_child(root)
		Props.place(root, "flowers_a" if k % 2 == 0 else "flowers_b", Vector3.ZERO, k * 1.3, 1.3)
		Props.place(root, "flower_a" if k % 2 == 0 else "flower_b", Vector3(0.5, 0, 0.3), k, 1.2)
		var key := "flowers.picked_%d" % k
		var it := Interactable.create(root, Vector3.ZERO, "Pick a flower", Callable(), 0.6, 0.9)
		it.guide_jobs.append("play.gift_day")
		it.done_from_jobs = false # giving one bunch doesn't stop the others glowing
		it.round_thing(Vector3(0.1, 0.2, 0.05), Vector2(0.7, 0.4))
		it.reach = 1.6
		it.action = func() -> void:
			if Gifts.count() >= Gifts.MAX:
				get_tree().call_group("main", "show_caption", tr("Your hands are full of flowers! Give them to someone you love."), 4.0)
				return
			var n := Gifts.pick(get_tree())
			WorldState.set_fact(key, Days.current_day)
			AudioService.play("place")
			HeartPuffs.burst(self, root.global_position + Vector3(0, 0.45, 0), "sparkle", 3)
			root.visible = false
			var said := tr("You picked a flower.") if n == 1 else tr("You have %d flowers now.") % n
			get_tree().call_group("main", "show_caption", said + " " + tr("Who will you give them to?"), 3.5)
		_clumps.append(root)
	sync()
	Days.day_started.connect(func(_d: int) -> void: sync())


func sync() -> void:
	var winter := Days.season() == "Winter"
	for k in _clumps.size():
		var picked := int(WorldState.get_fact("flowers.picked_%d" % k, -1)) == Days.current_day
		_clumps[k].visible = not winter and not picked
