extends Node
## An animal's own life while a child is near enough to watch it (AnimalLives
## hands these out and takes them back). It rides on the animal's Wanderer as
## its `routine`: a step that returns false leaves the animal to potter about
## as it always has, so a pat, a call or scattered grain always comes first.
## Everything here is behaviour the child may notice or not. Nothing is said.

const STEP := 0.1 # the most one step may be

var lives: Node # AnimalLives
var who: Wanderer
var t := 0.0
## What it is doing, "" when it only potters about.
var doing := ""
var left := 0.0
var still := false # Less motion
var seen := true # in the picture: nothing is posed that nobody can see
var luck := RandomNumberGenerator.new()


func begin(keeper: Node, animal: Wanderer) -> void:
	lives = keeper
	who = animal
	luck.seed = hash([animal.get_index(), Days.current_day, int(Time.get_ticks_msec() / 60000)])
	still = Settings.get_value("reduced_motion")
	animal.add_child(self)
	animal.routine = self
	take_up()


## Back to pottering about, with everything as it was.
func finish() -> void:
	if is_instance_valid(who) and who.routine == self:
		who.routine = null
		if doing != "":
			_stand_here()
	doing = ""
	put_down()
	queue_free()


## It has just come near.
func take_up() -> void:
	pass


## It is let go again.
func put_down() -> void:
	pass


## One step. True when the animal needs no other moving this time.
func live(_delta: float) -> bool:
	return false


func step(delta: float) -> bool:
	delta = minf(delta, STEP)
	t += delta
	return live(delta)


## Somebody pats it or calls it, or it goes along with the child.
func called() -> bool:
	return who._face_player > 0.0 or who.is_visiting() or who.is_following()


func start(what: String, seconds: float) -> void:
	doing = what
	left = seconds


func stop() -> void:
	doing = ""
	left = 0.0
	_stand_here()


## Where it is now is as good a place as any to stroll on from.
func _stand_here() -> void:
	who._target = who.position
	who._wait = luck.randf_range(0.8, 2.2)


## Goes towards `to` (in its region's space). True once it is there.
func walk(to: Vector3, pace: float, delta: float) -> bool:
	var way := to - who.position
	way.y = 0.0
	if way.length() < 0.04:
		return true
	face(way, delta)
	who.position += way.limit_length(pace * delta)
	if who.model is FarmAnimal:
		(who.model as FarmAnimal).set_moving(true, pace)
	return false


func face(way: Vector3, delta: float, eager := 5.0) -> void:
	who.rotation.y = lerp_angle(who.rotation.y, atan2(-way.x, -way.z), minf(delta * eager, 1.0))


func child() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func away() -> float:
	var player := child()
	return Vector2(player.global_position.x - who.global_position.x, player.global_position.z - who.global_position.z).length() if player else INF
