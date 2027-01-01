extends Node3D
## One temporary game outdoors. Only the pet and toys move. Children can
## choose again, press Stop or simply walk away, even in mid-throw.
const Space := preload("res://scripts/world/pet_play_space.gd")
const Finds := preload("res://scripts/world/pet_finds.gd")
const Toys := preload("res://scripts/world/pet_toys.gd")
const Bond := preload("res://scripts/world/pet_bond.gd")
const Chalk := preload("res://scripts/world/parade_chalk.gd")
const Hands := preload("res://scripts/world/work_poses.gd")
const ROLLS := ["cat", "calf"]
const COLLECTS := ["puppy", "bunny", "piglet"]
const GAMES := {
	"puppy": ["Throw the stick", "dog", "Tap a paw to throw the stick!", 4.3],
	"cat": ["Roll the yarn", "pets", "Roll the yarn to a paw. Watch those little feet!", 3.7],
	"calf": ["Roll the ball", "cow", "Tap a paw. Can the calf roll it back?", 3.1],
	"bunny": ["Pick a daisy", "flower", "Which daisy shall we bring back?", 2.9],
	"bird": ["Sing here", "music", "Pick a sunflower to hear a little whistle.", 4.4],
	"lamb": ["Hop over", "clap", "Tap the flowers. Up and over!", 3.25],
	"piglet": ["Sniff here", "leaf", "Pick some leaves for that little nose!", 3.1],
	"foal": ["Race to the flag", "flag", "Which flag shall we race to?", 4.9],
}
const PREP := .35
const AIR := .68
const ROLL := .86

enum Phase { READY, GO, FIND, HOME, HELLO }
var phase := Phase.READY
var rounds := 0
var _world: World
var _child: Player
var _pet: Wanderer
var _kind := ""
var _habit := ""
var _origin: Vector3
var _start: Vector3
var _start_yaw: float
var _still := false
var _current := -1
var _lanes: Array[Space.Lane]
var _places: Array[Node3D] = []
var _targets: Array[Interactable] = []
var _toy: MeshInstance3D
var _gift: Node3D
var _clock := 0.0
var _duration := 0.0
var _release: Vector3
var _called := false
var _handoff: Vector3
var _floor_y: float
static var _chalk := {}


func begin(pet: Wanderer, world: World, kind: String) -> bool:
	name = "PlayTogether"
	top_level = true
	global_transform = Transform3D.IDENTITY
	_world = world
	_child = world.player
	_pet = pet
	_kind = kind
	_origin = _child.global_position
	_start = _pet.global_position
	_floor_y = _start.y
	_start_yaw = _pet.rotation.y
	_habit = Bond.favorite(kind)
	_still = Settings.get_value("reduced_motion")
	_lanes = Space.new().places(world, _start, kind, _habit == "walk")
	if _lanes.is_empty():
		return false
	if _toss():
		_toy = Toys.make(kind)
		add_child(_toy)
	for i in _lanes.size():
		_make_place(i)
	if not Interaction.begin_play(pet.stop_play, _targets):
		return false
	_ready_again()
	get_tree().call_group("main", "show_caption", tr(GAMES[kind][2]), 4.5)
	return true


func _toss() -> bool:
	return _kind == "puppy" or _kind in ROLLS


func _make_place(i: int) -> void:
	var lane := _lanes[i]
	var place := Node3D.new()
	add_child(place)
	_places.append(place)
	place.position = lane.along(.70) if _kind == "lamb" else lane.end
	# One ring of chalk, laid on the slope itself. Turn it toward the child.
	var drawing := 4 if _toss() else 3
	var chalk: MeshInstance3D
	if _chalk.has(drawing):
		chalk = MeshInstance3D.new()
		chalk.mesh = _chalk[drawing][0]
		chalk.material_override = _chalk[drawing][1]
		chalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		chalk = Chalk.new().draw(drawing)
		_chalk[drawing] = [chalk.mesh, chalk.material_override]
	place.add_child(chalk)
	chalk.position.y = lane.lift
	var facing := _world.rig.camera.global_basis.z.slide(lane.up).normalized()
	chalk.basis = Basis.looking_at(-facing, lane.up).scaled(Vector3.ONE * 1.12)
	if not _toss():
		var prop := Toys.make(_kind)
		place.add_child(prop)
		prop.position.y = Toys.height(_kind) + .04
		prop.rotation.y = atan2(-facing.x, -facing.z)
		if _kind == "lamb":
			var way := lane.end - _start
			prop.rotation.y = atan2(-way.x, -way.z)
	var it := Interactable.create(place, Vector3.ZERO, GAMES[_kind][0], _choose.bind(i), .78, .76)
	it.tap_box(Vector3.UP * .25, Vector3(1.65, .83, 1.65))
	it.reach = 6.6
	it.icon = GAMES[_kind][1]
	it.leaves_room = true
	# The mark itself is the picture. Avoid a second floating badge.
	it._marker.free()
	it._marker = null
	_targets.append(it)


