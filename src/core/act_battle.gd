extends "res://src/core/battle.gd"

const DB=preload("res://src/core/chapter.gd")
var relics: Array
var links: Array
var boss_id:=0
var fractured:=false
var smash_start:=80
var smash_due:=0
var front_loss:=0
var boss_total:=0
var front_cells: Dictionary={}
var summons:=200
var delayed: Array=[]
var heals: Array=[]
var impulses: Array=[]
var _aid: Array=[]

func _init(data: Dictionary) -> void:
	super(data)
	relics=data.get("relics",[])
	links=data.get("links",[])
	var members:=units.filter(func(u):return not u.enemy)
	var gaps:=clampi(data.get("cap",5)-members.size(),0,5) if "R05" in relics else 0
	var copy: Unit
	for u in units:
		if u.code=="B01":
			boss_id=u.id
		if u.enemy:
			continue
		if u.branch:
			u.title=DB.title(u)
		if not copy or (u.branch=="" and copy.branch!="") or ((u.branch=="")==(copy.branch=="") and u.id==data.get("mirror",0)):
			copy=u
		if "I01" in u.gear:
			u.max_hp+=120
			u.armor+=28
		if "I03" in u.gear:
			u.max_hp+=200
		if "I04" in u.gear:
			u.atk+=12
		if "I06" in u.gear and u.reach>=3:
			u.reach+=1
		if "I08" in u.gear:
			u.mana(25)
		if u.code=="U04" and u.branch=="A":
			u.reach+=1
		if bond(u,"J01"):
			u.armor+=18
			u.resist+=18
		u.max_hp=roundi(u.max_hp*(100+14*gaps+(18 if bond(u,"J02") else 0))/100.0)
		u.atk=roundi(u.atk*(100+12*gaps)/100.0)
		u.hp=u.max_hp
		if bond(u,"F01"):
			u.grant("F01",roundi(u.max_hp*0.15),160)
	for u in members:
		if u.code=="U06":
			_spawn(u,"S01",u.pos)
	if copy and "R02" in relics:
		_spawn(copy,copy.code,copy.pos)
	_adjacent=_proximity()

func bond(u: Unit,key: String) -> bool:
	return not u.derived and key in links and u.code in DB.LINKS[key][1]

func artifact(u: Unit,key: String) -> bool:
	return not u.enemy and not u.derived and key in relics

func _open_near(p: Vector2i, avoid:=0, source:=Grid.NONE) -> Vector2i:
	var taken:=occupied(avoid)
	var best:=Grid.NONE
	var cost:=999
	for dir in Grid.DIRS:
		var q: Vector2i=p+dir
		if grid.valid(q) and not taken.has(q):
			var rank:=Grid.dist(source,q) if source!=Grid.NONE else (0 if q.y<p.y else 1)
			if rank<cost:
				best=q
				cost=rank
	return best

func _pet(owner: Unit,code: String) -> Unit:
	for v in units:
		if v.owner==owner.id and v.hp>0 and v.code==code:
			return v
	return null

func _spawn(owner: Unit,code: String,p: Vector2i) -> void:
	var slot:=_open_near(p)
	if slot==Grid.NONE or units.filter(func(u):return u.derived and u.hp>0).size()>=8:
		record("alert",owner.id,0,"召唤失败 · 无可用空位")
		return
	var twin:=code==owner.code
	summons+=1
	var pet:=Unit.new({"id":summons,"code":code,"cell":Grid.label(slot),"owner":owner.id,"copy":twin,"branch":owner.branch if twin else ""},100)
	var hp_factor:=0.6
	var power:=0.6
	if code=="S01":
		hp_factor=0.65*(1.6 if owner.branch=="A" else 1.0)
		power=0.55
	elif code=="S03":
		hp_factor=0.38
		power=0.48
	else:
		pet.title="镜·"+owner.title
	pet.hp=roundi(owner.max_hp*hp_factor)
	pet.max_hp=pet.hp
	pet.atk=roundi(owner.atk*power)
	pet.free_at=tick+1
	units.append(pet)
	by_id[pet.id]=pet
	record("spawn",owner.id,pet.id,owner.title+"召出"+pet.title,code)
	if code=="S01" and owner.branch=="A":
		for v in targets(pet,false):
			if Grid.dist(slot,v.pos)==1 and v.code!="B01":
				v.taunt_id=pet.id
				v.taunt_end=tick+20

