extends Node
## When two shoppers' errands cross, one recognises the other. They stay
## where they met so both can pick up the same step of their walk afterwards.
const Round := preload("res://scripts/world/neighbour_day.gd")

@onready var world := get_parent() as World
@onready var market: Region = world.regions.village
var pair: Array[Round] = []
var elapsed := 0.0
var _wait := 0.0
var _reply := 0.0
var _turn := 0


func _ready() -> void:
	Days.day_started.connect(_morning)
	_morning(Days.current_day)


func _morning(day: int) -> void:
	_release()
	_turn = day
	_wait = 0.65
	set_process(not Days.raining(day) and not Days.is_sunday())


func _process(delta: float) -> void:
	if not GameState.is_exploring():
		return
	var child := world.player.global_position
	if world.mood != "outdoor" or child.distance_squared_to(market.global_position) > 13.0 * 13.0 or Settings.get_value("reduced_motion"):
		if not pair.is_empty():
			_release()
		return
	if pair.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.25
			_meet(child)
		return
	for person in pair:
		if person.busy() or person.actor.global_position.distance_squared_to(child) < 3.1 * 3.1:
			_release()
			return
	elapsed += delta
	_exchange(pair[0], pair[1], delta, elapsed - 0.32)
	_exchange(pair[1], pair[0], delta, elapsed - _reply)
	if elapsed > _reply + 1.85:
		_release()


func _meet(child: Vector3) -> void:
	# Leave the north edge of the square to the guests at the long table.
	if market._guests.visible:
		return
	var nearby: Array[Round] = []
	for shopper: Wanderer in market.shoppers:
		var person := shopper.routine as Round
		if person._wave_time >= 0 or person.visiting or person.busy() or shopper.global_position.distance_squared_to(child) < 3.2 * 3.2:
			continue
		for other in nearby:
			var gap := shopper.global_position.distance_squared_to(other.actor.global_position)
			if gap < 1.3 * 1.3 or gap > 2.3 * 2.3:
				continue
			pair.assign([person, other] if _turn % 2 else [other, person])
			person.visit()
			other.visit()
			_reply = 1.22 + 0.12 * (_turn % 3)
			_turn += 1
			return
		nearby.append(person)


func _exchange(a: Round, b: Round, delta: float, t: float) -> void:
	var to := b.actor.global_position - a.actor.global_position
	a._face(atan2(-to.x, -to.z), delta)
	a.model.look_at_point(b.model.global_position + Vector3.UP * b.model.eye_height())
	if t >= 0.0 and t < delta:
		a.model.set_expression("joy")
	# Use their own hand gestures, finishing the first as the reply begins.
	a.model.gesture(smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(0.77, 1.28, t)))
	a.model.animate(delta, 0.0)


func _release() -> void:
	for person in pair:
		person.visiting = false
		person.model.gesture(0.0)
		person.model.look_at_point(null)
		person.model.set_expression("smile")
	pair.clear()
	elapsed = 0.0
	_wait = 10.0 + 2.4 * (_turn % 4)
