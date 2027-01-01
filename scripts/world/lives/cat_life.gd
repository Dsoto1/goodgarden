extends "res://scripts/world/lives/life.gd"
## What the cats do with a day: a nap in the sun, a long stretch fore and aft,
## a thorough wash behind the ears. A rustle in the grass has to be looked
## into. A butterfly is watched with every hair, and once in a while it sits
## down on the end of her nose. To somebody she knows a cat shuts her eyes
## slowly: that is how cats say they trust you.

const Bond := preload("res://scripts/world/pet_bond.gd")
const Joints := preload("res://scripts/world/kitten_joints.gd")
const Wings := preload("res://scripts/world/bloom_wings.gd")
const NEAR := 4.2 # a child this near wakes a sleeper
const EYES := Vector3(0, 0.25, 0) # a cat's eye level, about

var joints: Joints
var look := {}
var bed := Vector3.INF # where she sleeps at night, in her region's space
var way_to_bed: Array[Vector3] = []
var bed_turn := 0.0

var _stage := 0
var _next := 0.0
var _said := "" # the pose she is in
var _noise := Vector3.ZERO
var _butterfly: Node3D
var _fly := 0.0
var _blink_in := 2.0
var _turn := 0


func take_up() -> void:
	joints = Joints.new(who.model, look)
	joints.still = still
	who.posed = true
	who.model.position.y = 0.0
	who.model.rotation = Vector3.ZERO
	# Whoever comes by finds her asleep. She wakes when they are close.
	if not lives.resting():
		start("nap", luck.randf_range(9.0, 16.0))
		_pose("doze")
		joints.settle()


func put_down() -> void:
	who.posed = false
	_send_off()
	joints.let_go()


func live(delta: float) -> bool:
	var mine := false
	if called():
		if doing != "":
			doing = ""
			_send_off()
		_with_child()
	elif lives.resting() and bed != Vector3.INF:
		mine = _go_to_bed(delta)
	elif doing == "bed":
		start("stretch", 2.4) # a new morning
	elif doing != "":
		mine = _go_on(delta)
	else:
		_pose("stand")
		joints.look_at(null)
		joints.listen_to(null)
		if who._wait > 0.0:
			_next -= delta
			if _next <= 0.0:
				_choose()
	if seen:
		joints.step(delta)
	return mine


func _pose(title: String, mirrored := false) -> void:
	var name_now := title + ("'" if mirrored else "")
	if name_now != _said:
		_said = name_now
		joints.pose(title, mirrored)


func _eyes_of(player: Player) -> Vector3:
	return player.global_position + Vector3.UP * player.model.eye_height()


func _with_child() -> void:
	var player := child()
	_pose("stand" if who.is_following() else ("pleased" if fposmod(t, 3.2) > 1.6 else "stand"))
	joints.look_at(_eyes_of(player) if player else null)


## Butterflies belong to fine days. The rest suits any weather.
func _choose() -> void:
	_next = luck.randf_range(5.0, 11.0)
	_stage = 0
	var fine := not Days.raining() and Days.snow() <= 0.0 and Days.season() != "Winter"
	var ideas := ["wash", "hark", "butterfly", "nap"] if fine else ["wash", "hark", "nap"]
	if still:
		ideas = ["wash", "nap"]
	_turn += 1
	var idea: String = ideas[(_turn + who.get_index()) % ideas.size()]
	match idea:
		"wash":
			start(idea, 8.4)
		"hark":
			var there := Vector3.FORWARD.rotated(Vector3.UP, luck.randf() * TAU) * 1.5
			var home := who.home - who.position # never far from where she lives
			_noise = who.global_position + (home.limit_length(0.8) + there)
			start(idea, 7.0)
			SoundSpot.once(who, "foot_grass", there, 9.0, -14.0)
		"butterfly":
			_let_fly()
			start(idea, 13.0)
		_:
			start("nap", luck.randf_range(10.0, 20.0))


func _go_on(delta: float) -> bool:
	left -= delta
	match doing:
		"nap":
			_pose("doze")
			joints.look_at(null)
			if left <= 0.0 or t > 1.6 and away() < NEAR and left < 60.0:
				start("stretch", 2.6)
		"stretch":
			_pose("bow" if left > 1.35 else ("rock" if left > 0.45 else "stand"))
			if left <= 0.0:
				start("greet" if _knows_child() else "wash", 5.5 if _knows_child() else 8.4)
		"greet":
			_greet(delta)
		"wash":
			var at := 8.4 - left
			if at < 0.7 or left < 0.8:
				_pose("sit")
			elif still:
				_pose("lick")
			else:
				# A few licks, then round behind the ear with it, twice.
				var k := fposmod(at - 0.7, 1.7)
				_pose("lick" if k < 0.85 else "wipe", at > 4.2)
				if k < 0.85:
					joints._head.going.y += sin(t * 17.0) * delta * 3.0
				else:
					joints._look.going.y += sin(t * 9.0) * delta * 34.0
			if left <= 0.0:
				stop()
		"hark":
			joints.look_at(_noise + Vector3.UP * 0.06)
			joints.listen_to(_noise)
			var there := (who.get_parent() as Node3D).to_local(_noise)
			if left > 5.4:
				_pose("alert")
			elif left > 2.2:
				_pose("stalk")
				var gap := there - who.position
				if Vector2(gap.x, gap.z).length() > 0.62:
					walk(there, 0.42, delta)
			else:
				_pose("sit") # nothing there after all
				if left < 1.2:
					joints.look_at(null)
			if left <= 0.0:
				stop()
		"butterfly":
			_watch(delta)
			if left <= 0.0:
				_send_off()
				stop()
	return doing != ""