func _on_guard(g: Unit,_t: Unit) -> void:
	if bond(g,"J01"):
		g.guard_ready=tick+80
	if artifact(g,"R18"):
		for v in [g,unit(g.ward)]:
			_heal(g,v,roundi(v.max_hp*0.12))

func _movement(u: Unit) -> Dictionary:
	var swift:=bond(u,"F02")
	var stride:=7 if swift else 8
	var water:=stride if "I14" in u.gear else (13 if swift else 16)
	return {"stride":stride,"water":water}

func _move_cost(u: Unit,q: Vector2i) -> int:
	var move:=_movement(u)
	return move.water if grid.at(q)=="river" else move.stride

func _period(u: Unit) -> int:
	var haste: int=(22 if "I06" in u.gear else 0)+(25 if u.haste>tick else 0)
	return ceili(100.0*u.period/(100+haste))

func _skill_range(u: Unit) -> int:
	return Roster.STATS[u.code][5]+(1 if u.code=="U04" and u.branch=="A" else 0)

func _rush(u: Unit) -> bool:
	return u.cmd=="C04" and u.first_hit and tick<=(160 if boss_id else 80)

func _rank(u: Unit, v: Unit, route: Dictionary, flank: bool) -> Array:
	var priority:=0.0
	var d:=Grid.dist(u.pos,v.pos)
	if u.taunt_id==v.id:
		priority=-10000
	elif u.cmd=="C02":
		priority=-5000 if v.code=="B01" else -float(v.atk)/v.period
	elif u.cmd=="C03":
		priority=float(v.hp)/v.max_hp-(0.099999 if v.id==u.focus else 0.0)
	elif u.cmd=="C06" and alive(u.ward):
		priority=-1 if v.id==unit(u.ward).last_focus else 0
	elif flank:
		priority=-3 if v.code=="B01" else (-2 if v.reach>=3 else (-1 if v.pos.y<2 else 0))
	elif u.code=="B01":
		priority=d
	elif v.id==u.focus and u.blocked<20:
		priority=-1
	return [priority,route.g,d,float(v.hp)/v.max_hp,v.id]

func plan(u: Unit,taken: Dictionary) -> Dictionary:
	var rush:=_rush(u)
	var rules:=_movement(u)
	var leash:=Grid.NONE
	var enemies:=targets(u)
	if rush:
		rules.danger={}
		for t in enemies:
			for dir in Grid.DIRS:
				rules.danger[t.pos+dir]=16
	if not u.taunt_id:
		if u.cmd=="C01":
			leash=u.anchor
		if u.cmd=="C05" and alive(u.ward):
			leash=unit(u.ward).pos
			if Grid.dist(leash,u.pos)>1:
				var escort:=grid.route(u.pos,leash,1,taken,Grid.NONE,false,rules)
				if escort:
					return {"focus":0,"path":escort.path,"reason":"靠近被护者"}
				leash=Grid.NONE
	var best: Dictionary={}
	var score: Array=[]
	for t in enemies:
		rules.flank=rush and t.code=="B01"
		var loc: Dictionary={}
		if u.code in ["B01","S03"]:
			if Grid.dist(u.pos,t.pos)>u.reach or (u.code=="B01" and not grid.sight(u.pos,t.pos)):
				continue
			loc={"path":[],"g":0}
		else:
			loc=grid.route(u.pos,t.pos,u.reach,taken,leash,true,rules)
		if not loc:
			continue
		var candidate:=_rank(u,t,loc,rush)
		if not score or candidate<score:
			score=candidate
			best={"path":loc.path,"focus":t.id,"reason":"绕到石像侧面" if rules.flank else Roster.COMMANDS[u.cmd]}
	if not best and u.cmd=="C01" and u.pos!=u.anchor:
		var home:=grid.route(u.pos,u.anchor,0,taken,u.anchor,false,rules)
		if home:
			return {"focus":0,"path":home.path,"reason":"返回锚点"}
	return best

