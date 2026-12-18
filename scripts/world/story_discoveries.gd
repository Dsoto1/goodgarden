extends Node3D
## A child's previous tellings already live in the garden save. Let those
## same facts populate the valley, including on the first load of an old save.

const StoryScene := preload("res://scripts/world/story_discovery.gd")
const GardenBluebird := preload("res://scripts/world/discoveries/garden_bluebird.gd")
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
	if id == "zacchaeus" and WorldState.get_fact(StoryScene.SHARED_FIGS, false):
		return TranslationServer.translate("You shared your figs. Who is waiting on the fence beside your four garden beds?")
	if id == "lost_sheep" and WorldState.get_fact("village.lost_sheep.played", false):
		return TranslationServer.translate("The lamb knows you now. Walk past the far corner of the vegetable garden and listen.")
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
	if key == StoryScene.SHARED_FIGS or key == "chapel.zacchaeus.visits":
		_garden_guest()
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


func _garden_guest() -> void:
	# A save can restore the chapel and the village facts in either order.
	var world := get_parent() as World
	var guest := world.get_node_or_null("GardenBluebird")
	if WorldState.get_fact(StoryScene.SHARED_FIGS, false) and int(WorldState.get_fact("chapel.zacchaeus.visits", 0)) > 0:
		if not guest:
			var bird := GardenBluebird.new()
			bird.name = "GardenBluebird"
			bird.world = world
			world.add_child(bird)
	elif guest:
		world.remove_child(guest)
		guest.queue_free()
