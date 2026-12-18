extends TextureRect
## A still view of the world under a stationary, full-screen 2D board.
## Capture only the camera, never the HUD or controls. A SubViewport
## avoids reading pixels back from the GPU on mobile and WebGL.

var _holding := false


func place_behind(panel: Control, settle := 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_COVERED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(self)
	panel.move_child(self, 0)
	if Quality.tier() == "high" or DisplayServer.get_name() == "headless":
		queue_free()
		return
	Settings.changed.connect(_on_setting_changed)
	if settle > 0.0:
		# Activities first glide in to the table or garden bed.
		await get_tree().create_timer(settle, false).timeout
	var screen := get_viewport()
	var camera := screen.get_camera_3d()
	if is_queued_for_deletion() or panel.is_queued_for_deletion() or screen.disable_3d or not camera:
		queue_free()
		return
	var view := SubViewport.new()
	var pixels := screen.get_texture().get_size()
	view.size = Vector2i(pixels * minf(screen.scaling_3d_scale, 1280.0 / maxf(1.0, pixels.x)))
	view.world_3d = camera.get_world_3d()
	view.mesh_lod_threshold = screen.mesh_lod_threshold
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var still := Camera3D.new()
	still.transform = camera.global_transform
	still.set_perspective(camera.fov, camera.near, camera.far)
	still.cull_mask = camera.cull_mask
	view.add_child(still)
	texture = view.get_texture()
	screen.disable_3d = true
	_holding = true


func _on_setting_changed(key: String) -> void:
	if key == "scenery_quality":
		queue_free()


func _exit_tree() -> void:
	if _holding:
		get_viewport().disable_3d = false
