extends "res://scripts/world/story_discovery.gd"
## Small movements by the wayside. Each moving part turns about its own
## hinge or stem, with a complete still composition for reduced motion.

const SPOTS := {
	"creation": {
		"pos": Vector3(5.68, 0, 7.18), "prompt": "Turn the sun and moon", "action": "Spin the sky", "icon": "sun",
		"focus": Vector3(0, 0.95, 0), "camera": Vector3(2.25, 7, 5), "radius": 0.86,
		"hint": "Step outside the cottage. Can you find the sun and moon hanging together?"
	},
	"good_shepherd": {
		"pos": Vector3(23.25, 0, -24.2), "prompt": "Ring the shepherd’s bell", "action": "Ring the bell", "icon": "sheep",
		"focus": Vector3(-0.19, 0.89, 0), "camera": Vector3(2.42, 10, -26), "radius": 0.78,
		"lawn": Rect2(-2.28, -0.78, 2.23, 1.02),
		"hint": "Follow the sound of the sheep. Who left a crook by the gate?"
	},
	"lost_sheep": {
		"pos": Vector3(22.3, 0, -4.7), "prompt": "Pet the lost lamb", "action": "Pet the lamb", "icon": "sheep",
		"focus": Vector3(0, 0.42, 0), "camera": Vector3(2.05, 16, 8), "radius": 0.78,
		"lawn": Rect2(-1.85, -1.85, 3.7, 3.7),
		"hint": "Go past the far corner of the vegetable garden towards the river. Look for two little ears."
	},
	"sower": {
		"pos": Vector3(11.6, 0, 11.22), "prompt": "Feed the little bird", "action": "Scatter grain", "icon": "wheat",
		"focus": Vector3(0, 0.47, 0), "camera": Vector3(1.95, 14, 9),
		"lawn": Rect2(-0.36, -0.1, 1.12, 0.88),
		"hint": "Walk along the outside of the garden fence. Who is sharing the golden grain?"
	},
}

var _moving: Node3D
var _other: Node3D
var _roots: Node3D
var _head: Node3D
var _eyes: Node3D
var _hearts: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _last_step := 0.0
var _glints: Array[Node3D] = []
var _kernels: Array[Node3D] = []
var _turn_from := 0.0
var _turn_to := 0.0
var _last_stroke := Vector2.ZERO
var _visitor: Node3D
var _at_bell := false
var _called_at := 0.0
var _nuzzle_at := 0.0
var _still_cuddle := false


func _group(at: Vector3, parent: Node3D = self) -> Node3D:
	var part := Node3D.new()
	part.position = at
	parent.add_child(part)
	return part


func _build() -> void:
	_roots = _group(Vector3.ZERO)
	match story:
		"creation": _sky()
		"good_shepherd": _crook()
		"lost_sheep": _lamb()
		"sower": _grain()
	StaticBatch.bake_accessories(_roots)
	if story != "good_shepherd":
		StaticBatch.bake_accessories(_moving)


func _targets() -> Array[Vector3]:
	match story:
		"creation":
			return [_moving.transform * Vector3(-0.38, -0.46, 0), _moving.transform * Vector3(0.38, -0.4, 0)]
		"good_shepherd":
			var targets: Array[Vector3] = [_moving.transform * (Vector3.DOWN * 0.184)]
			if is_instance_valid(_visitor):
				targets.append(to_local(_visitor._head.global_position))
			return targets
		"lost_sheep":
			return [_other.transform * _head.position, _other.position + Vector3.UP * 0.32]
	return [Vector3(-0.27, 0.55, 0), _other.position + Vector3.UP * 0.15]


func _reset_play() -> void:
	if is_instance_valid(_visitor):
		_visitor._at_bell = false
		_visitor._pet(0.0, false)
		_visitor = null
	_still_cuddle = false
	_turn_from = 0
	_turn_to = 0
	_last_stroke = Vector2.ZERO


