extends "res://scripts/world/story_discovery.gd"
## Small movements by the wayside. Each moving part turns about its own
## hinge or stem, with a complete still composition for reduced motion.

const SPOTS := {
	"creation": {
		"pos": Vector3(1.55, 0, 8.82), "prompt": "Watch the sun and moon", "icon": "sun",
		"focus": Vector3(0, 0.95, 0), "camera": Vector3(2.25, 7, 5), "radius": 0.86,
		"hint": "Step outside the cottage. Can you find the sun and moon hanging together?"
	},
	"good_shepherd": {
		"pos": Vector3(23.25, 0, -24.2), "prompt": "Watch the shepherd’s bell", "icon": "sheep",
		"focus": Vector3(0, 0.98, 0), "camera": Vector3(2.3, 10, -26), "radius": 0.78,
		"hint": "Follow the sound of the sheep. Who left a crook by the gate?"
	},
	"lost_sheep": {
		"pos": Vector3(22.3, 0, -4.7), "prompt": "Look among the flowers", "icon": "sheep",
		"focus": Vector3(0, 0.42, 0), "camera": Vector3(2.05, 16, 8), "radius": 0.78,
		"hint": "Go past the far corner of the vegetable garden towards the river. Look for two little ears."
	},
	"sower": {
		"pos": Vector3(11.6, 0, 9.55), "prompt": "Watch the grain", "icon": "wheat",
		"focus": Vector3(0, 0.47, 0), "camera": Vector3(1.95, 14, 9),
		"hint": "Walk along the outside of the garden fence. Who is sharing the golden grain?"
	},
	"zacchaeus": {
		"pos": Vector3(-9.2, 0, 2.7), "prompt": "Watch the figs", "icon": "tree",
		"focus": Vector3(0, 0.84, 0), "camera": Vector3(2.72, 14, 7), "radius": 0.92,
		"hint": "Walk from home to the orchard. Look up where a little ladder leans against a tree."
	},
}

var _moving: Node3D
var _other: Node3D
var _roots: Node3D
var _head: Node3D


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
		"zacchaeus": _figs()
	StaticBatch.bake_accessories(_roots)
	if story != "good_shepherd":
		StaticBatch.bake_accessories(_moving)


func _animate(t: float, watching: bool) -> void:
	var reveal := 0.0
	if watching:
		reveal = 1.0 if reduced else smoothstep(0.25, 1.8, t)
	match story:
		"creation":
			_moving.rotation.y = sin(t * 0.82) * 0.3 + PI * reveal
			_moving.rotation.z = sin(t * 1.52) * 0.06
		"good_shepherd":
			var swing := sin(t * 4.0) * (0.09 + (0.55 * exp(-0.92 * t) if watching else 0.0))
			_moving.rotation.z = swing
			_other.rotation.z = -1.8 * swing
		"lost_sheep":
			var hop := sin(PI * reveal)
			_other.position = Vector3(0.2 - 0.33 * reveal, 0.19 * hop, -0.22 + 0.48 * reveal)
			_other.rotation.y = -0.63 + 0.96 * reveal
			_head.rotation.y = -0.27 + reveal * 0.53 + 0.11 * sin(t * 2.6)
			_head.rotation.z = 0.13 * sin(t * 1.6) + 0.19 * reveal
			_head.rotation.x = 0.09 - 0.23 * reveal + 0.06 * sin(t * 4.1)
			_moving.position = Vector3(-0.51 + 0.93 * reveal + 0.09 * sin(2.6 * t), 0.64 + sin(4.1 * t) * 0.08 + hop * 0.3, 0.15 + 0.2 * reveal)
			_moving.rotation.z = sin(t * 4.7) * 0.48
		"sower":
			_moving.rotation.z = sin(t * 1.75) * 0.055 - 0.12 * reveal
			_other.rotation.x = -(0.1 + 1.05 * pow(maxf(0.0, sin(5.1 * t)), 4.0))
			_other.position.y = 0.055 + 0.16 * sin(PI * reveal)
			_other.position.x = 0.43 - 0.22 * reveal
		"zacchaeus":
			_moving.rotation.z = sin(t * 1.5) * 0.027
			var fall := smoothstep(0.4, 1.1, t) if watching and not reduced else reveal
			var bounce := maxf(0, sin((t - 1.1) * 9)) if t > 1.1 and t < 1.45 else 0.0
			_other.position.y = 1.15 - 0.84 * fall + 0.1 * bounce * fall
			_other.rotation.z = 0.62 * fall


