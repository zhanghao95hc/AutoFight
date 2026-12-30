extends RefCounted

const DB = preload("res://src/core/chapter.gd")
const Grid = preload("res://src/core/grid.gd")
const MARCH = [["N1"],["N2A","N2B"],[],["N3"],["X"],[],["B"]]
const SCHEMA := 2
const Balance = preload("res://src/core/balance.gd")
const LEGACY := "journey-0.3"
const PRIOR := "journey-0.5"
const RULES := Balance.CURRENT
var s: Dictionary={}

# Presentation strings are not part of replay compatibility. Keep the historical
# wire IDs only for the approved mechanical projection. Algorithm changes must
# also version RULES, not just the data manifest.
static var _base_id: int=-1
static var _tuned_id: int=-1

static func mechanical_data() -> Array:
	var data: Array=[LEGACY,DB.POOL,DB.STARTERS,DB.P1_POOL,DB.P1_GEAR,DB.P1_RELICS]
	for table in [DB.EVENTS,DB.STARS,DB.ITEMS,DB.RELICS,DB.PATHS,DB.ORDERS]:
		data.append(table.keys())
	var groups: Array=[]
	for id in DB.RELICS:
		var group: String=DB.RELICS[id][2]
		if group not in groups:groups.append(group)
		data.append([id,groups.find(group)])
	for id in DB.Roster.STATS:
		data.append([id,DB.Roster.STATS[id].slice(1,8)])
	for table in [DB.FIGHTS,DB.LATER]:
		for key in table:
			data.append([key,table[key].slice(1,6)])
	for key in DB.LINKS:
		data.append([key,DB.LINKS[key][1]])
	for id in DB.MAPS:
		data.append([id,Grid.new(id,false).tiles,Grid.new(id,true).tiles])
	return data

static func content_id() -> int:
	if _tuned_id<0:
		var value:=hash([RULES,legacy_id(),Balance.TAG,Balance.ENEMIES,Balance.BOSSES,Balance.REVIVAL])
		_tuned_id=value
	return _tuned_id

static func prior_id() -> int:
	return hash([PRIOR,legacy_id(),Balance.TAG,Balance.ENEMIES,Balance.BOSSES])

static func identity(version: String) -> int:
	match version:
		RULES:return content_id()
		PRIOR:return prior_id()
		LEGACY:return legacy_id()
	return -1

static func legacy_id() -> int:
	if _base_id<0:
		var value:=hash(mechanical_data())
		_base_id=4209395623 if value==4082367440 else value
	return _base_id

# Both shipped rule sets use the historical schedule. The design schedule
# is opt-in for isolated balance tests only, never mutate the content table.
const CAP_TRIAL:="p5-cap-trial"
static func encounter_for(rules: String,act: int,key: String) -> Array:
	var row:=DB.encounter(act,key)
	if rules==CAP_TRIAL:
		row=row.duplicate()
		if act==2 and key in ["N3","X"]:row[3]=6
		if act==3 and key in ["N1","N2A","N2B"]:row[3]=7
	return row

func encounter(key: String="") -> Array:
	return encounter_for(s.rules,s.act,key if key else s.node)

func items() -> Array:
	return DB.ITEMS.keys() if s.full else DB.P1_GEAR

func begin(number: int,contract:=0) -> void:
	s={"full":contract>=0,"act":1,"contract":maxi(0,contract),"trail":[],"forge_fee":0,"version":SCHEMA,"rules":RULES,"seed":number,"phase":"map","stage":0,"node":"",
		"content":content_id(),"run_id":"%d-%d"%[int(Time.get_unix_time_from_system()*1000),Time.get_ticks_usec()],
		"gold":10,"fire":3,"next":1,"army":[],"bag":[],"relics":[],"mirror":0,
		"shop":[],"roll":0,"locked":false,"bounty":"U01","free":false,
		"candidates":{},"forge":[],"reforge":{},"attempt":0,"history":[],"last":{},
		"locked_battle":{},"tick":0,"token":"","paid":"","journey":[],"income":0,"broken":[]}
	var names: Array=DB.STARTERS[s.contract]
	s.bounty=names[0]
	for i in 3:
		var ranged: bool=DB.Roster.STATS[names[i]][5]>=3
		_add(names[i],["B7","I7","G8"][i] if ranged else ["E6","F6","D6"][i])
	if not s.contract:
		find(3).cell="B7"
	_region()

func _region() -> void:
	s.stage=0
	s.node=""
	s.journey=[]
	s.event="V%02d"%((s.act-1)*2+_rng("event").randi_range(1,2))
	s.flip=_rng("map").randi_range(0,1)==1
	_options()

func cross() -> bool:
	if s.phase!="cross":
		return false
	s.trail.append(s.journey.duplicate())
	s.act+=1
	_region()
	return true

