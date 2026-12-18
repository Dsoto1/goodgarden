extends RefCounted
## A small blue visitor with scalloped, double-sided wings. Each coloured
## panel shares its edge with the next, so there are no stacked decals.

static var _wing: ArrayMesh


static func make() -> Node3D:
	var body := Node3D.new()
	body.name = "Butterfly"
	MeshKit.sphere(body, 0.012, Vector3.ZERO, "dark", Vector3(1, 1, 5), 6, 3)
	MeshKit.sphere(body, 0.017, Vector3(0, 0, -0.051), "dark", Vector3.ONE, 6, 3)
	for side: int in [-1, 1]:
		var tip := Vector3(side * 0.024, 0.025, -0.09)
		var start := Vector3(0, 0, -0.05)
		var feeler := MeshKit.cylinder(body, 0.002, 0.003, start.distance_to(tip), start.lerp(tip, 0.5), "dark", 4)
		feeler.quaternion = Quaternion(Vector3.UP, (tip - start).normalized())
		MeshKit.sphere(body, 0.005, tip, "gold", Vector3.ONE, 5, 2)
	StaticBatch.bake_accessories(body)
	body.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _wing:
		_wing = _paint()
	for side: int in [-1, 1]:
		var wing := MeshInstance3D.new()
		wing.name = "Left" if side < 0 else "Right"
		wing.mesh = _wing
		wing.scale.x = side
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(wing)
	return body


static func _paint() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Style.material("solid", {"use_vertex_color": true, "snow_cover": 0.0, "wrap": 0.44}))
	# Fore and hind lobes meet at the waist and fold on a shared hinge.
	_lobe(st, [Vector2(0, 0), Vector2(0, -32), Vector2(47, -67), Vector2(116, -100),
		Vector2(158, -98), Vector2(167, -72), Vector2(155, -40), Vector2(128, -14),
		Vector2(94, 0)], Vector2(62, -29), Color("39e7ed"))
	_lobe(st, [Vector2(0, 0), Vector2(94, 0), Vector2(125, 22), Vector2(117, 51),
		Vector2(92, 71), Vector2(76, 68), Vector2(53, 81), Vector2(20, 64),
		Vector2(0, 34)], Vector2(54, 33), Color("77a6ff"))
	st.index()
	return st.commit()


static func _lobe(st: SurfaceTool, edge: Array[Vector2], center: Vector2, hue: Color) -> void:
	var c := Vector3(center.x, 3, center.y) * 0.001
	var ink := Color("273055")
	for i in edge.size():
		var a := Vector3(edge[i].x, 0, edge[i].y) * 0.001
		var b := Vector3(edge[i - 1].x, 0, edge[i - 1].y) * 0.001
		var inner_a := c.lerp(a, 0.73)
		var inner_b := c.lerp(b, 0.73)
		# The cream spots are inlaid into the dark margin.
		var mark := Color("fff1bb") if i in [4, 6] else ink
		for back in [false, true]:
			st.set_normal(Vector3.UP if back else Vector3.DOWN)
			st.set_color(Color("2766c6"))
			st.add_vertex(c)
			st.set_color(hue)
			st.add_vertex(inner_b if back else inner_a)
			st.add_vertex(inner_a if back else inner_b)
			st.set_color(ink)
			st.add_vertex(b if back else a)
			st.add_vertex(a if back else b)
			st.add_vertex(inner_a)
			st.set_color(mark)
			st.add_vertex(inner_a if back else inner_b)
			st.add_vertex(inner_b if back else inner_a)
			st.add_vertex(b)
