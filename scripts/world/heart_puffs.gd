class_name HeartPuffs
extends RefCounted
## Little rewards that float up when the child does something kind: round,
## puffy hearts when an animal is petted, and soft gold sparkles for everyday
## work (grain scattered for the hens, a flower picked). Children pet the
## same lamb again and again, so the pieces come from one small pool: at most
## POOL_MAX exist at once, each a single mesh sharing one material, and a new
## tap reuses the oldest one instead of adding more.

const POOL_MAX := 8
const RISE := 0.85 # metres
## Seen from this near, a heart is its own size (0.2 m). The play camera
## stands twice as far away, so there the pieces are made larger, and look as
## big on a tablet as they do close up.
const CLOSE := 4.2
const LARGEST := 2.2

static var _pool: Array[MeshInstance3D] = []
static var _meshes := {} # "heart" / "sparkle" -> Mesh
static var _mats := {}
static var _serial := 0 # counts pieces handed out, so the oldest is known


## A few hearts (or sparkles) puff up from `at` (world space) and drift away.
## Returns the pieces used (for tests).
static func burst(host: Node, at: Vector3, kind := "heart", count := 3) -> Array[MeshInstance3D]:
	var used: Array[MeshInstance3D] = []
	if host == null or not host.is_inside_tree():
		return used
	var reduced: bool = Settings.get_value("reduced_motion")
	if reduced:
		count = 1
	var larger := _larger(host, at)
	for i in count:
		var piece := _take(host)
		if piece == null:
			break
		used.append(piece)
		piece.mesh = _mesh(kind)
		piece.material_override = _material(kind)
		var side := ((i - (count - 1) / 2.0) * 0.16 + randf_range(-0.04, 0.04)) * larger
		var start := at + Vector3(side, 0, 0)
		piece.global_position = start
		piece.rotation = Vector3.ZERO
		piece.scale = Vector3.ONE * 0.01
		piece.visible = true
		var size := (1.0 if i == 0 else 0.72) * (1.0 if kind == "heart" else 0.7) * larger
		var delay := i * 0.12
		var tw := piece.create_tween()
		piece.set_meta(&"tween", tw)
		_serial += 1
		piece.set_meta(&"born", _serial)
		tw.tween_interval(delay)
		# Pop in with a squash, like a bubble.
		tw.tween_property(piece, "scale", Vector3(1.35, 0.8, 1.0) * size, 0.12).set_trans(Tween.TRANS_SINE)
		tw.tween_property(piece, "scale", Vector3(0.9, 1.15, 1.0) * size, 0.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(piece, "scale", Vector3.ONE * size, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var life := 1.6 if not reduced else 1.0
		var rise := tw.parallel()
		rise.tween_property(piece, "global_position:y", start.y + (0.2 if reduced else (RISE + 0.12 * i) * sqrt(larger)), life).set_delay(0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		if not reduced:
			# Drift aside and wobble, like a leaf on a breeze.
			var drift := 0.12 * (1.0 if i % 2 == 0 else -1.0)
			tw.parallel().tween_property(piece, "global_position:x", start.x + side * 1.6 + drift, life).set_trans(Tween.TRANS_SINE)
			var wob := piece.create_tween().set_loops(3)
			wob.tween_property(piece, "rotation:z", 0.28, 0.26).set_trans(Tween.TRANS_SINE)
			wob.tween_property(piece, "rotation:z", -0.28, 0.26).set_trans(Tween.TRANS_SINE)
			piece.set_meta(&"wobble", wob)
		tw.tween_property(piece, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(piece.hide)
	return used


static func _larger(host: Node, at: Vector3) -> float:
	var camera := host.get_viewport().get_camera_3d()
	return clampf(camera.global_position.distance_to(at) / CLOSE, 1.0, LARGEST) if camera else 1.0


## One heart that stays put on something else (the "come home" bubble). It
## isn't from the pool: whatever it sits on takes it along.
static func still(parent: Node3D, pos: Vector3, size := 1.0) -> MeshInstance3D:
	var heart := MeshInstance3D.new()
	heart.name = "Heart"
	heart.mesh = _mesh("heart")
	heart.material_override = _material("heart")
	heart.position = pos
	heart.scale = Vector3.ONE * size
	parent.add_child(heart)
	return heart


## One piece on its own, before the first is wanted, for DrawAhead.
static func sample(kind: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh(kind)
	piece.material_override = _material(kind)
	return piece


## How many pieces exist now (for tests).
static func pool_size() -> int:
	_prune()
	return _pool.size()


## Drops pieces that went with an old world (a new garden, a test room).
static func _prune() -> void:
	var keep: Array[MeshInstance3D] = []
	for p: Variant in _pool:
		if is_instance_valid(p) and (p as MeshInstance3D).is_inside_tree():
			keep.append(p)
	_pool = keep


## A free piece, a new one while the pool is small, or else the oldest.
static func _take(host: Node) -> MeshInstance3D:
	_prune()
	for p in _pool:
		if not p.visible:
			_stop(p)
			return p
	if _pool.size() < POOL_MAX:
		var p := MeshInstance3D.new()
		p.name = "HeartPuff"
		p.top_level = true
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visible = false
		p.set_script(_FaceCamera)
		# Live on the world, not the animal, so a puff outlives a hop or a walk.
		var world := host.get_tree().get_first_node_in_group("world")
		(world if world else host).add_child(p)
		_pool.append(p)
		return p
	var oldest: MeshInstance3D = _pool[0]
	for p in _pool:
		if int(p.get_meta(&"born", 0)) < int(oldest.get_meta(&"born", 0)):
			oldest = p
	_stop(oldest)
	return oldest


static func _stop(piece: MeshInstance3D) -> void:
	for key: StringName in [&"tween", &"wobble"]:
		if piece.has_meta(key):
			var t: Variant = piece.get_meta(key)
			if t is Tween and (t as Tween).is_valid():
				(t as Tween).kill()
			piece.remove_meta(key)


## One puffy heart (or four-pointed sparkle) as a single mesh: a flat shape
## whose middle bulges toward the viewer, lighter in the centre.
static func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var outline := PackedVector2Array()
	var steps := 40
	for k in steps:
		var t := TAU * k / steps
		if kind == "heart":
			# The classic heart curve, made a little rounder and plumper.
			var x := 16.0 * pow(sin(t), 3)
			var y := 13.0 * cos(t) - 4.0 * cos(2.0 * t) - 1.6 * cos(3.0 * t) - 0.6 * cos(4.0 * t)
			outline.append(Vector2(x, y + 1.5) * 0.0062)
		else:
			var r := 0.1 * (0.42 + 0.58 * pow(absf(cos(2.0 * t)), 3.0))
			outline.append(Vector2(sin(t), cos(t)) * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre_col := Color(1, 1, 1)
	var edge_col := Color(0.82, 0.82, 0.82)
	for face: float in [1.0, -1.0]:
		var tip := Vector3(0, 0.005, 0.045 * face)
		for k in steps:
			var a := outline[k]
			var b := outline[(k + 1) % steps]
			var pa := Vector3(a.x, a.y, 0)
			var pb := Vector3(b.x, b.y, 0)
			var verts := [tip, pa, pb] if face > 0 else [tip, pb, pa]
			for v: Vector3 in verts:
				st.set_color(centre_col if v == tip else edge_col)
				var n := Vector3(v.x * 4.0, v.y * 4.0, face).normalized()
				st.set_normal(n)
				st.add_vertex(v)
	var mesh := st.commit()
	_meshes[kind] = mesh
	return mesh


static func _material(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	if kind == "heart":
		m.albedo_color = Color("ff7aa8")
		m.emission_enabled = true
		m.emission = m.albedo_color * 0.35 # still bright at dusk
		m.roughness = 0.55
	else:
		# Gold in any light: with the sun behind it, over snow, it went brown.
		m.albedo_color = Color("ffcc47")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[kind] = m
	return m


const _FaceCamera := preload("res://scripts/world/face_camera.gd")
