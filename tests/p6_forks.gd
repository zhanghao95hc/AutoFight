extends SceneTree

# Hold every route decision except the second-act fork constant. Compare
# alternate boss plans on a private copy and never feed results to the buyer.
const Player=preload("res://tests/p6_matrix.gd").Shopper
const Cases=preload("res://tests/p5_common.gd")
const DB=preload("res://src/core/chapter.gd")
var output: FileAccess
var errors:=0

func observe(b) -> Dictionary:
	if b.broken_chain:errors+=1
	var row:={"tick":b.tick,"win":b.outcome=="win","silenced":[],"barrels":[],"casualties":0,"front":b.front_loss,"breath":0,"oil":[0,0]}
	for e in b.events:
		if e.key=="death" and not b.unit(e.dst).enemy and not b.unit(e.dst).derived:row.casualties+=1
		if e.key=="control" and "沉默" in e.msg:row.silenced.append([e.tick,e.dst,e.msg])
		if e.key=="blast":row.barrels.append([e.tick,e.src,e.msg])
		if e.key=="hit" and e.skill=="barrel":row.oil[int(b.unit(e.dst).enemy)]+=e.lost
		if e.key=="hit" and e.skill=="breath":row.breath+=e.lost
	return row

func experiment(j,mode: String) -> Dictionary:
	var real: Dictionary=j.s
	j.s=real.duplicate(true)
	var team: Array=j.front()
	var ok:=true
	match mode:
		"auto","flank":
			var side:=false
			for u in team:
				var melee: bool=DB.Roster.STATS[u.code][5]==1
				var cmd:="C00"
				if mode=="flank":
					if melee:cmd="C01"
					elif not side:
						cmd="C04"
						side=true
				ok=j.order(u.id,cmd) and ok
		"short":
			if j.bench().size()>=8:
				j.s=real
				return {}
			ok=j.deploy(team.back().id,"")
		"reserve":
			var spare: Array=j.bench().filter(func(u):return u.star==1)
			var active: Array=team.filter(func(u):return u.star>1)
			if not spare or not active:
				j.s=real
				return {}
			var order: String=active.back().cmd
			ok=j.deploy(spare.back().id,active.back().cell) and j.order(spare.back().id,order)
	var result:={}
	if ok and j.s.gold==real.gold and j.deploy_lock():
		result=observe(Cases.finish(j.s.locked_battle))
		result.army=j.s.locked_battle.army
		result.gold=j.s.gold
	else:errors+=1
	j.s=real
	return result

func voyage(n: int,c: int,west: bool,pivot: bool) -> void:
	var p:=Player.new()
	p.mode="pivot" if pivot else "control"
	p.start(n,c,false)
	var j=p.j
	var r:={"seed":n,"contract":c,"fork":"B" if west else "A","pivot":pivot,"stops":{},"comparisons":{}}
	for step in 160:
		var ok:=true
		match j.s.phase:
			"map":
				p.west=west and j.s.act==2
				ok=p.route()
			"cross":ok=j.cross()
			"reward":
				var k:=p.prize()
				if j.s.act==2 and j.s.node.begins_with("N2"):r.prize=j.s.candidates[j.s.node][k]
				ok=j.claim(k)
			"prep":
				# Standard buyers arrive without a spare. On a private copy buy
				# one actual offer, then field it on only one side of the pair.
				if j.s.node=="B" and j.s.act==3 and j.s.attempt==0 and not pivot and not west:
					var before: Dictionary=j.s
					j.s=before.duplicate(true)
					if j.buy(0):
						for u in j.front():
							if not j.order(u.id,"C02"):errors+=1
						r.comparisons.reserve=experiment(j,"reserve")
						if r.comparisons.reserve:
							r.comparisons.regular=experiment(j,"regular")
					j.s=before
				p.prepare()
				var act: int=j.s.act
				var node: String=j.s.node
				var first: bool=j.s.attempt==0
				if node=="B" and first and not pivot and not west:
					var variants: Array=["auto","flank"] if act==1 else (["short"] if act==3 else [])
					for mode in variants:r.comparisons[mode]=experiment(j,mode)
				ok=j.deploy_lock()
				if not ok:break
				var b=Cases.finish(j.s.locked_battle)
				if first and (act==2 or node=="B"):
					var row:=observe(b)
					row.team=j.s.locked_battle.army
					row.gold=j.s.gold
					row.actions=p.actions.duplicate(true)
					row.policy=p.policy
					row.relics=j.s.relics.duplicate()
					r.stops["%d-%s"%[act,node]]=row
				ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":
				r.won=j.s.phase=="won"
				output.store_line(JSON.stringify(r))
				output.flush()
				return
			_:break
		if not ok:break
	errors+=1

func _initialize() -> void:
	var first:=int(OS.get_cmdline_user_args()[0])
	output=FileAccess.open(preload("res://tests/p6_output.gd").folder()+"forks-%d.jsonl"%first,FileAccess.WRITE)
	for n in range(first,first+2):
		for c in 3:
			for pivot in [false,true]:
				for west in [false,true]:voyage(n,c,west,pivot)
		print("FORK ",n," errors=",errors)
	output.close()
	print("P6 FORKS ",first," errors=",errors)
	quit(int(errors>0))