func _play(index: int) -> void:
	match story:
		"creation":
			_turn_from = _moving.rotation.y
			_turn_to = _turn_from + PI * (1.0 if index == 0 else -1.0)
			_echo("stars_appear" if play_count % 2 else "first_light")
		"good_shepherd":
			_echo("fold_opens")
			if not is_instance_valid(_visitor):
				var lamb := get_node_or_null("../lost_sheep")
				if lamb and WorldState.get_fact(lamb.memory_key(), false):
					_visitor = lamb
					lamb._at_bell = true
					_called_at = _time
					_nuzzle_at = _time + 1.35
			elif _time - _nuzzle_at > 0.8:
				_nuzzle_at = _time
		"lost_sheep":
			_echo("lamb_lifted" if play_count % 3 == 1 else "bless_children")
		"sower":
			_echo("seed_scatter" if play_count % 2 == 0 else "birds_peck")


func _tap(point: Vector2) -> bool:
	if _playing() and is_instance_valid(_visitor) and _target_at(point) == 1:
		if reduced or _time - _nuzzle_at >= 0.52:
			_still_cuddle = reduced and not _still_cuddle
			_nuzzle_at = _time
			_echo("lamb_lifted")
			_animate(_time, true)
		return true
	_last_stroke = point
	return super(point)


func _drag(point: Vector2) -> void:
	if story != "lost_sheep" or point.distance_to(_last_stroke) < 42.0:
		return
	# A stroke across the wool renews the nuzzle, without a sound on every pixel.
	if played < 0 or play_age >= 0.52 or reduced:
		_tap(point)


func _greet() -> void:
	match story:
		"lost_sheep":
			_last_step = 0.0
			_echo("lamb_lifted")
		"good_shepherd":
			_echo("fold_opens")
		"sower":
			_echo("birds_peck")


func _animate(t: float, watching: bool) -> void:
	match story:
		"creation":
			var turn := lerpf(_turn_from, _turn_to, beat(1.45))
			_moving.rotation.y = turn + sin(t * 0.82) * 0.23 + PI * greet_beat(1.85)
			_moving.rotation.z = sin(t * 1.52) * 0.06
			_shimmer(Vector3(0, 0.96, 0), 0.71)
		"good_shepherd":
			var side := 1 if play_count % 2 else -1
			var swing := 0.075 * sin(t * 4.0)
			if watching and played >= 0:
				swing += side * (0.54 if reduced else cos(play_age * 7.8) * 0.84 * exp(-play_age * 1.33))
			elif greeting:
				swing += 0.48 if reduced else 0.72 * sin(greeting_age * 8.4) * exp(-greeting_age * 1.23)
			_moving.rotation.z = swing
			_other.rotation.z = -1.8 * swing
			_shimmer(Vector3(0.19, 1.15, 0), 0.39)
			if watching and is_instance_valid(_visitor):
				if reduced:
					_called_at = -2.4
					_nuzzle_at = -0.32 if _still_cuddle else 0.0
				_visitor._at_the_crook(global_position, t - _called_at, t - _nuzzle_at, reduced)
		"lost_sheep":
			if not _at_bell:
				_pet(t, watching)
		"sower":
			_feed(t, watching)


func _shimmer(center: Vector3, width: float) -> void:
	for i in _glints.size():
		var star := _glints[i]
		star.visible = (played >= 0 or greeting) and (reduced or (greeting_age if greeting else play_age) < 2.1)
		if not star.visible:
			continue
		var phase := greet_beat(1.5, 0.11 * i) if greeting else beat(1.5, 0.11 * i)
		if reduced:
			phase = 0.5
		var angle := TAU * i / _glints.size() + play_count * 0.59 + phase * 0.48
		star.position = center + Vector3(cos(angle) * width, sin(angle) * 0.4, 0.12) * (0.62 + phase * 0.77)
		star.scale = Vector3.ONE * maxf(0.01, sin(phase * PI))
		star.rotation.z = 0.6 * sin(angle + phase)


