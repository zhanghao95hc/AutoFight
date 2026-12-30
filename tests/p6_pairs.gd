extends SceneTree
# Play both branch choices from a genuine pre-purchase state. Compare only
# identical locked rosters, items, commands and cash differing in one branch.
const Cases=preload("res://tests/p5_common.gd")
const Buyer=preload("res://tests/p5_matrix.gd").Buyer
class Mirror extends Buyer:
	func branch_for(code: String) -> String:
		var choice:=super.branch_for(code)
		return ("B" if choice=="A" else "A") if code==favorite else choice

var errors:=0
var file: FileAccess

func result(b,member: int) -> Array:
	if b.broken_chain:errors+=1
	var hero=b.unit(member)
	return [b.outcome,b.tick,hero.damage,hero.healed,hero.hp]

func compare(p,before: Dictionary) -> bool:
	var q:=Mirror.new()
	q.j.s=before
	q.favorite=p.favorite
	q.prepare()
	var originals: Dictionary=p.j.battle_data()
	var mirrored: Dictionary=q.j.battle_data()
	var a:=originals.duplicate(true)
	var changed:=0
	var id: int=0
	var side: String=""
	if a.army.size()!=mirrored.army.size() or p.j.s.gold!=q.j.s.gold:return false
	for i in a.army.size():
		var u: Dictionary=a.army[i]
		if u.code!=p.favorite or u.star!=2 or u.branch==mirrored.army[i].branch:continue
		changed+=1
		side=u.branch
		id=u.id
		u.branch=mirrored.army[i].branch
	if changed!=1 or a!=mirrored or not q.j.deploy_lock() or not p.j.deploy_lock():return false
	var x:=result(Cases.finish(p.j.s.locked_battle),id)
	var y:=result(Cases.finish(q.j.s.locked_battle),id)
	file.store_line(JSON.stringify({"seed":before.seed,"contract":before.contract,"node":[before.act,before.node],"code":p.favorite,"gold":p.j.s.gold,"member":id,"A":x if side=="A" else y,"B":y if side=="A" else x}))
	return true

func observe(n: int,c: int,code: String) -> bool:
	var p:=Buyer.new()
	p.favorite=code
	p.start(n,c,false)
	var j=p.j
	for step in 160:
		var ok:=true
		match j.s.phase:
			"map":ok=p.route()
			"reward":ok=j.claim(p.prize())
			"cross":ok=j.cross()
			"prep":
				var before: Dictionary=j.s.duplicate(true)
				p.prepare()
				if p.actions.any(func(t):return t[0]=="merge" and j.find(t[1]).get("code")==code):
					if compare(p,before):return true
				ok=j.deploy_lock()
				if ok:
					var b=Cases.finish(j.s.locked_battle)
					if b.broken_chain:errors+=1
					ok=j.settle(b)
			"report":ok=j.dismiss()
			"won","lost":return false
			_:ok=false
		if not ok:
			errors+=1
			break
	return false

func _initialize() -> void:
	var code:=OS.get_cmdline_user_args()[0]
	var folder:=preload("res://tests/p6_output.gd").folder()
	file=FileAccess.open(folder+"paired-"+code+".jsonl",FileAccess.WRITE)
	var count:=0
	for n in range(61,71)+range(1,11):
		for c in 3:
			if observe(n,c,code):count+=1
		print(code," ",n," pairs=",count)
	file.close()
	print("P6 PAIRED ",code," n=",count," errors=",errors)
	quit(1 if errors else 0)
