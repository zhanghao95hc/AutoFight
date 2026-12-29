extends SceneTree
const Strategy=preload("res://tests/route_strategy.gd")
const Act=preload("res://src/core/act_battle.gd")
var bad:=false
var file: FileAccess
var legacy:=false

func play(n: int,c: int,extra: bool) -> void:
	var bot:=Strategy.new()
	bot.start(n,c,extra)
	var j=bot.j
	if legacy:
		j.s.rules=Strategy.Journey.LEGACY
		j.s.content=Strategy.Journey.legacy_id()
	var record:={"rules":j.s.rules,"content":j.s.content,"seed":n,"contract":c,"extra":extra,"battles":[]}
	for i in 110:
		var ok:=true
		match j.s.phase:
			"map":ok=bot.route()
			"cross":ok=j.cross()
			"reward":ok=j.claim(bot.prize())
			"prep":
				var before: int=j.s.fire
				var budget: int=j.s.gold
				var moves:=bot.prepare()
				if j.s.act==1 and j.s.node=="B" and j.s.attempt==0:
					record.early=j.front().any(func(u):return u.star>=2) and not j.links().is_empty()
				ok=j.deploy_lock()
				var b=Act.new(j.s.locked_battle)
				while not b.outcome and b.tick<1500:
					b.step()
				if not b.outcome or b.broken_chain:
					bad=true
					printerr("FAIL combat ",n," ",c," ",j.s.token)
					return
				ok=ok and j.settle(b)
				var info:={"node":str(j.s.act)+"-"+j.s.node,"attempt":j.s.attempt,"gold":j.s.gold,
					"moves":moves,"purchases":bot.purchases,"budget":budget,"fire_before":before,"fire":j.s.fire,
					"casualties":j.s.history.back().casualties,"links":j.links(),"chain_limit":b.broken_chain,
					"shop":j.s.shop.duplicate(), "unaffordable":j.cap()>j.front().size() and j.s.gold<3 and j.bench().is_empty(),
					"gaps":j.cap()-j.front().size(),"result":b.outcome,"tick":b.tick}
				for e in b.events:
					if e.key=="cast" and not info.has("active") and not b.unit(e.src).enemy and not b.unit(e.src).derived:
						info.active=e.tick
					if e.key in ["cast","hit","death"] and not info.has(e.key):
						info[e.key]=e.tick
				record.battles.append(info)
			"report":ok=j.dismiss()
			"lost","won":
				record.result=j.s.phase
				record.team=j.s.army
				record.relics=j.s.relics
				file.store_line(JSON.stringify(record))
				file.flush()
				print(n," ",c," ",extra," ",j.s.phase," ",j.s.act,"-",j.s.node," ",j.s.history.size()," fire ",j.s.fire)
				return
			_:ok=false
		if not ok:
			break
	printerr("FAIL route ",n," ",c," ",j.s.phase," ",j.s.node)
	bad=true

func _init() -> void:
	var args:=OS.get_cmdline_user_args()
	var begin:=int(args[0]) if args else 0
	var end:=int(args[1]) if args.size()>1 else 180
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	legacy="--legacy" in args
	file=FileAccess.open("res://qa-output/%s-%03d.jsonl"%["legacy" if legacy else "p4-seeds",begin],FileAccess.WRITE)
	for i in range(begin,end):
		play(1+floori(i/6.0),floori(i/2.0)%3,i%2==1)
	file.close()
	quit(1 if bad else 0)
