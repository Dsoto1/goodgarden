extends RefCounted
## Calendar and cast for the chalk parade. Borrow the festival guests and
## dog already in the square. Extra animals have no bodies or tap areas.
const FEASTS := [82, 83, 166, 167, 250, 251]
const PETS := ["lamb", "dog", "cat", "sheep", "pig", "cow", "horse"]
var animals: Array[Node3D] = []
var guests: Array[CharacterModel] = []
var _seats: Array[Transform3D] = []
var _adults: Array[Node3D] = []
var _village: Node3D
var _dog: Wanderer
var _dog_at: Transform3D
var _elapsed := 0.0


static func completed_before(day: int) -> int:
	var total := 0
	for entry in Journal.entries():
		if entry.kind == "work" and int(entry.day) < day and str(entry.ref) == "parade_%d" % int(entry.day):
			total += 1
	return total


static func friends() -> Array[String]:
	var kinds: Array[String] = []
	for kind: String in PETS:
		if WorldState.has_fact("animals.%s.petted_day" % kind) or (kind == "lamb" and WorldState.has_fact("village.lost_sheep.played")):
			kinds.append(kind)
	if WorldState.has_fact("home.hens_fed_day"):
		kinds.append("chicken")
	if WorldState.has_fact("village.zacchaeus.shared") or WorldState.has_fact("kindness.figs_day"):
		kinds.append("bird")
	return kinds


func gather(host: Node3D, village: Node3D, level: int, feast: bool) -> void:
	_elapsed = 0.0
	var kinds := friends()
	if not feast:
		kinds.resize(mini(level, mini(kinds.size(), 2)))
	for kind in kinds:
		if kind == "dog":
			for w in village.get_children():
				if w is Wanderer and w.model is FarmAnimal and w.model.kind == "dog":
					_dog = w
					_dog_at = w.transform
					w.set_process(false)
					animals.append(w)
					break
			continue
		var animal := AnimalModel.make(kind)
		animal.name = kind.capitalize()
		host.add_child(animal)
		if kind in ["cow", "horse"]:
			animal.scale *= 0.72
		animals.append(animal)
	if feast:
		_village = village
		# Borrow their models only. The plaza must stay clear of colliders.
		for id in ["tobias", "amos", "ruth", "miriam"]:
			var adult: Node3D = host.world.npcs[id] if id == "miriam" else village._villagers[id][0]
			_adults.append(adult)
			adult.set_process(false)
			guests.append(adult.model)
			_seats.append(adult.model.transform)
			adult.model.set_expression("joy")
		for group in ["FestivalGuests", "Sam"]:
			var family := village.get_node_or_null(group)
			if family and family.is_visible_in_tree():
				for guest in family.get_children():
					if guest is CharacterModel:
						guests.append(guest)
						_seats.append(guest.transform)
						guest.set_expression("joy")
	march(0, Vector3(0, 0, 4.9))


func march(delta: float, child: Vector3, trail := Callable(), regroup := false) -> void:
	_elapsed += delta
	var still: bool = Settings.get_value("reduced_motion")
	# Two columns come from the bridge. Small animals keep pace with
	# the leader and leave the pictures in the middle clear.
	for i in animals.size():
		var animal := animals[i]
		var side := -1.0 if i % 2 else 1.0
		var z := 2.25 + (i / 2) * 0.82 + clampf(child.z - 3.0, 0, 2) * 0.15
		var goal := Vector3(side * (3.16 + 0.13 * sin(i)), 0.05, z)
		if animal.name == "Bird":
			goal = child + Vector3(0.65, 1.48, 0.25)
		elif trail.is_valid():
			goal = trail.call(child, 3.65 + i * 1.07)
			goal.y += 0.05
		if regroup:
			animal.position = goal
		elif delta == 0 and animal != _dog:
			animal.position = goal if still or animal.name == "Bird" else goal + Vector3.FORWARD * 0.56
		var move := (goal - animal.position).limit_length(delta * (3.7 if trail.is_valid() else 1.55))
		animal.position += move
		var face := move if move.length_squared() > 0.0001 else child - animal.position
		animal.rotation.y = lerp_angle(animal.rotation.y, atan2(-face.x, -face.z), minf(1, 9 * delta))
		var model := _dog.model if animal == _dog else animal
		if model is FarmAnimal:
			model.set_moving(move.length_squared() > 0.0001, 1.1)
		elif not still:
			animal.position.y = goal.y + absf(sin(_elapsed * 5 + i)) * (0.12 if animal.name == "Bird" else 0.045)
	for i in guests.size():
		var guest := guests[i]
		var x := float(i) - _adults.size() - (guests.size() - _adults.size() - 1) * 0.5
		var walk := 0.0 if still else sin(_elapsed * 1.6 + i * 0.45)
		var spot := Vector3(x * 0.98 + walk * 0.09, 0.05, 1.93 - absf(x) * 0.19)
		if i < _adults.size():
			x = (1.92 + (i / 2) * 1.04) * (-1 if i % 2 else 1)
			spot = Vector3(x, 0.05, 0.48 - absf(x) * 0.1)
			guest.animate(delta, 0.0, still)
		guest.global_position = _village.to_global(spot)
		guest.global_rotation = Vector3(0, PI + x * 0.13, 0)
		guest.gesture(0.0 if still else 0.4 + walk * 0.32)


func cheer() -> void:
	for guest in guests:
		guest.greet()
	if not Settings.get_value("reduced_motion"):
		for animal in animals:
			var model := _dog.model if animal == _dog else animal
			if model is FarmAnimal and model.kind in ["pig", "lamb", "dog"] and not model.is_hopping():
				model.hop()


func dismiss() -> void:
	for i in guests.size():
		guests[i].transform = _seats[i]
		guests[i].gesture(0)
		guests[i].set_expression("smile")
	for adult in _adults:
		adult.set_process(true)
	_adults.clear()
	guests.clear()
	_seats.clear()
	for animal in animals:
		if animal == _dog:
			_dog.transform = _dog_at
			_dog.set_process(true)
		else:
			animal.hide()
			animal.queue_free()
	animals.clear()
	_dog = null