func _ready_again() -> void:
	phase = Phase.READY
	_clock = 0.
	for i in _places.size():
		_places[i].show()
		_targets[i].enabled = true
	if _toy:
		_toy.visible = not _gift
		_toy.rotation = Vector3.ZERO
		_toy.position = _child.model.hand_position()
	_stand()
	if _kind == "bird":
		_pet.global_position = _child.model.perch_position()
	_child.model.look_at_point(null)


func _choose(i: int) -> void:
	if phase != Phase.READY or not GameState.is_exploring():
		return
	_current = i
	_start_yaw = _pet.rotation.y
	phase = Phase.GO
	_clock = 0.
	_called = false
	var lane := _lanes[i]
	_child._turn_to(_places[i])
	var speed: float = GAMES[_kind][3]
	_duration = maxf(.84, lane.distance / (speed * (1.1 if _habit == "play" else 1.)))
	if _kind in ROLLS:
		_duration = maxf(_duration, ROLL)
	for j in _places.size():
		if j != i:
			_places[j].hide()
	_release = _child.model.hand_position()
	if not _still and Gifts.count() == 0:
		_child.in_hand = _hands
	_handoff = _gift.get_child(0).global_position if _gift and _toy and not _still else _release
	if _gift:
		_put_down()
	if _toy:
		_toy.show()
		_toy.position = _handoff
	AudioService.play("place")


func _put_down() -> void:
	if is_instance_valid(_gift):
		_gift.hide()
		_gift.queue_free()
		_gift = null
		_pet.model.remove_meta(&"offering")


func _hands() -> void:
	if _still or phase != Phase.GO:
		return
	var model := _child.model
	var t := minf(_clock / PREP, 1.)
	var weight := smoothstep(0., .10, _clock) * (1. - smoothstep(PREP, PREP + .24, _clock))
	if weight <= 0.0:
		return
	if _kind == "puppy":
		var swing := smoothstep(.48, 1., t)
		var wrist := Vector3(.33, 1.22 + .14 * sin(PI * t), .20 - swing * .71)
		Hands.reach(model, true, wrist * model._height, weight)
	elif _kind in ROLLS:
		Hands.lean(model, .32 * weight)
		Hands.reach(model, true, Vector3(.22, .65, .13 - .57 * t) * model._height, weight)
	else:
		Hands.reach(model, true, Vector3(.26, 1.18, -.50) * model._height, weight)


func _free_hands() -> void:
	if _child.in_hand.get_object() == self:
		_child.in_hand = Callable()
	_child.model.look_at_point(null)


func step(delta: float) -> void:
	if not is_instance_valid(_child) or _child.global_position.distance_squared_to(_origin) > .55 * .55 \
			or not GameState.is_exploring() or _world.mood != "outdoor" or _child.is_sitting() \
			or not Interaction.playing() or _child.on_parade or not Pets.may_walk():
		_pet.stop_play()
		return
	if phase == Phase.READY:
		if _kind == "bird":
			_pet.global_position = _child.model.perch_position()
		elif not _still:
			var toward := _child.global_position - _start
			_pet.rotation.y = lerp_angle(_pet.rotation.y, atan2(-toward.x, -toward.z), minf(delta * 6., 1.))
		if _toy and _toy.visible:
			_toy.position = _child.model.hand_position()
		return
	var lane := _lanes[_current]
	_clock += minf(delta, .10)
	match phase:
		Phase.GO:
			_out(lane)
		Phase.FIND:
			_discover(lane)
		Phase.HOME:
			_return(lane)
		Phase.HELLO:
			var wait := 1.0 if _habit == "rest" else .54
			if _kind in ROLLS and not _still:
				var at := lane.along(.12, true) + Vector3.UP * Toys.height(_kind)
				_toy.position = at.lerp(_child.model.hand_position(), smoothstep(.08, wait, _clock))
			if _clock >= wait:
				_ready_again()


func _out(lane: Space.Lane) -> void:
	# Disarm the selected spot just after release to swallow a double-tap.
	if _clock >= .65 and _targets[_current].enabled:
		_targets[_current].enabled = false
	var release := PREP if _toss() else .12
	var progress := clampf((_clock - release) / _duration, 0., 1.)
	if _toy:
		if _clock < PREP:
			_release = _child.model.hand_position()
			_toy.position = _handoff.lerp(_release, smoothstep(0., PREP * .65, _clock))
		else:
			var t := clampf((_clock - PREP) / (AIR if _kind == "puppy" else ROLL), 0., 1.)
			if _kind == "puppy":
				# The child lets go at the wrist. A short spin lands it
				# broadside and leaves it there until the puppy reaches it.
				_toy.position = _release.lerp(lane.end + Vector3.UP * Toys.height(_kind), t)
				if not _still:
					_toy.position.y += 3.8 * t * (1. - t)
					_toy.rotation.y = PI * t
			else:
				_roll(lane, t)
				_toy.position = _release.lerp(_toy.position, smoothstep(0., .36, t))
	if progress > 0.:
		_travel(lane, progress, false)
	if progress >= 1.:
		_stand()
		_free_hands()
		phase = Phase.FIND
		_clock = 0.


