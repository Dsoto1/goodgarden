extends Node
## Map/DiscoveryService: which places the child has physically walked to.
## The illustrated map offers travel only to discovered places.

signal discovered(region_id: String)
## Every time the child walks into a place (for the HUD's place label).
signal entered(region_id: String)

## How many places must be found before the map is offered at all.
const MAP_UNLOCK_COUNT := 3

var _discovered: Dictionary = {} # region id -> day first visited
## The place the child is in now (innermost zone), for the HUD label.
var current := ""
var _inside: Array[String] = []


## Called when the child walks into a place. Map regions are also
## discovered; smaller named places (like "The River") are not.
func enter(place_id: String, counts_for_map := true) -> void:
	_inside.erase(place_id)
	_inside.append(place_id)
	current = place_id
	if counts_for_map:
		discover(place_id)
	entered.emit(place_id)


func leave(place_id: String) -> void:
	_inside.erase(place_id)
	if current == place_id:
		# The last named area no longer supplies the footsteps or music
		# out in the open valley.
		current = "valley" if _inside.is_empty() else _inside.back()
		entered.emit(current)


func discover(region_id: String) -> void:
	if _discovered.has(region_id):
		return
	_discovered[region_id] = Days.current_day
	discovered.emit(region_id)


func is_discovered(region_id: String) -> bool:
	return _discovered.has(region_id)


func discovered_ids() -> Array:
	return _discovered.keys()


func map_unlocked() -> bool:
	# A child who skipped a few invitations still needs a map for the first trip.
	if _discovered.size() >= MAP_UNLOCK_COUNT or Roads.place_open("farmlands"):
		return true
	for road in Roads.PLACES:
		if WorldState.has_fact("parade.road." + road):
			return true
	return false


func reset() -> void:
	_discovered.clear()
	_inside.clear()
	current = ""


func to_save() -> Dictionary:
	return _discovered.duplicate()


func from_save(data: Dictionary) -> void:
	_discovered.clear()
	for k: String in data:
		_discovered[k] = int(data[k])
