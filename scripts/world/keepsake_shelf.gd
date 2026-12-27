extends Node3D
## A little shelf over the bed for the keepsakes of finished units. Only what
## the child chose to put there stands on it (Milestones.put_on_shelf), the
## newest five. Without any there is no shelf, so a room stays as it was.
##
## Each is a painted cut-out with its ribbon at the foot. A painting that Astra
## makes for a keepsake (content/curriculum/milestones.json) stands here too.

const Paint := preload("res://scripts/ui/orchard/orchard_paint.gd")
const AT := Vector3(-3.0, 2.2, -2.7)
const WIDE := 1.44
const ROOM := Milestones.SHELF
const TALL := 0.3

var _shown: Array = []


func _ready() -> void:
	StaticBatch.mark_live(self)
	position = AT
	Journal.changed.connect(refresh)
	refresh()


func refresh() -> void:
	var here := Milestones.on_display(ROOM)
	var now := here.map(func(e: Dictionary) -> String: return str(e["ref"]) + str(e["details"].get("award", "")))
	if now == _shown:
		return
	_shown = now
	for old in get_children():
		old.free()
	if here.is_empty():
		return
	MeshKit.box(self, Vector3(WIDE, 0.05, 0.26), Vector3.ZERO, "wood")
	for side: float in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(0.05, 0.14, 0.18), Vector3(side * WIDE * 0.38, -0.09, -0.02), "wood_dark")
	for n in here.size():
		var x := (n - (here.size() - 1) / 2.0) * (WIDE / ROOM)
		var picture := _cut_out(Milestones.picture_of(here[n]))
		picture.name = "Keepsake_%d" % n
		picture.position = Vector3(x, 0.03 + TALL / 2.0, 0.03)
		add_child(picture)
		if Milestones.is_quiet(here[n]):
			continue # a bookmark has no ribbon
		var dye := Style.flat(Milestones.ribbon(here[n]))
		for side: float in [-1.0, 1.0]:
			MeshKit.sphere(self, 0.034, Vector3(x + side * 0.034, 0.055, 0.075), "white", Vector3(1, 0.75, 0.5), 6, 4).material_override = dye


static func _cut_out(what: Texture2D) -> Sprite3D:
	var on := Sprite3D.new()
	var sheet := what as AtlasTexture
	if sheet:
		on.texture = sheet.atlas
		on.region_enabled = true
		on.region_rect = sheet.region
	else:
		on.texture = what
	var size := sheet.region.size if sheet else what.get_size()
	on.pixel_size = TALL / maxf(size.x, size.y)
	on.shaded = true
	on.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return on


## How many stand there, for the tests.
func shown() -> int:
	return _shown.size()
