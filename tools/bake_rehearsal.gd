extends Node
## Writes assets/rehearsal.tres: one bare material for every way of drawing
## that a garden uses, for the title to try out (scripts/world/rehearsal.gd).
## Run it again after adding shaders or new kinds of material:
##   godot --headless --path . res://tools/bake_rehearsal.tscn

var _looks := {"sky": null, "one": [], "many": [], "one by a lamp": [], "many by a lamp": []}
var _seen := {}


func _ready() -> void:
	Settings.persist = false
	SaveService.path = "user://bake/rehearsal.json"
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for christmas: bool in [false, true]:
		Settings.set_value(Christmas.KEY, christmas)
		main.start_new_game()
		var shelf := DrawAhead.new()
		main.world.add_child(shelf)
		shelf.fill()
		for i in 3:
			await get_tree().process_frame
		_looks.sky = _bare(main.world.environment.sky.sky_material)
		_collect()
	for list: String in _looks:
		if list != "sky":
			prints(list, _looks[list].size())
	var sheet := Resource.new()
	sheet.set_meta("looks", _looks)
	print("Saved" if ResourceSaver.save(sheet, Rehearsal.SHEET) == OK else "FAILED")
	get_tree().quit()


func _collect() -> void:
	var lamps: Array[AABB] = []
	for lamp: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		lamps.append(AABB(lamp.global_position, Vector3.ZERO).grow(lamp.omni_range))
	for thing: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var room := thing.global_transform * thing.get_aabb()
		var near := lamps.any(func(light: AABB) -> bool: return light.intersects(room))
		for look: Array in DrawAhead.looks(thing):
			var list: String = ("many" if look[0] else "one") + (" by a lamp" if near else "")
			var key := list + " " + DrawAhead.kind(look[1])
			if not _seen.has(key):
				_seen[key] = true
				_looks[list].append(_bare(look[1]))


## The material without its pictures and settings: the program is the same.
static func _bare(material: Material) -> Material:
	if material is ShaderMaterial:
		var plain := ShaderMaterial.new()
		plain.shader = material.shader
		return plain
	var copy: BaseMaterial3D = material.duplicate()
	for slot in BaseMaterial3D.TEXTURE_MAX:
		copy.set_texture(slot, null)
	return copy