func _decide() -> void:
	for u in units:
		u.last_focus=u.focus
		if u.cmd=="C06" and not alive(u.ward):
			u.cmd="C00"
	super._decide()

func _dense(u: Unit,reach: int) -> Vector2i:
	var hi:=0
	var best:=Grid.NONE
	var choices:=targets(u,false)
	for row in 8:
		for col in 10:
			var p:=Vector2i(col,row)
			if Grid.dist(u.pos,p)>reach:
				continue
			var count:=0
			for t in choices:
				if Grid.dist(t.pos,p)<=1:
					count+=1
			if count>hi:
				best=p
				hi=count
	return best

func _schedule(u: Unit) -> void:
	if u.code=="B01":
		if tick==smash_start:
			smash_due=tick+30
			record("warning",u.id,0,"石像将砸向 E4 至 F6 · 1.5 秒","smash")
			smash_start+=120 if fractured else 160
		if tick==smash_due:
			smash_due=0
			record("cast",u.id,0,"石像重击桥头","smash")
			for t in targets(u,false):
				if t.pos.x in [4,5] and t.pos.y in [3,4,5]:
					_queue(u,t,180,"smash")
					impulses.append([t,Vector2i.DOWN,1])
		return
	if tick<maxi(u.silenced,u.stun):
		return
	if u.code=="E05" and tick>=80 and (tick-80)%140==0:
		u.mark=_dense(u,20)
		if u.mark!=Grid.NONE:
			_cancel(u,"火祭")
			_cast(u,u.id)
	elif u.enemy:
		super._schedule(u)

func lock_target(raven: Unit) -> Unit:
	var best: Unit=null
	for t in targets(raven):
		if not t.derived and (not best or t.pos.y>best.pos.y or (t.pos.y==best.pos.y and t.max_hp<best.max_hp)):
			best=t
	return best

func _record_move(u: Unit) -> void:
	if u.pos!=u.old_pos:
		if grid.at(u.old_pos)=="river" and grid.at(u.pos)!="river" and "I14" in u.gear:
			u.haste=tick+60
		u.stationary=tick
		u.old_pos=u.pos

func _arrivals() -> void:
	super._arrivals()
	for u in units:
		_record_move(u)

func _weakest(list: Array) -> Unit:
	var pick: Unit=null
	for v in list:
		if not pick or v.hp*pick.max_hp<v.max_hp*pick.hp:
			pick=v
	return pick

func _wounded(u: Unit) -> Array:
	return units.filter(func(v):return v.hp>0 and v.enemy==u.enemy and v.hp<v.max_hp)

func _can_charge(u: Unit, options: Array) -> bool:
	if not u.hold or u.code not in ["U02","U03","U04","U07","U08","U10"]:
		return true
	if u.charge_since<0:
		u.charge_since=tick
	if tick-u.charge_since>=40 or targets(u,false).size()<=1:
		return true
	if u.code in ["U07","U08"]:
		for v in options:
			var center: Vector2i=u.mark if u.code=="U08" else v.pos
			if targets(u,false).filter(func(t):return Grid.dist(t.pos,center)<=1).size()>=2:
				return true
		return false
	if u.code=="U03":
		for v in options:
			var dir: Vector2i=(v.pos-u.pos).sign()
			for other in targets(u,false):
				if other.pos in [v.pos+dir,v.pos+2*dir] and grid.sight(v.pos,other.pos):
					return true
		return false
	return options.size()>=2

