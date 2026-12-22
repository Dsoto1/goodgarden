extends Node
## Tobias takes the second loaf from his counter to Miriam at the garden
## gate. Both keep their real tap targets and resume the jobs they left.
const Round := preload("res://scripts/world/neighbour_day.gd")
const Bread := preload("res://scripts/world/share_bread.gd")
const DELIVERED := "village.loaf_day"
enum Phase { WAIT, OUT, MEET, GIVE, BACK, DONE }

# World coordinates. Keep left of the long table, between the fountain
# and the shoppers, then take the east side of the bridge. Leave the centre
# of the garden gate clear while the neighbours talk.
const ROAD := [
	Vector3(2.69, 0, -33.58), Vector3(2.73, 0, -31.05),
	Vector3(3.93, 0, -29.14), Vector3(3.96, 0, -26.13),
	Vector3(4.16, 0, -25.11), Vector3(5.28, 0, -24.63),
	Vector3(6.23, 0, -23.22), Vector3(6.24, 0, -20.58),
	Vector3(6.04, 0, -18.65), Vector3(6.04, 0, -9.58),
	Vector3(6.31, 0, -6.1), Vector3(6.16, 0, -1.8), Vector3(6.2, 0, 1.08),
]
const GATE := [Vector3(9.68, 0, 3.17), Vector3(8.09, 0, 2.7), Vector3(7.28, 0, 1.08)]

@onready var world := get_parent() as World
@onready var baker := world.regions.village._villagers.tobias[0].routine as Round
@onready var miriam := world.npcs.miriam.routine as Round
var phase := Phase.WAIT
var _bread: Bread
var _outbound: Array[Vector3] = []
var _garden: Array[Vector3] = []
var _clock := 0.0
var _hand_off := 0.0
var _paused := false
var _helped := false


func _ready() -> void:
	Days.day_started.connect(_morning)
	Settings.changed.connect(_setting)
	Interaction.interacted.connect(_interact)
	Dialogue.conversation_started.connect(_talk)
	_morning(Days.current_day)


func _morning(day: int) -> void:
	if _bread:
		_bread.clear()
		_bread = null
	_outbound.clear()
	_garden.clear()
	_paused = false
	_clock = 0.0
	_hand_off = 0.0
	_helped = false
	phase = Phase.WAIT
	if int(WorldState.get_fact(DELIVERED, 0)) == day:
		_bread = Bread.new(baker.model, miriam.model)
		_bread.finish()
		phase = Phase.DONE
	elif not baker.can_watch() or not miriam.can_watch() or Days.winter_snowfall() or world.regions.village._guests.visible:
		phase = Phase.DONE
	set_process(phase != Phase.DONE)


func _setting(key: String) -> void:
	if key != "reduced_motion" or not Settings.get_value(key) or phase in [Phase.WAIT, Phase.DONE]:
		return
	baker.settle()
	miriam.settle()
	if phase == Phase.BACK:
		# Her loaf stays in the basket even on a quiet afternoon.
		phase = Phase.DONE
		set_process(false)
	else:
		_morning(Days.current_day)


func _interact(target: Interactable) -> void:
	if (target == baker.talk and baker.visiting) or (target == miriam.talk and miriam.visiting):
		_pause()


func _talk(id: String) -> void:
	if (id == "tobias" and baker.visiting) or (id == "miriam" and miriam.visiting):
		_pause()


func _pause() -> void:
	if not _paused and phase != Phase.BACK:
		_bread.pause()
		_paused = true


func _ready_to_go() -> bool:
	# Only depart after setting out the first loaf. If the child has been
	# asked to find Tobias at the bakery, wait until that work is done.
	if not baker._arrived or baker.route[baker.station].work != "serve" or baker.elapsed < 1.32:
		return false
	if baker.busy() or miriam.watching or baker._wave_time >= 0 or Gifts.count() > 0:
		return false
	if world.player.global_position.distance_squared_to(baker.actor.global_position) < 2.3 * 2.3:
		return false
	# The basket activity promises a spare roll for Miriam. Follow through
	# even when a baking day falls outside the usual delivery mornings.
	_helped = WorldState.get_fact("village.bread_day") == Days.current_day or WorldState.get_fact("village.baked_day") == Days.current_day
	if not _helped and Days.weekday() not in ["monday", "wednesday", "saturday"] and not Days.after_rain():
		return false
	var letter := Content.get_invitation(str(Days.definition().get("invitation", "")))
	for job in TodaysWork.jobs(letter):
		if not job.done and (job.activity == "oven_bake" or job.activity in baker.talk.guide_jobs or job.get("fact", "") in baker.talk.guide_jobs):
			return false
	return true


