extends RefCounted
# Player builds use a per-data-directory lease. Standalone tests use private
# paths and do not compete with an open player instance.
var root: String
var owner: int

func acquire(directory: String) -> bool:
	root=directory.path_join("active-session")
	if DirAccess.dir_exists_absolute(root):
		var lease:=root.path_join("pid")
		var file:=FileAccess.open(lease,FileAccess.READ)
		if not file:
			# Another process may be creating the lease right now.
			if Time.get_unix_time_from_system()-FileAccess.get_modified_time(root)<30:return false
		else:
			var active:=file.get_32()
			file.close()
			if active>0 and OS.is_process_running(active):return false
			if DirAccess.remove_absolute(lease)!=OK:return false
		if DirAccess.remove_absolute(root)!=OK:return false
	if DirAccess.make_dir_absolute(root)!=OK:return false
	var out:=FileAccess.open(root.path_join("pid"),FileAccess.WRITE)
	if not out:return false
	owner=OS.get_process_id()
	out.store_32(owner)
	out.close()
	return true

func release() -> void:
	if not owner:return
	var lease:=root.path_join("pid")
	var file:=FileAccess.open(lease,FileAccess.READ)
	if not file or file.get_32()!=owner:return
	file.close()
	DirAccess.remove_absolute(lease)
	DirAccess.remove_absolute(root)
	owner=0