func _try_cast(u: Unit) -> bool:
	if u.cap==0 or u.mp<u.cap or tick<maxi(u.silenced,u.next_skill):
		return false
	if _rush(u) and boss_id and u.pos.y>2 and u.code not in ["U01","U06"]:
		return false
	var options: Array=[]
	var chosen: Unit=null
	var r:=_skill_range(u)
	match u.code:
		"U01":
			chosen=u
		"U05":
			for t in targets(u):
				if Grid.dist(t.pos,u.pos)<=4 and _open_near(t.pos,u.id,u.pos)!=Grid.NONE:
					options.append(t)
			chosen=_weakest(options)
		"U06":
			if not _wounded(u) and _pet(u,"S01"):
				return false
			chosen=u
		"U08":
			u.mark=_dense(u,5)
			if u.mark==Grid.NONE:
				return false
			options=[u]
			chosen=u
		_:
			if u.code=="U10":
				r=2
			for t in targets(u):
				if grid.in_range(u.pos,t.pos,r):
					options.append(t)
					if not chosen or t.id==u.focus:
						chosen=t
			if u.hold and u.code in ["U03","U07"]:
				var most: Array=[]
				for t in options:
					var count:=0
					var dir: Vector2i=(t.pos-u.pos).sign()
					for v in targets(u,false):
						if (u.code=="U07" and Grid.dist(t.pos,v.pos)<=1) or (u.code=="U03" and v.pos in [t.pos,t.pos+dir,t.pos+dir*2] and grid.sight(t.pos,v.pos)):
							count+=1
					var score:=[-count,int(t.id!=u.focus),Grid.rank_cell(t.pos)]
					if not most or score<most:
						most=score
						chosen=t
	if chosen and _can_charge(u,options):
		u.charge_since=-1
		_cast(u,chosen.id)
		return true
	return false

func _legal_release(u: Unit) -> bool:
	if u.act in ["U06","U08","U10","E05"]:
		return true
	if u.act=="U05":
		return alive(u.target) and Grid.dist(unit(u.target).pos,u.pos)<=4
	if u.act in ["U03","U04","U07"]:
		return alive(u.target) and grid.in_range(u.pos,unit(u.target).pos,_skill_range(u))
	if u.code=="S03":
		return alive(u.target) and Grid.dist(unit(u.target).pos,u.pos)<=4
	return super._legal_release(u)

func _grant(u: Unit,t: Unit,pct: int) -> void:
	var amount:=roundi(u.atk*pct*(1.2 if "I11" in u.gear else 1.0)/100.0)
	t.grant(str(u.id),amount,tick+100)
	record("shield",u.id,t.id,u.title+"施盾 → "+t.title+" +"+str(amount),u.code)

func _heal(u: Unit,v: Unit,amount: int) -> void:
	heals.append([u,v,roundi(amount*(1.30 if "I11" in u.gear else 1.0))])

func _cleanse(u: Unit) -> void:
	u.taunt_id=0
	u.sunder=0
	u.stun=0
	u.silenced=0
	u.burns.clear()

func _control(t: Unit,kind: String,steps: int) -> void:
	if kind=="silence":
		if t.code=="B01":
			return
		t.silenced=maxi(t.silenced,tick+steps)
		if t.act.begins_with("E") or t.act=="stab":
			_cancel(t,"沉默")
	else:
		t.stun=maxi(t.stun,tick+(ceili(steps*0.5) if t.code=="B01" else steps))
		_cancel(t,"眩晕")
	record("control",0,t.id,t.title+("被沉默" if kind=="silence" else "被击晕"))

func _flames(u: Unit,center: Vector2i, power: int, act: String, burn: bool) -> void:
	for v in targets(u,false):
		if Grid.dist(v.pos,center)>1:
			continue
		if u.code=="U07" and u.branch=="B":
			for segment in v.burns.values():
				_burn_tick(v,segment,segment.left)
			v.burns.clear()
		_queue(u,v,power,act)
		if burn:
			var enhanced:=u.code=="U07" and u.branch=="A"
			var damage:=u.atk*(55 if enhanced else 30)
			v.burns[u.id]={"src":u.id,"amount":damage,"left":4 if enhanced else 3,
				"next":tick+20,"origin":u.pos}
			if v.burns.size()>2:
				var weak: int=u.id
				for k in v.burns:
					if v.burns[k].amount<v.burns[weak].amount:
						weak=k
				v.burns.erase(weak)
	var chain: Array=[]
	for p in grid.tiles:
		if grid.at(p)=="barrel" and Grid.dist(center,p)<=1:
			chain.append(p)
	while chain:
		var p: Vector2i=chain.pop_front()
		if grid.at(p)!="barrel":
			continue
		grid.tiles[p]="ground"
		record("blast",u.id,0,Grid.label(p)+" 油桶爆炸 · 双方受伤","barrel",{"cell":p})
		for v in units:
			if v.hp>0 and Grid.dist(v.pos,p)<=1:
				_queue(u,v,100,"barrel")
				_hits.back().raw=18000
				_hits.back().origin=p
			v.next_ai=tick
		for dir in Grid.DIRS:
			if grid.at(p+dir)=="barrel":
				chain.append(p+dir)