func _process(delta: float) -> void:
	if phase == Phase.DONE or not GameState.is_exploring() or world.mood != "outdoor":
		return
	# A neighbour at the child's supper table cannot deliver a loaf.
	if Settings.get_value("reduced_motion") or not baker.actor.visible or not miriam.actor.visible:
		return
	if phase == Phase.WAIT:
		if not _ready_to_go():
			return
		_bread = Bread.new(baker.model, miriam.model)
		_outbound.assign(ROAD)
		baker.visit()
		phase = Phase.OUT
	if (baker.visiting and baker.busy()) or (miriam.visiting and miriam.busy()):
		# Keep the loaf in their hands while the child walks up to them.
		# Release the pose only when the greeting actually starts.
		if world.player._pending_use not in [baker.talk, miriam.talk]:
			_pause()
		return
	_paused = false
	_clock += delta
	match phase:
		Phase.OUT, Phase.MEET:
			var arrived := _walk(baker, _outbound, delta, 1.46, -PI / 2.0)
			_bread.carry(_clock)
			if phase == Phase.OUT and baker.actor.global_position.z > -6.1 and not miriam.busy():
				miriam.visit()
				_garden.assign(GATE)
				phase = Phase.MEET
			if phase == Phase.MEET:
				var ready := _walk(miriam, _garden, delta, 1.16, PI / 2.0)
				if arrived and ready:
					phase = Phase.GIVE
		Phase.GIVE:
			# A conversation may have turned one of them towards the child.
			var facing := _turn(baker, -PI / 2.0, delta)
			if not _turn(miriam, PI / 2.0, delta) or not facing:
				return
			var before := _hand_off
			_hand_off += delta
			_bread.give(_hand_off)
			if before < 0.32 and _hand_off >= 0.32:
				_say(baker)
			if before < 4.24 and _hand_off >= 4.24:
				_say(miriam)
			if _hand_off >= Bread.DURATION:
				_bread.finish()
				if _helped:
					WorldState.set_fact("village.loaf_helper_day", Days.current_day)
				WorldState.set_fact(DELIVERED, Days.current_day)
				_head_home(_outbound, ROAD, baker)
				_head_home(_garden, GATE, miriam)
				phase = Phase.BACK
		Phase.BACK:
			if miriam.visiting and _walk(miriam, _garden, delta, 1.06, miriam.route[miriam.station].yaw):
				miriam.visiting = false
			if baker.visiting and _walk(baker, _outbound, delta, 1.52, baker.route[baker.station].yaw):
				baker.visiting = false
			if not baker.visiting and not miriam.visiting:
				phase = Phase.DONE
				set_process(false)


func _head_home(path: Array[Vector3], stops: Array, person: Round) -> void:
	for i in range(stops.size() - 2, -1, -1):
		path.append(stops[i])
	path.append(person.route[person.station].at)


func _turn(person: Round, yaw: float, delta: float) -> bool:
	person._face(yaw, delta)
	person.model.animate(delta, 0.0)
	return absf(angle_difference(person.actor.rotation.y, yaw)) < 0.022


func _walk(person: Round, path: Array[Vector3], delta: float, pace: float, yaw: float) -> bool:
	if path.is_empty():
		return _turn(person, yaw, delta)
	var here := person.actor.global_position
	here.y = 0.0
	var to := path[0] - here
	var child := world.player.global_position - person.actor.global_position
	var speed := pace
	if child.length_squared() < 0.85 * 0.85 and to.dot(child) > 0.0:
		speed = 0.0 # let the child through
	if to.length_squared() > 0.0001:
		person._face(atan2(-to.x, -to.z), delta)
	var next := here.move_toward(path[0], speed * delta)
	if next == path[0]:
		path.pop_front()
	var bridge := absf(next.z - Terrain.RIVER_Z)
	var ramp := bridge - StoneBridge.LENGTH * 0.5
	if ramp < 0.7:
		next.y = StoneBridge.deck_y(bridge) if ramp <= 0.0 else maxf(0.0, lerpf(StoneBridge.DECK_END, -0.05, ramp / 0.7))
	person.actor.global_position = next
	person.model.animate(delta, speed)
	return false


func _say(person: Round) -> void:
	if person.actor.global_position.distance_squared_to(world.player.global_position) > 8.0 * 8.0:
		return
	var main := world.get_parent() as Main
	if not main or not main.hud:
		return
	var asks := person == baker
	var words := tr("Still warm, Miriam!") if asks else tr("Oh, my favourite crust!")
	if _helped:
		words = tr("We saved one for you!") if asks else tr("Thank you both!")
	elif Days.after_rain():
		words = tr("Bread for a soup day!") if asks else tr("I'll bring the carrots!")
	elif Days.weekday() == "saturday":
		words = tr("A loaf for two?") if asks else tr("Pull up a chair!")
	main.hud.overhear(Dialogue.character_name(person.who), words)
