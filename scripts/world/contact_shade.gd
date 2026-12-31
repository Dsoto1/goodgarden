extends RefCounted
## Soft shade at ground level under benches, trees, stalls and walls. Use
## the existing footprints on the flat valley floor, baked once as a single
## mesh. A story prop that comes and goes must never leave a shadow behind,
## unless something else always takes its place (STANDS_FOR).

const STANDS_FOR := &"always_something_here"


static func build(world: World) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for id: String in ["valley", "village", "garden", "home", "chapel"]:
		var region: Region = world.regions[id]
		for obj: StaticBody3D in region.find_children("*", "StaticBody3D", true, false):
			if obj.collision_layer != MeshKit.LAYER_OBSTACLE or not _permanent(obj, region):
				continue
			for child in obj.get_children():
				var collider := child as CollisionShape3D
				if collider == null or not collider.shape is BoxShape3D:
					continue
				var pos := collider.global_position
				var size := (collider.shape as BoxShape3D).size * collider.global_basis.get_scale().abs()
				var p := Vector2(pos.x, pos.z)
				if not Terrain.FLOOR.has_point(p) or absf(pos.y - size.y * 0.5) > 0.18:
					continue
				var bank := Terrain.river_bank_distance(pos.x, pos.z)
				if size.y < 0.32 or maxf(size.x, size.z) > 12.0 or bank < 0.35:
					continue
				pos.y = 0.065 # just above the village paving, below indoor floors
				var half_size := Vector2(size.x, size.z) * 0.5
				var radius := _canopy(obj.get_parent(), half_size, bank)
				_patch(st, pos, collider.global_rotation.y, half_size, radius)
				count += 1
	if count > 0:
		var shade := MeshInstance3D.new()
		shade.name = "ContactShade"
		shade.mesh = st.commit()
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/contact_shade.gdshader")
		mat.set_shader_parameter(&"pigment", load("res://assets/pigment.png"))
		shade.material_override = mat
		world.add_child(shade)


static func _permanent(obj: Node, region: Region) -> bool:
	while obj != region:
		if obj.has_meta(STANDS_FOR):
			return true
		if obj.has_meta(StaticBatch.LIVE_META) or obj.get_script() != null:
			return false
		obj = obj.get_parent()
	return true


## Props.place sizes a tree's obstacle from its crown. Reuse that same
## footprint, including any scale, and leave a dry border by the river.
static func _canopy(root: Node, half_size: Vector2, bank: float) -> float:
	var id: String = root.get_meta(&"prop", "")
	if id not in Region.TREES:
		return 0.
	var ratio := float(Props.catalog().props[id].get("footprint", 1.))
	if ratio <= 0.:
		return 0.
	var outer := maxf(half_size.x, half_size.y)
	var radius := minf(outer / ratio, minf(2.65, bank - .22))
	return radius if radius > outer + .64 else 0.


static func _patch(st: SurfaceTool, at: Vector3, yaw: float, half_size: Vector2, radius: float) -> void:
	var span := half_size + Vector2.ONE * 0.64
	# Negative UV2 tags this same quad as a tree. Its corners encode
	# the canopy radius while abs(UV2) still describes the trunk.
	if radius > 0.:
		span = Vector2.ONE * radius
		half_size = -half_size
	for corner: Vector2 in [Vector2.ONE, Vector2(-1,1), -Vector2.ONE, -Vector2.ONE, Vector2(1,-1), Vector2.ONE]:
		var v := corner * span
		st.set_uv(v)
		st.set_uv2(half_size)
		st.add_vertex(at + Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw))