func _rng(key: String) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	# Keep shops, events and rewards comparable across balance revisions.
	var rules: String=LEGACY+"-"+str(s.act) if s.full else "act1-0.2"
	rng.seed=("%s/%s/%s"%[rules,s.seed,key]).hash()
	return rng

func _draw(pool: Array, key: String, count:=3) -> Array:
	var left:=pool.duplicate()
	var rng:=_rng(key)
	var results: Array=[]
	while not left.is_empty() and results.size()<count:
		results.append(left.pop_at(rng.randi_range(0,left.size()-1)))
	return results

func _relics(key: String) -> Array:
	var pool: Array=DB.RELICS.keys() if s.full else DB.P1_RELICS
	var remaining:=pool.filter(func(i):return i not in s.relics)
	var tags:=["奇物"]
	for u in front():
		if u.code in ["U06","U11","U12"] or (u.code=="U08" and u.branch=="B"):
			tags.append("生死")
		if u.star>=2 or u.code in ["U02","U05","U08","U12"]:
			tags.append("节奏")
		if u.code in ["U03","U04","U07","U08","U09"]:
			tags.append("火力")
		if u.code in ["U01","U10","U06","U11"]:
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
		s.phase="cross" if s.full and s.act<3 else "won"
		return
	s.phase="map"
	for key in MARCH[s.stage]:
		s.candidates[key]=_draw(items(),key) if key in ["N1","N3"] else ([] if key=="B" and s.act==3 else _relics(key))
	if s.stage==2:
		s.candidates.event=_draw(items(),"gift")

func _next(memorial:=true) -> void:
	if memorial and s.stage==2 and s.history:
		s.history.back().keepsake=s.event
	s.stage+=1
	_options()

func _add(code: String,cell: String="") -> void:
	s.army.append({"star":1,"id":s.next,"code":code,"cell":cell,"cmd":"C00","ward":0,"branch":"","gear":[],"hold":false})
	s.next+=1
	if s.next==101:
		s.next=1000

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
	return encounter()[3] if s.node else encounter("N1")[3]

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
	if s.act==1 and s.contract==0 and s.node=="N1" and free:
		s.shop=["U01","U01","U04","U07","U06"]
		return
	var pool: Array=DB.POOL if s.full else DB.P1_POOL
	var rng:=_rng("shop/%s/%s"%[s.node,s.roll])
	s.shop.clear()
	for i in 5:
		s.shop.append(s.bounty if i==0 and free and s.bounty else pool[rng.randi_range(0,pool.size()-1)])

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

func copies(code: String,star:=1) -> Array:
	return s.army.filter(func(u):return u.code==code and u.star==star)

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
	s.gold+=[0,2,6,18][u.star]
	_remove(u)
	return true

func materials(id: int,needed: int) -> Array:
	var u:=find(id)
	if not u:
		return []
	var parts:=copies(u.code,u.star).filter(func(other):return other.id!=id)
	parts.sort_custom(func(a,b):return a.cell=="" and b.cell!="")
	return parts.slice(0,needed)

func merge(id: int,branch: String,slot := -1, gift := "") -> bool:
	var u:=find(id)
	if not u or branch not in ["A","B"] or u.star>=3:
		return false
	if u.star==2 and (not s.full or branch!=u.branch or slot>=0 or gift):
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
	u.star+=1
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
	var data: Array=encounter()
	var party:=front().duplicate(true)
	party.append_array(DB.foes(s.node,s.flip,s.act))
	var input:={"region":s.act,"flipped":s.node=="N3" and s.flip,"map":data[1],"rate":data[2],"node":s.node,"army":party,"mirror":s.mirror,
		"seed":s.seed,"relics":s.relics.duplicate(),"links":links(),"cap":cap()}
	if s.full and s.rules in [RULES,PRIOR]:
		party.sort_custom(func(a,b):return a.id<b.id)
		input.tuning=Balance.TAG
		input.rules=s.rules
		input.content=s.content
	return input

func deploy_lock() -> bool:
	if s.phase!="prep" or not front() or s.broken or front().size()>cap():
		return false
	s.attempt+=1
	s.token="%s/%d/%s/%d"%[s.run_id,s.act,s.node,s.attempt]
	s.locked_battle=battle_data()
	s.income=mini(2,floori(s.gold/10.0))
	s.phase="combat"
	s.tick=0
	return true

