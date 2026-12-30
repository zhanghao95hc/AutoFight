extends SceneTree

func _initialize() -> void:
	var file:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("Godot Engine "+Engine.get_version_info().string)
	file.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		file.store_line("\n## "+item.name)
		for part in item.parts:
			file.store_line(part.license)
			file.store_line("\n".join(part.copyright))
			file.store_line("\n".join(part.files))
	var texts:=Engine.get_license_info()
	for key in texts:file.store_line("\n## "+key+"\n"+texts[key])
	file.close()
	quit()
