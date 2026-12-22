extends Node3D
## Keeps a small flat thing (a heart) turned toward the camera.


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to := cam.global_position - global_position
		var parent := get_parent_node_3d()
		rotation.y = atan2(to.x, to.z) - (0.0 if top_level or parent == null else parent.global_rotation.y)
