extends "res://scripts/world/lives/life.gd"
## Lambs, sheep, cows, pigs and the village dog. In the evening they lie down
## where they like to sleep. And a lamb that a child has once made friends
## with knows them again: it comes across the fold, or as far as the fence,
## gives a hop and stays with them for a while. The other lamb comes after it,
## not quite so near.

## How deep they sink into the grass with their legs folded under them.
const LIES := {"sheep": -0.27, "lamb": -0.17, "cow": -0.46, "pig": -0.20, "dog": -0.15}
const SEES := 8.5 # metres
const STAYS := 16.0 # seconds

var pen := Rect2() # where a lamb may go to meet the child, in its region's space
var elder: Wanderer # the lamb this one goes after
var bed := Vector3.INF
var bed_turn := 0.0
var way_to_bed: Array[Vector3] = []

var _met := false # it has said hello, until the child has been away
var _down := 0.0
var _stage := 0
var _ewe: Wanderer
var _trailing := false


func take_up() -> void:
	if pen.size != Vector2.ZERO:
		var ewes: Array = lives._of("valley", "sheep")
		if not ewes.is_empty():
			# The lambs keep the same mothers, whoever was petted first.
			var first := str(who.get_meta(&"friend_id", "")) == "lamb_0"
			_ewe = ewes.front().who if first else ewes.back().who


func put_down() -> void:
	who.model.position.y = 0.0


func live(delta: float) -> bool:
	var mine := false
	if called():
		doing = ""
		_met = true
	elif lives.resting(who):
		mine = _lie_down(delta)
	elif doing == "bed":
		stop()
	elif pen.size != Vector2.ZERO:
		mine = _meet(delta) or _catch_up(delta)
	if _trailing and (doing != "" or called()):
		_trailing = false
	_down = move_toward(_down, 1.0 if doing == "bed" else 0.0, delta * (0.8 if not still else 99.0))
	who.model.position.y = float(LIES.get(_kind(), 0.0)) * smoothstep(0.0, 1.0, _down)
	return mine


func _kind() -> String:
	return (who.model as FarmAnimal).kind


## A few steps after its mother, then back to grazing beside her.
## The greeting above, a pat and the call to the sign always come first.
func _catch_up(delta: float) -> bool:
	if still or not seen or not is_instance_valid(_ewe) or _ewe.is_visiting() or not GameState.is_exploring():
		_trailing = false
		return false
	var gap := who.position.distance_to(_ewe.position)
	if not _trailing and gap < 2.05:
		return false
	var goal := _ewe.position + _ewe.position.direction_to(who.position) * 1.12
	goal.x = clampf(goal.x, pen.position.x, pen.end.x)
	goal.z = clampf(goal.z, pen.position.y, pen.end.y)
	_trailing = gap > 1.2 and not walk(goal, .47, delta)
	if not _trailing:
		_stand_here()
		(who.model as FarmAnimal).set_moving(false)
	return true


# --- A friend -------------------------------------------------------------------

func _meet(delta: float) -> bool:
	var gap := away()
	if gap > SEES + 3.5:
		_met = false
	if doing == "":
		if not _met and gap < SEES and GameState.is_exploring() and _wants_to():
			start("come", STAYS)
			_met = true
		else:
			return false
	left -= delta
	if left <= 0.0 or gap > SEES + 2.0:
		stop()
		return false
	var region := who.get_parent() as Node3D
	var them := region.to_local(child().global_position)
	var shy := 1.05 if elder == null else 1.85
	var from := who.position - them
	from.y = 0.0
	if elder:
		from = from.normalized() + (who.position - elder.position).normalized() * 0.6
	var goal := them + from.normalized() * shy
	goal = Vector3(clampf(goal.x, pen.position.x, pen.end.x), who.position.y, clampf(goal.z, pen.position.y, pen.end.y))
	var off := Vector2(goal.x - who.position.x, goal.z - who.position.z).length()
	if off > (0.12 if doing == "come" else 0.75):
		walk(goal, clampf(off * 0.9, 0.45, 1.25), delta)
		return true
	face(them - who.position, delta, 6.0)
	if doing == "come":
		doing = "stay"
		if elder == null and not still:
			(who.model as FarmAnimal).hop()
			SoundSpot.once(who, "sheep", Vector3(0, 0.4, 0), 14.0, -9.0)
	if not (who.model as FarmAnimal).is_hopping():
		(who.model as FarmAnimal).set_moving(false)
	return true


## The one that knows the child goes first, and the shy one only after it.
func _wants_to() -> bool:
	if elder:
		return elder.routine != null and str(elder.routine.get("doing")) in ["come", "stay"]
	return lives.knows(who)


# --- The night ------------------------------------------------------------------

func _lie_down(delta: float) -> bool:
	if doing == "bed":
		return true
	if still or bed == Vector3.INF:
		if bed != Vector3.INF:
			who.position = bed
			who.rotation.y = bed_turn
		(who.model as FarmAnimal).set_moving(false)
		doing = "bed"
		return true
	if doing != "home":
		doing = "home"
		_stage = 0
	var stop_at: Vector3 = way_to_bed[_stage] if _stage < way_to_bed.size() else bed
	if walk(stop_at, maxf(who.speed, 0.7), delta):
		_stage += 1
		if stop_at == bed:
			who.rotation.y = bed_turn
			(who.model as FarmAnimal).set_moving(false)
			doing = "bed"
	return true


func be_at_rest() -> void:
	if bed != Vector3.INF:
		who.position = bed
		who.rotation.y = bed_turn
		who._target = bed
	(who.model as FarmAnimal).set_moving(false)
	doing = "bed"
	_down = 1.0
