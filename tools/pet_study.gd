extends Node
## Run from a fresh process to measure first construction in profile order.
## godot --headless res://tools/pet_study.tscn prints the model costs only.
## PET_OUT=/tmp/pets godot res://tools/pet_study.tscn also saves a 3x3 sheet.
## PET_COAT, PET_MARK and PET_EXTRA are zero-based option indices. Absent
## choices use the first option. PET_SMILE=1 freezes the greeting.
## PET_TURN adds degrees to each opening pose.

const Preview := preload("res://scripts/ui/pet_preview.gd")
const TILE := Vector2i(384, 400)
const PAPER := ["fff1d8", "e0f1de", "def1ff", "e3eaf8", "fff0ce", "fbe0d9", "f9e4d3", "e4f3de", "fff0d8"]


## Use the actual pet book camera, light, scaling and ground contact.
## Only the meadow changes, to make the edges of the fur easy to see.
class Swatch:
	extends "res://scripts/ui/pet_preview.gd"
	var paper: Color

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), paper)
		if _camera.is_inside_tree():
			var feet := _camera.unproject_position(Vector3.ZERO) * size.x / _viewport.size.x
			draw_colored_polygon(Figures.oval(feet, Vector2(size.x * 0.26, size.x * 0.075)), Color(0.16, 0.2, 0.08, 0.17))


func _ready() -> void:
	var kinds := Pets.KINDS + [Pets.GUIDE]
	var pets: Array[Node3D] = []
	var totals := Vector3i.ZERO
	var micros := 0
	for kind: String in kinds:
		var look := _look(kind)
		var start := Time.get_ticks_usec()
		var pet := Preview.pose(kind, look)
		var elapsed := Time.get_ticks_usec() - start
		var counts := _geometry(pet)
		_report(kind + " " + look.coat, counts, elapsed)
		micros += elapsed
		totals += counts
		pets.append(pet)
	_report("TOTAL", totals, micros)

	if DisplayServer.get_name() == "headless":
		for pet in pets:
			pet.free()
		get_tree().quit()
		return
	var out := OS.get_environment("PET_OUT")
	if out.is_empty() or DirAccess.make_dir_recursive_absolute(out) != OK:
		for pet in pets:
			pet.free()
		push_error("Set PET_OUT to a writable directory for the portrait sheet.")
		get_tree().quit(1)
		return

	var sheet := SubViewport.new()
	sheet.size = TILE * 3
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sheet)
	for i in pets.size():
		var swatch := Swatch.new()
		swatch.paper = Color(PAPER[i])
		swatch.position = Vector2(TILE * Vector2i(i % 3, i / 3))
		swatch.size = Vector2(TILE)
		sheet.add_child(swatch)
		swatch.set_process(false)
		pets[i].rotation.y += deg_to_rad(OS.get_environment("PET_TURN").to_float())
		swatch._stage.add_child(pets[i])
		if OS.get_environment("PET_SMILE") == "1":
			var body := pets[i].get_node("Body/Batched" if kinds[i] == Pets.GUIDE else "Batched") as MeshInstance3D
			(body.material_override as ShaderMaterial).set_shader_parameter("smile", 1.0)
		swatch._fit()
		swatch._viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for frame in 4:
		await RenderingServer.frame_post_draw
	var path := out.path_join("pet-study.png")
	var image := sheet.get_texture().get_image()
	if image == null or image.save_png(path) != OK:
		push_error("Could not write " + path)
		get_tree().quit(1)
		return
	print("PET STUDY ", path)
	get_tree().quit()


func _look(kind: String) -> Dictionary:
	var look := {}
	for part: String in ["coat", "marks", "extra"]:
		var options := Pets.choices(kind, part)
		if options.is_empty():
			continue
		var index := OS.get_environment("PET_" + ("MARK" if part == "marks" else part.to_upper())).to_int()
		look[part] = options[index if index >= 0 and index < options.size() else 0][0]
	return look


func _geometry(pet: Node3D) -> Vector3i:
	var counts := Vector3i.ZERO
	for piece: MeshInstance3D in pet.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh == null:
			continue
		for surface in piece.mesh.get_surface_count():
			var arrays := piece.mesh.surface_get_arrays(surface)
			var vertices: int = arrays[Mesh.ARRAY_VERTEX].size()
			var indices: int = vertices if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX].size()
			counts += Vector3i(1, vertices, indices / 3)
	return counts


func _report(label: String, counts: Vector3i, micros: int) -> void:
	print("PET %s surfaces=%d vertices=%d triangles=%d build_us=%d" % [label, counts.x, counts.y, counts.z, micros])