func _burn_tick(v: Unit,part: Dictionary,count: int) -> void:
	_queue(unit(part.src),v,100,"burn")
	_hits.back().raw=part.amount*count
	_hits.back().origin=part.origin

func _pierce(u: Unit, p: Vector2i, dir: Vector2i, repeat: bool) -> void:
	for i in 3:
		var at:=p+dir*i
		if not grid.inside(at) or not grid.sight(p,at):
			break
		for v in targets(u,false):
			if v.pos==at:
				if u.branch=="A":
					v.sunder=tick+100
				var pct:=220 if i==0 else 120
				_queue(u,v,roundi(pct*0.6) if repeat else pct,"U03")

func _after_attack(u: Unit,t: Unit) -> void:
	if u.first_hit and bond(u,"F02"):
		u.mana(15)
	if bond(u,"J03"):
		u.arrow_hits=u.arrow_hits+1 if u.arrow_target==t.id else 1
		u.arrow_target=t.id
		if u.arrow_hits%3==0:
			_queue(u,t,70,"follow")
	if u.combo_until>tick:
		_queue(u,t,55,"follow")
	if artifact(u,"R06") and u.reach>=3:
		var best: Unit=null
		for v in targets(u):
			if v!=t and Grid.dist(t.pos,v.pos)<=2 and (not best or Grid.dist(t.pos,v.pos)<Grid.dist(t.pos,best.pos)):
				best=v
		if best:
			_queue(u,best,55,"ricochet")

func _release(u: Unit) -> void:
	var act:=u.act
	var t:=unit(u.target)
	if act in ["attack","stab","E02","E03"]:
		super._release(u)
		if act=="attack":
			_after_attack(u,t)
		if act!="E03":
			u.first_hit=false
		return
	u.act=""
	if not u.enemy:
		u.mp=5 if "I08" in u.gear else 0
		u.next_skill=tick+30
		u.free_at=tick+6
	if u.first_hit and bond(u,"F02") and act in ["U04","U05"]:
		u.mana(15)
		u.first_hit=false
	match act:
		"U01":
			_grant(u,u,400)
			for v in targets(u,false):
				if v.code!="B01" and grid.in_range(u.pos,v.pos,1):
					_taunts.append(Vector2i(u.id,v.id))
			if u.branch=="B":
				var friend:=unit(u.ward) if u.cmd=="C05" and alive(u.ward) else _weakest(units.filter(func(v):return v!=u and not v.enemy and v.hp>0))
				if friend:
					_grant(u,friend,300)
		"U02":
			for v in targets(u,false):
				if grid.in_range(u.pos,v.pos,1):
					_queue(u,v,160,act)
					if v==t and u.branch=="A":
						_queue(u,v,120,act)
						_aid.append([v,"stun",15])
			if u.branch=="B":
				u.combo_until=tick+80
		"U03":
			var dir:=(t.pos-u.pos).sign()
			_pierce(u,t.pos,dir,false)
			if u.branch=="B":
				delayed.append([tick+6,u,t.pos,dir])
		"U04":
			_queue(u,t,140,act)
			var left:=2
			for v in targets(u):
				if left>0 and v!=t and grid.in_range(u.pos,v.pos,_skill_range(u)):
					_queue(u,v,140,act)
					left-=1
			if u.branch=="B":
				for i in left:
					_queue(u,t,90,"extra")
		"U05":
			var q:=_open_near(t.pos,u.id,u.pos)
			if q!=Grid.NONE:
				var prior:=u.pos
				u.pos=q
				_queue(u,t,210,act)
				if u.branch=="A":
					_aid.append([t,"silence",40])
				elif u.branch=="B":
					u.pos=prior
					_grant(u,u,160)
				u.stationary=tick
		"U06":
			var wounded:=_wounded(u)
			var first:=_weakest(wounded)
			if first:
				_heal(u,first,roundi(u.atk*2.6))
				if u.branch=="B":
					_cleanse(first)
					wounded.erase(first)
					if wounded:
						_heal(u,_weakest(wounded),roundi(u.atk*1.8))
			if not _pet(u,"S01"):
				_spawn(u,"S01",u.pos)
		"U07":
			_flames(u,t.pos,175,act,true)
		"E05":
			_flames(u,u.mark,130,act,true)
		"U08":
			if bond(u,"F03"):
				_flames(u,u.mark,180,act,false)
			for v in targets(u,false):
				if Grid.dist(u.mark,v.pos)>1:
					continue
				if not bond(u,"F03"):
					_queue(u,v,180,act)
				if u.branch=="A":
					if v.pos==u.mark:
						_queue(u,v,140,act)
					else:
						impulses.append([v,(v.pos-u.mark).sign(),1])
			if u.branch=="B":
				var pet:=_pet(u,"S03")
				if pet:
					_heal(u,pet,pet.max_hp)
				else:
					_spawn(u,"S03",u.pos)
		"U10":
			for v in targets(u,false):
				if Grid.dist(u.pos,v.pos)<=2:
					_queue(u,v,125,act)
					impulses.append([v,(u.pos-v.pos).sign(),1])
					if u.branch=="A":
						_aid.append([v,"silence",30])
			if u.branch=="B":
				for v in units:
					if not v.enemy and v.hp>0 and Grid.dist(u.pos,v.pos)<=2:
						_grant(u,v,180)

