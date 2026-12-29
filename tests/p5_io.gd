extends SceneTree
const Cases=preload("res://tests/p5_common.gd")
class Slot extends "res://src/run/archive.gd":
	var failure:=""
	func _temporary(file: String,d: Dictionary) -> bool:
		if failure=="temp":return false
		return super._temporary(file,{} if failure=="verify" else d)
	func _publish(temp: String,file: String) -> bool:
		if failure=="publish" or (failure=="atlas" and file.ends_with(".atlas")) or (failure=="records" and file.ends_with(".records")):return false
		return super._publish(temp,file)

var slot:=Slot.new("user://tests/io-%s"%OS.get_process_id())
var guard:=preload("res://src/run/persistence.gd").new()
var profile:=preload("res://src/run/profile.gd").new()
var seen:={}
var checks:=0
var failures:=0

func check(ok: bool,label: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func inject(j,action:=""):
	var s: Dictionary=j.s
	var label: String=s.phase
	if label=="report":label+=" win" if s.last.win else " loss"
	if label=="map":label+=str(s.stage)
	if action:label=action
	if seen.has(label):return
	seen[label]=true
	var previous:=slot.restore()
	for fault in ["temp","verify","publish"]:
		slot.failure=fault
		check(not guard.commit(slot,profile,s) and guard.pending==s,"freeze "+label)
		check(not guard.commit(slot,profile,{}) and slot.restore()==previous,"persistent "+fault)
		guard.pending={}
		var reopened:=Slot.new(slot.path)
		check(reopened.restore()==previous,"fresh reader after discard "+fault)
		check(not guard.commit(slot,profile,s),"fail again")
		slot.failure=""
		check(guard.commit(slot,profile,{}) and slot.restore()==s and not guard.pending,"exact retry "+label)
		previous=s.duplicate(true)
	if s.phase=="combat" and not action:
		s.tick=100
		inject(j,"checkpoint")
		s.tick=0

func shop_transitions() -> void:
	var j:=Cases.Bot.new().j
	j.begin(17,0)
	check(j.enter("N1") and j.buy(0) and j.buy(1),"setup")
	inject(j,"purchase")
	check(j.merge(1,"A") and j.s.gold==4,"merge")
	inject(j,"merge")
	check(j.reroll() and j.s.gold==2,"refresh")
	inject(j,"reroll")
	check(j.lock_shop(),"lock")
	inject(j,"lock shop")

func _init():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	profile.bind(slot)
	shop_transitions()
	var win:=Cases.campaign(4,0,false,inject)
	var loss:=Cases.campaign(11,1,true,inject)
	check(win.phase=="won" and loss.phase=="lost" and slot.book().rows.size()==2,"unique records")
	var another:=Cases.campaign(2,0,true)
	slot.failure="records"
	check(guard.commit(slot,profile,another) and slot.restore()==another and guard.records.size()==1,"independent records")
	slot.failure="atlas"
	profile.found.clear()
	check(guard.commit(slot,profile,another) and profile.atlas_dirty and guard.records.is_empty(),"independent atlas")
	slot.failure=""
	guard.retry_extras(slot,profile)
	check(not profile.atlas_dirty and not guard.warning and slot.book().rows.size()==3,"retry extras")
	for ext in ["",".records",".atlas"]:
		for ending in ["",".bak",".tmp"]:
			var file: String=slot.path+ext+ending
			if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	print("P5 IO ",checks," checks, ",failures," failures ",seen.keys())
	quit(int(failures>0))
