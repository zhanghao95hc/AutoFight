extends RefCounted

static func folder() -> String:
	var tag:=OS.get_environment("AUTOFIGHT_P6_RUN")
	var path:="res://qa-output/p6/"
	if tag.is_valid_identifier():path+=tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path