func _commit_actions() -> void:
	for part in delayed:
		if part[0]==tick:
			_pierce(part[1],part[2],part[3],true)
	for u in units:
		if u.hp==0:
			continue
		for source in u.burns.keys():
			var burn: Dictionary=u.burns[source]
			if burn.next==tick:
				_burn_tick(u,burn,1)
				burn.left-=1
				burn.next+=20
				if burn.left<=0:
					u.burns.erase(source)
	super._commit_actions()

# Snapshot the origin. Applying a displacement or a second arrow must not change an earlier hit.
func _queue(u: Unit, v: Unit, power: int, act: String, vulnerability:=0) -> void:
	super._queue(u,v,power,act,vulnerability)
	var h: Dictionary=_hits.back()
	h.origin=u.pos if u else v.pos
	h.raw=u.atk*power if u else 0
	h.sequence=_hits.size()

func _damage(u: Unit,v: Unit,h: Dictionary) -> int:
	if h.act=="ember":
		return roundi(v.max_hp*0.04)
	var bonus:=0
	var reduction:=40 if v.fortify>tick else 0
	var magic: bool=h.act in ["U07","U10","E05","burn","reflect","barrel"] or (h.act=="U08" and bond(u,"F03"))
	var d:=Grid.dist(h.origin,v.pos)
	if h.act not in ["burn","reflect","barrel"]:
		if d>=4 and artifact(u,"R16"):
			bonus+=30
		if d>=4 and u.code=="U04" and u.branch=="A":
			bonus+=20
		if h.act in ["U07","U08"] and bond(u,"F03"):
			bonus+=20
	if v.code=="U01" and v.branch=="A" and v.shield()>0:
		reduction+=20
	if artifact(v,"R08") and tick-v.stationary>=40 and v.act!="walk":
		reduction+=22
	var armor:=v.resist if magic else v.armor-(30 if v.sunder>tick else 0)
	var raw: float=h.raw*(100+bonus)*(100+h.vuln)*(100-mini(80,reduction))/(1000000.0*(100+clampi(armor,-50,200)))
	if v.code=="B01":
		boss_total+=roundi(raw)
		if h.origin.y>2:
			var prevented:=roundi(raw*(0.35 if fractured else 0.90))
			front_cells[h.origin]=front_cells.get(h.origin,0)+prevented
			front_loss+=prevented
			h.prevented=prevented
			raw*=0.65 if fractured else 0.10
	return maxi(1,roundi(raw))

func _reactions(u: Unit,v: Unit,h: Dictionary,lost: int) -> void:
	if h.act in ["ember","burn","barrel","reflect","ricochet","follow","extra"] or lost==0:
		return
	if tick>=v.next_gain:
		v.mana(5)
		v.next_gain=tick+10
	var life:=18 if "I04" in u.gear else 0
	if bond(u,"J02") and u.hp*2<u.max_hp:
		life+=15
	if life:
		_heal(u,u,roundi(lost*life/100.0))
	var spines: int=(25 if "I03" in v.gear else 0)+(20 if artifact(v,"R13") else 0)
	if spines:
		_queue(v,u,100,"reflect")
		_hits.back().raw=lost*spines

