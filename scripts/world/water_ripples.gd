extends RefCounted
## Reuse one transparent, two-triangle patch under each waterbird.

static var _patch: PlaneMesh


static func place(parent: Node3D, at: Vector3) -> void:
	if not _patch:
		_patch = PlaneMesh.new()
		_patch.size = Vector2(1.92, 1.92)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/wake.gdshader")
		_patch.material = m
	var rings := MeshInstance3D.new()
	rings.name = "Wake"
	rings.position = at
	rings.mesh = _patch
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rings.visibility_range_end = 40.0
	rings.add_to_group(DrawAhead.GROUP)
	parent.add_child(rings)
