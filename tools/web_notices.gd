extends SceneTree
## Use the engine's own copy of its license and bundled dependency notices.


func _initialize() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if out == null:
		printerr("Could not write web notices: ", FileAccess.get_open_error())
		quit(1)
		return

	out.store_line("The Good Garden — Third-party notices\n")
	out.store_line("Godot Engine 4.3\n")
	out.store_line(Engine.get_license_text())
	out.store_line("\nGodot Engine components")
	for component in Engine.get_copyright_info():
		out.store_line("\n" + component.name)
		for part in component.parts:
			out.store_line("Files: " + ", ".join(part.files))
			for owner in part.copyright:
				out.store_line("Copyright " + owner)
			out.store_line("License: " + part.license)
	var licenses := Engine.get_license_info()
	for name in licenses:
		out.store_line("\n" + name + "\n")
		out.store_line(licenses[name])
	out.close()
	quit()
