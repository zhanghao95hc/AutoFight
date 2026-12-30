extends SceneTree
const Cases=preload("res://tests/p5_common.gd")
const Matrix=preload("res://tests/p5_matrix.gd")
const Grid=preload("res://src/core/grid.gd")
const Notes=preload("res://src/run/combat_notes.gd")
const DB=preload("res://src/core/chapter.gd")
const Advisor=preload("res://src/run/formation.gd")
const Experimental=preload("res://tests/p6_layout.gd")
var output: FileAccess
var failures:=0

class Shopper extends "res://tests/p5_matrix.gd".Buyer:
	var mode:=""
	func _score(code: String) -> int:
		if mode=="pairs" and not j.copies(code) and j.s.shop.count(code)<2:return -1
		if mode=="save" and j.s.node!="B" and j.s.stage>0 and j.s.gold<13:return -1
		return super._score(code)
	func prepare() -> Array:
		if mode=="pivot":
			for k in ["R13","R16","R01","R03","R05"]:
				if k in j.s.relics:
					policy={"R13":"thorns","R16":"guns","R01":"bones","R03":"bones","R05":"solo"}[k]
					break
		return super.prepare()

class Limit extends "res://src/run/journey.gd":
	var mode:=""
	func reroll() -> bool:
		if not s.free and s.node!="B":
			if mode=="save" and s.gold<15:return false
			if mode=="limit" and (s.roll>=1 or s.gold<16):return false
		return super.reroll()

func readout(b) -> Dictionary:
	var row:={"win":b.outcome=="win","tick":b.tick,"revives":0,"dead":0,"reflect":0,"distant":0,"derived_loss":0,"summoned":b.contract_count,"altar":b.altar}
	if b.broken_chain:failures+=1
	for u in b.units:
		if not u.enemy and not u.derived and u.hp==0:row.dead+=1
	for e in b.events:
		if e.key=="hit" and e.src and not b.unit(e.src).enemy and b.unit(e.dst).enemy:
			if e.skill=="reflect":row.reflect+=e.lost
			if e.get("from",Grid.NONE)!=Grid.NONE and e.has("to") and Grid.dist(e.from,e.to)>=4:row.distant+=e.lost
		if e.key=="death" and not b.unit(e.dst).enemy and b.unit(e.dst).derived:row.derived_loss+=1
		if e.get("revived",false):row.revives+=1
		if e.key=="death" and not b.unit(e.dst).enemy and not b.unit(e.dst).derived and not row.has("loss"):
			row.loss=[e.tick,e.msg,b.events[e.parent-1].msg]
	if b.hazards.bells:row.windows=Notes.windows(b)
	if b.boss_id:row.blocked=b.front_loss
	if b.hazards.dragon:row.breath=Notes.breaths(b)
	return row

func tweak(j,mode: String) -> Dictionary:
	# Legal operations on a fork. Never expose a simulated result to the buyer.
	var before: Dictionary=j.s
	j.s=before.duplicate(true)
	var ok:=true
	var units: Array=j.front()
	var plan: Array=Advisor.layout(units) if mode=="proposed" else Experimental.layout(units,mode)
	for i in units.size():
		var u: Dictionary=units[i]
		if plan[i][0]!=u.cell:ok=j.deploy(u.id,plan[i][0]) and ok
		ok=j.order(u.id,plan[i][1]) and ok
	if not ok:failures+=1
	var result=readout(Cases.finish(j.battle_data()))
	j.s=before
	return result

func campaign(n: int,c: int,extra: bool,mode: String) -> void:
	var p:=Shopper.new()
	var j:=Limit.new()
	p.j=j
	p.mode=mode
	j.mode=mode
	p.west=extra
	if mode in p.BUILDS or mode=="invert":p.policy=mode
	p.start(n,c,extra)
	var r:={"seed":n,"company":c,"extra":extra,"mode":mode,"stations":[],"events":[]}
	for i in 160:
		var ok:=true
		match j.s.phase:
			"map":ok=p.route()
			"cross":ok=j.cross()
			"reward":ok=j.claim(p.prize())
			"prep":
				var before: int=j.s.gold
				var rolls: int=j.s.roll
				var free: bool=j.s.free
				p.prepare()
				var item:={"node":"%d-%s"%[j.s.act,j.s.node],"gold":j.s.gold,"spend":before-j.s.gold,"roll":j.s.roll,"interest":j.s.income,"retry":j.s.attempt,"fire":j.s.fire,"free":j.s.free,"waiting":j.bench().size(),"policy":p.policy}
				item.rerolls=j.s.roll-rolls
				item.paid_rolls=maxi(0,item.rerolls-int(free))
				item.choices=p.actions.duplicate(true)
				item.pairs=DB.POOL.filter(func(code):return j.copies(code).size()==2)
				item.members=j.front().map(func(u):return [u.code+u.branch,u.star,u.cell,u.cmd,u.gear.duplicate()])
				if j.s.node=="B" and not j.s.attempt:
					if j.s.act==2 and mode in ["scan","frozen","confirm","release","primary"]:
						item.plans={}
						var choices: Array=Experimental.EXPERIMENTS if mode=="scan" else (["proposed","ranged"] if mode=="confirm" else ["proposed"])
						for candidate in choices:item.plans[candidate]=tweak(j,candidate)
					if mode in ["scan","frozen","confirm","release","primary"]:
						item.input=j.battle_data()
				ok=j.deploy_lock()
				if not ok:break
				var b=Cases.finish(j.s.locked_battle)
				item.merge(readout(b))
				item.interest=j.s.income
				r.stations.append(item)
				ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":
				r.won=j.s.phase=="won"
				r.relics=j.s.relics
				r.events=j.s.history.filter(func(h):return h.has("keepsake")).map(func(h):return h.keepsake)
				output.store_line(JSON.stringify(r))
				output.flush()
				return
			_:break
		if not ok:break
	failures+=1
	printerr("FAIL ",n," ",c," ",mode)

func _initialize() -> void:
	var a:=OS.get_cmdline_user_args()
	output=FileAccess.open(preload("res://tests/p6_output.gd").folder()+"study-%s-%s.jsonl"%[a[0],a[1]],FileAccess.WRITE)
	for n in range(int(a[1]),int(a[2])):
		for c in 3:
			for extra in [false,true]:
				campaign(n,c,extra,a[0].trim_prefix("final_"))
		print("SEED ",n," failures=",failures)
	output.close()
	print("P6 ",a[0]," ",a[1]," failures=",failures)
	quit(int(failures>0))
