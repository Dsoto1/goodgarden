class_name FloorPiano
extends Node3D
## A giant piano laid on the meadow: stepping on a key plays its note, and
## the key sinks and glows while the child stands on it. Walk up and down it
## to play a tune with your feet.

const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5}
const PLACE := Vector3(-18.0, 0.0, 2.0)
const KEY_W := 0.9
const KEY_L := 2.6

var _keys := {} # note -> key mesh
var _player: Player
var _sounding := -1


func build() -> void:
	_frame()
	var left := -KEY_W * WHITE.size() / 2.0
	for i in WHITE.size():
		var note: int = WHITE[i]
		_key(note, Vector3(left + (i + 0.5) * KEY_W, 0.1, 0), Vector3(KEY_W - 0.06, 0.06, KEY_L), ToyPiano.KEY_COLORS[note])
		var letter := Label3D.new()
		letter.text = "CDEFGABC"[i]
		letter.font = UiStyle.font()
		letter.font_size = 80
		letter.pixel_size = 0.007
		letter.scale.y = 1.44
		letter.modulate = Color("37222a")
		letter.outline_size = 0
		letter.rotation.x = -PI / 2
		letter.position = Vector3(0, 0.038, 0.79)
		_keys[note].add_child(letter)
	for note: int in BLACK:
		_key(note, Vector3(left + (BLACK[note] + 1) * KEY_W, 0.14, -KEY_L * 0.2), Vector3(KEY_W * 0.55, 0.06, KEY_L * 0.6), Color("344360"))
	_listen()


# A walnut surround, gilded rails and two little star lanterns. The
# non-moving pieces share one mesh, and all the lights share one draw.
func _frame() -> void:
	var t := Trimmings.new()
	var lights := FairyLights.new()
	add_child(lights)
	var sign := Vector3(0, 0.8, -KEY_L / 2.0 - 0.6)
	var half := KEY_W * WHITE.size() * .5
	t.box(Vector3(0,.04,0), Vector3(half*2+.5,.08,KEY_L+.5), t.WOOD_DARK)
	t.box(sign, Vector3(4.08,.72,.13), t.WOOD_DARK)
	t.box(sign + Vector3.BACK*.07, Vector3(4.0,.63,.03), t.GOLD)
	t.box(sign + Vector3.BACK*.09, Vector3(3.90,.55,.03), t.CREAM)
	for side in [-1, 1]:
		var post := sign + Vector3(side * 1.78, 0, -.08)
		t.box(post + Vector3.DOWN*.19, Vector3(.14,1.24,.15), t.WOOD)
		t.ball(post + Vector3.UP*.42, .108, t.GOLD, Vector3(1,.54,1))
		t.star(post + Vector3.UP*.62, .216)
		lights.glow(post + Vector3(0,.62,.06), t.GOLD, 1.6)
		t.box(Vector3(0,.086,side*1.44), Vector3(half*2+.36,.018,.041), t.GOLD)
		t.box(Vector3(side*(half+.116),.09,0), Vector3(.062,.024,KEY_L+.28), t.GOLD)
		for i in 5:
			lights.bulb(Vector3(side*(half+.116),.123,(i-2)*.60), FairyLights.WARM[0], .77)
	t.finish(self, "PianoFrame")
	lights.light()
	var l := Label3D.new()
	l.text = tr("Walk on the keys!")
	l.font_size = 64
	l.font = UiStyle.font()
	l.outline_size = 0
	l.pixel_size = minf(0.006, 3.4 / l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x)
	l.modulate = Color("3b3430")
	l.position = sign + Vector3.BACK * 0.13
	add_child(l)


func _key(note: int, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/piano_key.gdshader")
	m.set_shader_parameter("enamel", color)
	m.set_shader_parameter("sharp", BLACK.has(note))
	m.set_shader_parameter("half_size", Vector2(size.x, size.z) * .5)
	mesh.material_override = m
	mesh.position = at
	add_child(mesh)
	_keys[note] = mesh


# The child's collision capsule can overlap two or three keys at once.
# Listen to the centre of their step, only while they are on the piano.
func _listen() -> void:
	set_physics_process(false)
	var area := Area3D.new()
	area.collision_layer = MeshKit.LAYER_TRIGGER
	area.collision_mask = MeshKit.LAYER_PLAYER
	area.monitorable = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(KEY_W * WHITE.size(), 1.0, KEY_L)
	cs.shape = shape
	cs.position.y = 0.5
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_player = body
			set_physics_process(true))
	area.body_exited.connect(func(body: Node3D) -> void:
		if body == _player:
			set_physics_process(false)
			_player = null
			_sound(-1))


func _physics_process(_delta: float) -> void:
	_sound(_note_at(to_local(_player.global_position)))


func _note_at(local: Vector3) -> int:
	var across := local.x / KEY_W + WHITE.size() * .5
	if across < 0 or across >= WHITE.size() or absf(local.z) > KEY_L * .5:
		return -1
	if local.z < KEY_L * .1:
		for note: int in BLACK:
			if absf(across - (BLACK[note] + 1)) < .275:
				return note
	return WHITE[floori(across)]


func _sound(note: int) -> void:
	if note == _sounding:
		return
	if _sounding != -1:
		var old: MeshInstance3D = _keys[_sounding]
		old.position.y += .03
		old.material_override.set_shader_parameter("pressed", false)
	_sounding = note
	if note != -1:
		var key: MeshInstance3D = _keys[note]
		key.position.y -= .03
		key.material_override.set_shader_parameter("pressed", true)
		ToyPiano.play_note(get_tree(), note)
