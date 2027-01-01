extends Node3D
## A basket the child can tuck in. The word on the pillow and
## the pet's own name are separate so naming never erases a letter job.
const Comforts := preload("res://scripts/world/pet_comforts.gd")
const LINENS := [Color("be4551"),Color("237b78"), Color("735699")]
const BACK := Vector3(0,.398,-.356)
const FRONT := Vector3(0,.329,.502)
const TILT := -.71

var trim: MeshInstance3D
var thread := Color.TRANSPARENT
var _blanket := -1
var quilt: MeshInstance3D
var pillow: Label3D
var tag: Label3D
var bounce: Tween


func _weave() -> void:
	var colour := Comforts.thread("cat")
	if colour == thread:
		return
	thread = colour
	var reed := Comforts.new()
	reed.kitten(thread)
	var amber := Color("ce823b")
	for i in 5:
		var y := i*.046
		reed.stick(Vector3.UP*y, Vector3.UP*(y+.048),.52+y*.44,amber if i%2 else reed.WOOD,1.036,0,20)
	for j in 20:
		var edge := Vector3(.514,0,0).rotated(Vector3.UP,TAU*j/20)
		reed.stick(edge,edge*1.19+Vector3.UP*.231,.021,reed.GOLD)
		var tip := edge*1.17+Vector3.UP*.24
		reed.stick(tip,tip.rotated(Vector3.UP,TAU/20),.046,amber)
	reed.ball(BACK,.366,reed.CREAM,Vector3(1.25,.74,.54))
	for s: int in [-1,1]:
		reed.stick(BACK+Vector3(.257*s,.136,0),BACK+Vector3(.358*s,.36,0),.129,amber,.08)
		reed.ball(BACK+Vector3(.313*s,.227,.073),.056,Color("e88175"),Vector3(.83,1.48,.42))
	# Tilt the stitched tag up towards the cutaway camera.
	var tilt := Basis(Vector3.RIGHT,TILT)
	reed.box(FRONT,Vector3(.816,.257,.052),reed.GOLD,tilt)
	reed.box(FRONT+tilt.z*.032,Vector3(.765,.21,.025),reed.PINE_DARK,tilt)
	if trim:
		trim.free()
	trim = reed.finish(self,"Wicker")


func _ready() -> void:
	var tilt := Basis(Vector3.RIGHT,TILT)
	tag = _label("CatName",FRONT+tilt.z*.055,Trimmings.CREAM)
	tag.rotation.x = TILT
	pillow = _label("StitchedWord",BACK+Vector3(0,.168,.239),Trimmings.PINE_DARK)
	pillow.text = "cat"
	pillow.rotation.x = -.59
	pillow.pixel_size = .0042
	var cotton := Trimmings.new()
	cotton.ball(Vector3.ZERO,.535,Color.WHITE,Vector3(1,.261,1))
	quilt = cotton.finish(self,"Cushion")
	quilt.position.y = .253
	var seam := Trimmings.new()
	for i in 20:
		var angle := i*PI/10
		seam.box(Vector3(.427,.091,0).rotated(Vector3.UP,angle), Vector3(.021,.02,.064),seam.CREAM,Basis(Vector3.UP,angle))
	seam.ball(Vector3(0,.142,.091),.119,seam.GOLD,Vector3(1,.14,.82))
	for i in 3:
		seam.ball(Vector3((i-1)*.119,.141,-.091+.05*abs(i-1)),.051,seam.CREAM,Vector3(1,.28,1.28))
	seam.finish(quilt)
	StaticBatch.mark_live(quilt)
	var bed := Interactable.create(get_parent(),position+Vector3(.7,0,-.61),"Choose a blanket",_tuck,.32,1.0)
	bed.name = "TuckIn"
	bed.icon = "cat"
	bed.tap_box(position+Vector3.UP*.32,Vector3(1.29,.73,1.19))
	sync()


func _label(title: String, at: Vector3, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.name = title
	label.font = UiStyle.font()
	label.font_size = 64
	label.outline_size = 0
	label.modulate = ink
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.position = at
	label.visibility_range_end = 18.
	add_child(label)
	return label


func sync() -> void:
	_weave()
	tag.text = Pets.display_name("cat") if Pets.is_named("cat") else tr("Kitty")
	var width := tag.font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_CENTER,-1,tag.font_size).x
	tag.pixel_size = minf(.0032,.674/maxf(width,1.0))
	var signs: Variant = WorldState.get_fact("home.signs",[])
	pillow.visible = signs is Array and "cat" in signs
	var shade := posmod(int(WorldState.get_fact("discovery.cat.quilt",0)),LINENS.size())
	if _blanket != shade:
		_blanket = shade
		quilt.material_override = Style.flat(LINENS[shade])


func _tuck() -> void:
	var shade := (int(WorldState.get_fact("discovery.cat.quilt",0))+1)%LINENS.size()
	WorldState.set_fact("discovery.cat.quilt",shade)
	sync()
	SaveService.autosave()
	if bounce:
		bounce.kill()
	quilt.scale.y = 1.
	if not Settings.get_value("reduced_motion"):
		quilt.scale.y = 1.52
		bounce = create_tween()
		bounce.tween_property(quilt,"scale:y",1.,.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	AudioService.play("purr")
	get_tree().call_group("main","show_caption",tr("A soft bed for %s.") % tag.text,2.6)
