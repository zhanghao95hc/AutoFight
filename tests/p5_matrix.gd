extends SceneTree

# All campaigns go through Journey. Only the isolated cap experiment overrides
# encounter limits. No edited rosters, synthetic gold or manual reward rolls.
const Cases=preload("res://tests/p5_common.gd")
const Notes=preload("res://src/run/combat_notes.gd")
const DB=preload("res://src/core/chapter.gd")
const Grid=preload("res://src/core/grid.gd")

class AltJourney extends "res://src/run/journey.gd":
	var policy:=""
	func encounter(key: String="") -> Array:
		if policy=="caps":return encounter_for(CAP_TRIAL,s.act,key if key else s.node)
		return super.encounter(key)
	func reroll() -> bool:
		if policy=="natural":return false
		return super.reroll()

class Buyer extends "res://tests/route_strategy.gd":
	const BUILDS={
		"thorns":{"U01":"A","U10":"B"},
		"guns":{"U08":"A","U03":"A","U01":"B"},
		"bones":{"U11":"A","U12":"B"},
		"pets":{"U06":"A","U11":"A","U08":"B"},
		"solo":{"U02":"B"},
		"frost":{"U09":"A","U07":"B"},
		"strike":{"U05":"A","U12":"A"},
		"chain":{"U02":"B","U04":"B"},
		"time":{"U09":"A","U10":"A"},
		"heal":{"U06":"B","U11":"B","U01":"A"}}
	const PREFER={"thorns":["R13","I03","I01"],"guns":["R16","I08","I17"],"bones":["R01","R03","I12"],
		"pets":["I12"],"solo":["R05","I04"],"frost":["R09","I08"],"strike":["I19"],
		"chain":["I07","R10"],"time":["R04","R21"],"heal":["R07","I11","R17"]}
	var policy:=""
	var west:=false
	var swaps:=0

	func fork() -> String:return "N2B" if west else "N2A"

	func branch_for(code: String) -> String:
		if policy=="invert":return "A" if super.branch_for(code)=="B" else "B"
		if code in BUILDS.get(policy,{}):return BUILDS[policy][code]
		return super.branch_for(code)

	func _score(code: String) -> int:
		if policy=="skip6" and code=="U06" or policy=="skip11" and code=="U11":return -1
		if policy=="starter" and code in ["U06","U11"] and not (j.s.contract==1 and code=="U06" and not j.copies(code,2)):return -1
		var rank:=super._score(code)
		if policy=="neutral" and code in ["U06","U11"]:return rank-24
		if policy in BUILDS and code in BUILDS[policy] and not j.copies(code,2) and not j.copies(code,3):return 950+j.copies(code).size()
		return rank

	func prize() -> int:
		var offers: Array=j.s.candidates[j.s.node]
		for code in PREFER.get(policy,[]):
			if code in offers:return offers.find(code)
		return super.prize()

	func prepare() -> Array:
		var actions_done:=super.prepare()
		if not policy in BUILDS:return actions_done
		var core: Dictionary=BUILDS[policy]
		for u in j.bench():
			if u.code not in core:continue
			var old: Dictionary={}
			for f in j.front():
				if f.code==u.code:
					old=f if f.star<u.star else {}
					break
				if f.code not in core and (not old or f.star<old.star):old=f
			if old and j.deploy(u.id,old.cell):
				swaps+=1
				j.order(u.id,"C02" if j.s.node=="B" and j.s.act>1 else "C04" if j.s.node=="B" else "C00")
		for code in core:
			if j.copies(code).size() and not j.copies(code,2):
				j.s.bounty=code
				break
		return actions_done

var file: FileAccess
var failures:=0
var fights:=0
var variants:=0
var export_cases:=false

func trial(j,mode: String) -> Dictionary:
	var original: Dictionary=j.s
	j.s=original.duplicate(true)
	var team: Array=j.front()
	var lead: int=team[0].id
	var ok:=true
	for i in team.size():
		var u: Dictionary=team[i]
		var range_n: int=DB.Roster.STATS[u.code][5]
		var order: String=u.cmd
		var ward:=0
		var dest:=""
		match mode:
			"ranged":order="C04" if range_n>1 else "C00"
			"hybrid":order="C04" if range_n>1 else "C01"
			"split":
				dest=["C6","H6","B6","I6","C7","H7","D7"][i]
				order="C01" if range_n>=4 else "C02"
			"finish":
				order="C03" if i==0 or range_n<3 else "C06"
				ward=lead if order=="C06" else 0
			"wings":
				dest=["C6","H6","B6","I6","C7","H7","D7"][i]
			"line","space":
				var col:=char(66+i)
				dest=col+("6" if mode=="line" else str(6+i%3))
			"guard":
				dest=["E6","F6","B7","I7","C8","H8","D6","G6"][i]
				order="C00" if range_n<3 else "C02"
		if dest and u.cell!=dest:ok=j.deploy(u.id,dest) and ok
		ok=j.order(u.id,order,ward) and ok
	if not ok:failures+=1
	var cfg: Dictionary=j.battle_data()
	var b=Cases.finish(cfg)
	var row:=summary(b)
	if export_cases:row.input=cfg
	j.s=original
	variants+=1
	return row

