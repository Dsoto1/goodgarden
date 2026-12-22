extends Node3D
## The great oak in the Grove becomes the family's tree when a grown-up has
## shown the family tree in this garden (Family.can_read): a little lantern
## hangs from its boughs for each person, a blossom for someone remembered.
## No names in the world. "Look at our family tree" opens the album's tree.
## Otherwise the oak stays just as it is. Built as one merged mesh.

const Family := preload("res://scripts/family.gd")
## Strings start inside the leaves (the oak's lowest leaves are about
## 2 m up, its crown about 4.3 m across at its 1.5 scale) so the lanterns
## hang just below the crown, above a child's head.
const LOW := 2.25
const HIGH := 2.45
const NEAR := 0.75
const FAR := 1.5
## The bird feeders stand on this side (angles in the oak's x-z plane).
const FEEDER_SIDE := Vector2(0.15, 1.75)

var decor: Node3D
var look: Interactable
var _shown := "-"


func _ready() -> void:
	decor = Node3D.new()
	decor.name = "FamilyHangings"
	add_child(decor)
	look = Interactable.create(self, Vector3(-1.4, 0, 1.4), "Look at our family tree", func() -> void:
		get_tree().call_group("main", "open_family_tree"), 0.8, 2.2)
	look.round_thing(Vector3(0.1, 0.95, 0), Vector2(0.45, 1.9)) # the trunk, up to the lanterns
	look.icon = "tree"
	Settings.changed.connect(func(key: String) -> void:
		if key in ["family_tree", "tree_readers"]:
			refresh())
	WorldState.fact_changed.connect(func(key: String, _v: Variant) -> void:
		if key == "family.branch":
			refresh())
	SaveService.loaded.connect(func(_p: String) -> void: refresh())
	Days.day_started.connect(func(_d: int) -> void: refresh())
	refresh()


## How many hangings of each kind show now: {"lanterns", "blossoms"}.
func hanging() -> Dictionary:
	var out := {"lanterns": 0, "blossoms": 0}
	if not Family.can_read():
		return out
	for p in Family.tree():
		out["blossoms" if p.remembered else "lanterns"] += 1
	return out


func refresh() -> void:
	var people: Array = Family.tree() if Family.can_read() else []
	var marks := ""
	for p in people:
		marks += "b" if p.remembered else "l"
	var on := not people.is_empty()
	look.enabled = on
	look.collision_layer = MeshKit.LAYER_INTERACTABLE if on else 0
	if marks == _shown:
		return
	_shown = marks
	for c in decor.get_children():
		decor.remove_child(c)
		c.free()
	for i in marks.length():
		# Spread round the crown like sunflower seeds; no two in a row alike.
		var a := FEEDER_SIDE.y + fmod(i * 2.39996, TAU - (FEEDER_SIDE.y - FEEDER_SIDE.x))
		var r := lerpf(NEAR, FAR, fmod(i * 0.618034, 1.0))
		var top := lerpf(HIGH, LOW, (r - NEAR) / (FAR - NEAR)) + 0.08 * sin(i * 1.7)
		var drop := 0.45 + 0.3 * fmod(i * 0.381966, 1.0)
		var at := Vector3(cos(a) * r, top, sin(a) * r)
		MeshKit.box(decor, Vector3(0.012, drop, 0.012), at - Vector3(0, drop / 2.0, 0), "cloth_cream")
		var end := at - Vector3(0, drop, 0)
		if marks[i] == "b":
			for k in 5:
				var pa := TAU * k / 5.0
				MeshKit.sphere(decor, 0.055, end + Vector3(cos(pa) * 0.06, sin(pa) * 0.06 - 0.06, 0), "flower_pink", Vector3(1, 1, 0.5), 6, 3).rotation.y = a
			MeshKit.sphere(decor, 0.035, end - Vector3(0, 0.06, 0), "flower_yellow", Vector3.ONE, 6, 3)
		else:
			MeshKit.cylinder(decor, 0.055, 0.055, 0.03, end - Vector3(0, 0.015, 0), "wood_dark", 6)
			MeshKit.sphere(decor, 0.1, end - Vector3(0, 0.13, 0), "cloth_gold", Vector3(1, 1.25, 1), 7, 4)
			MeshKit.cylinder(decor, 0.045, 0.045, 0.025, end - Vector3(0, 0.255, 0), "wood_dark", 6)
	if marks.length() > 0:
		StaticBatch.merge(decor, INF)
		# Too small to need shadows: no extra shadow-pass draws.
		for mi: MeshInstance3D in decor.find_children("Batched", "MeshInstance3D", false, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
