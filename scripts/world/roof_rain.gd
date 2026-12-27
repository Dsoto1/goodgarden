extends MultiMeshInstance3D
## One draw for all the eaves, with no emitters or physics queries. Each
## anchor is on the underside of a projecting timber, in the building's
## own coordinates. The grade below these buildings is level.

const HOME := [
	Vector3(-1.59, 2.42, 4.01), Vector3(-2.59, 2.53, 3.6),
	Vector3(-4.48, 2.53, 3.6), Vector3(2.56, 2.53, 3.6), Vector3(4.46, 2.53, 3.6),
]
## Keep the drops away from the bread baskets, workbench and flowerpots.
const VILLAGE := {
	"Bakery": [Vector3(0.52, 2.07, 3.03), Vector3(3.42, 3.25, 2.13)],
	"Workshop": [Vector3(-2.83, 4.18, 2.74), Vector3(2.83, 4.18, 1.24)],
	"Yellow": [Vector3(-2.04, 2.51, 1.19), Vector3(2.04, 2.51, 2.17)],
	"Blue": [Vector3(-2.04, 2.46, 2.17), Vector3(2.04, 2.46, 1.19)],
	"Red": [Vector3(-2.04, 4.41, 2.46)],
	"Corner": [Vector3(-1.37, 3.08, 2.18), Vector3(2.03, 3.08, 2.18)],
}


## And where the last drops hang the morning after rain, seconds apart: the
## eaves, the front of the market awnings and the washing lines.
const AWNING := [Vector3(-0.72, 2.0, 0.74), Vector3(0.15, 1.97, 0.76), Vector3(0.81, 2.0, 0.74)]

var _slow := false
var _quick := PackedColorArray()


func build(world: Node) -> void:
	name = "RoofRain"
	visible = false
	var ends: Array[Vector3] = []
	for region in world.get_children():
		if not region is Region:
			continue
		if region.region_id == "home":
			for point: Vector3 in HOME:
				ends.append(region.transform * point)
		if region.region_id == "village":
			for house: String in VILLAGE:
				var building := region.get_node_or_null(house) as Node3D
				if building:
					for point: Vector3 in VILLAGE[house]:
						ends.append(region.transform * building.transform * point)
			for stall: Node3D in region.stalls:
				for point: Vector3 in AWNING:
					ends.append(region.transform * stall.transform * point)
	if ends.is_empty():
		return
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 5.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roof_rain.gdshader")
	material_override = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	# Ripples, a falling bead, two splashes, then optional fine spray and
	# a smaller following drop. The tiers use a prefix of this same batch.
	multimesh.instance_count = ends.size() * 7
	add_to_group(DrawAhead.GROUP)
	for i in multimesh.instance_count:
		var end := ends[i % ends.size()]
		var part := i / ends.size()
		var hit := Vector3(end.x, 0.045, end.z)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, hit))
		var phase := fposmod(end.x * 0.711 + end.z * 0.319, 1.0)
		var speed := fposmod(end.z * 0.83 - end.x * 0.31, 1.0)
		_quick.append(Color((end.y - hit.y) / 5.0, phase, speed, part / 7.0))
		multimesh.set_instance_custom_data(i, _quick[i])


## `after`: it has stopped raining, and only drips.
func refresh(active: bool, after := false) -> void:
	visible = (active or after) and multimesh != null
	if visible and after != _slow:
		_slow = after
		for i in _quick.size():
			var how := _quick[i]
			how.b += 4.0 + 5.0 * how.g if after else 0.0
			multimesh.set_instance_custom_data(i, how)
	if visible:
		var parts := int({"low": 4, "medium": 6, "high": 7}[Quality.tier()])
		multimesh.visible_instance_count = (multimesh.instance_count / 7) * parts
