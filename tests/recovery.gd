extends SceneTree

# Exercise actual disk checkpoints and content validation without touching the real slot.
const Strategy=preload("res://tests/route_strategy.gd")
const Journey=preload("res://src/run/journey.gd")
const Archive=preload("res://src/run/archive.gd")
const Act=preload("res://src/core/act_battle.gd")
var slot:=Archive.new("user://tests/recover-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
var failed:=0
var checks:=0
var checkpoints:=0
var replays:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func disk(j) -> void:
	var label: String="%s %s %d"%[j.s.phase,j.s.node,j.s.tick]
	check(slot.store(j.s),"write "+label)
	var copy:=Archive.new(slot.path).restore()
	check(copy==j.s,"read "+label)
	if copy:j.s=copy

func expedition() -> void:
	var player:=Strategy.new()
	player.start(7,2,true)
	var j=player.j
	for step in 110:
		disk(j)
		if failed:return
		match j.s.phase:
			"map":check(player.route(),"map")
			"cross":check(j.cross(),"cross")
			"reward":
				var index=player.prize()
				var prize=j.s.candidates[j.s.node][index]
				check(j.claim(index) and j.s.last.prize==prize,"reward")
				disk(j)
				check(not j.claim(index),"no double reward")
			"prep":
				player.prepare()
				disk(j)
				check(j.deploy_lock(),"lock")
			"combat":
				var b:=Act.new(j.s.locked_battle)
				while not b.outcome and b.tick<1500:
					b.step()
					if not b.outcome and b.tick%100==0:
						j.s.tick=b.tick
						disk(j)
						checkpoints+=1
				var restored:=Act.new(j.s.locked_battle)
				while restored.tick<j.s.tick and not restored.outcome:restored.step()
				check(restored.tick==j.s.tick,"catch up")
				while not restored.outcome and restored.tick<1500:restored.step()
				check(not b.broken_chain and b.outcome==restored.outcome and b.events==restored.events,"same event stream")
				check(j.settle(restored),"settlement")
				disk(j)
				check(not j.settle(restored) and not j.settle(restored,true),"no double settlement")
				replays+=1
			"report":check(j.dismiss(),"dismiss")
			"won":
				check(j.s.history.size()==15 and slot.remember(j.s) and slot.remember(j.s),"complete")
				check(slot.book().rows.size()==1 and slot.book().latest==j.s,"read complete book")
				return
			_:break
	check(false,"finish")

func old_trial() -> void:
	# Original T15 recording still runs with the previous numbers.
	check(Journey.legacy_id()==4209395623,"legacy fingerprint")
	for cmd in ["C00","C02"]:
		var j:=Journey.new()
		j.begin(17)
		j.s.rules=Journey.LEGACY
		j.s.content=Journey.legacy_id()
		j.enter("N1")
		j.deploy(2,"")
		j.deploy(3,"")
		j.order(1,cmd)
		j.deploy_lock()
		disk(j)
		var b:=Act.new(j.s.locked_battle)
		while not b.outcome and b.tick<1500:b.step()
		check((b.tick==667 and b.outcome=="loss") if cmd=="C00" else (b.tick==1130 and b.outcome=="win"),"P3 T15 "+cmd)

func damage() -> void:
	var j:=Journey.new()
	j.begin(17)
	j.enter("N1")
	j.deploy_lock()
	var good:=j.s.duplicate(true)
	for kind in ["slot","content","snapshot","node","member","occupied","unknown","orders","enemy","map","id","token","pricing","rules","seed","route","trail","next","drill"]:
		var d:=good.duplicate(true)
		match kind:
			"slot":d.version+=1
			"content":d.content+=1
			"snapshot":d.locked_battle.tuning="bad"
			"node":d.node=null
			"member":d.army[0].cell=32
			"occupied":d.army[1].cell=d.army[0].cell
			"unknown":d.locked_battle.army[0].code="U99"
			"orders":d.army[0].cmd="C05"
			"enemy":d.locked_battle.army.pop_back()
			"map":d.locked_battle.map="M99"
			"id":d.locked_battle.army[1].id=1
			"token":d.paid=d.token
			"pricing":d.gold=-1
			"rules":d.rules=Journey.LEGACY
			"seed":d.locked_battle.seed+=1
			"route":d.journey.append("N99")
			"trail":d.trail.append(9)
			"next":d.next=2
			"drill":d.locked_battle.drill=true
		check(not slot.valid(d),"reject "+kind)
	var b:=Act.new(good.locked_battle)
	while not b.outcome and b.tick<1500:b.step()
	check(j.settle(b),"fixture")
	for kind in ["duplicate","history","winner","claim","malformed"]:
		var d:=j.s.duplicate(true)
		match kind:
			"duplicate":d.history.append(d.history[0])
			"history":d.history[0].input.army.clear()
			"winner":d.last.win=false
			"claim":d.history[0].prize="I01"
			"malformed":d.history[0].damage={"ghost":"?"}
		check(not slot.valid(d),"reject "+kind)
	# A byte-valid file with inconsistent nested data must fall back to the prior checkpoint.
	disk(j)
	var invalid:=j.s.duplicate(true)
	invalid.history[0].input.army[0].cell="Z9"
	check(slot._replace(slot.path,invalid,slot._decode),"inject corrupt replay")
	check(slot.restore()==j.s and slot.message!="","semantic fallback")
	for suffix in ["",".bak"]:
		var f:=FileAccess.open(slot.path+suffix,FileAccess.WRITE)
		f.store_string("partial")
		f.close()
	check(not slot.restore() and slot.message!="","both copies damaged")
	for suffix in ["",".bak"]:
		check(FileAccess.get_file_as_string(slot.path+suffix)=="partial","do not overwrite bad copy")

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	expedition()
	old_trial()
	damage()
	for ext in ["",".bak",".records",".records.bak"]:
		if FileAccess.file_exists(slot.path+ext):DirAccess.remove_absolute(slot.path+ext)
	print("RECOVERY ",checks," checks, ",checkpoints," checkpoints, ",replays," replays, ",failed," failures")
	quit(1 if failed else 0)
