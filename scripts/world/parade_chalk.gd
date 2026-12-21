extends RefCounted
## One unlit mesh per drawing. A broad uneven line, flecks and a second
## pass of white chalk keep these legible against the seams in the cobbles.

const PAPER := Color("fffbe5")
const INK := [Color("f8ad26"), Color("ef5677"), Color("409adc"), Color("dc72d7"), Color("50bd91"), Color("9a76f5"), Color("f2c230"), Color("3fb7c9")]

var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func draw(which: int) -> MeshInstance3D:
	_rng.seed = 718 + which
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink: Color = INK[which]
	_ring(0.71, 0.045, PAPER, 0.0)
	_ring(0.645, 0.028, ink, 0.0)
	for k in 18:
		var at := Vector2.from_angle(k * TAU / 18) * _rng.randf_range(0.78, 0.84)
		_disk(at, _rng.randf_range(0.011, 0.034), ink if k % 2 else PAPER, 0.0)
	match which:
		0:
			for i in 10:
				var ray := Vector2.from_angle(i * TAU / 10)
				_line(ray * 0.39, ray * _rng.randf_range(0.51, 0.59), 0.06, ink, 0.0)
			_disk(Vector2.ZERO, 0.35, ink, 0.0)
			_ring(0.31, 0.033, PAPER, 0.003)
			for s in [-1, 1]:
				_disk(Vector2(s * 0.11, -0.07), 0.038, Color("96572a"), 0.003)
			for k in 8:
				var a := PI * (0.21 + k * 0.07)
				_line(Vector2.from_angle(a) * 0.16, Vector2.from_angle(a + PI * 0.07) * 0.16, 0.035, Color("96572a"), 0.003)
		1, 2:
			var points := PackedVector2Array()
			var n := 48 if which == 1 else 10
			for k in n:
				var a := TAU * k / n
				if which == 1:
					points.append(Vector2(16 * pow(sin(a), 3), -13 * cos(a) + 5 * cos(2*a) + 2 * cos(3*a) + cos(4*a) - 2) * 0.031)
				else:
					points.append(Vector2.from_angle(a - PI/2) * (0.54 if k % 2 == 0 else 0.26))
			for i in n:
				var p := points[i]
				var q := points[(i+1) % n]
				_triangle(Vector2.ZERO, p, q, ink, 0.0)
				_line(p, q, 0.044, PAPER, 0.004)
			_disk(Vector2(-0.12, -0.12), 0.045, PAPER, 0.005)
		3:
			for i in 8:
				_disk(Vector2.from_angle(TAU * i / 8) * 0.33, 0.16, ink, 0)
			_disk(Vector2.ZERO, 0.22, PAPER, 0.004)
			_disk(Vector2.ZERO, 0.16, INK[0], 0.008)
		4:
			_disk(Vector2(0, 0.15), 0.26, ink, 0)
			for i in [-1, 1]:
				_disk(Vector2(0.34 * i, -0.13), 0.11, ink, 0)
				_disk(Vector2(0.13 * i, -0.32), 0.12, ink, 0)
		5:
			for i in [-1, 1]:
				_disk(Vector2(0.23 * i, -0.15), 0.23, ink, 0)
				_disk(Vector2(0.2 * i, 0.2), 0.18, ink, 0)
				_disk(Vector2(0.27 * i, -0.19), 0.085, PAPER, 0.004)
				_line(Vector2(0, -0.2), Vector2(i * 0.1, -0.42), 0.035, PAPER, 0.005)
			_line(Vector2(0, -0.25), Vector2(0, 0.32), 0.08, INK[0], 0.006)
		6:
			# A crescent moon, a thick stroke that tapers at both tips, and a star.
			var prev := Vector2.ZERO
			for k in 17:
				var f := k / 16.0
				var at := Vector2.from_angle(PI * (0.3 + 1.4 * f)) * 0.3
				if k > 0:
					_line(prev, at, 0.05 + 0.2 * sin(f * PI), ink, 0.0)
				prev = at
			_disk(Vector2(0.2, -0.16), 0.07, PAPER, 0.004)
		7:
			# A fish swimming left, with a forked tail and a bright eye.
			var body := PackedVector2Array()
			for k in 20:
				var a := TAU * k / 20
				body.append(Vector2(-0.06 + 0.33 * cos(a), 0.19 * sin(a)))
			for k in 20:
				_triangle(Vector2(-0.06, 0), body[k], body[(k + 1) % 20], ink, 0.0)
			_triangle(Vector2(0.22, 0), Vector2(0.5, -0.22), Vector2(0.5, 0.22), ink, 0.0)
			_disk(Vector2(-0.24, -0.05), 0.045, PAPER, 0.004)
			for k in 3:
				_line(Vector2(-0.02 + k * 0.08, -0.1), Vector2(0.02 + k * 0.08, 0.1), 0.025, PAPER, 0.003)
	var mark := MeshInstance3D.new()
	mark.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visibility_range_end = 28.0
	return mark


func _ring(r: float, width: float, ink: Color, h: float) -> void:
	var p := Vector2.RIGHT * r
	for k in range(1, 49):
		var q := Vector2.from_angle(TAU * k / 48) * (r + _rng.randf_range(-0.009, 0.009))
		_line(p, q, width, ink, h)
		p = q


func _disk(at: Vector2, r: float, ink: Color, h: float) -> void:
	var n := 24 if r > 0.1 else 7
	for k in n:
		_triangle(at, at + Vector2.from_angle(TAU * k / n)*r, at + Vector2.from_angle(TAU * (k+1) / n)*r, ink, h)


func _line(p: Vector2, q: Vector2, width: float, ink: Color, h: float) -> void:
	var d := p.direction_to(q)
	var off := d.orthogonal() * width * _rng.randf_range(0.43, 0.57)
	p -= d * 0.011
	q += d * 0.011
	_triangle(p-off, p+off, q+off, ink, h)
	_triangle(q+off, q-off, p-off, ink, h)


func _triangle(p: Vector2, q: Vector2, r: Vector2, ink: Color, h: float) -> void:
	for v: Vector2 in [p, q, r]:
		_st.set_color(ink.lightened(_rng.randf_range(0.0, 0.17)))
		_st.add_vertex(Vector3(v.x, h, v.y))
