extends Node3D
## A small lantern beside each neighbour's door. It burns when they are in for
## the night, so the lanes light up one doorstep after another
## (VillageEvening). No lights of their own: two crowds, one drawing each, and
## the soft pool the street lamps have.

const Hearth := preload("res://scripts/world/hearth.gd")
const OTHER_SIDE := ["1"] # flowers stand there

var _lit := {} # the neighbour -> true
var _at := {} # the neighbour -> where their lantern stands
var _panes := MultiMeshInstance3D.new()
var _pools := MultiMeshInstance3D.new()


## `doors`: {who: {"out", "in"}} as VillageEvening knows them.
func build(doors: Dictionary) -> void:
	name = "DoorstepLights"
	var art := preload("res://scripts/world/soul/story_art.gd").new()
	for who: String in doors:
		var door: Dictionary = doors[who]
		var out: Vector3 = ((door.out as Vector3) - (door["in"] as Vector3)).normalized()
		var aside := out.cross(Vector3.UP) * (-1.0 if who in OTHER_SIDE else 1.0)
		_at[who] = (door["in"] as Vector3) + out * 0.42 + aside * 0.66
		_frame(art, _at[who], atan2(out.x, out.z))
	var frames := art.finish(self, "Frames")
	var pane := CylinderMesh.new()
	pane.top_radius = 0.058
	pane.bottom_radius = 0.05
	pane.height = 0.13
	pane.radial_segments = 6
	pane.rings = 0
	_crowd(_panes, pane, Palette.mat("lantern"))
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 1.9
	_crowd(_pools, quad, Hearth.pool())


func _crowd(host: MultiMeshInstance3D, mesh: Mesh, look: Material) -> void:
	host.multimesh = MultiMesh.new()
	host.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	host.multimesh.mesh = mesh
	host.multimesh.instance_count = _at.size()
	host.multimesh.visible_instance_count = 0
	host.material_override = look
	host.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.visible = false
	host.add_to_group(DrawAhead.GROUP)
	add_child(host)


static func _frame(art: RefCounted, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	const IRON := Color("474d57")
	art.stick(at, at + Vector3.UP * 0.035, 0.085, IRON, 0.85, 0.0, 6)
	art.stick(at + Vector3.UP * 0.165, at + Vector3.UP * 0.225, 0.085, IRON, 0.35, 0.5, 6)
	art.ball(at + Vector3.UP * 0.235, 0.02, IRON, Vector3.ONE, 0.0, Basis.IDENTITY, 6)
	for k in 3:
		var out := turn * Vector3.BACK.rotated(Vector3.UP, TAU * k / 3.0) * 0.062
		art.stick(at + out + Vector3.UP * 0.03, at + out + Vector3.UP * 0.17, 0.007, IRON, 1.0, 0.0, 4)
	for s: float in [-1.0, 1.0]:
		art.stick(at + turn * Vector3(s * 0.05, 0.2, 0), at + turn * Vector3(s * 0.022, 0.29, 0), 0.006, IRON, 1.0, 0.0, 4)
	art.stick(at + turn * Vector3(-0.026, 0.29, 0), at + turn * Vector3(0.026, 0.29, 0), 0.008, IRON, 1.0, 0.0, 4)


func is_lit(who: String) -> bool:
	return _lit.has(who)


func burn(who: String, on := true) -> void:
	if not _at.has(who) or _lit.has(who) == on:
		return
	if on:
		_lit[who] = true
	else:
		_lit.erase(who)
	_show()


func all_out() -> void:
	if not _lit.is_empty():
		_lit.clear()
		_show()


func _show() -> void:
	var i := 0
	for who: String in _lit:
		var at: Vector3 = _at[who]
		_panes.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.1))
		_pools.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05))
		i += 1
	for host in [_panes, _pools]:
		host.multimesh.visible_instance_count = i
		host.visible = i > 0