func _sky() -> void:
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
	for side in [-1, 1]:
		for end in [-1, 1]:
			var ankle := Vector3(side * 0.105, 0.117, end * 0.135)
			MeshKit.cylinder(_other, 0.047, 0.032, 0.21, ankle, "hair_brown")
			MeshKit.sphere(_other, 0.046, ankle - Vector3.UP * 0.068, "dark", Vector3(1, 1, 1.2))
	MeshKit.cylinder(_other, 0.134, 0.149, 0.073, Vector3(0, 0.342, 0.184), "cloth_red", 12)
	MeshKit.sphere(_other, 0.049, Vector3(0, 0.29, 0.33), "gold")
	StaticBatch.bake_accessories(_other)
	# Head pivots separately to follow the butterfly, even while hopping.
	_head = _group(Vector3(0, 0.48, 0.228), _other)
	MeshKit.sphere(_head, 0.168, Vector3.ZERO, "hair_brown", Vector3(1, 1.04, 0.92), 12, 8)
	MeshKit.sphere(_head, 0.093, Vector3(0, -0.048, 0.108), "cloth_tan", Vector3(1.21, 0.79, 0.76))
	MeshKit.sphere(_head, 0.036, Vector3(0, -0.03, 0.18), "hair_black", Vector3(1, 0.69, 0.46))
	for side in [-1, 1]:
		var ear := Vector3(side * 0.181, 0.041, 0)
		MeshKit.sphere(_head, 0.094, ear, "hair_brown", Vector3(1, 0.49, 0.57)).rotation.z = -side * 0.28
		MeshKit.sphere(_head, 0.062, ear + Vector3(0, 0, 0.032), "cheek", Vector3(1, 0.39, 0.39)).rotation.z = -side * 0.28
		var eye := Vector3(side * 0.077, 0.031, 0.128)
		MeshKit.sphere(_head, 0.032, eye, "hair_black", Vector3(1, 1.23, 1))
		MeshKit.sphere(_head, 0.011, eye + Vector3(-0.007, 0.012, 0.026), "white")
	for i in 5:
		var a := (i - 2) * 0.57
		MeshKit.sphere(_head, 0.073, Vector3(0.129 * sin(a), 0.066 + 0.084 * cos(a), 0.05), "white")
	StaticBatch.bake_accessories(_head)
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
	for i in 13:
		MeshKit.sphere(_roots, 0.025, Vector3(0.14 + 0.19 * sin(i), 0.05, 0.17 + 0.11 * cos(i * 2.6)), "glass_gold", Vector3(1, 0.65, 1.4))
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


func _figs() -> void:
	MeshKit.cylinder(_roots, 0.079, 0.137, 1.24, Vector3(0, 0.62, 0), "trunk")
	_moving = _group(Vector3.UP * 0.78)
	for side in [-1, 1]:
		MeshKit.cylinder(_moving, 0.047, 0.071, 0.68, Vector3(side * 0.219, 0.245, 0), "wood").rotation.z = -side * 0.84
	for i in 6:
		MeshKit.sphere(_moving, 0.34, Vector3(0.54 * cos(i * 1.19), 0.61 + 0.28 * sin(i * 1.19), 0), "leaf" if i % 2 else "leaf_light", Vector3(1.1, 0.84, 1.1))
	for i in 5:
		MeshKit.sphere(_moving, 0.084, Vector3(-0.6 + 0.23 * i, 0.53 + 0.13 * cos(i * 2.3), 0.326), "cloth_purple", Vector3(1, 1.22, 1))
	var ladder := _group(Vector3(-0.45, 0, 0.6), _roots)
	ladder.rotation.x = -0.32
	for side in [-1, 1]:
		MeshKit.cylinder(ladder, 0.027, 0.036, 1.19, Vector3(side * 0.17, 0.59, 0), "wood_light")
	for i in 5:
		MeshKit.box(ladder, Vector3(0.39, 0.044, 0.052), Vector3.UP * (0.16 + i * 0.22), "wood")
	var basket := Vector3(0.48, 0, 0.38)
	MeshKit.cylinder(_roots, 0.245, 0.164, 0.24, basket + Vector3.UP * 0.12, "wood_light", 12)
	for i in 3:
		var r := 0.188 + 0.032 * i
		MeshKit.cylinder(_roots, r, r, 0.026, basket + Vector3.UP * (0.04 + 0.094 * i), "bread", 12)
	for i in 6:
		MeshKit.sphere(_roots, 0.076, basket + Vector3(0.143 * cos(i), 0.236, 0.14 * sin(i)), "cloth_purple")
	_other = _group(basket)
	MeshKit.sphere(_other, 0.096, Vector3.ZERO, "cloth_purple", Vector3(1, 1.14, 1))
	MeshKit.sphere(_other, 0.057, Vector3(0.028, 0.104, 0), "leaf_light", Vector3(1, 0.37, 0.53))
	StaticBatch.bake_accessories(_other)