func settle(battle, forfeit:=false) -> bool:
	if s.phase!="combat" or s.paid==s.token or (not forfeit and battle.outcome==""):
		return false
	var won: bool=not forfeit and battle.outcome=="win"
	var gold: int=encounter()[4]+s.income if won and encounter()[4]>0 else 0
	s.gold+=gold
	if not won:
		s.fire-=1
	s.paid=s.token
	s.tick=battle.tick
	s.last={"act":s.act,"token":s.token,"win":won,"node":s.node,"tick":s.tick,"coins":gold,"yielded":forfeit}
	var entry: Dictionary=s.last.duplicate()
	entry.input=s.locked_battle.duplicate(true)
	entry.opening={"gold":s.gold-gold,"fire":s.fire+int(not won),"attempt":s.attempt}
	entry.first_loss=-1
	entry.alerts=[]
	for event in battle.events:
		if event.key=="death" and entry.first_loss<0:
			var unit=battle.unit(event.dst)
			if unit and not unit.enemy and not unit.derived:entry.first_loss=event.tick
		if event.key=="warning":entry.alerts.append(event.tick)
	entry.casualties=battle.units.filter(func(u):return not u.enemy and not u.derived and u.hp==0).size()
	entry.damage={}
	for unit in battle.units:
		if not unit.enemy and unit.damage>0:
			var name: String=unit.title
			entry.damage[name]=entry.damage.get(name,0)+unit.damage
	if s.full and s.rules==RULES:
		var facts: Array=preload("res://src/run/after_action.gd").inspect(battle).facts
		if facts:entry.moment=facts[0]
	s.history.append(entry)
	s.phase="report"
	return true

func dismiss() -> bool:
	if s.phase!="report":
		return false
	if s.last.win and s.act==3 and s.node=="B":
		_next()
	elif s.last.win:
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

func offer(code: String,count: int) -> bool:
	if code not in DB.POOL:
		return false
	if bench().size()+count<=8:
		return true
	return copies(code).size()+count>=3

func event_contract(code: String,branch: String="") -> bool:
	if s.phase!="map" or s.stage!=2 or code not in DB.POOL:
		return false
	var count:=1
	var price:=0
	if s.event=="V04" and code==s.bounty:
		count=2
		price=5
	elif s.event=="V06" and s.army.any(func(u):return u.code==code):
		price=8
	elif not _can_claim_soldier(code):
		return false
	if s.gold<price or not offer(code,count):
		return false
	var must_merge:=bench().size()+count>8
	if must_merge and branch not in ["A","B"]:
		return false
	var keeper: Dictionary=copies(code)[0] if must_merge else {}
	for i in count:
		_add(code)
	if must_merge:
		for part in materials(keeper.id,2):
			_remove(part)
		keeper.star=2
		keeper.branch=branch
	s.gold-=price
	if s.event=="V06":
		s.fire=mini(3,s.fire+1)
	_next()
	return true

func event_exchange(index: int,replacement: String) -> bool:
	if s.phase!="map" or s.stage!=2 or s.event!="V05" or replacement not in ["I04","I15","I19"] or index not in range(equipment().size()):
		return false
	var src: Dictionary=equipment()[index]
	_inventory(src.id).remove_at(src.slot)
	s.bag.append(replacement)
	_next()
	return true

func visit(key: String, index:=0) -> bool:
	if s.phase!="map":
		return false
	match s.stage:
		2:
			if key=="pass":
				pass
			elif s.event=="V03" and key=="cure" and s.fire<3 and s.gold>=6:
				s.fire+=1
				s.gold-=6
			elif s.event=="V03" and key=="kit" and s.gold>=3:
				s.bag.append("I11")
				s.gold-=3
			elif s.event=="V04" and key=="sacrifice" and s.fire>1:
				s.fire-=1
				s.gold+=12
			elif s.event=="V05" and key=="scrap":
				s.gold+=5
			elif s.event=="V06" and key=="beacon" and index in range(equipment().size()) and equipment()[index].id:
				if not forge(index):
					return false
				s.forge_fee=2
				return true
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
	_next(key!="pass")
	return true

func _inventory(id: int) -> Array:
	return s.bag if id==0 else find(id).gear

func forge(index: int) -> bool:
	if s.phase!="map" or s.stage not in [2,5] or index not in range(equipment().size()):
		return false
	s.reforge=equipment()[index]
	s.forge_fee=0
	var owner_gear:=_inventory(s.reforge.id)
	var pool:=items().filter(func(i):return i!=s.reforge.item and (s.reforge.id==0 or i not in owner_gear))
	s.forge=_draw(pool,"forge/%s/%s"%[s.stage,s.reforge.item])
	s.phase="forge"
	return true

func recast(index: int) -> bool:
	if s.phase!="forge" or index not in [-1,0,1,2]:
		return false
	if index>=0:
		_inventory(s.reforge.id)[s.reforge.slot]=s.forge[index]
	var memorial: bool=s.forge_fee>0
	s.gold+=s.forge_fee
	s.forge_fee=0
	s.forge=[]
	s.reforge={}
	_next(memorial)
	return true
