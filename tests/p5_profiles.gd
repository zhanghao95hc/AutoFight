extends SceneTree

# Supplemental observations for GDD 14.2. No synthetic shops or granted relics.
const Matrix=preload("res://tests/p5_matrix.gd")
const Cases=preload("res://tests/p5_common.gd")
const Grid=preload("res://src/core/grid.gd")
var file: FileAccess
var failures:=0
var battles:=0

func bump(stats: Dictionary,key: String,amount:=1) -> void:
	stats[key]=stats.get(key,0)+amount

func tally(b,stats: Dictionary) -> void:
	for e in b.events:
		var actor=b.unit(e.src)
		var target=b.unit(e.dst)
		match e.key:
			"teleport":bump(stats,"returns")
			"spawn":
				if actor and not actor.enemy:bump(stats,"spawns")
			"death":
				if not target.enemy:bump(stats,"pet_lost" if target.derived else "casualties")
			"alert":
				if "召唤失败" in e.msg or "骨卒已达" in e.msg:bump(stats,"blocked")
			"guard":
				if actor and not actor.enemy:bump(stats,"guards")
			"shield":
				if target and not target.enemy and e.skill=="U10":bump(stats,"area_shields")
				if "过量" in e.msg:bump(stats,"overheal")
			"hit":
				if not actor or actor.enemy:continue
				if e.skill in ["reflect","shatter","thaw","alchemy","follow"]:bump(stats,e.skill,e.lost)
				if actor.code in ["U08","U03"] and e.get("from",Grid.NONE)!=Grid.NONE and Grid.dist(e.from,e.to)>=4 and e.lost:
					bump(stats,"long_shots")
					bump(stats,"long_damage",e.lost)
				if actor.code in ["U05","U12"] and target.code in ["E02","E05","E06","E08","E14"] and e.lost:bump(stats,"backline")
	for u in b.units:
		if u.enemy:continue
		if u.next_formation>0:bump(stats,"r10_users")
		if u.healed:bump(stats,"heals",u.healed)
	bump(stats,"bones",b.contract_count)
	bump(stats,"altar",b.altar)

func observe(number: int,c: int,extra: bool,mode: String) -> void:
	var p:=Matrix.Buyer.new()
	p.west=extra
	p.policy=mode
	p.start(number,c,extra)
	var j:=p.j
	var core: Dictionary=p.BUILDS[mode]
	var row:={"mode":mode,"company":c,"extra":extra,"seed":number,"battles":[],"effects":{}}
	for step in 165:
		var ok:=true
		match j.s.phase:
			"map":ok=p.route()
			"reward":ok=j.claim(p.prize())
			"cross":ok=j.cross()
			"prep":
				p.prepare()
				var node:={"id":str(j.s.act)+"-"+j.s.node,"gold":j.s.gold,"fire":j.s.fire}
				if mode=="solo" and "R05" in j.s.relics and j.front().size()==j.cap() and j.bench().size()<8:
					var drop: Dictionary={}
					for u in j.front():
						if u.code not in core and (not drop or u.star<drop.star):drop=u
					if drop:
						var original=Cases.finish(j.battle_data())
						node.full={"won":original.outcome=="win","tick":original.tick}
						assert(j.deploy(drop.id,""))
				if mode in ["strike","chain"]:
					for u in j.front():
						if u.code in core:assert(j.order(u.id,"C04" if mode=="strike" else "C03"))
				if mode=="guns":
					for u in j.front():
						if u.code!="U01":continue
						for v in j.front():
							if v.code=="U08":
								assert(j.order(u.id,"C05",v.id))
								break
				if not j.deploy_lock():break
				var b=Cases.finish(j.s.locked_battle)
				battles+=1
				tally(b,row.effects)
				node.n=j.front().size()
				node.tick=b.tick
				node.won=b.outcome=="win"
				if not node.won:node.reason=b.events.back().msg
				row.battles.append(node)
				ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":
				row.won=j.s.phase=="won"
				row.team=j.front().map(func(u):return u.code+u.branch)
				row.relics=j.s.relics
				row.formed=core.keys().all(func(code):return code+core[code] in row.team)
				file.store_line(JSON.stringify(row))
				file.flush()
				return
			_:break
		if not ok:break
	failures+=1
	printerr("FAIL ",number," ",mode," ",c," ",j.s.phase)

func _init() -> void:
	var index:=int(OS.get_cmdline_user_args()[0])
	var number: int=[1,4,7,31][index]
	file=FileAccess.open("res://qa-output/p5/profiles-%d.jsonl"%index,FileAccess.WRITE)
	for mode in Matrix.Buyer.BUILDS:
		for c in 3:
			for extra in [false,true]:observe(number,c,extra,mode)
		print("BUILD ",mode," battles=",battles)
	file.close()
	print("P5 PROFILES ",index," fights=",battles," failures=",failures)
	quit(int(failures>0))
