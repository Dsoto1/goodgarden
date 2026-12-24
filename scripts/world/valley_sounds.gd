extends Node
## Zone boundaries and the dusk threshold drive both the music and the air.
## Only these small listening areas need more precision than the map labels.

@onready var world := get_parent() as World
var place := ""
var _bench: Zone
var _keys: Zone
var _beds: Zone
var _queued := false


func _ready() -> void:
	name = "ValleySounds"
	_bench = _listen(world.get_node("PrayerGarden"), Vector3(0, 1, 0.68), Vector3(5.9, 3, 4.8))
	_keys = _listen(world.get_node("FloorPiano"), Vector3.UP, Vector3(8.6, 3, 4.2))
	_beds = _listen(world, world.fireflies.CENTRES[1], Vector3(7.6, 5, 5))
	Discovery.entered.connect(_schedule.unbind(1))
	_schedule()


func _listen(parent: Node3D, centre: Vector3, size: Vector3) -> Zone:
	var zone := Zone.create(parent, centre, size)
	zone.player_entered.connect(_schedule)
	zone.player_exited.connect(_schedule)
	return zone


## One move can leave a room, cross a boundary and enter another area in
## the same frame. Wait for all three before asking for the next recording.
func _schedule() -> void:
	if not _queued:
		_queued = true
		refresh.call_deferred()


func refresh() -> void:
	_queued = false
	if not is_node_ready() or not is_inside_tree():
		return
	place = _location()
	AudioService.piano_focus(self, place == "floor_piano")
	var night := world.evening >= world.fireflies.DUSK
	var base := _background(place, night)
	# The first callers wake with the fireflies. Indoors the voices
	# of the garden fade away, leaving the chapel pad or quiet room.
	var insects := -80.0
	if world.fireflies.is_processing() and place != "mountains":
		insects = -10.0
		if place == "prayer_garden":
			insects = -6.0
		elif place in ["village", "city", "coast"]:
			insects = -16.0
	AudioService.set_ambience(base, 2.5 if night or place == "chapel" else 1.65, insects)
	get_tree().call_group("music", "set_place", place, world.evening)


func _location() -> String:
	if world.mood == "chapel":
		return "chapel"
	if world.mood == "home":
		return Discovery.current if world.regions.get(Discovery.current) is RoomRegion else "home"
	if _bench.inside or world.fireflies.at_bench:
		return "prayer_garden"
	if _keys.inside:
		return "floor_piano"
	if _beds.inside:
		return "garden"
	# The outside of a building has the sound of its surroundings.
	if Discovery.current in ["", "home", "chapel", "library", "atrium", "chapel_hall"]:
		return "valley"
	return Discovery.current


func _background(where: String, night: bool) -> String:
	if where == "chapel":
		return "chapel"
	if world.mood == "home":
		return "shore" if where == "ship_cabin" else "interior"
	if Days.raining():
		return "rain"
	if where in ["lake", "coast", "road_coast", "road_lake"]:
		return "shore"
	if Christmas.on() and not night and where in ["village", "city", "bellhaven"]:
		return "square" # as busy as ever, for all the snow
	if night or Days.snow() > 0.0 or Days.season() == "Winter" or where == "mountains":
		return "wind"
	match where:
		"village", "city", "bellhaven":
			return "square"
		"garden", "grove", "prayer_garden", "wilderness", "monastery", "river", "fishing_spot":
			return "boughs"
	return "outdoor"
