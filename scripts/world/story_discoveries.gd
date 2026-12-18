extends Node3D
## A child's previous tellings already live in the garden save. Let those
## same facts populate the valley, including on the first load of an old save.

const StoryScene := preload("res://scripts/world/story_discovery.gd")
const GardenBluebird := preload("res://scripts/world/discoveries/garden_bluebird.gd")
const BlueFlowers := preload("res://scripts/world/discoveries/bluebird_seed.gd")
const PLACES := [
	preload("res://scripts/world/discoveries/fields.gd"),
	preload("res://scripts/world/discoveries/fig_tree.gd"),
	preload("res://scripts/world/discoveries/market.gd"),
	preload("res://scripts/world/discoveries/waterside.gd"),
]


static func clearings() -> Array[Dictionary]:
	var patches: Array[Dictionary] = []
	for pot: Vector3 in [BlueFlowers.PATCH, BlueFlowers.COTTAGE, BlueFlowers.BAKERY]:
		patches.append({"rect": Rect2(pot.x - 0.48, pot.z - 0.48, 0.96, 0.96)})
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
		return BlueFlowers.clue()
	if id == "lost_sheep" and WorldState.get_fact("village.lost_sheep.played", false):
		return TranslationServer.translate("The lamb knows you now. Walk past the far corner of the vegetable garden and listen.")
	if id == "good_shepherd" and WorldState.get_fact("village.lost_sheep.played", false):
		return TranslationServer.translate("Ring the shepherd’s bell by the gate. Who comes running when the bell rings?")
	if id == "good_samaritan" and WorldState.get_fact("village.good_samaritan.played", false):
		return TranslationServer.translate("Visit the donkey by the blue house. Stand close, then walk toward the well. Who follows you?")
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
			world.add_child(BlueFlowers.new())
	elif guest:
		world.remove_child(guest)
		guest.queue_free()
		var flowers := world.get_node("BlueFlowers")
		flowers.dismiss()
		world.remove_child(flowers)
		flowers.queue_free()
