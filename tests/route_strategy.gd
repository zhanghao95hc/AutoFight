extends RefCounted

# A deterministic player for GDD 18.2. Only public purchases, formation and orders.
const Journey=preload("res://src/run/journey.gd")
const DB=preload("res://src/core/chapter.gd")
const PRI=["U11","U03","U06","U04","U09","U07","U08","U02","U10","U01","U12","U05"]
const PRIZES=["R02","R13","R03","R06","R01","R21","R19","R15","R16","R24","R05","R08","I04","I08","I01","I15","I17","I16","I03"]
var j:=Journey.new()
var extra:=false
var favorite:=""
var actions: Array=[]
var purchases: Array=[]

func start(n: int,contract: int,long_route: bool) -> void:
	extra=long_route
	j.begin(n,contract)

func fork() -> String:
	return "N2A" if not extra else "N2B"

func prize() -> int:
	var offers: Array=j.s.candidates[j.s.node]
	for id in PRIZES:
		if id in offers:
			return offers.find(id)
	return 0

func _slot(code: String) -> String:
	var melee: bool=DB.Roster.STATS[code][5]==1
	var positions: Array=["D6","G6","E6","F6","C6","H6","B6","I6","A6","J6"] if melee else ["I7","B7","G7","D7","F7","E7","C7","H7","D8","G8"]
	for cell in positions:
		if not j.front().any(func(u):return u.cell==cell):
			return cell
	return ""

func branch_for(code: String) -> String:
	return "B" if code in ["U02","U03","U04","U06","U08","U10","U12"] else "A"

func _progress(code: String) -> void:
	for level in [1,2]:
		var copies:=j.copies(code,level)
		if copies.size()<3:
			break
		var u: Dictionary=copies[0]
		for v in copies:
			if v.cell and (not u.cell or v.gear.size()>u.gear.size()):
				u=v
		var branch: String=u.branch if level==2 else branch_for(code)
		if j.merge(u.id,branch):
			actions.append(["merge",u.id,branch])

func _score(code: String) -> int:
	if code==favorite and not j.copies(code,3):
		return 1000
	var count:=j.copies(code).size()
	var need:=j.front().size()<j.cap()
	var have:=j.front().any(func(v):return v.code==code)
	var score: int=100-PRI.find(code)
	if count>=2:
		score+=500
	elif count==1:
		score+=90
		if j.s.shop.count(code)>=2:
			score+=100
	if need and not have:
		score+=130
	if code=="U11" or code=="U06":
		score+=24
	if not need and not count:
		return -1
	return score

func prepare() -> Array:
	actions=[]
	purchases=[]
	var boss: bool=j.s.node=="B"
	if not j.s.attempt:
		if j.s.act==1 and j.s.node=="N1" and j.s.contract==0:
			for i in [0,1]:
				purchases.append(j.s.shop[i])
				j.buy(i)
				actions.append(["buy",i,""])
			_progress("U01")
		for i in 26:
			var best:=-1
			var rank:=-1
			if j.s.gold<3:
				break
			for k in 5:
				var card: String=j.s.shop[k]
				if card and _score(card)>rank:
					best=k
					rank=_score(card)
			if best<0:
				if j.s.gold<(6 if boss else 12) or not j.reroll():
					break
				actions.append(["roll"])
				continue
			var code: String=j.s.shop[best]
			var cell: String=_slot(code) if j.front().size()<j.cap() and not j.copies(code) else ""
			if not j.buy(best,cell):
				break
			purchases.append(code)
			actions.append(["buy",best,cell])
			_progress(code)
		for u in j.bench():
			if j.front().size()<j.cap() and j.deploy(u.id,_slot(u.code)):
				actions.append(["deploy",u.id,u.cell])
	var front:=j.front()
	for item in j.s.bag.duplicate():
		var winner: Dictionary={}
		var rank:=-100
		for u in front:
			if u.gear.size()>=2 or item in u.gear:
				continue
			var score: int=4*u.star-PRI.find(u.code)-u.gear.size()
			if item in ["I01","I03","I02","I17"] and DB.Roster.STATS[u.code][5]==1:
				score+=20
			if score>rank:
				winner=u
				rank=score
		if winner and j.equip(winner.id,j.s.bag.find(item)):
			actions.append(["equip",winner.id,item])
	for u in front:
		var cmd: String="C00"
		if boss and j.s.act==1:
			cmd="C04" if not j.s.attempt or DB.Roster.STATS[u.code][5]>1 else "C00"
		elif boss:
			cmd=["C02","C00","C04"][mini(2,j.s.attempt)]
		elif j.s.attempt:
			cmd=["C00","C03","C04"][mini(2,j.s.attempt)]
		if (u.cmd!=cmd or u.id in j.s.broken) and j.order(u.id,cmd):
			actions.append(["cmd",u.id,cmd])
	return actions

func route() -> bool:
	match j.s.stage:
		0:return j.enter("N1")
		1:return j.enter(fork())
		2:return j.visit("pass")
		3:return j.enter("N3")
		4:return j.enter("X") if extra else j.visit("skip")
		5:return j.visit("heal" if j.s.fire<3 else "pay")
		6:return j.enter("B")
	return false
