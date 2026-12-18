extends Node3D
## A child-sized pull beside the chapel door. One tug sounds one note of
## the Sunday bells. The rope belongs to the cutaway and disappears indoors.

const SETTLE := 1.65
const HINGE_Y := -0.34

var _bell := Node3D.new()
var _rope := Node3D.new()
var _rim: MeshInstance3D
var _elapsed := SETTLE


func _ready() -> void:
	name = "PorchBell"
	position = Vector3(1.08, 2.31, 5.83)
	MeshKit.box(self, Vector3(0.14, 0.12, 0.66), Vector3(0, 0.035, -0.25), "wood_dark")
	MeshKit.sphere(self, 0.054, Vector3(0, 0.03, 0.078), "gold")
	add_child(_bell)
	MeshKit.cylinder(_bell, 0.054, 0.06, 0.12, Vector3(0, -0.06, 0), "wood_dark")
	MeshKit.sphere(_bell, 0.15, Vector3(0, -0.2, 0), "gold")
	MeshKit.cylinder(_bell, 0.14, 0.19, 0.18, Vector3(0, -0.26, 0), "gold", 12)
	MeshKit.cylinder(_bell, 0.18, 0.235, 0.07, Vector3(0, -0.37, 0), "cloth_gold", 12)
	StaticBatch.merge(_bell, INF)
	_rim = MeshKit.cylinder(_bell, 0.235, 0.245, 0.055, Vector3(0, -0.422, 0), "gold", 12)
	# The striped wool grip and a brass finger ring hang from the clapper.
	_bell.add_child(_rope)
	_rope.position.y = HINGE_Y
	MeshKit.sphere(_rope, 0.08, Vector3(0, -0.12, 0), "wood_dark")
	MeshKit.cylinder(_rope, 0.039, 0.039, 0.96, Vector3(0, -0.35, 0), "cloth_brown")
	MeshKit.capsule(_rope, 0.082, 0.38, Vector3(0, -0.78, 0), "awning_red")
	for y: float in [-0.70, -0.86]:
		MeshKit.cylinder(_rope, 0.085, 0.085, 0.04, Vector3(0, y, 0), "cloth_cream")
	var ring := MeshInstance3D.new()
	var loop := TorusMesh.new()
	loop.inner_radius = 0.09
	loop.outer_radius = 0.15
	loop.rings = 16
	loop.ring_segments = 6
	ring.mesh = loop
	ring.position.y = -1.07
	ring.rotation.x = PI / 2.0
	ring.material_override = Palette.mat("gold")
	_rope.add_child(ring)
	StaticBatch.merge(_rope, INF)

	var pull := Interactable.create(self, Vector3(0, -1.39, 0), "Pull the bell rope", _pull, 0.45, 1.68)
	pull.icon = "music"
	pull.reach = 1.36
	# Tapping the bell itself also reaches the rope.
	var upper := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.43
	upper.shape = shape
	upper.position.y = 1.0
	pull.add_child(upper)
	set_process(false)


func _pull() -> void:
	if _elapsed < 1.1:
		return
	_elapsed = 0.0
	_rim.material_override = Palette.mat("lantern")
	AudioService.play("bell_pull")
	set_process(true)
	if Settings.get_value("reduced_motion"):
		return
	# The Sunday gathering only looks up. No one leaves their anchor, and
	# people who have gone on to lunch are already out of earshot.
	for speaker: Node3D in get_tree().get_nodes_in_group(SpeechBubbles.GROUP):
		var model := (speaker.model if speaker is NPC else speaker) as CharacterModel
		if model and model.is_visible_in_tree() and model.global_position.distance_to(global_position) < 6.0:
			model.glance_at(global_position, 1.2)


func _process(delta: float) -> void:
	_elapsed += delta
	var still: bool = Settings.get_value("reduced_motion")
	if still or _elapsed >= SETTLE:
		_bell.rotation.z = 0.0
		_rope.rotation.z = 0.0
		_rope.position.y = HINGE_Y
	else:
		# The clapper lags behind the brass as it rocks back to rest.
		var swing := sin(_elapsed * 11.0) * exp(-_elapsed * 2.7)
		_bell.rotation.z = 0.56 * swing
		_rope.rotation.z = -1.18 * swing
		_rope.position.y = HINGE_Y - 0.16 * sin(PI * minf(_elapsed / 0.44, 1.0))
	if _elapsed >= SETTLE:
		_rim.material_override = Palette.mat("gold")
		set_process(false)
