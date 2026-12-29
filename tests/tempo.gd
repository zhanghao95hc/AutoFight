extends SceneTree
const Strategy=preload("res://tests/route_strategy.gd")
const Act=preload("res://src/core/act_battle.gd")
var bad:=false
var file: FileAccess
func measure(input: Dictionary,n: int,c: int) -> void:
	for mode in ["regular","steady","twice","triple","fourfold"]:
		var cfg:=input.duplicate(true)
		if mode=="steady":
			for u in cfg.army:
				if u.id<100:
					u.cmd="C00"
		var sim:=Act.new(cfg)
		var boss:=sim.unit(101)
		var factor: int={"twice":2,"triple":3,"fourfold":4}.get(mode,1)
		boss.max_hp*=factor
		boss.hp=boss.max_hp
		while not sim.outcome:
			sim.step()
		var event:={"seed":n,"team":c,"mode":mode,"tick":sim.tick,"won":sim.outcome=="win"}
		for e in sim.events:
			if e.key in ["hit","death","cast"] and not event.has(e.key):
				event[e.key]=e.tick
			if e.key=="alert" and e.src==101 and "甲板" in e.msg:
				event.break_at=e.tick
		file.store_line(JSON.stringify(event))
		file.flush()

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	file=FileAccess.open("res://qa-output/tempo.jsonl",FileAccess.WRITE)
	for i in 18:
		var bot:=Strategy.new()
		bot.start(1+floori(i/3.0),i%3,false)
		var j:=bot.j
		while j.s.node!="B" or j.s.phase!="prep":
			if j.s.phase=="map":
				bot.route()
			elif j.s.phase=="prep":
				bot.prepare()
				j.deploy_lock()
				var sim:=Act.new(j.s.locked_battle)
				while not sim.outcome:
					sim.step()
				j.settle(sim)
				j.dismiss()
			elif j.s.phase=="reward":
				j.claim(bot.prize())
			else:
				quit(1)
				return
		bot.prepare()
		j.deploy_lock()
		measure(j.s.locked_battle,j.s.seed,j.s.contract)
	file.close()
	print("18 matched builds x 5 conditions complete")
	quit()
