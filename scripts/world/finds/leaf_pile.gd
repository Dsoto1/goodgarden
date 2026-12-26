extends "res://scripts/world/finds/find.gd"
## A heap of autumn leaves, raked together and just asking for it. Run
## through it or touch it: the leaves fly up and come rocking down, and the
## wind sweeps them together again.

const WHERE := Vector3(10.1, 0, -6.2)
const LEAVES := 64
const FALL := 2.6
const GATHER := 9.0

var _heap: Node3D
var _loose := MultiMeshInstance3D.new()
var _burst := -1.0
var _seeds := PackedVector3Array()


func _build() -> void:
	position = WHERE
	position.y = Terrain.height(WHERE.x, WHERE.z)
	_heap = joint(self)
	ball(_heap, Vector3(0, 0.05, 0), Vector3(0.72, 0.34, 0.62), "bread", 12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 130:
		var a := k * 2.4
		var r := sqrt((k + 0.5) / 130.0)
		var up := 0.42 * (1.0 - r * r) + 0.03
		var leaf := _leaf(_heap, Vector3(cos(a) * r * 0.86, up, sin(a) * r * 0.74), k)
		leaf.rotation = Vector3(rng.randf_range(-0.5, 0.5) + sin(a) * r * 0.8, rng.randf() * TAU, rng.randf_range(-0.5, 0.5) - cos(a) * r * 0.8)
	sew(_heap)
	var one := Node3D.new()
	_leaf(one, Vector3.ZERO, 0)
	sew(one)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = false
	many.mesh = (one.get_child(0) as MeshInstance3D).mesh
	many.instance_count = LEAVES
	_loose.multimesh = many
	_loose.material_override = (one.get_child(0) as MeshInstance3D).material_override
	_loose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_loose.custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 4, 6))
	_loose.visible = false
	_loose.add_to_group(DrawAhead.GROUP)
	add_child(_loose)
	one.free()
	for k in LEAVES:
		_seeds.append(Vector3(rng.randf_range(-1, 1), rng.randf(), rng.randf_range(-1, 1)))
	offer(self, "Jump in the leaves", "leaf", Vector2(1.6, 0.8), Vector3(0, 0.25, 0))
	Zone.create(self, Vector3(0, 0.5, 0), Vector3(1.0, 1.4, 0.9)).player_entered.connect(func() -> void:
		if is_out:
			touched())


## Pointed at one end and at the other, folded a little along the middle.
static func _leaf(parent: Node3D, at: Vector3, k: int) -> MeshInstance3D:
	var paint: String = ["leaf_autumn", "cloth_red", "cloth_gold", "roof_red", "bread"][k % 5]
	return ball(parent, at, Vector3(0.105, 0.012, 0.058), paint, 6)


func _settle() -> void:
	_burst = -1.0
	_loose.visible = false
	_heap.scale = Vector3.ONE


func touched() -> void:
	if _burst >= 0.0 and _burst < 1.0:
		return
	AudioService.play("foot_grass")
	AudioService.play("page")
	if _still:
		_heap.scale = Vector3(1.25, 0.4, 1.25)
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(self) and _still:
			_settle()
		return
	_burst = 0.0
	_loose.visible = true
	_fly()


## A breath of wind turns the top leaves over.
func stir() -> void:
	if _still or _burst >= 0.0:
		return
	AudioService.play("page")
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(k: float) -> void:
		_heap.scale = Vector3(1.0 + 0.05 * sin(k * PI), 1.0 + 0.16 * sin(k * PI * 2.0) * (1.0 - k), 1.0 + 0.05 * sin(k * PI)), 0.0, 1.0, 0.9)


func _process(delta: float) -> void:
	if _still or _burst < 0.0:
		return
	_burst += delta
	var flat := smoothstep(0.0, 0.18, _burst) * (1.0 - smoothstep(GATHER - 2.5, GATHER, _burst))
	_heap.scale = Vector3(1.0 + 0.24 * flat, 1.0 - 0.62 * flat, 1.0 + 0.24 * flat)
	_fly()
	if _burst > GATHER:
		_settle()


func _fly() -> void:
	for k in LEAVES:
		var s := _seeds[k]
		var t := maxf(0.0, _burst - 0.1 * s.y)
		var top := 0.8 + 1.1 * s.y
		# Up in a moment, then down like a leaf: from side to side.
		var up := top * (1.0 - pow(1.0 - minf(t / 0.42, 1.0), 2.0)) if t < 0.42 else top * (1.0 - smoothstep(0.42, FALL * (0.75 + 0.25 * s.y), t))
		var out := minf(t / 0.8, 1.0)
		var rocking := sin(t * 3.4 + k) * 0.16 * smoothstep(0.3, 0.9, t) * (1.0 if up > 0.03 else 0.0)
		var at := Vector3(s.x * 1.15 * out + rocking, 0.05 + up + 0.1 * (1.0 - out), s.z * 1.0 * out)
		var home := smoothstep(GATHER - 2.5 + s.y, GATHER - 0.4, _burst)
		at = at.lerp(Vector3(s.x * 0.4, 0.2, s.z * 0.4), home)
		var turn := Basis.from_euler(Vector3(0.7 * sin(t * 3.4 + k) * float(up > 0.03), k + t * 1.5 * float(up > 0.03), 0.6 * cos(t * 2.9 + k) * float(up > 0.03)))
		_loose.multimesh.set_instance_transform(k, Transform3D(turn.scaled(Vector3.ONE * maxf(0.001, 1.15 * (1.0 - home))), at))
