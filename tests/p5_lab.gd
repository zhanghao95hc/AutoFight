extends SceneTree
# Controlled probes, never used to select an outcome in the campaign itself.
const Matrix=preload("res://tests/p5_matrix.gd")
const Cases=preload("res://tests/p5_common.gd")
const Grid=preload("res://src/core/grid.gd")
const Notes=preload("res://src/run/combat_notes.gd")
var output: FileAccess
var errors:=0
var total:=0
var equipment:={}

func fight(input: Dictionary,wall:=false) -> Dictionary:
	var b:=Cases.Act.new(input)
	if wall:
		# One trial-only tile before the first decision. No alteration to the locked row.
		b.grid.tiles[Grid.cell("E5")]="wall"
	while not b.outcome and b.tick<1500:b.step()
	if b.broken_chain or not b.outcome:errors+=1
	total+=1
	var row:={"tick":b.tick,"win":b.outcome=="win","dead":b.units.filter(func(u):return not u.enemy and not u.derived and u.hp==0).size()}
	if b.hazards.dragon:row.breaths=Notes.breaths(b)
	if b.hazards.bells:row.windows=Notes.windows(b)
	return row

func team(j) -> Array:
	return j.front().map(func(u):return u.code+u.branch+str(u.star))

func gear_probes(j) -> void:
	var state: Dictionary=j.s
	var base: Dictionary={}
	for u in j.front():
		for i in u.gear.size():
			var id: String=u.gear[i]
			if equipment.has(id):continue
			equipment[id]=true
			if not base:base=fight(j.battle_data())
			j.s=state.duplicate(true)
			if not j.strip(u.id,i):errors+=1
			var item:={"kind":"gear","code":id,"node":state.act,"seed":state.seed,"company":state.contract,"user":u.code,"base":base,"empty":fight(j.battle_data())}
			for k in j.s.bag.size():
				var other: String=j.s.bag[k]
				if other!=id and j.equip(u.id,k):
					item.alternative=other
					item.swap=fight(j.battle_data())
					break
			j.s=state
			output.store_line(JSON.stringify(item))

func dragon(j,extra: bool) -> void:
	var state: Dictionary=j.s
	var record:={"kind":"dragon","seed":state.seed,"company":state.contract,"extra":extra}
	for mode in ["line","space"]:
		j.s=state.duplicate(true)
		var team: Array=j.front()
		for i in team.size():
			var dest:=char(66+i)+("6" if mode=="line" else str(6+i%3))
			if team[i].cell!=dest and not j.deploy(team[i].id,dest):errors+=1
		var cfg: Dictionary=j.battle_data()
		record[mode]=fight(cfg)
		record[mode+"_wall"]=fight(cfg,true)
	j.s=state
	output.store_line(JSON.stringify(record))

func run(number: int,company: int,extra: bool,mode: String) -> void:
	var p:=Matrix.Buyer.new()
	p.west=extra
	p.start(number,company,extra)
	if mode=="pivot":p.policy="thorns"
	if mode=="star":p.favorite="U01"
	var j:=p.j
	var log:={"kind":mode,"seed":number,"company":company,"extra":extra,"teams":[],"rewards":[],"swaps":0}
	for step in 150:
		var ok:=true
		match j.s.phase:
			"map":ok=p.route()
			"cross":
				ok=j.cross()
				if mode=="pivot":p.policy="bones"
			"reward":
				var choice:=p.prize()
				log.rewards.append(j.s.candidates[j.s.node][choice])
				ok=j.claim(choice)
			"prep":
				p.prepare()
				if j.s.node=="B":
					log.teams.append(team(j))
					if mode=="control":
						gear_probes(j)
						if j.s.act==3:dragon(j,extra)
				if not j.deploy_lock():break
				var b=Cases.finish(j.s.locked_battle)
				total+=1
				ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":
				log.swaps=p.swaps
				log.won=j.s.phase=="won"
				output.store_line(JSON.stringify(log))
				output.flush()
				return
			_:break
		if not ok:break
	errors+=1
	printerr("FAIL ",number," ",mode," ",company," ",j.s.phase)

func _init():
	var args:=OS.get_cmdline_user_args()
	var index:=int(args[0])
	output=FileAccess.open("res://qa-output/p5/lab-%d.jsonl"%index,FileAccess.WRITE)
	for seed_id in [1+index,5+index,31+index,35+index]:
		for company in 3:
			for extra in [false,true]:
				run(seed_id,company,extra,"control")
				if seed_id<=4:run(seed_id,company,extra,"pivot")
		if seed_id<=4:run(seed_id,0,true,"star")
		print("LAB SEED ",seed_id," fights=",total)
	output.close()
	print("LAB ",index," fights=",total," errors=",errors)
	quit(int(errors>0))
