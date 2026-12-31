extends RefCounted
## In village coordinates. Stay outside the market stalls and leave room
## beside the supper table, the bread baskets and the workshop lumber.
const WEST := [Vector2(-3.2, 4.65), Vector2(-6.6, 4.6), Vector2(-7.8, 3.0),
	Vector2(-8.2, 0.1), Vector2(-7.6, -4.5), Vector2(-6.8, -7.75),
	Vector2(-3.4, -7.9), Vector2(-0.55, -8.65)]
const OVERLOOK := [Vector2(-0.42, -12.1), Vector2(-0.25, -14.8),
	Vector2(1.45, -14.8), Vector2(1.47, -10.1)]
const EAST := [Vector2(3.8, -7.75), Vector2(6.95, -7.9), Vector2(7.55, -5.9),
	Vector2(7.55, -2.2), Vector2(8.15, -0.1), Vector2(6.25, 0.05),
	Vector2(3.1, 0.05), Vector2(2.7, 1.9), Vector2(2.55, 3.85), Vector2(0, 4.9)]


## The first trip waits for Monday’s invitation. Later roads can open on Friday.
## Keep the content calendar as the only source of opening dates.
static func prize(day: int) -> Dictionary:
	for entry: Dictionary in Content.get_world("regions").regions:
		if entry.get("world_map", false) and entry.get("reachable", true) and entry.get("parade_early", true):
			var conditions: Array = entry.get("open_when", [])
			if conditions.size() == 1 and conditions[0].get("day_at_least", 0) == day + 3:
				return entry
	return {}


## Each walk starts partway down the approach so the tail can file into
## view. The village's west and east lanes bookend every trip.
const WALKS := {
	"wilderness": [Vector2(8, 7), Vector2(3, 3), Vector2(-4, -4)],
	"farmlands": [Vector2(0.4, -12), Vector2(-0.5, -2), Vector2(0, 3)],
	"lake": [Vector2(-10, 2.5), Vector2(-8, 2), Vector2(-2, 0.5)],
	"city": [Vector2(0.4, 12), Vector2(-0.3, 4), Vector2(-0.2, -3)],
	"monastery": [Vector2(0, 11), Vector2(0, 5.1), Vector2(2.3, 4.3), Vector2(2.9, 2), Vector2(2.3, -0.3), Vector2(0, -1.1), Vector2(0, -4)],
	"coast": [Vector2(-8, 3.5), Vector2(0, 1.5)],
	"mountains": [Vector2(-8, 7.3), Vector2(-2, 2), Vector2(4, -3.3)],
}


static func open_roads() -> Array[String]:
	var roads: Array[String] = []
	for entry: Dictionary in Content.get_world("regions").regions:
		if entry.id in WALKS and entry.get("reachable", true) and (World.is_open(entry) or Discovery.is_discovered(entry.id)):
			roads.append(entry.id)
	return roads


static func path(host: Node3D, points: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for point: Vector2 in points:
		result.append(host.to_global(Vector3(point.x, 0, point.y)))
	return result


static func walk(region: FarRegion) -> PackedVector3Array:
	var result := path(region, WALKS[region.region_id])
	# Follow the actual waterline generated for each shore.
	if region.region_id in ["lake", "coast"]:
		result.append(region.to_global(Vector3(region.area.end.x - 1.8, 0, 0.6)))
	return result


static func pennant(parent: Node3D, index: int) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = Vector3(0.33, 0.6, 0)
	MeshKit.cylinder(root, 0.018, 0.018, 1.1, Vector3.UP * 0.5, "wood", 6)
	MeshKit.cylinder(root, 0.045, 0.045, 0.07, Vector3.UP * 1.08, "gold", 6)
	var shade: String = ["cloth_red", "cloth_blue", "cloth_purple"][index]
	for i in 5:
		MeshKit.box(root, Vector3(0.09, 0.32 - 0.059 * i, 0.025), Vector3(0.045 + i*0.09, 0.86, 0), shade if i != 1 else "cloth_gold")
	return root


## The chalk pictures go round the fountain, starting from the sun on its
## south side (the camera's side) and leading east, north behind the
## fountain and back down the west. They stand evenly along the loop, so
## each new picture spreads the others out instead of crowding them. The
## festival loop is wider and reaches between the market stalls.
const SUN := Vector3(0, 0, 4.9)
## [half width, centre z, south reach, north reach]. The north side stops
## short of the long supper table (its near edge is at z -3.45).
const LOOP := [3.4, 1.1, 3.8, 3.6]
const FESTIVAL_LOOP := [4.4, 0.6, 4.3, 3.15]


static func loop_point(angle: float, festival: bool) -> Vector3:
	var shape: Array = FESTIVAL_LOOP if festival else LOOP
	var reach: float = shape[2] if cos(angle) > 0.0 else shape[3]
	return Vector3(float(shape[0]) * sin(angle), 0, float(shape[1]) + reach * cos(angle))


## `count` points spaced evenly by distance along the loop, the sun first.
static func pictures(count: int, festival: bool) -> Array[Vector3]:
	const SAMPLES := 360
	var lengths: Array[float] = [0.0]
	var prev := loop_point(0.0, festival)
	for k in range(1, SAMPLES + 1):
		var p := loop_point(TAU * k / SAMPLES, festival)
		lengths.append(lengths[-1] + prev.distance_to(p))
		prev = p
	var out: Array[Vector3] = []
	var k := 0
	for i in count:
		var want := lengths[-1] * i / count
		while lengths[k + 1] < want:
			k += 1
		var f := (want - lengths[k]) / maxf(lengths[k + 1] - lengths[k], 0.0001)
		out.append(loop_point(TAU * (k + f) / SAMPLES, festival))
	return out


## Whether a point in the square is still part of the parade: on or near
## the loop, or inside it around the fountain.
static func in_parade_area(p: Vector3, festival: bool, extra := 0.0) -> bool:
	var shape: Array = FESTIVAL_LOOP if festival else LOOP
	var dz := p.z - float(shape[1])
	var reach: float = float(shape[2]) + 2.1 if dz > 0.0 else float(shape[3]) + 0.9
	return pow(p.x / (float(shape[0]) + 1.6 + extra), 2) + pow(dz / (reach + extra), 2) <= 1.0
