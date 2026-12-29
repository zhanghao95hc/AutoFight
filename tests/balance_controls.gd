extends SceneTree

# GDD 18.2. Match the exact same paid roster against both rule sets, then
# change one planning decision at a time. Never write to a player slot.
const Strategy=preload("res://tests/route_strategy.gd")
const Act=preload("res://src/core/act_battle.gd")
const DB=preload("res://src/core/chapter.gd")
var log_file: FileAccess
var failed:=0
var comparisons:=0
var solutions: Dictionary={}
var current_contract:=-1

func check(value: bool,label: String) -> void:
	if not value:
		failed+=1
		printerr("FAIL ",label)

func play(data: Dictionary):
	var b:=Act.new(data)
	while not b.outcome and b.tick<1500:
		b.step()
	check(b.outcome!="" and not b.broken_chain,"terminated")
	return b

func sample(label: String,data: Dictionary,sim=null) -> void:
	var b=sim if sim else play(data)
	var row:={"plan":label,"contract":current_contract,"seed":data.seed,"act":data.region,"node":data.node,"tick":b.tick,
		"result":b.outcome,"stops":b.hazards.stops,"front_loss":b.front_loss,"guards":0,"breath":0,
		"hit":null,"active":null,"death":null,"casualties":0}
	for e in b.events:
		if e.key=="hit" and row.hit==null:row.hit=e.tick
		if e.key=="death" and row.death==null:row.death=e.tick
		if e.key=="cast" and row.active==null and not b.unit(e.src).enemy and not b.unit(e.src).derived:
			row.active=e.tick
		if e.key=="guard":row.guards+=1
		if e.key=="alert" and e.skill=="breath" and not b.unit(e.dst).derived:row.breath+=1
	for u in b.units:
		if not u.enemy and not u.derived and not u.hp:row.casualties+=1
	log_file.store_line(JSON.stringify(row))
	if label in ["bounty_C00","bounty_C03"]:check(b.outcome=="loss","3-X baseline")
	if label in ["bounty_C01","bounty_C02","bounty_C04"]:check(b.outcome=="win","3-X recovery")
	if label=="guard":check(row.guards>0,"guard triggered")
	if label not in ["current","legacy"]:
		print(label," ",data.seed," ",b.outcome," ",b.tick," losses ",row.casualties," guards ",row.guards," breath ",row.breath," stops ",row.stops)
		if data.node=="B" and label!="auto" and b.outcome=="win":
			solutions[label]=true
	comparisons+=1

func bosses(j) -> void:
	var base: Dictionary=j.s.duplicate(true)
	for variant in 2:
		j.s=base.duplicate(true)
		var team: Array=j.front()
		var leader: int=team[0].id
		for i in team.size():
			var u=team[i]
			match j.s.act:
				1:
					var melee: bool=DB.Roster.STATS[u.code][5]==1
					check(j.order(u.id,"C04" if melee==(variant==0) else "C00"),"flank orders")
				2:
					if variant==0:
						check(j.order(u.id,"C02"),"split")
					else:
						check(j.order(u.id,"C03" if not i else "C06",0 if not i else leader),"focus")
				3:
					var cells:=["B6","I6","D7","G7","A8","J8","C8","H8"] if not variant else ["B6","C6","D6","E6","F6","G6","H6","I6"]
					if u.cell!=cells[i]:
						check(j.deploy(u.id,cells[i]),"dragon formation")
		var labels: Array=[["melee_flank","archer_flank"],["split","focus"],["staggered","line"]]
		sample(labels[j.s.act-1][variant],j.battle_data())
	j.s=base.duplicate(true)
	for member in j.front():
		check(j.order(member.id,"C00"),"independent")
	sample("auto",j.battle_data())
	j.s=base

func route(n: int,contract: int,extra: bool) -> void:
	current_contract=contract
	var bot:=Strategy.new()
	bot.start(n,contract,extra)
	var j=bot.j
	for i in 110:
		match j.s.phase:
			"map":check(bot.route(),"route")
			"cross":check(j.cross(),"cross")
			"reward":check(j.claim(bot.prize()),"claim")
			"prep":
				bot.prepare()
				if j.s.node=="B":bosses(j)
				check(j.deploy_lock(),"lock")
				var data: Dictionary=j.s.locked_battle
				var old:=data.duplicate(true)
				for field in ["tuning","rules","content"]:old.erase(field)
				var b=play(data)
				sample("legacy",old)
				sample("current",data,b)
				check(j.settle(b),"settlement")
			"report":check(j.dismiss(),"dismiss")
			"won":return
			_:break
	check(false,"complete "+str(n))

# Recreate the failed full-bounty run up to the exact deployment step.
func bounty() -> void:
	current_contract=1
	var bot:=Strategy.new()
	bot.start(11,current_contract,true)
	var j=bot.j
	for step in 110:
		match j.s.phase:
			"map":check(bot.route(),"map")
			"reward":check(j.claim(bot.prize()),"reward")
			"cross":check(j.cross(),"cross")
			"report":check(j.dismiss(),"retry")
			"prep":
				bot.prepare()
				if j.s.act==3 and j.s.node=="X":
					var base: Dictionary=j.s.duplicate(true)
					for command in ["C00","C01","C02","C03","C04"]:
						j.s=base.duplicate(true)
						for u in j.front():check(j.order(u.id,command),"orders")
						sample("bounty_"+command,j.battle_data())
					return
				check(j.deploy_lock(),"lock")
				check(j.settle(play(j.s.locked_battle)),"settle")
			_:break
	check(false,"reach 3-X")

func isolated() -> void:
	# Controlled equipment-free fixtures, separate from the three paid campaigns.
	var j:=Strategy.Journey.new()
	j.begin(17)
	j.s.stage=1
	j._options()
	j.enter("N2A")
	j.deploy(1,"B6")
	j._add("U04","I7")
	for u in j.front():j.order(u.id,"C04")
	sample("push",j.battle_data())
	j.order(1,"C05",3)
	sample("guard",j.battle_data())
	j.order(1,"C01")
	sample("hold",j.battle_data())
	j.order(1,"C04")
	sample("flank",j.battle_data())
	j.s.stage=3
	j._options()
	j.enter("N3")
	j._add("U06","G7")
	sample("heal",j.battle_data())
	j.find(5).code="U07"
	sample("damage",j.battle_data())
	j.s.relics=["R05"]
	sample("full",j.battle_data())
	j.deploy(5,"")
	sample("short",j.battle_data())

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	log_file=FileAccess.open("res://qa-output/controls.jsonl",FileAccess.WRITE)
	isolated()
	route(4,0,false)
	route(4,1,false)
	route(7,2,true)
	bounty()
	check(solutions.size()==6,"two wins per boss with different plans "+str(solutions))
	log_file.close()
	print("CONTROLS ",comparisons," samples, ",failed," failures")
	quit(1 if failed else 0)
