extends RefCounted

const DB = preload("res://src/core/chapter.gd")
const Grid = preload("res://src/core/grid.gd")
const MARCH = [["N1"],["N2A","N2B"],[],["N3"],["X"],[],["B"]]
const SCHEMA := 1
const RULES := "act1-0.2"
var s: Dictionary={}

static func content_id() -> int:
	return hash([RULES,DB.Roster.STATS,DB.FIGHTS,DB.ORDERS,DB.LINKS,DB.PATHS,DB.ITEMS,DB.RELICS])

func begin(number: int) -> void:
	s={"version":SCHEMA,"rules":RULES,"seed":number,"phase":"map","stage":0,"node":"",
		"content":content_id(),"run_id":"%d-%d"%[int(Time.get_unix_time_from_system()*1000),Time.get_ticks_usec()],
		"gold":10,"fire":3,"next":1,"army":[],"bag":[],"relics":[],"mirror":0,
		"shop":[],"roll":0,"locked":false,"bounty":"U01","free":false,
		"candidates":{},"forge":[],"reforge":{},"attempt":0,"history":[],"last":{},
		"locked_battle":{},"tick":0,"token":"","paid":"","journey":[],"income":0,"broken":[]}
	s.event="V01" if _rng("event").randi_range(0,1)==0 else "V02"
	s.flip=_rng("map").randi_range(0,1)==1
	_add("U01","E6")
	_add("U02","F6")
	_add("U03","B7")
	_options()

func _rng(key: String) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=("%s/%s/%s"%[RULES,s.seed,key]).hash()
	return rng

func _draw(pool: Array, key: String, count:=3) -> Array:
	var left:=pool.duplicate()
	var rng:=_rng(key)
	var results: Array=[]
	while not left.is_empty() and results.size()<count:
		results.append(left.pop_at(rng.randi_range(0,left.size()-1)))
	return results

func _relics(key: String) -> Array:
	var remaining:=DB.RELICS.keys().filter(func(i):return i not in s.relics)
	var tags:=["奇物"]
	for u in front():
		if u.code in ["U03","U04","U07","U08"]:
			tags.append("火力")
		if u.code in ["U01","U10","U06"]:
			tags.append("阵地")
	if front().filter(func(u):return DB.Roster.STATS[u.code][5]==1).size()>=2:
		tags.append("阵地")
	var preferred=remaining.filter(func(i):return DB.RELICS[i][2] in tags)
	var one: String=_draw(preferred if preferred else remaining,key+"first",1)[0]
	remaining.erase(one)
	preferred=remaining.filter(func(i):return DB.RELICS[i][2]!=DB.RELICS[one][2])
	var two: String=_draw(preferred if preferred else remaining,key+"second",1)[0]
	remaining.erase(two)
	return [one,two]+_draw(remaining,key+"last",1)

func _options() -> void:
	s.candidates.clear()
	if s.stage==7:
		s.phase="won"
		return
	s.phase="map"
	for key in MARCH[s.stage]:
		s.candidates[key]=_draw(DB.ITEMS.keys(),key) if key in ["N1","N3"] else _relics(key)
	if s.stage==2:
		s.candidates.event=_draw(DB.ITEMS.keys(),"gift")

func _next() -> void:
	s.stage+=1
	_options()

func _add(code: String,cell: String="") -> void:
	s.army.append({"id":s.next,"code":code,"cell":cell,"cmd":"C00","ward":0,"branch":"","gear":[],"hold":false})
	s.next+=1

func find(id: int) -> Dictionary:
	for u in s.army:
		if u.id==id:
			return u
	return {}

func front() -> Array:
	return s.army.filter(func(u):return u.cell!="")

func bench() -> Array:
	return s.army.filter(func(u):return u.cell=="")

func cap() -> int:
	return DB.FIGHTS[s.node][3] if s.node else 4

func links() -> Array:
	return DB.links(s.army)

func enter(key: String) -> bool:
	if s.phase!="map" or key not in MARCH[s.stage]:
		return false
	s.node=key
	s.phase="prep"
	s.journey.append(key)
	s.attempt=0
	s.free="R23" in s.relics
	s.roll=0
	if s.locked:
		s.locked=false
	else:
		_stock(true)
	return true

func _stock(free: bool) -> void:
	if s.node=="N1" and free:
		s.shop=["U01","U01","U04","U07","U06"]
		return
	var rng:=_rng("shop/%s/%s"%[s.node,s.roll])
	s.shop.clear()
	for i in 5:
		s.shop.append(s.bounty if i==0 and free and s.bounty else DB.POOL[rng.randi_range(0,DB.POOL.size()-1)])

