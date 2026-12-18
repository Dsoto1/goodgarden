extends Node3D
## A child's previous tellings already live in the garden save. Let those
## same facts populate the valley, including on the first load of an old save.

const PLACES := [
	preload("res://scripts/world/discoveries/fields.gd"),
	preload("res://scripts/world/discoveries/fig_tree.gd"),
	preload("res://scripts/world/discoveries/market.gd"),
	preload("res://scripts/world/discoveries/waterside.gd"),
]


static func clearings() -> Array[Dictionary]:
	var patches: Array[Dictionary] = []
	for place in PLACES:
		for spec: Dictionary in place.SPOTS.values():
			if spec.has("lawn"):
				var p: Vector3 = spec.pos
				var patch: Rect2 = spec.lawn
				patch.position += Vector2(p.x, p.z)
				patches.append({"rect": patch})
	return patches


static func hint(id: String) -> String:
	if id == "mustard_seed":
		return TranslationServer.translate("Look for two birds in the yellow flowers by the chapel birdbath.")
	for place in PLACES:
		if place.SPOTS.has(id):
			return TranslationServer.translate(place.SPOTS[id].hint)
	return ""


func _ready() -> void:
	name = "StoryDiscoveries"
	for place in PLACES:
		for id: String in place.SPOTS:
			var key := "chapel.%s.visits" % id
			_changed(key, WorldState.get_fact(key))
	WorldState.fact_changed.connect(_changed)


func _changed(key: String, value: Variant) -> void:
	if not key.begins_with("chapel.") or not key.ends_with(".visits"):
		return
	var id := key.get_slice(".", 1)
	for place in PLACES:
		if not place.SPOTS.has(id):
			continue
		var current := get_node_or_null(id)
		if value != null and int(value) > 0:
			if not current:
				var scene = place.new()
				scene.setup(get_parent(), id, place.SPOTS[id])
				add_child(scene)
		elif current:
			current._leave()
			remove_child(current)
			current.queue_free()
		return
