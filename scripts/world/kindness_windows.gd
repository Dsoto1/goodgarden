extends MeshInstance3D
## A single flower mesh for the square. Each facade supplies its own local
## sill transform, so turning or moving a house also moves its window garden.
const Vine := preload("res://scripts/world/flowering_vine.gd")
const WINDOWS := &"kindness_windows"
const RIVER := "river"
# Children's flowers decorate the square's music, quilt and clock windows.
# Other friends and travellers share the river cottage on the way into town.
const FRIENDS := {
	"bakery": "Mr. Tobias", "workshop": "Mr. Amos", "wool": "Mrs. Ruth",
	"yellow": "Miss Miriam", "blue": "Pip", "red": "Rosie", "corner": "Tom",
}

var _sills := []
var _season := ""
var _displays := {}
var _sprays := {}
var _inside := {}


## The same cut flowers seen from the other side of each window.
## Keep only a weak reference to the cottage that is currently furnished.
func indoors(place: String, box: MeshInstance3D) -> void:
	_inside[place] = weakref(box)
	if _sprays.has(place):
		box.mesh = _sprays[place]
		box.material_override = material_override


func _settings_changed(key: String) -> void:
	if key == Christmas.KEY and not _displays.is_empty():
		_season = "Christmas" if Christmas.on() else Days.season()
		_paint()


static func mark(wall: Node3D, at: Vector3, place: String, dye: String, size := 1.0) -> void:
	wall.add_to_group(WINDOWS)
	wall.set_meta(WINDOWS, {
		"pose": Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at),
		"place": place, "dye": Palette.color(dye),
	})


func _ready() -> void:
	name = "KindnessWindows"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 47.0
	material_override = Style.material("solid", {"use_vertex_color": true})
	StaticBatch.mark_live(self)
	Settings.changed.connect(_settings_changed)
	for wall: Node3D in get_tree().get_nodes_in_group(WINDOWS):
		if get_parent().is_ancestor_of(wall):
			var sill: Dictionary = wall.get_meta(WINDOWS).duplicate()
			sill.pose = global_transform.affine_inverse() * wall.global_transform * sill.pose
			_sills.append(sill)


## A child's work adds up to three little pennants under that friend's
## sill. The harvest flags strung across the street keep the child's pattern.
func dress(stems: Dictionary, work: Dictionary) -> void:
	var season := "Christmas" if Christmas.on() else Days.season()
	var displays := {}
	for sill: Dictionary in _sills:
		var who: String = FRIENDS.get(sill.place, RIVER)
		displays[sill.place] = {
			"stems": stems.get(Gifts.journal_key(who), []),
			"flags": mini(3, work.get(who, 0)),
		}
	if _sills.is_empty() or (_season == season and _displays == displays):
		return
	_season = season
	_displays = displays
	_paint()


func _paint() -> void:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sill: Dictionary in _sills:
		var display: Dictionary = _displays[sill.place]
		var flowers := Vine.new().spray(sill.dye, display.stems, _season, display.flags)
		_sprays[sill.place] = flowers
		if _inside.has(sill.place):
			var box := _inside[sill.place].get_ref() as MeshInstance3D
			if box:
				box.mesh = flowers
				box.material_override = material_override
		batch.append_from(flowers, 0, sill.pose)
	mesh = batch.commit()