## The bell borrows the real lamb and its hearts for this close-up only.
## A second ring can prompt another nuzzle without restarting the run.
func _at_the_crook(origin: Vector3, age: float, affection: float, still: bool) -> void:
	var run := smoothstep(0.2, 1.33, age)
	var turn := smoothstep(1.23, 1.99, age)
	var stride := sin(TAU * run)
	for i in _legs.size():
		_legs[i].rotation.x = (0.65 if i in [0, 3] else -0.65) * stride
	_other.global_position = origin + Vector3(-3.25 + 2.36 * run, 0.25 * absf(stride), -0.57 + 0.44 * run)
	_other.rotation.y = 1.37 - 1.05 * turn
	var cuddle := smoothstep(0, 0.24, affection) * (1.0 - smoothstep(0.4, 0.95, affection))
	var tilt := 0.0 if still else 0.09 * sin(age * 3.0)
	_head.rotation = Vector3(-0.14 - 0.43 * run + 0.42 * turn, -0.29 * turn, 0.16 + tilt + 0.35 * cuddle)
	_eyes.scale.y = 1.0 - 0.86 * cuddle
	for i in _hearts.size():
		var heart := _hearts[i]
		var rise := 0.47 if still else smoothstep(0.0, 1.48, affection - i * 0.24)
		heart.visible = rise > 0 and rise < 1
		heart.global_position = _other.global_position + Vector3(-0.22 + 0.36 * i, 0.74 + 0.44 * rise, 0)
		heart.rotation.y = world.rig.camera.global_rotation.y
		heart.scale = Vector3.ONE * maxf(0.01, (1.1 - i * 0.38) * sin(PI * rise))


func _pet(t: float, watching: bool) -> void:
	if greeting:
		_run_to_child(t)
		return
	spot.position = Vector3.ZERO
	for leg in _legs:
		leg.rotation.x = 0.0
	var emerge := (1.0 if reduced else smoothstep(0.25, 1.8, t)) if watching else 0.0
	var side := 1 if play_count % 2 else -1
	var cuddle := 0.0
	if played >= 0:
		cuddle = 1.0 if reduced else (0.46 + 0.54 * beat(0.3)) * (1.0 - beat(0.64, 0.81))
	var hop := sin(PI * emerge)
	var skip := sin(beat(0.64, 0.18) * PI) if play_count % 3 == 2 and not reduced else 0.0
	_other.position = Vector3(0.2 - 0.33 * emerge, 0.19 * hop + 0.12 * skip, -0.22 + 0.48 * emerge + 0.075 * cuddle)
	_other.rotation.y = -0.63 + 0.96 * emerge - 0.21 * cuddle
	_head.rotation.y = -0.27 + emerge * 0.53 + 0.11 * sin(t * 2.6) - 0.22 * cuddle
	_head.rotation.z = 0.13 * sin(t * 1.6) + 0.19 * emerge + side * 0.31 * cuddle
	_head.rotation.x = 0.09 - 0.23 * emerge + 0.06 * sin(t * 4.1) - 0.13 * cuddle
	_eyes.scale.y = 1.0 - 0.85 * cuddle
	_moving.position = Vector3(-0.51 + 0.93 * emerge + 0.09 * sin(2.6 * t), 0.64 + sin(4.1 * t) * 0.08 + hop * 0.3, 0.15 + 0.2 * emerge)
	_moving.rotation.z = sin(t * 4.7) * 0.48
	for i in _hearts.size():
		var heart := _hearts[i]
		var phase := 0.46 if reduced else beat(1.47, 0.22 * i)
		heart.visible = played >= 0 and phase < 1.0
		heart.rotation.y = 0.0
		var x := (-0.33 if i == 0 else 0.19) + side * 0.062 * phase
		heart.position = Vector3(x, 0.71 + 0.31 * phase + 0.05 * i, 0.43)
		heart.scale = Vector3.ONE * (0.98 - 0.32 * i) * (0.45 + 0.55 * sin(phase * PI)) * maxf(0.01, 1.0 - smoothstep(0.69, 1.0, phase))


