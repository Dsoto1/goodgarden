extends RefCounted
## One little roadside festival at a time. Ornaments have no lights,
## collision bodies or particles, and share the village materials.
const MUSIC := {
	"wilderness": ["Bluebird’s Hello", "bells", 0.16],
	"farmlands": ["The Lamb’s Waltz", "piano", 0.19],
	"lake": ["Row Your Boat", "piano", 0.15],
	"city": ["Ode to Joy", "bells", 0.17],
	"monastery": ["Chapel Chimes", "bells", 0.27],
	"coast": ["Frère Jacques", "piano", 0.18],
	"mountains": ["Twinkle, Twinkle", "bells", 0.2],
	"": ["Festival March", "bells", 0.23],
}
var song := "Festival March"
var tempo := 0.23
var voice := "bells"
var _place := ""
var _curtain: CanvasLayer
var _veil: ColorRect
var _decor: Node3D
var _still := false
var _settled := false


func clear() -> void:
	if is_instance_valid(_decor):
		_decor.queue_free()
		_decor = null
	if is_instance_valid(_curtain):
		_curtain.queue_free()
		_curtain = null
	_place = ""
	song = "Festival March"
	tempo = 0.23
	voice = "bells"


func begin(host: Node3D, place: String, start: Vector3, direction: Vector3) -> void:
	clear()
	_place = place
	song = MUSIC[place][0]
	voice = MUSIC[place][1]
	tempo = MUSIC[place][2]
	_still = Settings.get_value("reduced_motion")
	_settled = false
	_cover(host)
	if place.is_empty():
		return
	_decor = Node3D.new()
	host.add_child(_decor)
	_decor.global_position = start
	_decor.rotation.y = atan2(-direction.x, -direction.z)
	for i in 10:
		var item := Node3D.new()
		_decor.add_child(item)
		_make(item, i)
		for mesh in item.get_children():
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_animate(item, i, 0.0)
	if place == "farmlands":
		var supports := Node3D.new()
		_decor.add_child(supports)
		for i in 10:
			var pos: Vector3 = _decor.get_child(i).position
			MeshKit.cylinder(supports, 0.035, 0.05, pos.y, Vector3(pos.x, pos.y/2, pos.z-0.08), "wood", 5)


func fade_out(host: Node3D, distance: float) -> void:
	if distance > 1.12:
		return
	if not _curtain:
		_cover(host)
	_veil.visible = true
	_veil.modulate.a = 1.0 - smoothstep(0.23, 1.12, distance)


func _cover(host: Node3D) -> void:
	_curtain = CanvasLayer.new()
	host.add_child(_curtain)
	_veil = ColorRect.new()
	_veil.color = Color("35304c")
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func tick(host: Node3D, elapsed: float) -> void:
	if not _curtain:
		return
	# The arrival camera zone is entered on the following physics update.
	if not _settled:
		host.world.rig.snap()
		_settled = elapsed >= 0.1
	if _veil.visible:
		_veil.modulate.a = 1.0 - smoothstep(0.1, 0.48, elapsed)
		_veil.visible = elapsed < 0.48
	if _decor and not _still:
		for i in 10:
			_animate(_decor.get_child(i), i, elapsed)


func _make(item: Node3D, i: int) -> void:
	var side := Vector3.RIGHT
	match _place:
		"wilderness":
			for sign_x in [-1, 1]:
				MeshKit.sphere(item, 0.19, side * sign_x * 0.16, "glass_gold" if i%2 else "glass_blue", Vector3(1, 0.19, 1.5))
			MeshKit.sphere(item, 0.05, Vector3.ZERO, "way_plum", Vector3(1, 1, 4))
		"farmlands":
			for blade in 4:
				var angle := blade * PI / 2
				MeshKit.box(item, Vector3(0.2, 0.36, 0.04), Vector3(0.08, 0.21, 0).rotated(Vector3.BACK, angle), "awning_red" if blade%2 else "glass_gold").rotation.z = angle
			MeshKit.sphere(item, 0.085, Vector3.ZERO, "cloth_cream")
		"lake":
			MeshKit.sphere(item, 0.24, Vector3.ZERO, "glass_blue", Vector3(1, 1, 1.1))
			MeshKit.sphere(item, 0.065, Vector3(-0.1, 0.16, 0.13), "eye_white")
		"city":
			MeshKit.cylinder(item, 0.19, 0.22, 0.47, Vector3.ZERO, "lantern" if i%2 else "glass_red", 6)
			for y in [-0.24, 0.24]:
				MeshKit.cylinder(item, 0.22, 0.23, 0.07, Vector3.UP*y, "way_plum", 6)
		"monastery":
			MeshKit.cylinder(item, 0.11, 0.25, 0.34, Vector3.ZERO, "glass_gold")
			MeshKit.sphere(item, 0.09, Vector3.DOWN*0.19, "way_honey")
			MeshKit.sphere(item, 0.07, Vector3.UP*0.19, "cloth_gold")
		"coast":
			for wing in [-1, 1]:
				MeshKit.box(item, Vector3(0.48, 0.055, 0.16), side*wing*0.22, "smoke").rotation.z = wing*0.35
			MeshKit.sphere(item, 0.11, Vector3.ZERO, "eye_white", Vector3(1, 1, 2.3))
			MeshKit.sphere(item, 0.065, Vector3.FORWARD*0.25, "cloth_gold")
		"mountains":
			for ray in 3:
				MeshKit.box(item, Vector3(0.065, 0.65, 0.055), Vector3.ZERO, "smoke" if i%2 else "glass_blue").rotation.z = ray*PI/3
			MeshKit.sphere(item, 0.11, Vector3.ZERO, "glass_gold")


func _animate(item: Node3D, i: int, t: float) -> void:
	var phase := i*2.4 + t*2
	var side := 1 if i%2 else -1
	item.position = Vector3(side*1.9, 1.8 + 0.32*sin(phase), -1.0 - i*1.48)
	match _place:
		"wilderness":
			item.position.x += 1.25*sin(phase)
			for k in 2:
				item.get_child(k).rotation.z = (1 if k else -1)*sin(phase*4)*0.85
		"farmlands":
			item.position.y = 1.65
			item.rotation.z = t*3 + i
		"lake":
			item.position.y = 0.4 + fmod(t+i*1.47, 3.4)
			item.scale = Vector3.ONE * (0.85 + 0.35*sin(phase))
		"city":
			item.position.y += t*0.26
			item.rotation.y = phase*0.35
		"monastery":
			item.rotation.z = sin(phase)*0.6
			if i > 3:
				item.position.x += 2.55*sin((i-4)*0.57)
		"coast":
			item.position.x += sin(phase*0.55)*2.6
			item.position.y += 0.75
			item.position.z -= t*0.65
			for k in 2:
				item.get_child(k).rotation.z = (1 if k else -1)*sin(phase*2)*0.55
		"mountains":
			item.position.y = 3.9 - fmod(i*1.6+t*0.7, 3.5)
			item.rotation.z = phase*0.45