func _apply() -> void:
	var killer: Dictionary={}
	while _hits:
		var batch:=_hits
		_hits=[]
		batch.sort_custom(func(a,b):return [a.src,a.order,a.dst,a.sequence]<[b.src,b.order,b.dst,b.sequence])
		for h in batch:
			var u:=unit(h.src)
			var v:=unit(h.dst)
			var damage:=_damage(u,v,h)
			var hp:=v.hp
			var shield:=v.shield()
			v.hp=maxi(0,v.hp-v.absorb(damage))
			var lost:=hp-v.hp
			if u and h.act!="barrel":
				u.damage+=lost
			var attack: String={"smash":"砸地","barrel":"油桶","burn":"燃烧","follow":"连击","extra":"追箭","reflect":"反伤","ricochet":"弹射"}.get(h.act,action_title(h.act))
			var text:=((u.title+"·"+attack) if u else "残火")+" → "+v.title+"  −"+str(damage)
			if h.has("prevented"):
				text+="  正面减免 "+str(h.prevented)
			var event:=record("hit",h.src,h.dst,text,h.act,{"amount":damage,"absorbed":shield-v.shield(),"lost":lost,"before":hp,"after":v.hp,"shield_before":shield,"shield_after":v.shield(),"parent":h.parent,"from":h.origin})
			if hp and not v.hp:
				killer[v.id]=[h.src,event]
			_reactions(u,v,h,lost)
	for pack in heals:
		var src: Unit=pack[0]
		var v: Unit=pack[1]
		var gain:=mini(v.max_hp-v.hp,pack[2])
		v.hp+=gain
		src.healed+=gain
		if gain:
			record("heal",src.id,v.id,src.title+"治疗"+v.title+" +"+str(gain))
	heals.clear()
	for pair in _taunts:
		if alive(pair.x) and alive(pair.y):
			var v:=unit(pair.y)
			v.taunt_id=pair.x
			v.taunt_end=tick+30
			if v.act=="walk":
				_cancel(v,"嘲讽")
	_taunts.clear()
	for a in _aid:
		_control(a[0],a[1],a[2])
	_aid.clear()
	for entry in impulses:
		var v: Unit=entry[0]
		if v.hp>0 and v.code!="B01":
			var q: Vector2i=v.pos+entry[1]
			if grid.can_step(v.pos,q) and not occupied(v.id).has(q):
				_cancel(v,"位移")
				v.pos=q
				_record_move(v)
	impulses.clear()
	for id in killer:
		var v:=unit(id)
		if v.hp>0:
			continue
		if "I16" in v.gear and not v.saved:
			v.saved=true
			v.hp=roundi(v.max_hp*0.25)
			_cleanse(v)
			record("heal",id,id,"破晓灯芯 · 保命并净化","I16")
			continue
		var source: int=killer[id][0]
		v.act=""
		v.death=tick
		if source:
			unit(source).kills+=1
		record("death",source,id,v.title+"阵亡 · "+Grid.label(v.pos),"",{"parent":killer[id][1]})
	if killer:
		for u in units:
			if u.focus and not alive(u.focus):
				u.focus=0
				u.next_ai=tick
				if u.act=="walk":
					_cancel(u,"目标阵亡")
	if boss_id and not fractured and unit(boss_id).hp*2<=unit(boss_id).max_hp:
		fractured=true
		if smash_start>80:
			smash_start=maxi(tick+1,smash_start-40)
		record("alert",boss_id,0,"甲板碎裂 · 正面可造成 65% 伤害")

func _finish() -> void:
	var party:=false
	var enemies:=false
	for u in units:
		if u.hp>0 and not u.derived:
			if u.enemy:
				enemies=true
			else:
				party=true
	if boss_id and not alive(boss_id):
		enemies=false
	if not party or not enemies or tick>=1500:
		outcome="win" if party and not enemies else "loss"
		record("end",0,0,"战斗胜利" if outcome=="win" else ("战斗超时" if party else "我方全灭"))
