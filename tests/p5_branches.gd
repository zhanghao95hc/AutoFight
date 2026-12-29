extends SceneTree

# One alternative progression choice per campaign. Select the opposite branch
# in a real merge, keep the other shop and order logic identical to P4.
const Cases=preload("res://tests/p5_common.gd")
class Alternative extends "res://tests/route_strategy.gd":
	var change: String
	func branch_for(code: String) -> String:
		var original:=super.branch_for(code)
		return ("B" if original=="A" else "A") if code==change else original

var attempts:=0
var failures:=0
var output: FileAccess

func path(seed_id: int,contract: int,extra: bool,code: String) -> void:
	var p:=Alternative.new()
	p.change=code
	p.start(seed_id,contract,extra)
	var j:=p.j
	var row: Dictionary={"seed":seed_id,"company":contract,"route":3 if extra else 0,"change":code,"branch":p.branch_for(code),"battles":[]}
	for step in 160:
		var ok:=true
		match j.s.phase:
			"map":ok=p.route()
			"cross":ok=j.cross()
			"reward":ok=j.claim(p.prize())
			"prep":
				p.prepare()
				var deployed: bool=j.front().any(func(u):return u.code==code and u.star>=2 and u.branch==row.branch)
				if not j.deploy_lock():break
				var b=Cases.finish(j.s.locked_battle)
				attempts+=1
				row.battles.append({"id":"%s-%s"%[j.s.act,j.s.node],"start":deployed,"gold":j.s.gold,"tick":b.tick,"won":b.outcome=="win","reason":b.events.back().msg})
				ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":
				row.won=j.s.phase=="won"
				output.store_line(JSON.stringify(row))
				output.flush()
				return
			_:break
		if not ok:break
	failures+=1
	printerr("FAIL ",seed_id," ",contract," ",code," ",j.s.phase)

func _init() -> void:
	var index:=int(OS.get_cmdline_user_args()[0])
	output=FileAccess.open("res://qa-output/p5/branches-%d.jsonl"%index,FileAccess.WRITE)
	for seed_id in [1,4,7,10,13,16,19,22,25,28]:
		for company in 3:
			for extra in [false,true]:
				for i in range(1+index*3,4+index*3):
					path(seed_id,company,extra,"U%02d"%i)
		print("BRANCH ",index," seed=",seed_id," attempts=",attempts)
	output.close()
	print("P5 BRANCH ",index," fights=",attempts," failures=",failures)
	quit(int(failures>0))
