extends RefCounted
## One water mesh for both pools and the twelve falling streams. Stonework
## joins the region's static batch. No per-frame script or particle emitters.

const BASIN := 0.50
const BOWL := 1.71
const SIDES := 7
const STEPS := 16

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _flow := PackedVector2Array()
var _indices := PackedInt32Array()


func build(parent: Node3D, at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Fountain"
	root.position = at
	parent.add_child(root)
	# Keep the existing obstacle size inside the walk round the square.
	MeshKit.solid(root, Vector3(2.88, 0.55, 2.88), Vector3(0, 0.27, 0))
	_turn(root, 1.75, 1.80, 0.00, 0.17, "stone_dark")
	_turn(root, 1.68, 1.69, 0.17, 0.42, "stone")
	_turn(root, 1.75, 1.68, 0.42, 0.47, "stone_dark")
	# Separate capstones leave a real recess for the water. Enamel diamonds
	# below the coping pick up the blue and gold of the workshop.
	for k in 16:
		var yaw := (k + 0.5) * TAU / 16
		var out := Vector3.BACK.rotated(Vector3.UP, yaw)
		MeshKit.box(root, Vector3(0.62, 0.16, 0.29), out * 1.59 + Vector3.UP * 0.545, "plaster_warm", false, yaw)
		var tile := MeshKit.box(root, Vector3(0.14, 0.14, 0.04), out * 1.658 + Vector3.UP * 0.29, "felt_blue", false, yaw)
		tile.rotation.z = PI / 4
	# Turned foot, tapered column, flared bowl and brass collars.
	_turn(root, 0.45, 0.54, 0.46, 0.67, "stone")
	_turn(root, 0.37, 0.42, 0.67, 0.76, "plaster_warm")
	_turn(root, 0.20, 0.29, 0.76, 1.23, "stone")
	_turn(root, 0.28, 0.29, 1.17, 1.25, "gold")
	_turn(root, 0.66, 0.24, 1.25, 1.50, "plaster_warm")
	_turn(root, 0.69, 0.66, 1.50, 1.66, "felt_blue")
	_turn(root, 0.73, 0.68, 1.66, 1.69, "gold")
	for k in 16:
		var yaw := (k + 0.5) * TAU / 16
		MeshKit.box(root, Vector3(0.258, 0.085, 0.14), Vector3(0, 1.73, 0.655).rotated(Vector3.UP, yaw), "plaster_warm", false, yaw)
	_turn(root, 0.11, 0.23, 1.68, 2.08, "stone")
	_turn(root, 0.15, 0.15, 2.06, 2.22, "felt_blue")
	_turn(root, 0.21, 0.17, 2.22, 2.29, "plaster_warm")
	MeshKit.sphere(root, 0.135, Vector3(0, 2.43, 0), "gold", Vector3(1, 1.27, 1))
	_pool(BASIN, 1.52, false)
	_pool(BOWL, 0.62, true)
	for k in 8:
		var yaw := k * TAU / 8
		var out := Vector3.BACK.rotated(Vector3.UP, yaw)
		var mouth := out * 0.696 + Vector3.UP * 1.58
		MeshKit.cylinder(root, 0.064, 0.082, 0.11, mouth, "gold", 8).rotation = Vector3(PI / 2, yaw, 0)
		_jet(mouth + out * 0.04, out, 1.24, BASIN, 0.78, 0.05, k)
		if k % 2 == 0:
			_jet(out * 0.13 + Vector3.UP * 2.14, out, 0.47, BOWL, 0.67, 0.036, k + 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _flow
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var water := MeshInstance3D.new()
	water.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/fountain.gdshader")
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)


func _turn(root: Node3D, top: float, base: float, bottom_y: float, top_y: float, material: String) -> void:
	MeshKit.cylinder(root, top, base, top_y - bottom_y, Vector3.UP * ((bottom_y + top_y) / 2), material, 16)


## UV is local metres relative to the pool centre. The shader uses the same
## radial layout as the streams, so ripples start exactly where they land.
func _pool(height: float, radius: float, upper: bool) -> void:
	var first := _points.size()
	for i in 32:
		var p := Vector3(0, height, radius).rotated(Vector3.UP, TAU * i / 32)
		_points.append(p)
		_normals.append(Vector3.UP)
		_uv.append(Vector2(p.x, p.z))
		_flow.append(Vector2(0, 1 if upper else 0))
		if i >= 2:
			_indices.append_array(PackedInt32Array([first, first + i, first + i - 1]))


## Trace a ballistic arc from the spout to the water. As the stream speeds
## up, its radius narrows. UV.y measures travel time along the arc.
func _jet(start: Vector3, out: Vector3, landing: float, level: float, lift: float, width: float, phase: int) -> void:
	var span := out * landing + Vector3.UP * (level - 0.02) - start
	var across := out.cross(Vector3.UP)
	for row in STEPS + 1:
		var t := float(row) / STEPS
		var p := start + span * t + Vector3.UP * ((lift - span.y) * t * (1.0 - t))
		var velocity := span + Vector3.UP * ((lift - span.y) * (1.0 - 2.0 * t))
		var along := velocity.normalized()
		var radius := width * sqrt(0.66 / maxf(velocity.length(), 0.66))
		for k in SIDES:
			var dir := across.rotated(along, TAU * k / SIDES)
			var index := _points.size()
			_points.append(p + dir * radius)
			_normals.append(dir)
			_uv.append(Vector2(float(k) / SIDES, t))
			_flow.append(Vector2(1, phase * 0.37))
			if row > 0:
				var next := index + 1 if k + 1 < SIDES else index - SIDES + 1
				_indices.append_array(PackedInt32Array([index - SIDES, next, next - SIDES, index - SIDES, index, next]))
