extends Node3D
## A little rain over one bed. No tap target, timer or idle work stays
## in the garden after the can and the last bead of water have gone.

const SIZE := 1.92
const TILT := 1.06
const POUR := .29
const END := 1.19
const FALL := .41
const BEADS := 24
const TIP := Vector3(.21, 1.16, .14)

static var _tin: Mesh
static var _paint: ShaderMaterial
static var _bead: Mesh

var _still: bool
var _plant: Node3D
var _can: MeshInstance3D
var _rain: MultiMesh


static func plant(plot: Node3D) -> void:
	var cue := _start(plot)
	var t := cue.create_tween()
	if not cue._still:
		t.tween_property(cue._plant, "scale", Vector3.ONE, .41).from(Vector3(1.0, .18, 1.0)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cue._glints(t, false)


static func water(plot: Node3D) -> void:
	var cue := _start(plot)
	cue._tools()
	var t := cue.create_tween()
	if cue._still:
		# Keep the same picture of pouring, without any movement.
		cue._pour(.83)
		t.tween_interval(1.3)
	else:
		cue._pour(0.)
		t.tween_method(cue._pour, 0., END + FALL, END + FALL)
	t.tween_callback(cue.queue_free)


static func picked(plot: Node3D) -> void:
	var cue := _start(plot)
	cue._glints(cue.create_tween(), true)


static func _start(plot: Node3D) -> Node3D:
	# A child may water a seed as soon as it is planted.
	var last := plot.get_node_or_null("LittleRain")
	if last:
		last.free()
	var cue := new()
	cue.name = "LittleRain"
	plot.add_child(cue)
	cue._plant = plot.get_node("Plant")
	cue._still = Settings.get_value("reduced_motion")
	return cue


func _exit_tree() -> void:
	if is_instance_valid(_plant):
		_plant.scale = Vector3.ONE


func _tools() -> void:
	# Reuse the daisy can from Miriam's garden. Each pour takes two draws.
	if not _tin:
		var kit := CraftedProps.watering_can(self, Vector3.ZERO)
		var batch := kit.get_node("Batched") as MeshInstance3D
		_tin = batch.mesh
		_paint = batch.material_override as ShaderMaterial
		_paint.set_shader_parameter("stays_whole", true)
		kit.free()
		var dew := Trimmings.new()
		dew.ball(Vector3.ZERO, .044, Color("37c7fb"), Vector3(1, 1.51, 1), 0, Basis.IDENTITY, 6)
		dew.ball(Vector3(-.012, .036, .029), .019, Color("efffff"), Vector3.ONE, 0, Basis.IDENTITY, 5)
		var sample := dew.finish(self)
		_bead = sample.mesh
		sample.free()
	_can = MeshInstance3D.new()
	_can.name = "WateringCan"
	_can.mesh = _tin
	_can.material_override = _paint
	_can.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_can)

	var shower := MultiMeshInstance3D.new()
	_rain = MultiMesh.new()
	_rain.transform_format = MultiMesh.TRANSFORM_3D
	_rain.mesh = _bead
	_rain.instance_count = BEADS
	shower.multimesh = _rain
	shower.material_override = Trimmings.paint()
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shower)


func _pour(seconds: float) -> void:
	var tipped := smoothstep(0., POUR, seconds) - smoothstep(END, END + .31, seconds)
	var size := SIZE * smoothstep(0., .15, seconds) * (1. - smoothstep(END + .11, END + FALL, seconds))
	var turn := Basis(Vector3.BACK, tipped * TILT) * Basis(Vector3.UP, PI / 2.)
	_can.basis = turn.scaled(Vector3.ONE * maxf(.001, size))
	_can.position = TIP - _can.basis * CraftedProps.CAN_TIP + Vector3.UP * (.32 * (1. - tipped))
	# Three little streams fan out from the brass rose to the three seeds.
	var n := 0
	for i in BEADS:
		var u := (seconds - POUR - (END - POUR) * i / BEADS) / FALL
		if u < 0. or u > 1.:
			continue
		var side := float(i % 3 - 1)
		var spot := Vector3(side * .39, .11, .12 + .1 * cos(i * 1.8))
		var point := TIP.lerp(spot, u)
		point.y = lerpf(TIP.y, spot.y, u * u)
		var drop := Basis(Vector3.BACK, (spot.x - TIP.x) * (1. - u * .75))
		_rain.set_instance_transform(n, Transform3D(drop, point))
		n += 1
	_rain.visible_instance_count = n
	if not _still:
		# A nod at the first drops, then the little leaves reach up again.
		var wave := clampf((seconds - POUR - FALL + .07) / .84, 0., 1.)
		_plant.scale.y = 1. - .17 * sin(wave * TAU) * sin(wave * PI)


func _glints(t: Tween, harvest: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	for i in (1 if _still else 3):
		var glint := HeartPuffs.sample("heart" if harvest and i == 0 else "sparkle")
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The next action's badge sits right over the stem. Leave that
		# middle patch free even if Less Motion holds a single piece.
		var side := .42 if i == 0 else (-.42 if i == 1 else -.2)
		glint.position = Vector3(side, 1.26 if i == 2 else .89, .1)
		add_child(glint)
		if camera:
			glint.global_basis = camera.global_basis
		glint.scale = Vector3.ONE * (1.9 if harvest and i == 0 else 1.28)
		if not _still:
			t.parallel().tween_property(glint, "position:y", glint.position.y + .49, .73).set_delay(.08 * i)
			t.parallel().tween_property(glint, "scale", Vector3.ONE * .01, .37).set_delay(.36 + .08 * i)
	if _still:
		t.tween_interval(.8)
	t.chain().tween_callback(queue_free)
