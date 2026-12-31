extends Node3D
## Real OpenGL motion checks, independent of clouds, people and particles.
## godot --resolution 640x400 --fixed-fps 12 res://tools/breeze_study.tscn

const Shade := preload("res://scripts/world/contact_shade.gd")
const Plants := preload("res://scripts/world/plantings.gd")
var failed := false


func _ready() -> void:
	Settings.persist = false
	RenderingServer.global_shader_parameter_set("gg_child", Vector3(32, 0, 0))
	RenderingServer.global_shader_parameter_set("gg_see_through", 0.)
	RenderingServer.global_shader_parameter_set("gg_detail", .6)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(1.2, 2.8, 3.3)
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58., -23., 0.)
	add_child(sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(12., 12.)
	floor_mesh.subdivide_width = 24
	floor_mesh.subdivide_depth = 24
	var ground := _mesh(floor_mesh)
	var matte := StandardMaterial3D.new()
	matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matte.albedo_color = Color("a5bf72")
	ground.material_override = matte
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Shade._patch(st, Vector3.UP * .065, 0., Vector2(.28, .3), 2.4)
	var patch := _mesh(st.commit())
	var shade := ShaderMaterial.new()
	shade.shader = load("res://shaders/contact_shade.gdshader")
	shade.set_shader_parameter("pigment", load("res://assets/pigment.png"))
	patch.material_override = shade
	await _motion("light under leaves", true)
	RenderingServer.global_shader_parameter_set("gg_rain", 1.)
	await _motion("rain", false)
	RenderingServer.global_shader_parameter_set("gg_rain", 0.)
	RenderingServer.global_shader_parameter_set("gg_detail", 0.)
	await _motion("Light tier", false)
	RenderingServer.global_shader_parameter_set("gg_detail", .6)
	patch.hide()
	var grass := _mesh(Plants.new().grass(false))
	camera.position = Vector3(.38, .35, .54)
	camera.look_at(Vector3(0, .07, 0))
	await _motion("grass tips", true)
	grass.hide()
	var tree := Props.place(self, "tree_a", Vector3.ZERO)
	camera.position = Vector3(2., 3.4, 5.6)
	camera.look_at(Vector3(0, 2., 0))
	await _motion("crown", true)
	tree.hide()
	ground.material_override = Style.material("ground", {"wrap": .3})
	await _motion("meadow", true)
	get_tree().quit(1 if failed else 0)


func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	return node


func _motion(label: String, moves: bool) -> void:
	for still in [false, true]:
		Settings.set_value("reduced_motion", still)
		Style.apply_settings()
		for frame in 3:
			await RenderingServer.frame_post_draw
		var initial := get_viewport().get_texture().get_image().get_data()
		for frame in 10:
			await RenderingServer.frame_post_draw
		var changed := initial != get_viewport().get_texture().get_image().get_data()
		prints(label, "Less motion", still, "changed", changed)
		if changed != (moves and not still):
			failed = true
