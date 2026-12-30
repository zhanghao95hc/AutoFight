extends SceneTree
# Compare both production rules on identical saved inputs.
const Act=preload("res://src/core/act_battle.gd")
const Advisor=preload("res://src/run/formation.gd")
func integerize(x):
	if x is Dictionary:
		for k in x:x[k]=integerize(x[k])
	elif x is Array:
		for i in x.size():x[i]=integerize(x[i])
	elif x is float:return int(x)
	return x

func fight(cfg: Dictionary,variant: bool) -> Array:
	var b:=Act.new(cfg)
	b.hazards.declining=variant
	while not b.outcome and b.tick<1500:b.step()
	return [b.tick,b.outcome=="win",b.events.filter(func(e):return e.get("revived",false)).size(),b.units.filter(func(u):return not u.enemy and not u.derived and u.hp==0).size()]

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var name:=preload("res://tests/p6_output.gd").folder()+"study-"+args[0]+"-"+args[1]
	var file:=FileAccess.open(name+".jsonl",FileAccess.READ)
	var output:=FileAccess.open(name+".lab",FileAccess.WRITE)
	var count:=0
	var errors:=0
	while file.get_position()<file.get_length():
		var d: Dictionary=integerize(JSON.parse_string(file.get_line()))
		for t in d.stations:
			if not t.has("plans"):continue
			for kind in ["original","proposed"]:
				var expected: Dictionary=t if kind=="original" else t.plans.proposed
				var cfg: Dictionary=t.input.duplicate(true)
				if kind=="proposed":
					var team: Array=[]
					for u in t.members:
						for unit in cfg.army:
							if unit.cell==u[2]:team.append(unit)
					var plan:=Advisor.layout(team)
					for i in team.size():
						team[i].cell=plan[i][0]
						team[i].cmd=plan[i][1]
				var start: Array=[expected.tick,expected.win,expected.revives,expected.dead]
				var old:=fight(cfg,false)
				var current:=fight(cfg,true)
				if start!=(current if args[0] in ["primary","release"] else old):errors+=1
				output.store_line(JSON.stringify([d.seed,d.company,d.extra,kind,old,current]))
				count+=1
	file.close()
	output.close()
	print("P6 BELLS ",args," rows=",count," failures=",errors)
	quit(int(errors>0 or not count))
