class_name FloorPiano
extends Node3D
## A giant piano laid on the meadow: stepping on a key plays its note, and
## the key sinks and glows while the child stands on it. Walk up and down it
## to play a tune with your feet.

const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5}
const KEY_W := 0.9
const KEY_L := 2.6

var _keys := {} # note -> key mesh


func build() -> void:
	MeshKit.box(self, Vector3(KEY_W * WHITE.size() + 0.5, 0.08, KEY_L + 0.5), Vector3(0, 0.04, 0), "wood_dark")
	var left := -KEY_W * WHITE.size() / 2.0
	for i in WHITE.size():
		var note: int = WHITE[i]
		_key(note, Vector3(left + (i + 0.5) * KEY_W, 0.1, 0), Vector3(KEY_W - 0.06, 0.06, KEY_L), ToyPiano.KEY_COLORS[note].lightened(0.25))
		var letter := Label3D.new()
		letter.text = "CDEFGABC"[i]
		letter.font = UiStyle.font()
		letter.font_size = 80
		letter.pixel_size = 0.007
		letter.modulate = Color("452f28")
		letter.outline_size = 0
		letter.rotation.x = -PI / 2
		letter.position = Vector3(0, 0.038, 0.79)
		_keys[note].add_child(letter)
	for note: int in BLACK:
		_key(note, Vector3(left + (BLACK[note] + 1) * KEY_W, 0.14, -KEY_L * 0.2), Vector3(KEY_W * 0.55, 0.06, KEY_L * 0.6), Color("3b3430"))
	# Match the wooden frame of the little keyboard.
	var sign := Vector3(0, 0.8, -KEY_L / 2.0 - 0.6)
	for side in [-1, 1]:
		MeshKit.box(self, Vector3(0.13, 1.12, 0.12), sign + Vector3(side * 1.58, -0.23, -0.1), "wood")
		MeshKit.box(self, Vector3(0.14, 0.12, 0.14), sign + Vector3(side * 1.58, 0.36, -0.1), "gold")
	MeshKit.box(self, Vector3(3.75, 0.68, 0.13), sign, "wood_dark")
	MeshKit.box(self, Vector3(3.61, 0.55, 0.055), sign + Vector3.BACK * 0.075, "cloth_cream")
	var l := Label3D.new()
	l.text = tr("Walk on the keys!")
	l.font_size = 64
	l.font = UiStyle.font()
	l.outline_size = 0
	l.pixel_size = minf(0.006, 3.4 / l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x)
	l.modulate = Color("3b3430")
	l.position = sign + Vector3.BACK * 0.115
	add_child(l)


func _key(note: int, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mesh.material_override = m
	mesh.position = at
	add_child(mesh)
	_keys[note] = mesh
	var area := Area3D.new()
	area.collision_layer = MeshKit.LAYER_TRIGGER
	area.collision_mask = MeshKit.LAYER_PLAYER
	area.monitorable = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	# Black keys stand a little proud, so a foot on one doesn't also sound
	# the white key beneath: only the black key's own box listens there.
	shape.size = Vector3(size.x, 1.0, size.z)
	cs.shape = shape
	cs.position = at + Vector3(0, 0.5, 0)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			if BLACK.has(note) or not _on_black(body):
				ToyPiano.play_note(get_tree(), note)
				mesh.position.y = at.y - 0.03
				m.emission_enabled = true
				m.emission = color.lightened(0.3)
				m.emission_energy_multiplier = 0.4)
	area.body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			mesh.position.y = at.y
			m.emission_enabled = false)


## Whether the child is standing on a black key (which then sounds alone).
func _on_black(body: Node3D) -> bool:
	var local := to_local(body.global_position)
	var left := -KEY_W * WHITE.size() / 2.0
	for note: int in BLACK:
		var x: float = left + (BLACK[note] + 1) * KEY_W
		if absf(local.x - x) < KEY_W * 0.275 and local.z < KEY_L * 0.1:
			return true
	return false