func reroll() -> bool:
	if s.phase!="prep" or (not s.free and s.gold<2):
		return false
	s.gold-=0 if s.free else 2
	s.free=false
	s.roll+=1
	s.locked=false
	_stock(false)
	return true

func lock_shop() -> bool:
	if s.phase!="prep" or s.shop.count("")==5:
		return false
	s.locked=not s.locked
	return true

func copies(code: String) -> Array:
	return s.army.filter(func(u):return u.code==code and u.branch=="")

func _spend(slot: int) -> void:
	s.gold-=3
	s.shop[slot]=""
	if s.shop.count("")==5:
		s.locked=false

func buy(slot: int,cell: String="") -> bool:
	if s.phase!="prep" or not slot in range(5) or not s.shop[slot] or s.gold<3:
		return false
	if cell!="" and (not legal_cell(cell) or front().size()>=cap() or front().any(func(u):return u.cell==cell)):
		return false
	if cell=="" and bench().size()>=8:
		return false
	_add(s.shop[slot],cell)
	_spend(slot)
	return true

func _detach(id: int) -> void:
	s.broken.erase(id)
	for other in s.army:
		if other.ward==id:
			s.broken.append(other.id)
			other.ward=0
			other.cmd="C00"
	if id==s.mirror:
		s.mirror=0

func _remove(u: Dictionary) -> void:
	s.bag.append_array(u.gear)
	s.army.erase(u)
	_detach(u.id)
	if u.code==s.bounty and not s.army.any(func(a):return a.code==u.code):
		s.bounty=""

func sell(id: int) -> bool:
	var u:=find(id)
	if s.phase!="prep" or s.army.size()<=1 or u.is_empty():
		return false
	s.gold+=2 if not u.branch else 6
	_remove(u)
	return true

func materials(id: int,needed: int) -> Array:
	var u:=find(id)
	if not u:
		return []
	var parts:=copies(u.code).filter(func(other):return other.id!=id)
	parts.sort_custom(func(a,b):return a.cell=="" and b.cell!="")
	return parts.slice(0,needed)

func merge(id: int,branch: String,slot := -1, gift := "") -> bool:
	var u:=find(id)
	if branch not in ["A","B"] or not u or u.branch!="":
		return false
	var direct:=slot>=0
	if gift!="":
		if not _can_claim_soldier(gift) or u.code!=gift:
			return false
	elif s.phase!="prep":
		return false
	if direct and (slot>=5 or s.shop[slot]!=u.code or s.gold<3):
		return false
	var amount:=1 if direct or gift!="" else 2
	var parts:=materials(id,amount)
	if parts.size()<amount:
		return false
	if direct:
		_spend(slot)
	for i in amount:
		_remove(parts[i])
	u.branch=branch
	if gift!="":
		_next()
	return true

static func legal_cell(cell: String) -> bool:
	return cell.length()==2 and cell[0] in "ABCDEFGHIJ" and cell[1] in "678"

func deploy(id: int,cell: String) -> bool:
	var u:=find(id)
	if s.phase!="prep" or not u or (cell!="" and not legal_cell(cell)) or u.cell==cell:
		return false
	var swap: Dictionary={}
	if cell:
		for v in front():
			if v.cell==cell:
				swap=v
		if not u.cell and not swap and front().size()>=cap():
			return false
	elif bench().size()>=8:
		return false
	if swap:
		swap.cell=u.cell
		if not swap.cell:
			_detach(swap.id)
			swap.cmd="C00"
			swap.ward=0
	u.cell=cell
	if not cell:
		_detach(id)
		u.cmd="C00"
		u.ward=0
	return true

func order(id: int, cmd: String, ward:=0) -> bool:
	var u:=find(id)
	if s.phase!="prep" or not u or not u.cell or not cmd in DB.ORDERS:
		return false
	if cmd in ["C05","C06"]:
		var t:=find(ward)
		if not t or t.cell=="" or ward==id:
			return false
		if cmd=="C06" and (t.cmd=="C06" or front().any(func(v):return v.cmd=="C06" and v.ward==id)):
			return false
	else:
		ward=0
	s.broken.erase(id)
	u.cmd=cmd
	u.ward=ward
	return true

func equip(id: int,bag_index: int,slot := -1) -> bool:
	var u:=find(id)
	if s.phase not in ["prep","map","reward"] or not u or bag_index not in range(s.bag.size()) or s.bag[bag_index] in u.gear:
		return false
	if slot in range(u.gear.size()):
		var old: String=u.gear[slot]
		u.gear[slot]=s.bag[bag_index]
		s.bag[bag_index]=old
	elif u.gear.size()<2:
		u.gear.append(s.bag.pop_at(bag_index))
	else:
		return false
	return true

