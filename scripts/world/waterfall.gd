class_name Waterfall
extends RefCounted
## The upper river, curved falling sheet and lower river meet in one channel.
## Animate the spray on the GPU so pausing motion also freezes the mist.

const IMPACT_X := Terrain.FALLS_X + 3.1
const LIP_X := Terrain.FALLS_X - 0.5


## Build both stretches from Terrain's actual winding banks. Interpolating
## the distance from each bank through UV lets the shader paint the shallows.
static func channel(parent: Node3D, start: float, end: float, level: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var x := start
	var i := 0
	while true:
		var c := Terrain.river_z(x)
		var north := c - Terrain.river_half_width(x, true)
		var south := c + Terrain.river_half_width(x, false)
		for z: float in [north - 0.6, south + 0.6]:
			st.set_uv(Vector2(z - north, south - z))
			st.add_vertex(Vector3(x, level, z))
		if i > 0:
			for j: int in [i - 2, i, i - 1, i, i + 1, i - 1]:
				st.add_index(j)
		if x >= end:
			break
		i += 2
		x = minf(end, x + (1.0 if absf(x) < 90.0 else 4.0))
	var water := MeshInstance3D.new()
	water.name = "River" if level == Terrain.RIVER_LEVEL else "UpperRiver"
	water.mesh = st.commit()
	var pool := Vector2(IMPACT_X, Terrain.river_z(IMPACT_X)) if level == Terrain.RIVER_LEVEL else Vector2.ZERO
	water.material_override = Style.material("water", {"river": true, "impact": pool})
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(water)


static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Waterfall"
	parent.add_child(root)
	var top := Terrain.FALLS_TOP - 0.3
	channel(root, LIP_X - 140.0, LIP_X, top)
	# Water runs out horizontally and accelerates vertically under gravity.
	# The old straight quad disappeared inside the slope above the pool.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 20
	var rows := 18
	for row in rows + 1:
		var t := float(row) / rows
		var x := lerpf(LIP_X, IMPACT_X, t)
		var y := lerpf(top, Terrain.RIVER_LEVEL - 0.18, t * t)
		var north := Terrain.river_z(x) - Terrain.river_half_width(x, true)
		var south := Terrain.river_z(x) + Terrain.river_half_width(x, false)
		var center := lerpf((north + south) * 0.5, Terrain.river_z(IMPACT_X), t)
		var width := lerpf(south - north + 1.2, 4.8, smoothstep(0.0, 0.55, t)) + t * t
		for k in across + 1:
			var u := float(k) / across
			var z := center + (u - 0.5) * width
			var fold := (0.10 * sin(27.0 * u) + 0.055 * cos(44.0 * u)) * t
			st.set_uv(Vector2(u, t))
			st.add_vertex(Vector3(x + fold, y, z))
			if row > 0 and k > 0:
				var i := row * (across + 1) + k
				var prev := i - across - 1
				for j: int in [prev - 1, i - 1, prev, prev, i - 1, i]:
					st.add_index(j)
	st.generate_normals()
	var sheet := MeshInstance3D.new()
	sheet.name = "Cascade"
	sheet.mesh = st.commit()
	sheet.material_override = Style.material("falls")
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sheet)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	_banks(root, rng)
	_spray(root, rng)
	return root


## Stone outcrops break up the near-vertical grass slopes beside the falls.
static func _banks(root: Node3D, rng: RandomNumberGenerator) -> void:
	# x from lip, distance to river centre, footing, scale.
	var ledges := [
		[-0.8, 4.8, 8.3, 3.8], [0.1, 5.7, 4.5, 5.4], [1.7, 4.7, 0.0, 4.2],
		[1.4, 8.8, -1.0, 6.4], [3.7, 3.9, -0.6, 2.0], [5.6, 3.2, -0.5, 1.2],
	]
	for side: float in [-1.0, 1.0]:
		for r: Array in ledges:
			var x: float = Terrain.FALLS_X + r[0]
			var z: float = Terrain.river_z(x) + r[1] * side
			var scale_mul: float = r[3] * rng.randf_range(0.93, 1.12)
			Props.place(root, ["rock", "rock_b", "rock_c"][rng.randi() % 3], Vector3(x, r[2], z), rng.randf() * TAU, scale_mul)
		for i in 3:
			var x := LIP_X - rng.randf_range(2.4, 5.0)
			var z := Terrain.river_z(x) + (6.0 + 2.5 * i) * side
			Props.place(root, "pine_wide", Vector3(x, Terrain.height(x, z) - 0.4, z), rng.randf() * TAU, rng.randf_range(0.95, 1.65))
		# A taller buttress behind the ledges, with ferns growing at its foot.
		var pillar := Props.place(root, "rock_b", Vector3(Terrain.FALLS_X + 0.35, -0.8, Terrain.RIVER_Z + side * 5.9), 0, 5.6)
		pillar.scale.y = 2.15
		for i in 6:
			var x := IMPACT_X + rng.randf_range(1.8, 4.8)
			var z := Terrain.river_z(x) + (3.9 + i * 0.78) * side
			Props.place(root, "bush" if i % 3 == 0 else "fern", Vector3(x, Terrain.height(x, z) - 0.15, z), i * 0.8, 1.7)


## One mesh of camera-facing sprites, no per-frame scripts or emitters.
static func _spray(root: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for kind in 3:
		var amount := int([45, 62, 22][kind] * float(Quality.value("mist")))
		for i in amount:
			var phase := rng.randf()
			var p := Vector3(rng.randf_range(-0.12, 0.38), 0.04, rng.randf_range(-2.45, 2.45))
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				st.set_uv(corner)
				st.set_uv2(Vector2(phase, kind))
				st.add_vertex(p)
	var spray := MeshInstance3D.new()
	spray.name = "Spray"
	spray.position = Vector3(IMPACT_X, Terrain.RIVER_LEVEL, Terrain.river_z(IMPACT_X))
	spray.mesh = st.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/falls_spray.gdshader")
	spray.material_override = material
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.custom_aabb = AABB(Vector3(-2, -1, -5), Vector3(6, 6, 10))
	root.add_child(spray)
