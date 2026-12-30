extends "res://tests/act_play.gd"
const Cases=preload("res://tests/p5_common.gd")
const Store=preload("res://src/run/persistence.gd")
const Profile=preload("res://src/run/profile.gd")
class Reject extends "res://src/run/archive.gd":
	var reject:=true
	func _publish(temp: String,file: String) -> bool:
		if reject and (file.ends_with(".atlas") or file.ends_with(".records")):return false
		return super._publish(temp,file)

func digest(path: String) -> Array:
	var sum: Array=[]
	for part in ["",".bak",".atlas",".records"]:
		sum.append(FileAccess.get_sha256(path+part) if FileAccess.file_exists(path+part) else "-")
	return sum

func run() -> void:
	out="res://qa-output/p6/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var slot:=Reject.new("user://tests/w01-%s"%OS.get_process_id())
	var finished:=Cases.campaign(4,0,false)
	var profile:=Profile.new()
	profile.bind(slot)
	var save:=Store.new()
	verify(save.commit(slot,profile,finished) and save.warning!="","extras pending")
	slot.reject=false
	var reload:=Profile.new()
	reload.bind(slot)
	Store.new().recover_extras(slot,reload,slot.restore())
	Store.new().recover_extras(slot,reload,slot.restore())
	verify(reload.found==profile.found and slot.book().rows.size()==1,"restart exactly once")
	var future:=finished.duplicate(true)
	future.version=17
	verify(slot._replace(slot.path,future,slot._decode),"future fixture")
	var original:=digest(slot.path)
	verify(not slot.restore() and slot.protected_slot and not slot.store(finished) and digest(slot.path)==original,"unknown protected")
	for part in ["",".bak",".atlas",".records",".records.bak",".atlas.bak",".atlas.tmp",".records.tmp"]:
		if FileAccess.file_exists(slot.path+part):DirAccess.remove_absolute(slot.path+part)
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new(slot.path)
	root.add_child(g)
	await frame()
	await press("begin")
	g.seed_text="17"
	await press("new")
	await press("enter:N1")
	var old:=g.archive.restore()
	var previous:=digest(slot.path)
	await press("pause")
	await press("home")
	await press("chapter")
	await press("new")
	verify(not g.overlay and g.archive==g.practice,"separate practice")
	await press("enter:N1")
	await press("pause")
	await press("home")
	verify(g.resume_data==old and digest(slot.path)==previous,"official stays")
	await photo("practice")
	await press("practice_continue")
	verify(g.archive==g.practice and not g.run.s.full,"resume practice")
	await press("pause")
	await press("home")
	await press("continue")
	verify(g.run.s==old and digest(slot.path)==previous,"continue official")
	print("P6 SAVE ",checks," checks, ",failed," failures")
	await finish_checks()
