extends SceneTree
# Event options at a naturally reached camp, with boundary resources set explicitly.
const Cases=preload("res://tests/p5_common.gd")
const J=preload("res://src/run/journey.gd")
const Slot=preload("res://src/run/archive.gd")
const Lease=preload("res://src/run/session_lock.gd")
const Voice=preload("res://src/run/voices.gd")
var failed:=0
var checks:=0
var visits: Dictionary={}
var slot:=Slot.new("user://tests/p6-events-"+str(OS.get_process_id()))

func check(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",msg)

func observe(j) -> void:
	if j.s.stage==2 and j.s.phase=="map":
		visits[str(j.s.act)+j.s.history.back().node]=j.s.duplicate(true)

func choose(j,side: int) -> bool:
	if side==2:return j.visit("pass")
	var alt:=side==1
	match j.s.event:
		"V01":return j.visit("boat" if alt else "crate")
		"V02":return j.visit("trade") if alt else j.event_contract("U01")
		"V03":return j.visit("kit" if alt else "cure")
		"V04":return j.visit("sacrifice") if alt else j.event_contract(j.s.bounty,"A")
		"V05":return j.visit("scrap") if alt else j.event_exchange(0,"I04")
		"V06":
			if not alt:return j.event_contract(j.s.army[0].code,"B")
			var i: int=j.equipment().find_custom(func(e):return e.id>0)
			if i<0 or not j.visit("beacon",i):return false
			check(slot.store(j.s) and slot.restore()==j.s,"locked forge")
			return j.recast(0)
	return false

func boundary(j) -> bool:
	match j.s.event:
		"V01":return j.visit("crate")
		"V02":return j.visit("trade")
		"V03":return j.visit("cure")
		"V04":return j.event_contract(j.s.bounty,"B")
		"V05":return j.event_exchange(-1,"I19")
		"V06":return j.event_contract(j.s.army[0].code,"A")
	return true

func events() -> void:
	for extra in [false,true]:
		var route:=Cases.campaign(4,0,extra,observe)
		check(route.phase=="won" and slot.store(route) and slot.restore()==route,"full record "+str(extra))
	check(visits.size()==6,"two forks in three acts")
	for tag in visits:
		var j:=J.new()
		var source: Dictionary=visits[tag]
		for ix in 2:
			var id:="V%02d"%((source.act-1)*2+ix+1)
			for side in 4:
				j.s=source.duplicate(true)
				j.s.event=id
				j.s.gold=12 if side<3 else 0
				j.s.fire=2 if side<3 else 3
				if not j.s.bounty:j.s.bounty="U01"
				if not j.s.army[0].gear:j.s.army[0].gear=["I01"]
				var before:=j.s.duplicate(true)
				var key: String=tag+" "+id+" "+str(side)
				if side==3:
					check(not boundary(j) and before==j.s,key+" unavailable")
					continue
				check(choose(j,side),key+" choose")
				check(j.s.history.back().get("keepsake","")==("" if side==2 else id),key+" keepsake")
				check(j.s.stage==3 and slot.store(j.s),key+" save")
				var copy:=J.new()
				copy.s=slot.restore()
				check(copy.s==j.s,key+" resume")
				if not copy.s:continue
				check(copy.enter("N3") and j.enter("N3") and copy.battle_data()==j.battle_data() and copy.s==j.s,key+" next")
				check(not copy.visit("pass") and not copy.event_contract("U01"),key+" no duplicate")
	print("P6 EVENTS 6x2 forks, two options, skip, rejection and next battle")

func lease() -> void:
	var parent:=ProjectSettings.globalize_path(slot.path+"-session")
	DirAccess.make_dir_recursive_absolute(parent)
	var a:=Lease.new()
	var b:=Lease.new()
	check(a.acquire(parent) and not b.acquire(parent),"second session denied")
	b.release()
	check(not b.acquire(parent),"foreign release blocked")
	a.release()
	check(b.acquire(parent),"second session after exit")
	b.release()
	DirAccess.remove_absolute(parent)

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	lease()
	for id in J.DB.POOL:
		for branch in ["","A","B"]:check(Voice.line(id,branch)!="","missing dialogue")
	events()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(slot.path+suffix):DirAccess.remove_absolute(slot.path+suffix)
	print("P6 CASES ",checks," checks, ",failed," failures")
	quit(int(failed>0))
