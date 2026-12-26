extends RefCounted
## Lanterns along the way between the cottage, the bridge, the square and the
## Chapel. The posts belong to the valley's merged scenery and the light to
## the street's one sheet of lamplight (WindowLight), so they add nothing to
## draw. In the evening they come on one after another, from the cottage on.

const HEAD := 1.72
const ARM := 0.27
## [foot of the post, which way the lantern hangs]
const POSTS := [
	[Vector3(3.25, 0, 6.75), PI],
	[Vector3(6.95, 0, -1.5), PI / 2.0],
	[Vector3(4.45, 0, -8.75), -PI / 2.0],
	[Vector3(-4.4, 0, -18.4), PI],
	[Vector3(-14.7, 0, -18.25), PI],
]
## On the four pillars of the bridge.
const PILLARS := [Vector3(3.98, 0, -10.25), Vector3(7.02, 0, -10.25), Vector3(3.98, 0, -17.75), Vector3(7.02, 0, -17.75)]


static func build(valley: Node3D) -> void:
	for post: Array in POSTS:
		var foot := _foot(post[0])
		var out := Vector3.FORWARD.rotated(Vector3.UP, post[1])
		MeshKit.cylinder(valley, 0.035, 0.05, HEAD + 0.36, foot + Vector3.UP * (HEAD + 0.36) / 2.0, "wood_dark", 6)
		MeshKit.cylinder(valley, 0.075, 0.1, 0.12, foot + Vector3.UP * 0.05, "stone_dark", 6)
		MeshKit.box(valley, Vector3(0.045, 0.045, ARM + 0.1), foot + Vector3.UP * (HEAD + 0.3) + out * (ARM / 2.0 + 0.02), "wood_dark", false, post[1])
		_lantern(valley, foot + Vector3.UP * HEAD + out * ARM)
	for at: Vector3 in PILLARS:
		_lantern(valley, _on_bridge(at))


static func _foot(at: Vector3) -> Vector3:
	return Vector3(at.x, Terrain.height(at.x, at.z), at.z)


static func _on_bridge(at: Vector3) -> Vector3:
	return Vector3(at.x, StoneBridge.deck_y(at.z + 14.0) + StoneBridge.PARAPET + 0.63, at.z)


static func _lantern(parent: Node3D, center: Vector3) -> void:
	MeshKit.cylinder(parent, 0.095, 0.07, 0.21, center, "cloth_gold", 6)
	MeshKit.cylinder(parent, 0.03, 0.135, 0.1, center + Vector3.UP * 0.15, "dark", 6)
	MeshKit.cylinder(parent, 0.095, 0.06, 0.06, center - Vector3.UP * 0.13, "dark", 6)


## Where light has to be: [the flame, the ground below it or INF].
static func lights() -> Array:
	var found := []
	for post: Array in POSTS:
		var foot := _foot(post[0])
		var under := foot + Vector3.FORWARD.rotated(Vector3.UP, post[1]) * ARM
		found.append([under + Vector3.UP * HEAD, under])
	for at: Vector3 in PILLARS:
		found.append([_on_bridge(at), Vector3.INF])
	return found