func strip(id: int,slot: int) -> bool:
	var u:=find(id)
	if s.phase not in ["prep","map","reward"] or not u or not slot in range(u.gear.size()):
		return false
	s.bag.append(u.gear.pop_at(slot))
	return true

func equipment() -> Array:
	var all: Array=[]
	for i in s.bag.size():
		all.append({"id":0,"slot":i,"item":s.bag[i]})
	for u in s.army:
		for i in u.gear.size():
			all.append({"id":u.id,"slot":i,"item":u.gear[i]})
	return all

func battle_data() -> Dictionary:
	var data: Array=DB.FIGHTS[s.node]
	var party:=front().duplicate(true)
	party.append_array(DB.foes(s.node,s.flip))
	return {"map":data[1],"rate":data[2],"node":s.node,"army":party,"mirror":s.mirror,
		"seed":s.seed,"relics":s.relics.duplicate(),"links":links(),"cap":cap()}

func deploy_lock() -> bool:
	if s.phase!="prep" or not front() or s.broken or front().size()>cap():
		return false
	s.attempt+=1
	s.token="%s/1/%s/%d"%[s.run_id,s.node,s.attempt]
	s.locked_battle=battle_data()
	s.income=mini(2,floori(s.gold/10.0))
	s.phase="combat"
	s.tick=0
	return true

func settle(battle, forfeit:=false) -> bool:
	if s.phase!="combat" or s.paid==s.token or (not forfeit and battle.outcome==""):
		return false
	var won: bool=not forfeit and battle.outcome=="win"
	var gold: int=DB.FIGHTS[s.node][4]+s.income if won else 0
	s.gold+=gold
	if not won:
		s.fire-=1
	s.paid=s.token
	s.tick=battle.tick
	s.last={"token":s.token,"win":won,"node":s.node,"tick":s.tick,"coins":gold,"yielded":forfeit}
	var entry: Dictionary=s.last.duplicate()
	entry.input=s.locked_battle.duplicate(true)
	entry.casualties=battle.units.filter(func(u):return not u.enemy and not u.derived and u.hp==0).size()
	s.history.append(entry)
	s.phase="report"
	return true

func dismiss() -> bool:
	if s.phase!="report":
		return false
	if s.last.win:
		s.phase="reward"
	else:
		s.phase="prep" if s.fire>0 else "lost"
	return true

func claim(i: int) -> bool:
	if s.phase!="reward" or i not in range(s.candidates[s.node].size()):
		return false
	var prize: String=s.candidates[s.node][i]
	if prize in DB.RELICS:
		s.relics.append(prize)
		if prize=="R23":
			s.gold+=6
	else:
		s.bag.append(prize)
	s.last.prize=prize
	s.history.back().prize=prize
	_next()
	return true

func _can_claim_soldier(code: String) -> bool:
	return s.stage==2 and s.phase=="map" and s.event=="V02" and code in ["U01","U02"]

func visit(key: String, index:=0) -> bool:
	if s.phase!="map":
		return false
	match s.stage:
		2:
			if key=="pass":
				pass
			elif s.event=="V01" and key=="crate" and s.gold>=3 and index in range(3):
				s.bag.append(s.candidates.event[index])
				s.gold-=3
			elif s.event=="V01" and key=="boat":
				s.gold+=4
			elif _can_claim_soldier(key) and bench().size()<8:
				_add(key)
			elif s.event=="V02" and key=="trade" and s.fire<3 and index in range(equipment().size()):
				var src: Dictionary=equipment()[index]
				_inventory(src.id).remove_at(src.slot)
				s.fire+=1
			else:
				return false
		4:
			if key!="skip":
				return false
		5:
			if key=="heal" and s.fire<3:
				s.fire+=1
			elif key=="pay":
				s.gold+=5
			else:
				return false
		_:
			return false
	_next()
	return true

func _inventory(id: int) -> Array:
	return s.bag if id==0 else find(id).gear

func forge(index: int) -> bool:
	if s.phase!="map" or s.stage not in [2,5] or index not in range(equipment().size()):
		return false
	s.reforge=equipment()[index]
	var owner_gear:=_inventory(s.reforge.id)
	var pool:=DB.ITEMS.keys().filter(func(i):return i!=s.reforge.item and (s.reforge.id==0 or i not in owner_gear))
	s.forge=_draw(pool,"forge/%s/%s"%[s.stage,s.reforge.item])
	s.phase="forge"
	return true

func recast(index: int) -> bool:
	if s.phase!="forge" or index not in [-1,0,1,2]:
		return false
	if index>=0:
		_inventory(s.reforge.id)[s.reforge.slot]=s.forge[index]
	s.forge=[]
	s.reforge={}
	_next()
	return true
