extends "res://scripts/world/finds/find.gd"
## A lantern of snowballs. The first round lies there already, with a candle
## in the middle. Each touch lays another round, and at the top the light
## comes through all the gaps. It stays lit for the rest of the evening.

const WHERE := Vector3(10.1, 0, -6.2)
const ROUNDS := [10, 9, 7, 5, 3]
const SIZE := 0.105

var _rounds: Array[Node3D] = []
var _candle: Node3D
var _glow := MeshInstance3D.new()
var _laid := 1
var _dropping := -1.0
var _shining := 0.0
var _ink := ShaderMaterial.new()


func _build() -> void:
	position = WHERE
	position.y = Terrain.height(WHERE.x, WHERE.z)
	var up := SIZE * 0.85
	for r in ROUNDS.size():
		var ring := joint(self)
		var wide := 0.36 - r * 0.068
		for k: int in ROUNDS[r]:
			var a := TAU * (k + 0.5 * (r % 2)) / float(ROUNDS[r])
			ball(ring, Vector3(cos(a) * wide, up + r * SIZE * 1.62, sin(a) * wide), Vector3.ONE * SIZE * (1.0 - r * 0.02), "white", 10)
		sew(ring)
		_rounds.append(ring)
	# Snowballs waiting beside it.
	var more := joint(self, Vector3(0.62, 0, 0.18))
	for k in 6:
		ball(more, Vector3((k % 3) * 0.17 - 0.1, up + (k / 3) * 0.15, (k % 3) % 2 * 0.09 + (k / 3) * 0.05), Vector3.ONE * SIZE, "white", 10)
	sew(more)
	_candle = joint(self)
	MeshKit.cylinder(_candle, 0.05, 0.055, 0.2, Vector3(0, 0.1, 0), "cloth_cream", 10)
	ball(_candle, Vector3(0, 0.27, 0), Vector3(0.036, 0.068, 0.036), "lantern", 8)
	StaticBatch.bake_accessories(_candle)
	_ink.shader = preload("res://shaders/bed_glow.gdshader")
	_ink.set_shader_parameter("own_light", 1.0)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.6, 2.6)
	_glow.mesh = sheet
	_glow.material_override = _ink
	_glow.position.y = 0.05
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.add_to_group(DrawAhead.GROUP)
	add_child(_glow)
	offer(self, "Build the snow lantern", "lantern", Vector2(1.3, 1.0), Vector3(0.1, 0.4, 0))


func come_out(at_once := false) -> void:
	_laid = 1
	_shining = 0.0
	super(at_once)


func _settle() -> void:
	_dropping = -1.0
	_shining = 1.0 if _lit() else 0.0
	_pose()


func _lit() -> bool:
	return _laid >= ROUNDS.size()


func touched() -> void:
	if _lit():
		ToyPiano.play_note(get_tree(), [72, 76, 79, 84][randi() % 4], "bells")
		_shining = 1.6 # it flares up for a moment
	else:
		_laid += 1
		_dropping = 0.0
		AudioService.play("foot_grass" if not _lit() else "place")
		if _lit():
			ToyPiano.play_note(get_tree(), 79, "bells")
			use.prompt = "Look at the snow lantern"
	if _still:
		_settle()


## The snowballs settle, or the flame leaps up.
func stir() -> void:
	if _still:
		return
	if _lit():
		_shining = 1.6
	else:
		_dropping = 0.12


func _process(delta: float) -> void:
	if _still:
		return
	_t += delta
	if _dropping >= 0.0:
		_dropping += delta
		if _dropping > 0.5:
			_dropping = -1.0
	_shining = move_toward(_shining, 1.0 if _lit() else 0.0, delta * 0.9)
	_pose()


func _pose() -> void:
	for r in _rounds.size():
		_rounds[r].visible = r < _laid
		var fall := clampf(_dropping / 0.32, 0.0, 1.0) if _dropping >= 0.0 and r == _laid - 1 else 1.0
		_rounds[r].position.y = 0.5 * (1.0 - fall * fall)
	var flicker := 1.0 if _still else 0.94 + 0.06 * sin(_t * 7.0) * sin(_t * 3.1)
	_candle.scale = Vector3(1.0, 1.0 + 0.05 * (flicker - 1.0), 1.0)
	_glow.visible = _shining > 0.01
	_glow.scale = Vector3.ONE * maxf(0.01, _shining * flicker)
