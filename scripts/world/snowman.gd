class_name Snowman
extends Node3D
## A snowman to say hello to. A tap makes him wobble with a giggle while his
## hat hops up and spins. He never talks, and he asks for nothing.

var use: Interactable
var friend: Snowman # stands beside him and hops along
var _hat: Node3D
var _body: Node3D
var _tall := 1.0
var _hops: Array[Tween] = []


## Stands one at `at`, facing `yaw` (0 = towards the camera).
static func make(parent: Node3D, at: Vector3, height: float, yaw := 0.0, scarf := Trimmings.RED, top_hat := true) -> Snowman:
	var man := Snowman.new()
	man.name = "Snowman"
	man.position = at
	man._tall = height
	parent.add_child(man)
	var turn := Basis(Vector3.UP, yaw)
	man._body = Node3D.new()
	man.add_child(man._body)
	var t := Trimmings.new()
	t.snowman(Vector3.ZERO, height, turn, scarf)
	StaticBatch.mark_live(t.finish(man._body, "Snow"))
	man._hat = Node3D.new()
	man._body.add_child(man._hat)
	var h := Trimmings.new()
	h.snowman_hat(Vector3.ZERO, height, turn, scarf, top_hat)
	StaticBatch.mark_live(h.finish(man._hat, "Hat"))
	# The child walks round him; nobody else's way leads past (the paths were
	# laid out before he was built).
	MeshKit.solid(man, Vector3(0.44, 1.0, 0.44) * height, Vector3(0, 0.5 * height, 0), 0.0, MeshKit.LAYER_CHARACTER)
	return man


func with(other: Snowman) -> void:
	friend = other


## Offers him to the child, who stands at `from` (seen from the snowman).
func greetable(from: Vector3) -> Interactable:
	use = Interactable.create(self, from, "Wave to the snowman", hello, 0.8, _tall + 0.3)
	use.icon = "snowman"
	use.reach = 2.0
	use.round_thing(Vector3(0, _tall * 0.52, 0), Vector2(0.75, 1.05) * _tall)
	return use


func hello() -> void:
	ToyPiano.play_fun(get_tree(), "giggle")
	hop()
	if friend:
		get_tree().create_timer(0.28).timeout.connect(func() -> void:
			if is_instance_valid(friend) and friend.is_inside_tree():
				friend.hop())


func hop() -> void:
	HeartPuffs.burst(self, global_position + Vector3(0, _tall * 1.05, 0.15), "sparkle", 2)
	if Settings.get_value("reduced_motion"):
		return
	for old in _hops:
		old.kill() # tapped again before he had settled
	_hat.position = Vector3.ZERO
	_hat.rotation = Vector3.ZERO
	var sway := create_tween()
	# He squashes down, springs up and settles, like a jelly.
	for step: Array in [[Vector3(1.09, 0.88, 1.09), 0.13], [Vector3(0.94, 1.1, 0.94), 0.15], [Vector3(1.04, 0.96, 1.04), 0.14], [Vector3.ONE, 0.2]]:
		sway.tween_property(_body, "scale", step[0], step[1]).set_trans(Tween.TRANS_SINE)
	var up := create_tween()
	up.tween_interval(0.13)
	up.tween_property(_hat, "position:y", 0.42 * _tall, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.parallel().tween_property(_hat, "rotation:y", TAU, 0.46).set_trans(Tween.TRANS_SINE)
	up.tween_property(_hat, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	up.tween_callback(func() -> void: _hat.rotation = Vector3.ZERO)
	_hops.assign([sway, up])