## The lamb leaves its flowers in two bounds. Keep a little space for
## the child's feet and stay in the clearing, even if the child runs on.
func _run_to_child(t: float) -> void:
	var child := to_local(world.player.global_position) * Vector3(1, 0, 1)
	var distance := child.length()
	var direction := child.normalized() if distance > 0.01 else Vector3.BACK
	var start := Vector3(0.2, 0, -0.22)
	var travel := greet_beat(0.94) * (1.0 - smoothstep(GREET_AT, WALK_AWAY, distance))
	var goal := start.lerp(direction * minf(distance - 0.9, 1.68), travel)
	var step := greeting_age - _last_step
	_last_step = greeting_age
	var feet := _other.position * Vector3(1, 0, 1)
	feet = goal if reduced else feet.move_toward(goal, step * 4.2)
	var stride := 0.0 if reduced else sin(TAU * clampf(greeting_age / 0.94, 0.0, 1.0))
	for i in _legs.size():
		_legs[i].rotation.x = (0.65 if i in [0, 3] else -0.65) * stride
	_other.position = feet + Vector3.UP * absf(stride) * 0.27
	var facing := child - feet
	var yaw := atan2(facing.x, facing.z)
	_other.rotation.y = yaw if reduced else lerp_angle(_other.rotation.y, yaw, minf(1.0, step * 11.0))
	# The same touch target travels with the lamb, away from its old bush.
	spot.position = feet
	_head.rotation = Vector3(-0.11 - 0.27 * greet_beat(0.55, 0.6), 0, 0.23 + 0.08 * sin(t * 3.5))
	_eyes.scale.y = 1.0
	_moving.position = Vector3(-0.46 + 0.16 * sin(t * 2.5), 0.77 + 0.09 * sin(t * 3.0), 0.05)
	_moving.rotation.z = 0.44 * sin(t * 4.4)
	for i in _hearts.size():
		var heart := _hearts[i]
		var rise := 0.46 if reduced else greet_beat(1.85, 0.56 + i * 0.28)
		heart.visible = rise > 0 and rise < 1
		heart.position = feet + Vector3(-0.27 + 0.49 * i, 0.74 + 0.59 * rise, 0)
		heart.rotation.y = world.rig.camera.global_rotation.y
		heart.scale = Vector3.ONE * maxf(0.01, (1.4 - i * 0.38) * sin(PI * rise))


func _feed(t: float, watching: bool) -> void:
	var fed := greeting or (watching and played >= 0)
	var side := 1.0 if play_count % 2 else -1.0
	var land := greet_beat(0.73) if greeting else beat(0.61, 0.14)
	var peck := pow(maxf(0.0, sin(5.1 * t)), 4.0)
	_moving.rotation.z = sin(t * 1.75) * 0.055 - 0.18 * sin(PI * beat(0.67))
	_other.position.x = lerpf(0.43, 0.38 - side * 0.13, land)
	_other.position.y = 0.055 + 0.18 * sin(PI * land)
	_other.rotation.y = 1.98 - 1.48 * greet_beat(0.73)
	_other.rotation.x = -(0.1 + (1.06 if fed else 0.48) * peck)
	if fed and reduced:
		_other.rotation.x = -0.98 if play_count % 2 else -0.24
	for i in _kernels.size():
		var seed := _kernels[i]
		seed.visible = fed
		var p := 1.0 if greeting else beat(0.66, i * 0.041)
		var start := Vector3(-0.21 + 0.09 * cos(i), 0.73, 0.03)
		var end := Vector3(0.16 - side * 0.13 + 0.15 * sin(i * 4.7), 0.06, 0.29 + 0.11 * cos(i))
		seed.position = start.lerp(end, p) + Vector3.UP * 0.21 * sin(PI * p)
		seed.rotation.z = p * PI * 3.0 + i


