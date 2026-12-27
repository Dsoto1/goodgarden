extends Node
## Draws the owl, the hedgehog, the frogs and the washing once and keeps their meshes in
## assets/sculpts.res, so that the game only has to look them up. Run it after
## changing one of them:
##   godot --headless --path . res://tools/bake_sculpts.tscn

const Sculpt := preload("res://scripts/world/finds/sculpt.gd")
const ANIMALS := ["owl", "hedgehog", "frogs"]


func _ready() -> void:
	var library := MeshLibrary.new()
	var drawn := {}
	for animal: String in ANIMALS:
		var pieces: Dictionary = load("res://scripts/world/finds/%s.gd" % animal).pieces()
		for key: String in pieces:
			drawn[key] = pieces[key].call().mesh()
	var washing: Dictionary = load("res://scripts/world/wonders/washing.gd").drawn()
	for key: String in washing:
		drawn[key] = washing[key].call()
	for key: String in drawn:
		var item := library.get_last_unused_item_id()
		library.create_item(item)
		library.set_item_name(item, key)
		library.set_item_mesh(item, drawn[key])
	var error := ResourceSaver.save(library, Sculpt.BAKED, ResourceSaver.FLAG_COMPRESS)
	print("sculpts: %d pieces, %s" % [library.get_item_list().size(), error_string(error)])
	get_tree().quit(error)
