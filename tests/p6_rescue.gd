extends SceneTree
const Cases=preload("res://tests/p5_common.gd")
const Matrix=preload("res://tests/p5_matrix.gd")
const DB=preload("res://src/core/chapter.gd")
const A=preload("res://src/run/after_action.gd")
var errors:=0
var file: FileAccess

func adjust(j,mode: String) -> bool:
	var lineup: Array=j.front()
	var hero: Dictionary=lineup[0]
	var ok:=true
	for i in lineup.size():
		var u: Dictionary=lineup[i]
		var reach: int=DB.Roster.STATS[u.code][5]
		match mode:
			"lanes","skirt":
				var order:=["D6","H6","B7","I7","C6","G7","A7","J7"] if mode=="lanes" else ["B6","I6","C7","H7","A6","J6","D8","G8"]
				if u.cell!=order[i]:ok=j.deploy(u.id,order[i]) and ok
			"rush":ok=j.order(u.id,"C04") and ok
			"cut":
				if reach==1:ok=j.order(u.id,"C04") and ok
			"guard":
				if reach==1 and u.id!=hero.id:ok=j.order(u.id,"C05",hero.id) and ok
			"gear":
				if u.gear and u.id!=hero.id and hero.gear.size()<2 and u.gear[0] not in hero.gear:
					ok=j.strip(u.id,0) and j.equip(hero.id,j.s.bag.size()-1) and ok
					break
	return ok

func attempt(j,mode: String) -> Dictionary:
	var copy: Dictionary=j.s
	j.s=copy.duplicate(true)
	var ok:=adjust(j,mode)
	var cfg: Dictionary=j.battle_data()
	var b=Cases.finish(cfg)
	var data:=A.inspect(b)
	var row:={"mode":mode,"plan":j.front().map(func(u):return [u.code,u.cell,u.cmd,u.gear.duplicate()]),"tick":b.tick,"win":b.outcome=="win","lost":data.lost,"cause":data.cause,"fire":j.s.fire,"gold":j.s.gold}
	if not ok or j.s.gold!=copy.gold:errors+=1
	j.s=copy
	return row

func run(n: int,c: int,west: bool,intervene:="") -> void:
	var r:={"intervention":intervene,"n":n,"company":c,"west":west,"trials":[]}
	var p:=Matrix.Buyer.new()
	p.west=west
	p.start(n,c,true)
	var j=p.j
	for step in 160:
		match j.s.phase:
			"map":assert(p.route())
			"prep":
				p.prepare()
				if intervene and j.s.act==3 and j.s.node=="X" and not j.s.attempt:
					var gold: int=j.s.gold
					if not adjust(j,intervene) or j.s.gold!=gold:errors+=1
				if j.s.act==3 and j.s.node in ["N3","X"]:
					var item:={"node":j.s.node,"attempt":j.s.attempt+1,"cases":[]}
					for mode in (["original","lanes","skirt","rush","cut","guard","gear"] if j.s.node=="X" and not j.s.attempt and c==1 and not intervene else ["original"]):
						item.cases.append(attempt(j,mode))
					r.trials.append(item)
				assert(j.deploy_lock())
				assert(j.settle(Cases.finish(j.s.locked_battle)))
			"reward":assert(j.claim(p.prize()))
			"cross":assert(j.cross())
			"report":assert(j.dismiss())
			"won","lost":
				r.won=j.s.phase=="won"
				file.store_line(JSON.stringify(r))
				return
			_:break
	errors+=1

func _initialize():
	file=FileAccess.open(preload("res://tests/p6_output.gd").folder()+"rescue_full.jsonl",FileAccess.WRITE)
	for n in [11,32,43,29,55]:
		for c in 3:run(n,c,n in [11,32,43])
		run(n,1,not n in [11,32,43])
		for mode in ["lanes","skirt","rush","cut","guard","gear"]:run(n,1,n in [11,32,43],mode)
		print("RESCUE ",n," errors=",errors)
	file.close()
	print("P6 RESCUE ",errors," failures")
	quit(int(errors>0))