# --- Somebody she knows ---------------------------------------------------------

func _knows_child() -> bool:
	return lives.knows(who) and away() < 6.0


## She comes over, sits down in front of them and shuts her eyes slowly.
func _greet(delta: float) -> void:
	var player := child()
	var way := player.global_position - who.global_position
	way.y = 0.0
	joints.look_at(_eyes_of(player))
	if left > 2.4 and way.length() > 0.95 and way.length() < 7.0:
		_pose("stand")
		walk(who.position + way.limit_length(way.length() - 0.8), 1.0, delta)
		left = maxf(left, 2.5)
	else:
		left = minf(left, 2.4)
		face(way, delta, 7.0)
		_pose("sit")
		joints._face.to.x = 0.0 if left < 1.6 and left > 0.5 else 1.0
		# The family's kitten turns a cheek for a rub during the slow blink.
		# Keep her paws planted. The village tabby has her own friendships.
		var lean := 0.0
		if not still and way.length() < 1.2 and left > .5 and left < 1.6 \
				and who.get_meta(&"pet_kind", "") == "cat" and Bond.familiar("cat"):
			lean = sin(PI * (left - .5) / 1.1)
		joints._gaze.z = .41 * lean
		joints._head.to.x = -.039 * lean
	if left <= 0.0:
		_said = ""
		stop()


# --- A butterfly ----------------------------------------------------------------

func _let_fly() -> void:
	if _butterfly == null:
		_butterfly = Wings.make()
		_butterfly.name = "PassingButterfly"
		who.get_parent().add_child(_butterfly)
	_butterfly.show()
	_fly = 0.0
	_place_butterfly()


func _send_off() -> void:
	if is_instance_valid(_butterfly):
		_butterfly.queue_free()
	_butterfly = null


## In from one side, twice round her, down on her nose for a moment, and away.
func _place_butterfly() -> void:
	var nose := who.position + who.transform.basis * (Vector3(0, 0.325, -0.375) + joints._head.at + joints._chest.at)
	var ring := who.position + Vector3(sin(_fly * 1.15) * 0.75, 0.55 + 0.13 * sin(_fly * 2.7), cos(_fly * 1.15) * 0.75)
	var far := who.position + Vector3(2.6, 1.5, -1.4)
	var at := far.lerp(ring, smoothstep(0.0, 2.2, _fly))
	at = at.lerp(nose, smoothstep(6.2, 7.4, _fly) * (1.0 - smoothstep(9.8, 10.8, _fly)))
	at = at.lerp(who.position + Vector3(-2.8, 1.9, 1.7), smoothstep(10.4, 13.0, _fly))
	var way := at - _butterfly.position
	_butterfly.position = at
	var sits := _fly > 7.4 and _fly < 9.8
	if sits:
		_butterfly.rotation = Vector3(0.5, who.rotation.y + PI, 0)
	elif Vector2(way.x, way.z).length() > 0.0005:
		_butterfly.rotation = Vector3(0.1, atan2(-way.x, -way.z), 0)
	var flap := 0.95 + 0.25 * sin(t * 2.4) if sits else 0.55 + 0.6 * sin(t * 26.0)
	_butterfly.get_node("Left").rotation.z = -flap
	_butterfly.get_node("Right").rotation.z = flap


func _watch(delta: float) -> void:
	if not is_instance_valid(_butterfly):
		left = 0.0
		return
	_fly += delta
	_place_butterfly()
	joints.look_at(_butterfly.global_position)
	if _fly < 6.2:
		_pose("sit")
		if _fly > 2.0:
			var way := _butterfly.position - who.position
			face(way, delta, 0.9)
	elif _fly < 10.0:
		_pose("sit")
		joints._face.to.y = 1.0 # eyes as big as saucers
		joints.look_at(null if _fly > 7.2 else _butterfly.global_position)
	elif _fly < 11.4:
		_pose("dab")
	else:
		_pose("sit")
	left = minf(left, 13.0 - _fly)


# --- The night ------------------------------------------------------------------

func _go_to_bed(delta: float) -> bool:
	_send_off()
	joints.look_at(null)
	joints.listen_to(null)
	if doing == "bed":
		_pose("doze")
		return true
	if still:
		be_at_rest()
		return true
	if doing != "home":
		doing = "home"
		_stage = 0
	_pose("stand")
	var stop_at: Vector3 = way_to_bed[_stage] if _stage < way_to_bed.size() else bed
	if walk(stop_at, 0.8, delta):
		_stage += 1
		if stop_at == bed:
			doing = "bed"
			who.rotation.y = bed_turn
	return true


func be_at_rest() -> void:
	if bed == Vector3.INF:
		return
	_send_off()
	who.position = bed
	who.rotation.y = bed_turn
	who._target = bed
	doing = "bed"
	_pose("doze")
	joints.stand_here()
	joints.settle()