func _roll(lane: Space.Lane, t: float) -> void:
	_toy.position = lane.along(t, true) + Vector3.UP * Toys.height(_kind)
	if not _still:
		var direction := (lane.end - _origin).slide(Vector3.UP).normalized()
		_toy.basis = Basis(Vector3.UP.cross(direction), t * lane.end.distance_to(_origin) / Toys.height(_kind))


func _travel(lane: Space.Lane, progress: float, back: bool) -> void:
	var t := progress if not back else 1. - progress
	var way := (lane.end - _start).slide(Vector3.UP).normalized()
	var at := lane.along(t)
	var lift := 0.
	if _kind == "bird":
		var perch := _child.model.perch_position()
		var flower := lane.end + Vector3.UP * (Toys.height("bird") * 2 + .05)
		at = perch.lerp(flower, t)
		if not _still:
			lift = .84 * sin(PI * t)
			_pet.model.rotation.z = sin(t * 12.) * .16
	else:
		if _pet.model is FarmAnimal:
			(_pet.model as FarmAnimal).set_moving(true, lane.distance / _duration)
		if not _still:
			match _kind:
				"bunny":
					lift = .235 * absf(sin(PI * t * 3.))
				"lamb":
					var jump := clampf((t - .42) / .56, 0., 1.)
					lift = 1.8 * jump * (1. - jump)
				"cat":
					lift = .27 * sin(PI * smoothstep(.64, 1., t))
				"foal":
					lift = .066 * absf(sin(PI * t * 5.))
	# Stop a nose short of the toy.
	if _kind not in ["bird", "lamb"]:
		at -= way * minf(.33, lane.distance * .14) * smoothstep(.6, 1., t)
	_floor_y = at.y
	_pet.global_position = at + Vector3.UP * lift
	if back:
		way = -way
	var yaw := atan2(-way.x, -way.z)
	if _still:
		_pet.rotation.y = yaw
	else:
		var from := _start_yaw if not back else yaw + PI
		_pet.rotation.y = lerp_angle(from, yaw, smoothstep(0., .2, progress))


func _stand() -> void:
	if _pet.model is FarmAnimal:
		(_pet.model as FarmAnimal).set_moving(false)
	_pet.model.rotation = Vector3.ZERO


func _discover(lane: Space.Lane) -> void:
	var sniff := .95 if _kind == "piglet" else .55
	var t := minf(_clock / sniff, 1.)
	if not _still:
		if _kind in COLLECTS or _kind in ROLLS:
			_pet.model.rotation.x = -.26 * sin(t * PI)
		if _kind == "piglet":
			_places[_current].get_node("Plaything").rotation.y = sin(t * 19.) * .24
		elif _kind == "foal":
			_pet.global_position.y = lane.end.y + .17 * absf(sin(t * TAU))
		elif _kind == "bird":
			_pet.model.rotation.z = .21 * sin(t * TAU)
	if not _called and t >= .48:
		_called = true
		if _kind in COLLECTS:
			if _toy:
				_toy.hide()
			_places[_current].hide()
			_gift = Finds.bring(_pet.model, _kind, false)
		if _kind == "bird":
			ToyPiano.play_at(_pet, "whistle", 4.0, 1.32 if _current == 0 else 1.0)
		elif _kind == "lamb":
			ToyPiano.play_at(_pet, "clap", 3.0)
		elif _kind == "piglet":
			SoundSpot.once(_pet, "pig", Vector3.ZERO, 12., -12.)
		else:
			AudioService.play("step")
		HeartPuffs.burst(self, _pet.global_position + Vector3.UP * .63, "sparkle", 2)
	if t >= 1.:
		_stand()
		phase = Phase.HOME
		_clock = 0.


func _return(lane: Space.Lane) -> void:
	var t := clampf(_clock / _duration, 0., 1.)
	if _kind in ROLLS:
		_roll(lane, 1. - smoothstep(0., .91, t) * .88)
	_travel(lane, t, true)
	if t < 1.:
		return
	_stand()
	_pet.global_position = _start if _kind != "bird" else _child.model.perch_position()
	var toward := _origin - _start
	_pet.rotation.y = atan2(-toward.x, -toward.z) if _kind != "bird" else _child.model.global_rotation.y
	_start_yaw = _pet.rotation.y
	rounds += 1
	if rounds == 1:
		Bond.share(_kind, "play")
		if not _still:
			Bond.expression(_pet.model, false, .65 if _habit == "pat" else .28)
	HeartPuffs.burst(self, _pet.global_position + Vector3.UP * .57, "heart", 2)
	AudioService.play("pet")
	phase = Phase.HELLO
	_clock = 0.


func finish() -> void:
	Interaction.end_play(_pet.stop_play)
	hide()
	_put_down()
	if is_instance_valid(_child):
		_free_hands()
	# Stop can be tapped at the very top of a jump.
	if _kind != "bird":
		_pet.global_position.y = _floor_y
	_stand()