func _stars() -> void:
	for i in 6:
		var star := _group(Vector3.ZERO)
		for j in 2:
			MeshKit.sphere(star, 0.073, Vector3.ZERO, "glass_gold" if i % 2 else "white", Vector3(0.26, 1, 0.26), 6, 4).rotation.z = j * PI / 2
		StaticBatch.bake_accessories(star)
		_glints.append(star)


func _sky() -> void:
	_stars()
	# A hanging mobile on a frame of painted timber.
	for side in [-1, 1]:
		var post := Vector3(side * 0.81, 0, 0)
		MeshKit.cylinder(_roots, 0.041, 0.06, 1.72, post + Vector3.UP * 0.86, "wood")
		MeshKit.sphere(_roots, 0.08, post + Vector3.UP * 1.73, "gold")
		MeshKit.cylinder(_roots, 0.08, 0.12, 0.22, post + Vector3.UP * 0.11, "enamel_dark")
		MeshKit.flowers(_roots, post, 0.22, 6, 11 + side)
	MeshKit.box(_roots, Vector3(1.86, 0.06, 0.07), Vector3.UP * 1.62, "enamel_dark")
	_moving = _group(Vector3.UP * 1.41)
	MeshKit.cylinder(_moving, 0.012, 0.012, 0.21, Vector3.UP * 0.105, "gold")
	MeshKit.box(_moving, Vector3(1.16, 0.04, 0.045), Vector3.ZERO, "wood_light")
	for x: float in [-0.38, 0, 0.38]:
		MeshKit.cylinder(_moving, 0.007, 0.007, 0.46, Vector3(x, -0.23, 0), "gold")
	var sun := Vector3(-0.38, -0.46, 0)
	for i in 12:
		var angle := TAU * i / 12.0
		MeshKit.cone(_moving, 0.046, 0.12, sun + Vector3.UP.rotated(Vector3.BACK, angle) * 0.222, "cloth_gold", 5).rotation.z = angle
	MeshKit.sphere(_moving, 0.19, sun, "flower_yellow", Vector3(1, 1, 0.44), 16, 9)
	# Tapered crescent, visible from both sides as it turns.
	for i in 17:
		var a := lerpf(-2.12, 2.12, i / 16.0)
		MeshKit.sphere(_moving, 0.021 + 0.074 * cos(a * 0.73), Vector3(0.45 - 0.175 * cos(a), -0.4 + 0.21 * sin(a), 0), "glass_blue")
	for i in 4:
		MeshKit.sphere(_moving, 0.12, Vector3(0, -0.5, 0), "glass_gold", Vector3(0.3, 1.25 if i % 2 == 0 else 0.75, 0.26), 5, 3).rotation.z = i * PI / 4


func _crook() -> void:
	_stars()
	MeshKit.cylinder(_roots, 0.049, 0.06, 1.44, Vector3(-0.27, 0.72, 0), "wood")
	for i in 21:
		var a := i * 0.17
		MeshKit.sphere(_roots, 0.057, Vector3(-0.27 * cos(a), 1.43 + 0.27 * sin(a), 0), "wood")
	for i in 5:
		MeshKit.cylinder(_roots, 0.063, 0.063, 0.045, Vector3(-0.27, 0.77 + 0.06 * i, 0), "enamel_dark")
	MeshKit.flowers(_roots, Vector3(-0.24, 0, 0), 0.32, 10, 17)
	MeshKit.cylinder(_roots, 0.026, 0.026, 0.3, Vector3(0.19, 1.49, 0), "cloth_red")
	_moving = _group(Vector3(0.19, 1.34, 0))
	for side in [-1, 1]:
		MeshKit.sphere(_moving, 0.105, Vector3(side * 0.082, 0.02, 0), "cloth_red", Vector3(1, 0.51, 0.45)).rotation.z = 0.45 * side
	MeshKit.cylinder(_moving, 0.07, 0.16, 0.24, Vector3.DOWN * 0.135, "gold", 12)
	MeshKit.cylinder(_moving, 0.156, 0.172, 0.037, Vector3.DOWN * 0.24, "glass_gold", 12)
	MeshKit.cylinder(_moving, 0.119, 0.128, 0.022, Vector3.DOWN * 0.14, "wood_dark", 12)
	StaticBatch.bake_accessories(_moving)
	_other = _group(Vector3.DOWN * 0.18, _moving)
	MeshKit.sphere(_other, 0.052, Vector3.DOWN * 0.111, "wood_dark")


