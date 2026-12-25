extends "res://scripts/world/finds/find.gd"
## Dandelion clocks beside the lane. A breath, and the seeds sail off over
## the grass, one flower after another. New clocks open again after a while.

const WHERE := Vector3(10.1, 0, -6.2)
const STEMS := [[Vector3(0, 0, 0), 0.52], [Vector3(0.34, 0, 0.16), 0.41], [Vector3(-0.31, 0, 0.2), 0.45], [Vector3(0.13, 0, -0.32), 0.58], [Vector3(-0.24, 0, -0.25), 0.36]]
const SEEDS := 9 # from each flower
const FLY := 5.0
const REGROW := 11.0

var _clocks: Array[Node3D] = []
var _stems: Array[Node3D] = []
var _seeds := MultiMeshInstance3D.new()
var _blown := -1.0


func _build() -> void:
	position = WHERE
	position.y = Terrain.height(WHERE.x, WHERE.z)
	for i in STEMS.size():
		var tall: float = STEMS[i][1]
		var stem := joint(self, STEMS[i][0])
		MeshKit.cylinder(stem, 0.011, 0.015, tall, Vector3(0, tall * 0.5, 0), "leaf_light", 6)
		ball(stem, Vector3(0, tall, 0), Vector3(0.026, 0.022, 0.026), "bread", 8)
		for k in 4:
			var a := k * TAU / 4.0 + i
			ball(stem, Vector3(cos(a) * 0.11, 0.025, sin(a) * 0.11), Vector3(0.13, 0.012, 0.035), "leaf", 6).rotation = Vector3(0, -a, 0.12)
		sew(stem)
		_stems.append(stem)
		var clock := joint(stem, Vector3(0, tall, 0))
		# A round of little parasols.
		for k in 42:
			var y := 1.0 - 2.0 * (k + 0.5) / 42.0
			var r := sqrt(1.0 - y * y)
			var out := Vector3(cos(k * 2.4) * r, y, sin(k * 2.4) * r)
			var ray := MeshKit.cylinder(clock, 0.0022, 0.0022, 0.085, out * 0.055, "white", 3)
			ray.quaternion = Quaternion(Vector3.UP, out) if absf(out.y) < 0.999 else Quaternion.IDENTITY
			ball(clock, out * 0.108, Vector3.ONE * 0.017, "white", 5)
		sew(clock)
		_clocks.append(clock)
	var one := Node3D.new()
	MeshKit.cylinder(one, 0.003, 0.003, 0.05, Vector3(0, -0.025, 0), "white", 3)
	ball(one, Vector3(0, -0.052, 0), Vector3(0.006, 0.011, 0.006), "wood_dark", 5)
	for k in 6:
		var a := k * TAU / 6.0
		ball(one, Vector3(cos(a) * 0.022, 0.012, sin(a) * 0.022), Vector3(0.017, 0.006, 0.017), "white", 5)
	sew(one)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (one.get_child(0) as MeshInstance3D).mesh
	many.instance_count = SEEDS * STEMS.size()
	_seeds.multimesh = many
	_seeds.material_override = (one.get_child(0) as MeshInstance3D).material_override
	_seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seeds.custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(9, 5, 6))
	_seeds.visible = false
	_seeds.add_to_group(DrawAhead.GROUP)
	add_child(_seeds)
	one.free()
	offer(self, "Blow the dandelions", "wonder", Vector2(1.1, 0.8), Vector3(0, 0.35, 0))


func _settle() -> void:
	_blown = -1.0
	_seeds.visible = false
	for c in _clocks:
		c.scale = Vector3.ONE


func touched() -> void:
	if _blown >= 0.0 and _blown < REGROW - 1.0:
		return
	AudioService.play("page")
	if _still:
		# The clocks are bare for a while, and then they are round again.
		for c in _clocks:
			c.scale = Vector3.ONE * 0.3
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(self) and _still:
			_settle()
		return
	_blown = 0.0
	_seeds.visible = true
	_fly()


func stir() -> void:
	touched()


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	for i in _stems.size():
		var gust := sin(clampf((_blown - i * 0.12) / 0.8, 0.0, 1.0) * PI) if _blown >= 0.0 else 0.0
		_stems[i].rotation = Vector3(0.03 * sin(_t * 1.1 + i), 0, -0.05 * sin(_t * 1.4 + i * 1.7) - 0.32 * gust)
	if _blown < 0.0:
		return
	_blown += delta
	for i in _clocks.size():
		var gone := smoothstep(0.1, 0.45, _blown - i * 0.12)
		var again := smoothstep(REGROW - 2.0, REGROW, _blown - i * 0.2)
		_clocks[i].scale = Vector3.ONE * maxf(0.02, 1.0 - gone + again)
	if _blown < FLY + 1.0:
		_fly()
	else:
		_seeds.visible = false
	if _blown > REGROW + 1.2:
		_settle()


func _fly() -> void:
	for i in STEMS.size():
		for k in SEEDS:
			var n := i * SEEDS + k
			var t := _blown - i * 0.12 - 0.12 - 0.03 * k
			var out := Vector3(cos(n * 2.4), 0.4 * sin(n * 1.7), sin(n * 2.4))
			var from: Vector3 = STEMS[i][0] + Vector3(0, STEMS[i][1], 0) + out * 0.1
			if t <= 0.0:
				_seeds.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), from))
				continue
			var drift := t * (0.55 + 0.05 * (n % 7))
			var at := from + Vector3(drift + 0.1 * sin(t * 1.9 + n), 0.42 * t * exp(-t * 0.22) + 0.07 * sin(t * 2.6 + n * 1.3), out.z * 0.28 * t - 0.12 * t)
			var size := 1.5 * (1.0 - smoothstep(FLY - 1.6, FLY, t))
			var sway := Basis.from_euler(Vector3(0.3 * sin(t * 2.2 + n), n, 0.3 * cos(t * 1.8 + n)))
			_seeds.multimesh.set_instance_transform(n, Transform3D(sway.scaled(Vector3.ONE * maxf(size, 0.001)), at))