func summary(b) -> Dictionary:
	var row:={"tick":b.tick,"won":b.outcome=="win","lost":b.units.filter(func(u):return not u.enemy and not u.derived and u.hp==0).size()}
	if b.broken_chain:failures+=1
	if not row.won:row.reason=b.events.back().msg
	if b.boss_id:
		row.blocked=b.front_loss
		row.side=-1
		for e in b.events:
			if e.key=="hit" and e.dst==b.boss_id and e.get("from",Grid.NONE).y in range(3):
				row.side=e.tick
				break
	if b.hazards.bells:
		row.stops=b.hazards.stops
		row.revive=b.events.filter(func(e):return e.get("revived",false)).size()
		row.first=-1
		for e in b.events:
			if e.has("stop_hp"):
				row.first=e.tick
				break
	if b.hazards.dragon:row.breaths=Notes.breaths(b)
	return row

func play(number: int,c: int,route: int,mode: String) -> void:
	var p:=Buyer.new()
	p.west=bool(route&1)
	p.policy=mode
	var j:=AltJourney.new()
	j.policy=mode
	p.j=j
	p.start(number,c,route>=2)
	var record:={"seed":number,"company":c,"route":route,"mode":mode,"battles":[],"branches":{},"interest":0,"gear":{},"reflect":0,"bones":0,"altar":0,"ranged":0}
	export_cases=mode=="base" and number in [1,4,7,11,17,31,43] and route in [0,3]
	for step in 140:
		var ok:=true
		match j.s.phase:
			"map":
				if mode=="mixed" and j.s.stage==2 and j.equipment():
					ok=j.forge(0)
				elif mode=="mixed" and j.s.stage==4:
					ok=j.enter("X") if j.s.act==2 else j.visit("skip")
				elif mode=="mixed" and j.s.stage==1:
					ok=j.enter("N2A" if j.s.act==2 else "N2B")
				else:ok=p.route()
			"forge":ok=j.recast(0)
			"cross":ok=j.cross()
			"reward":ok=j.claim(p.prize())
			"prep":
				p.prepare()
				var node: String=str(j.s.act)+"-"+j.s.node
				var info:={"id":node,"n":j.front().size(),"gold":j.s.gold,"stars":0,"fire":j.s.fire,"roll":j.s.roll,"attempt":j.s.attempt+1}
				if j.s.node=="B":
					info.purchases=p.purchases.duplicate()
					info.rolls=p.actions.filter(func(a):return a[0]=="roll").size()
					info.cost=3*p.purchases.size()+2*maxi(0,info.rolls-int("R23" in j.s.relics and not j.s.attempt))
				for u in j.front():
					if u.star>=2:
						info.stars+=1
						record.branches[u.code+u.branch]=true
					for item in u.gear:record.gear[item]=true
				if mode=="base" and route in [0,3] and j.s.node=="B":
					for variant in [["ranged","hybrid"],["split","finish","wings"],["line","space","guard"]][j.s.act-1]:
						info[variant]=trial(j,variant)
				if not j.deploy_lock():break
				var b=Cases.finish(j.s.locked_battle)
				fights+=1
				if export_cases and j.s.node=="B":info.input=j.s.locked_battle
				info.merge(summary(b))
				if mode in Buyer.BUILDS:
					record.bones+=b.contract_count
					record.altar+=b.altar
					for e in b.events:
						if e.key!="hit" or not e.src or b.unit(e.src).enemy:continue
						if e.skill=="reflect":record.reflect+=e.lost
						if e.get("from",Grid.NONE)!=Grid.NONE and "to" in e and Grid.dist(e.from,e.to)>=4:record.ranged+=e.lost
				ok=j.settle(b)
				if info.won and j.encounter()[4]:record.interest+=j.s.income
				info.after=j.s.gold
				record.battles.append(info)
			"report":ok=j.dismiss()
			"won","lost":
				record.won=j.s.phase=="won"
				record.swaps=p.swaps
				record.team=j.front().map(func(u):return u.code+u.branch)
				record.relics=j.s.relics
				file.store_line(JSON.stringify(record))
				file.flush()
				return
			_:break
		if not ok:break
	failures+=1
	printerr("FAIL ",number," ",mode," ",c," ",route," ",j.s.phase)

func _init():
	print("CONTENT ",Cases.Bot.Journey.RULES," ",Cases.Bot.Journey.content_id()," legacy=",Cases.Bot.Journey.legacy_id())
	var args:=OS.get_cmdline_user_args()
	var begin:=int(args[0])
	var end:=int(args[1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output/p5"))
	file=FileAccess.open("res://qa-output/p5/matrix-%03d.jsonl"%begin,FileAccess.WRITE)
	for seed_id in range(begin,end):
		for c in 3:
			for r in 4:
				play(seed_id,c,r,"base")
				play(seed_id,c,r,"caps")
				if seed_id<=30 and (seed_id-1)%3==0 and r in [0,3]:
					for mode in ["neutral","skip6","skip11","starter","invert","natural","thorns","guns","bones","mixed"]:play(seed_id,c,r,mode)
		print("SEED ",seed_id," battles=",fights," variants=",variants)
	file.close()
	print("P5 MATRIX ",begin,"..",end," fights=",fights," probes=",variants," failures=",failures)
	quit(int(failures>0))