func _lamb() -> void:
	for i in 8:
		var angle := i * 0.53 - 0.28
		var p := Vector3(0.68 * cos(angle), 0, -0.45 * sin(angle))
		MeshKit.sphere(_roots, 0.235, p, "leaf" if i % 2 else "leaf_light", Vector3(1.2, 1.25, 1))
		MeshKit.flowers(_roots, p + Vector3.UP * 0.12, 0.16, 4, 11 + i)
	_other = _group(Vector3.ZERO)
	MeshKit.sphere(_other, 0.205, Vector3(0, 0.329, 0), "cloth_cream", Vector3(1, 1.04, 1.32))
	for i in 10:
		var angle := TAU * i / 10
		MeshKit.sphere(_other, 0.103, Vector3(0.135 * cos(angle), 0.386, 0.192 * sin(angle)), "white")
	MeshKit.cylinder(_other, 0.134, 0.149, 0.073, Vector3(0, 0.342, 0.184), "cloth_red", 12)
	MeshKit.sphere(_other, 0.049, Vector3(0, 0.29, 0.33), "gold")
	StaticBatch.bake_accessories(_other)
	for side in [-1, 1]:
		for end in [-1, 1]:
			var leg := _group(Vector3(side * 0.105, 0.222, end * 0.135), _other)
			MeshKit.cylinder(leg, 0.047, 0.032, 0.21, Vector3.DOWN * 0.105, "hair_brown")
			MeshKit.sphere(leg, 0.046, Vector3.DOWN * 0.173, "dark", Vector3(1, 1, 1.2))
			StaticBatch.bake_accessories(leg)
			_legs.append(leg)
	# Head pivots separately to follow the butterfly, even while hopping.
	_head = _group(Vector3(0, 0.48, 0.228), _other)
	MeshKit.sphere(_head, 0.168, Vector3.ZERO, "hair_brown", Vector3(1, 1.04, 0.92), 12, 8)
	MeshKit.sphere(_head, 0.093, Vector3(0, -0.048, 0.108), "cloth_tan", Vector3(1.21, 0.79, 0.76))
	MeshKit.sphere(_head, 0.036, Vector3(0, -0.03, 0.18), "hair_black", Vector3(1, 0.69, 0.46))
	for side in [-1, 1]:
		var ear := Vector3(side * 0.181, 0.041, 0)
		MeshKit.sphere(_head, 0.094, ear, "hair_brown", Vector3(1, 0.49, 0.57)).rotation.z = -side * 0.28
		MeshKit.sphere(_head, 0.062, ear + Vector3(0, 0, 0.032), "cheek", Vector3(1, 0.39, 0.39)).rotation.z = -side * 0.28
	for i in 5:
		var a := (i - 2) * 0.57
		MeshKit.sphere(_head, 0.073, Vector3(0.129 * sin(a), 0.066 + 0.084 * cos(a), 0.05), "white")
	StaticBatch.bake_accessories(_head)
	_eyes = _group(Vector3.UP * 0.031, _head)
	for side in [-1, 1]:
		var eye := Vector3(side * 0.077, 0, 0.128)
		MeshKit.sphere(_eyes, 0.032, eye, "hair_black", Vector3(1, 1.23, 1))
		MeshKit.sphere(_eyes, 0.011, eye + Vector3(-0.007, 0.012, 0.026), "white")
	StaticBatch.bake_accessories(_eyes)
	for colour: String in ["cloth_red", "flower_pink"]:
		var heart := _group(Vector3.ZERO)
		for side in [-1, 1]:
			MeshKit.sphere(heart, 0.063, Vector3(0.028 * side, 0, 0), colour, Vector3(0.93, 1.52, 0.65), 10, 7).rotation.z = -side * 0.74
		MeshKit.sphere(heart, 0.014, Vector3(-0.05, 0.038, 0.033), "white")
		StaticBatch.bake_accessories(heart)
		_hearts.append(heart)
	_moving = _group(Vector3.ZERO)
	for side in [-1, 1]:
		MeshKit.sphere(_moving, 0.066, Vector3(side * 0.052, 0.05, 0), "flower_yellow", Vector3(0.68, 1.3, 0.42)).rotation.z = -side * 0.68
		MeshKit.sphere(_moving, 0.036, Vector3(side * 0.048, 0, 0.015), "bread")
	MeshKit.sphere(_moving, 0.016, Vector3.ZERO, "dark", Vector3(1, 1.9, 1))


