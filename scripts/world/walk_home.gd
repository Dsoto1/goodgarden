extends RefCounted
## One neighbour's way home at the end of the day: perhaps a last thing to put
## away, then along the lanes to their own door, a look back, and in. They
## stop for a talk and let the child go first, as on every other errand
## (NeighbourDay, which asks for each step).

const Poses := preload("res://scripts/world/work_poses.gd")
const PACK := 4.6 # seconds at the stall
const COVERED := 1.5 # of them until the cloth is laid
const UNPEG := 1.15 # seconds to a piece of washing
const GOODBYE := 1.7
const SEEN := 9.0 # from how far it is worth waving

enum Part {TO_STALL, PACKING, TO_DOOR, GOODBYE_THEN, IN, HOME}

signal packed
## One more piece of the washing is in the basket.
signal taken_down

var part := Part.TO_DOOR
var _round: Node # neighbour_day.gd
var _stall := {} # {"at", "yaw"} in the world, or nothing to put away
var _door := {} # {"out", "in"}: in front of it, and on the threshold
var _way := PackedVector3Array()
var _asked := false # for the way
var _load := ""
var _clock := 0.0
var _pace := 1.0


func _init(person: Node, door: Dictionary, stall := {}) -> void:
	_round = person
	_door = door
	_stall = stall
	_pace = clampf(person._pace, 0.72, 1.0)
	if not stall.is_empty():
		part = Part.TO_STALL


func step(delta: float, to_child: Vector3) -> void:
	var person: Node3D = _round.actor
	var speed := 0.0
	_round.model.look_at_point(null)
	match part:
		Part.TO_STALL:
			speed = _along(_stall.at, delta, to_child)
			if speed < 0.0:
				_next(Part.PACKING)
		Part.TO_DOOR:
			speed = _along(_door.out, delta, to_child)
			if speed < 0.0:
				_next(Part.GOODBYE_THEN if to_child.length() < SEEN else Part.IN)
		Part.IN:
			speed = _along(_door.in, delta, Vector3.ZERO)
			if speed < 0.0:
				_next(Part.HOME)
		Part.PACKING:
			_clock += delta
			_round._face(_stall.yaw, delta)
			if _clock >= _long():
				_stall = _stall.get("then", {})
				_next(Part.TO_DOOR if _stall.is_empty() else Part.TO_STALL)
		Part.GOODBYE_THEN:
			if _clock == 0.0:
				_round.model.greet()
			_clock += delta
			_round._face(atan2(-to_child.x, -to_child.z), delta)
			_round.model.look_at_point(person.global_position + to_child + Vector3.UP * 1.1)
			if _clock >= GOODBYE:
				_next(Part.IN)
	_round.model.animate(delta, maxf(speed, 0.0), false)
	if part == Part.HOME:
		return
	if _round._rain and _round.talk:
		_round._set_tool("umbrella")
		_round._umbrella()
	elif part == Part.PACKING and _stall.has("pieces"):
		_unpeg(delta)
	elif part == Part.PACKING:
		_pack(delta)
	elif not _load.is_empty() and part != Part.GOODBYE_THEN:
		_round._set_tool(_load)
		_carry(0.0)
	else:
		_round._set_tool("")


## Both hands on the counter, the cloth over the goods, and what is left over
## taken up in the arms.
func _pack(delta: float) -> void:
	if _clock >= COVERED and _clock - delta < COVERED:
		packed.emit()
	var lift := smoothstep(PACK - 1.7, PACK - 0.5, _clock)
	if _round.model._carrying: # a basket of their own is enough
		Poses.lean(_round.model, 0.42 * smoothstep(0.0, 0.7, _clock) * (1.0 - lift))
	elif lift <= 0.0:
		_round._set_tool("")
		Poses.lean(_round.model, 0.42 * smoothstep(0.0, 0.7, _clock))
		for side: int in [-1, 1]:
			var sweep := 0.13 * sin(_clock * 2.6 + side)
			Poses.reach(_round.model, side > 0, Vector3(side * 0.24 + sweep, 0.98, -0.47), smoothstep(0.2, 0.8, _clock))
	else:
		_load = _stall.get("load", "flour")
		_round._set_tool(_load)
		Poses.lean(_round.model, 0.42 * (1.0 - lift))
		_carry(1.0 - lift)


func _long() -> float:
	return UNPEG * int(_stall.pieces) + 1.9 if _stall.has("pieces") else PACK


## Piece after piece off the line and into the basket at her feet.
func _unpeg(delta: float) -> void:
	var pieces: int = _stall.pieces
	var working := UNPEG * pieces
	var lift := smoothstep(working + 0.3, working + 1.6, _clock)
	var turn := fposmod(_clock, UNPEG) / UNPEG
	if _clock < working:
		if int((_clock + UNPEG * 0.45) / UNPEG) > int((_clock - delta + UNPEG * 0.45) / UNPEG):
			taken_down.emit()
		var up := sin(PI * smoothstep(0.02, 0.8, turn)) if turn < 0.42 else 1.0 - smoothstep(0.55, 0.95, turn)
		var along := 0.16 * sin(floorf(_clock / UNPEG) * 1.9)
		Poses.lean(_round.model, 0.34 * (1.0 - up))
		for side: int in [-1, 1]:
			Poses.reach(_round.model, side > 0, Vector3(side * 0.13 + along * up, lerpf(0.78, 1.62, up), lerpf(-0.40, -0.34, up)), smoothstep(0.0, 0.4, _clock))
	_load = "washing"
	_round._set_tool("washing" if _clock > UNPEG else "basket")
	if lift <= 0.0:
		if _round._prop:
			_round._prop.position = Vector3(0, 0.15, -0.46)
	else:
		Poses.lean(_round.model, 0.5 * sin(PI * lift))
		_carry(0.0)
		if _round._prop:
			_round._prop.position = Vector3(0, 0.15, -0.46).lerp(_round._prop.position, lift)


func _carry(low: float) -> void:
	if _round._prop:
		Poses.carry(_round.model, _round._prop, _load, Vector3(0, -0.13, -0.1) * low + Vector3.UP * 0.012 * sin(_round.model._phase))


func _next(to: Part) -> void:
	part = to
	_clock = 0.0
	_asked = false


## A stretch of the way; the pace, or -1 on arrival.
func _along(goal: Vector3, delta: float, to_child: Vector3) -> float:
	var person: Node3D = _round.actor
	if not _asked:
		_asked = true
		_way = PackedVector3Array()
		var map: RID = _round.world.walking_map(person.global_position)
		if part != Part.IN and NavigationServer3D.map_get_iteration_id(map) > 0:
			_way = NavigationServer3D.map_get_path(map, person.global_position, goal, true)
			if not _way.is_empty():
				_way.remove_at(0)
		if _way.is_empty() or _way[-1].distance_to(goal) > 0.1:
			_way.append(goal)
	while not _way.is_empty():
		var left := _way[0] - person.global_position
		left.y = 0.0
		if left.length() > 0.06:
			_round._face(atan2(-left.x, -left.z), delta)
			# The child goes first.
			if to_child.length_squared() > 0.0 and to_child.length_squared() < 0.84 and left.dot(to_child) > 0.0:
				return 0.0
			var speed := _pace * (clampf(left.length() / 0.4, 0.4, 1.0) if _way.size() == 1 else 1.0)
			var on := person.global_position + left.limit_length(delta * speed)
			person.global_position = Vector3(on.x, person.global_position.y, on.z)
			return speed
		_way.remove_at(0)
	return -1.0
