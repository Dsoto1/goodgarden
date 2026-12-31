class_name FishingRod
extends Node3D
## The line hangs from the child's hand to the float. A cast moves the float
## independently across the water. The loose end keeps up with the rod.

const LENGTH := 2.1

var water_y := 0.0
var biting := false
var _line: MeshInstance3D
var _float: Node3D
var _spot := Vector3.INF
var _from := Vector3.ZERO
var _flight := 1.0
var _arc := 0.0
var _still := false


static func create(water_level: float) -> FishingRod:
	var rod := FishingRod.new()
	rod.water_y = water_level
	CraftedProps.fishing_rod_mesh(rod, LENGTH)
	rod._line = MeshKit.box(rod, Vector3.ONE, Vector3.ZERO, "white")
	rod._line.top_level = true
	rod._float = CraftedProps.fishing_float(rod, Vector3.ZERO)
	rod._float.top_level = true
	rod._still = Settings.get_value("reduced_motion")
	return rod


func cast(at: Vector3, arc := true) -> void:
	_from = _float.global_position
	_spot = at
	_spot.y = water_y + 0.02
	_flight = 1.0 if _still else 0.0
	_arc = 0.78 if arc else 0.0


func _process(delta: float) -> void:
	var tip := global_transform * Vector3(0, 0, -LENGTH)
	var bob := Vector3(tip.x, water_y + 0.02, tip.z)
	if _spot.is_finite():
		_flight = minf(1.0, _flight + delta * (2.0 if _arc > 0.0 else 3.5))
		bob = _from.lerp(_spot, _flight)
		bob.y += _arc * 4.0 * _flight * (1.0 - _flight)
	if not _still:
		var t := Time.get_ticks_msec()
		bob.y += (-0.03 + sin(t * 0.018) * 0.032) if biting else sin(t * 0.0021) * 0.008
	_float.global_position = bob
	var drop := tip - bob
	var tilt := Basis(Quaternion(Vector3.UP, drop.normalized())) if drop.length_squared() > 0.0001 else Basis.IDENTITY
	_line.global_transform = Transform3D(tilt * Basis.from_scale(Vector3(0.009, maxf(drop.length(), 0.01), 0.009)), (tip + bob) / 2.0)


## Where the float rests on the water (world).
func float_position() -> Vector3:
	return _float.global_position