func _grain() -> void:
	_moving = _group(Vector3(-0.28, 0, 0))
	for i in 9:
		var stalk := _group(Vector3(0.19 * cos(i * 2.4), 0, 0.14 * sin(i * 2.4)), _moving)
		stalk.rotation.z = sin(i * 2.3) * 0.24
		var height := 0.56 + 0.14 * cos(i * 2.1)
		MeshKit.cylinder(stalk, 0.009, 0.014, height, Vector3.UP * height / 2, "leaf_autumn", 5)
		for side in [-1, 1]:
			MeshKit.sphere(stalk, 0.197, Vector3(side * 0.093, 0.28 + side * 0.07, 0), "leaf_light", Vector3(0.17, 1, 0.11), 6, 3).rotation.z = -side * 0.6
			for j in 4:
				MeshKit.sphere(stalk, 0.048, Vector3(side * 0.027, height + 0.05 * j, 0), "glass_gold" if i % 2 else "cloth_gold", Vector3(0.6, 1.25, 0.59), 6, 3).rotation.z = -side * 0.56
		MeshKit.cone(stalk, 0.021, 0.145, Vector3.UP * (height + 0.215), "gold", 5)
	for i in 9:
		_kernels.append(MeshKit.sphere(self, 0.032, Vector3.ZERO, "glass_gold", Vector3(1.4, 0.65, 1)))
	_other = _group(Vector3(0.38, 0.04, 0.2))
	_other.rotation.y = 1.98
	MeshKit.sphere(_other, 0.125, Vector3(0, 0.147, 0), "enamel_dark", Vector3(1, 0.94, 1.32))
	MeshKit.sphere(_other, 0.11, Vector3(0, 0.125, -0.072), "glass_gold")
	MeshKit.sphere(_other, 0.098, Vector3(0, 0.253, -0.103), "felt_blue")
	MeshKit.cone(_other, 0.039, 0.097, Vector3(0, 0.226, -0.214), "bread", 5).rotation.x = -PI / 2
	MeshKit.sphere(_other, 0.125, Vector3(0, 0.171, 0.177), "felt_blue", Vector3(0.48, 0.25, 1.08)).rotation.x = -0.25
	for side in [-1, 1]:
		MeshKit.sphere(_other, 0.036, Vector3(side * 0.075, 0.254, -0.142), "white")
		MeshKit.sphere(_other, 0.02, Vector3(side * 0.097, 0.257, -0.154), "dark")
		MeshKit.sphere(_other, 0.118, Vector3(side * 0.11, 0.16, 0.04), "enamel", Vector3(0.22, 0.64, 1.04))
		MeshKit.cylinder(_other, 0.013, 0.013, 0.085, Vector3(side * 0.052, 0.04, 0), "gold")
	StaticBatch.bake_accessories(_other)
