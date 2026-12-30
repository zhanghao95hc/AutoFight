extends "res://src/core/battle.gd"

const DB=preload("res://src/core/chapter.gd")
var relics: Array
var links: Array
var boss_id:=0
var commanders: Array[Unit]=[]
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
var hazards:=preload("res://src/core/encounters.gd").new()
var coffin:=false
var altar:=0
var contract_count:=0
var chorus:=0
var constellations:=0
var endgame_hero:=0
var last_caster:=0
var rewind_targets: Dictionary={}
var seed_id:=0
var direct_execution:=false
var has_flags:=false
var reaction_depth:=0
var reaction_count:=0
var next_wave: Array=[]
var pending_revival: Array=[]
var broken_chain:=false
const SECONDARY=["ember","reflect","burn","barrel","pool","follow","extra","ricochet","shatter","sacrifice","alchemy","skeleton","thaw"]

func _init(data: Dictionary) -> void:
	super(data)
	seed_id=data.get("seed",0)
	direct_execution=data.get("rules","")==preload("res://src/core/balance.gd").CURRENT
	hazards.declining=direct_execution
	relics=data.get("relics",[])
	links=data.get("links",[])
	var members:=units.filter(func(u):return not u.enemy)
	var gaps:=clampi(data.get("cap",5)-members.size(),0,5) if "R05" in relics else 0
	var copy: Unit
	for u in units:
		hazards.register(u)
		if u.enemy and u.code.begins_with("B"):commanders.append(u)
		if u.code=="B01":
			boss_id=u.id
		if u.enemy:
			continue
		if u.branch:
			u.title=DB.title(u)
		if not copy or u.star<copy.star or (u.star==copy.star and u.id==data.get("mirror",0)):
			copy=u
		if "I01" in u.gear:
			u.max_hp+=120
			u.armor+=28
		if "I02" in u.gear:
			u.resist+=32
		if "I05" in u.gear:
			u.atk+=20
		if "I17" in u.gear:
			has_flags=true
		if "I19" in u.gear:
			u.atk+=16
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
		u.saved_attack=u.atk
		u.base_bonus=12*gaps
		if "R19" in relics:
			if u.gear.size()==2:
				u.base_bonus+=18
			elif not u.gear:
				u.armor+=15
				u.resist+=15
		if bond(u,"J06"):
			u.mana(20)
		u.atk=roundi(u.atk*(100+u.base_bonus)/100.0)
		if "R22" in relics and u.pos.y==5:
			u.grant("R22",roundi(u.max_hp*0.2),120)
		u.hp=u.max_hp
		if bond(u,"F01"):
			u.grant("F01",roundi(u.max_hp*0.15),160)
	for u in members:
		if u.code=="U06":
			_spawn(u,"S01",u.pos)
	if copy and "R02" in relics:
		_spawn(copy,copy.code,copy.pos)
	_adjacent=_proximity()
	_update_auras()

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
	if code=="S02":
		var maximum:=5 if owner.code=="U11" and owner.branch=="A" else 3
		if units.filter(func(u):return u.owner==owner.id and u.code==code and u.hp).size()>=maximum:
			record("alert",owner.id,0,"骨卒已达个人上限")
			return
	var slot:=p if code=="S04" and not occupied().has(p) else _open_near(p)
	if slot==Grid.NONE or units.filter(func(u):return u.enemy==owner.enemy and u.derived and u.hp>0).size()>=8:
		record("alert",owner.id,0,"召唤失败 · 无可用空位" if slot==Grid.NONE else "召唤失败 · 达到衍生物上限")
		return
	var twin:=code==owner.code
	summons+=1
	var pet:=Unit.new({"id":summons,"code":code,"cell":Grid.label(slot),"owner":owner.id,"copy":twin,"enemy":owner.enemy,"star":owner.star if twin else 1,"branch":owner.branch if twin else ""},100)
	var hp_factor:=0.6
	var power:=0.6
	if code=="S01":
		hp_factor=0.65*(1.6 if owner.branch=="A" else 1.0)
		power=0.55
	elif code=="S02":
		hp_factor=0.32
		power=0.45
	elif code=="S04":
		hp_factor=0.30
		power=0.50
	elif code=="S03":
		hp_factor=0.38
		power=0.48
	else:
		pet.title="镜·"+owner.title
	if code in ["S01","S02","S03"]:
		hp_factor*=1.0+(0.2 if bond(owner,"J05") else 0.0)+(0.15 if "I12" in owner.gear else 0.0)
		if "I12" in owner.gear:
			power*=1.35
	pet.hp=roundi(owner.max_hp*hp_factor)
	pet.max_hp=pet.hp
	pet.atk=roundi((owner.atk if not owner.saved_attack else owner.saved_attack*(100+owner.base_bonus)/100.0)*power)
	pet.saved_attack=pet.atk
	pet.free_at=tick+1
	units.append(pet)
	by_id[pet.id]=pet
	record("spawn",owner.id,pet.id,owner.title+"召出"+pet.title,code)
	if code=="S01" and owner.branch=="A":
		for v in targets(pet,false):
			if Grid.dist(slot,v.pos)==1 and not v.code.begins_with("B"):
				v.taunt_id=pet.id
				v.taunt_end=tick+20

func _on_guard(g: Unit,_t: Unit) -> void:
	if bond(g,"J01"):
		g.guard_ready=tick+80
	if artifact(g,"R18"):
		for v in [g,unit(g.ward)]:
			_heal(g,v,roundi(v.max_hp*0.12))

func _movement(u: Unit) -> Dictionary:
	var speed:=25 if bond(u,"F02") else 0
	if "I13" in u.gear:
		speed+=15
	if artifact(u,"R15") and tick<120:
		speed+=35
	if u.slow>tick:
		speed-=u.slow_pct
	var factor:=100+clampi(speed,-50,100)
	var stride:=ceili(800.0/factor)
	var water:=stride if "I14" in u.gear or artifact(u,"R22") else ceili(1600.0/factor)
	var rules:={"stride":stride,"water":water}
	if hazards.breath_due and not u.enemy and not u.derived and u.pos.y not in hazards.breath_rows:
		rules.avoid_rows=hazards.breath_rows
	return rules

func _move_cost(u: Unit,q: Vector2i) -> int:
	var move:=_movement(u)
	return move.water if grid.at(q)=="river" else move.stride

func _period(u: Unit) -> int:
	var haste: int=(22 if "I06" in u.gear else 0)+(25 if u.haste>tick else 0)
	if "I07" in u.gear:
		haste+=4*mini(8,u.swings)
	if artifact(u,"R15"):
		haste+=35 if tick<120 else (-15 if tick<180 else 0)
	for expiry in [u.glove_until,u.execution_until]:
		if expiry>tick:
			haste+=30
	if u.fury_until>tick:
		haste+=50
	return ceili(100.0*u.period/(100+clampi(haste,-50,100)))

func _skill_range(u: Unit) -> int:
	return Roster.STATS[u.code][5]+(1 if u.code=="U04" and u.branch=="A" else 0)

func _rush(u: Unit) -> bool:
	return u.cmd=="C04" and u.first_hit and tick<=(160 if boss_id else 80)

func _rank(u: Unit, v: Unit, cost: int, flank: bool) -> Array:
	var priority:=0.0
	var d:=Grid.dist(u.pos,v.pos)
	if u.taunt_id==v.id:
		priority=-10000
	elif u.cmd=="C02":
		priority=-5000 if v.code.begins_with("B") else -float(v.atk)/v.period
	elif u.cmd=="C03" or u.code=="E10":
		priority=float(v.hp)/v.max_hp-(0.099999 if v.id==u.focus else 0.0)
	elif u.cmd=="C06" and alive(u.ward):
		priority=-1 if v.id==unit(u.ward).last_focus else 0
	elif flank:
		priority=-3 if v.code=="B01" else (-2 if v.reach>=3 else (-1 if v.pos.y<2 else 0))
	elif u.code.begins_with("B"):
		priority=d
	elif v.id==u.focus and u.blocked<20:
		priority=-1
	return [priority,cost,d,float(v.hp)/v.max_hp,v.id]

# Immobile units cannot improve by moving. With a decapitation order any
# reachable boss at cost zero outranks all other paths. Keep the same tie-breaks.
func _direct(u: Unit,stationary: bool) -> Dictionary:
	var pick: Array=[]
	var radius:=u.reach if stationary else grid.radius(u.pos,u.reach)
	for t: Unit in (units if stationary else commanders):
		if t.enemy==u.enemy or not t.hp or t.hidden or Grid.dist(u.pos,t.pos)>radius:continue
		if u.code!="S03" and not grid.sight(u.pos,t.pos):continue
		var candidate:=_rank(u,t,0,false)
		if not pick or candidate<pick:pick=candidate
	if not pick:return {}
	return {"path":[],"focus":pick[4],"reason":Roster.COMMANDS[u.cmd]}

func plan(u: Unit,taken: Dictionary) -> Dictionary:
	if u.cmd=="C00" and (u.code=="S03" or u.code.begins_with("B")):
		return _direct(u,true)
	if u.cmd=="C02" and not u.taunt_id and not u.enemy and not u.derived and commanders:
		var direct:=_direct(u,false)
		if direct:return direct
	# For autonomous / hold orders an attackable focus has the unique
	# best priority and zero movement cost. Other rankings still use all ties.
	if u.focus and u.blocked<20 and not u.taunt_id and (u.cmd=="C00" or u.cmd=="C01") and u.code!="E10" and u.code!="S03" and not u.code.begins_with("B"):
		var target:=unit(u.focus)
		if target and target.hp>0 and not target.hidden and target.enemy!=u.enemy and grid.in_range(u.pos,target.pos,grid.radius(u.pos,u.reach)):
			return {"path":[],"focus":target.id,"reason":Roster.COMMANDS[u.cmd]}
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
	# A high tile is the largest possible range bonus. Even a perfectly clear
	# path takes this many ticks. Stop when no remaining target can win the
	# full ranking (including HP, distance and id).
	var max_reach:=u.reach+int(u.reach>=3)
	var bounds: Array=[]
	for t in enemies:
		var steps:=maxi(0,Grid.dist(u.pos,t.pos)-max_reach)
		bounds.append(_rank(u,t,steps*rules.stride,rush))
	bounds.sort()
	for lower in bounds:
		if score and lower>=score:break
		var t:=unit(lower[4])
		rules.flank=rush and t.code=="B01"
		var loc: Dictionary={}
		if u.code.begins_with("B") or u.code=="S03":
			if Grid.dist(u.pos,t.pos)>u.reach or (u.code.begins_with("B") and not grid.sight(u.pos,t.pos)):
				continue
			loc={"path":[],"g":0}
		elif (not rules.flank or u.pos.y<=2) and grid.in_range(u.pos,t.pos,grid.radius(u.pos,u.reach)):
			loc={"path":[],"g":0}
		else:
			loc=grid.route(u.pos,t.pos,u.reach,taken,leash,true,rules)
		if not loc:
			continue
		var candidate:=_rank(u,t,loc.g,rush)
		if not score or candidate<score:
			score=candidate
			best={"path":loc.path,"focus":t.id,"reason":"绕到石像侧面" if rules.flank else Roster.COMMANDS[u.cmd]}
	if not best and u.cmd=="C01" and u.pos!=u.anchor:
		var home:=grid.route(u.pos,u.anchor,0,taken,u.anchor,false,rules)
		if home:
			return {"focus":0,"path":home.path,"reason":"返回锚点"}
	return best

func _avoid(u: Unit,taken: Dictionary) -> Vector2i:
	return hazards.avoid(self,u,taken) if hazards.breath_due else Grid.NONE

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
	if u.code in hazards.ACTIONS or u.code.begins_with("B"):
		hazards.schedule(self,u)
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
	for u in units:
		if u.hp and u.act=="walk" and u.due==tick:
			u.walked=mini(3,u.walked+1)
	super._arrivals()
	if tick==200 and "R04" in relics:
		_rewind()
	if has_flags:
		_update_auras()
	for u in units:
		if u.pos!=u.old_pos:_record_move(u)

func _weakest(list: Array) -> Unit:
	var pick: Unit=null
	for v in list:
		if not pick or v.hp*pick.max_hp<v.max_hp*pick.hp:
			pick=v
	return pick

func _wounded(u: Unit) -> Array:
	return units.filter(func(v):return v.hp>0 and v.enemy==u.enemy and v.hp<v.max_hp)

func _can_charge(u: Unit, options: Array) -> bool:
	if not u.hold or u.code not in ["U02","U03","U04","U07","U08","U09","U10"]:
		return true
	if u.charge_since<0:
		u.charge_since=tick
	if tick-u.charge_since>=40 or targets(u,false).size()<=1:
		return true
	if u.code in ["U07","U08","U09"]:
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
	if u.root_until>tick and u.code=="U05":
		return false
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
			if u.hold and u.code in ["U03","U07","U09"]:
				var most: Array=[]
				for t in options:
					var count:=0
					var dir: Vector2i=(t.pos-u.pos).sign()
					for v in targets(u,false):
						if (u.code in ["U07","U09"] and Grid.dist(t.pos,v.pos)<=1) or (u.code=="U03" and v.pos in [t.pos,t.pos+dir,t.pos+dir*2] and grid.sight(t.pos,v.pos)):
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
	if u.act=="attack" and u.code!="S03":return super._legal_release(u)
	if u.act in hazards.ACTIONS:
		return true
	if u.act in ["U06","U08","U10","E05"]:
		return true
	if u.act=="U05":
		return alive(u.target) and Grid.dist(unit(u.target).pos,u.pos)<=4
	if u.act in ["U03","U04","U07","U09","U11","U12"]:
		return alive(u.target) and grid.in_range(u.pos,unit(u.target).pos,_skill_range(u))
	if u.code=="S03":
		return alive(u.target) and Grid.dist(unit(u.target).pos,u.pos)<=4
	return super._legal_release(u)

func _grant(u: Unit,t: Unit,pct: int) -> void:
	var amount:=roundi(u.atk*pct*(1.2 if "I11" in u.gear else 1.0)/100.0)
	t.grant(str(u.id),amount,tick+100)
	record("shield",u.id,t.id,u.title+"施盾 → "+t.title+" +"+str(amount),u.code)

func _heal(u: Unit,v: Unit,amount: int,kind:="heal") -> void:
	var boost: int=(30 if "I11" in u.gear else 0)+(20 if bond(u,"J05") else 0)
	heals.append([u,v,roundi(amount*(100+boost)/100.0),kind])

func _cleanse(u: Unit) -> void:
	u.taunt_id=0
	u.root_until=0
	u.frost=0
	u.frost_source=0
	u.slow=0
	u.cuts=0
	u.cracked=0
	u.sunder=0
	u.stun=0
	u.silenced=0
	u.burns.clear()

func _control(t: Unit,kind: String,steps: int,src:=0) -> void:
	if not t.hp:
		return
	if kind in ["silence","freeze"] and "I02" in t.gear and not t.parried:
		t.parried=true
		record("alert",t.id,t.id,"钟楼披肩抵消控制")
		return
	match kind:
		"silence":
			if t.code.begins_with("B"):
				return
			t.silenced=maxi(t.silenced,tick+steps)
			if t.act.begins_with("E") or t.act.begins_with("U") or t.act=="stab":
				_cancel(t,"沉默")
		"root":
			t.root_until=maxi(t.root_until,tick+steps)
			if t.act in ["walk","U05"]:
				_cancel(t,"定身")
		"slow":
			t.slow_pct=35 if src==0 else src
			t.slow=tick+steps
		_:
			var expiry:=tick+(ceili(steps*0.5) if t.code.begins_with("B") else steps)
			t.stun=maxi(t.stun,expiry)
			if kind=="freeze":
				t.frost=maxi(t.frost,expiry)
				t.frost_source=src
			_cancel(t,"控制")
	record("control",0,t.id,t.title+"受到"+{"freeze":"冻结","stun":"眩晕","slow":"减速","root":"定身","silence":"沉默"}[kind])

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
			ignite(u,v)
	blast(u,center)

func blast(u: Unit,center: Vector2i) -> void:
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
				_hits.back().piercing=not repeat and u.star==3

func _after_attack(u: Unit,t: Unit) -> void:
	u.swings+=1
	if u.walked>=3 and "I05" in u.gear:
		u.walked=0
		_queue(u,t,80,"extra")
	if "I09" in u.gear and u.swings%3==0:
		ignite(u,t)
		blast(u,t.pos)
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
	if act in hazards.ACTIONS:
		hazards.release(self,u)
		return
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
		u.surge_count=0
		u.spell_hits.clear()
		_successful_cast(u)
	if u.first_hit and bond(u,"F02") and act in ["U04","U05"]:
		u.mana(15)
		u.first_hit=false
	match act:
		"U01":
			_grant(u,u,400)
			if u.star==3:
				for ally in units:
					if ally!=u and not ally.enemy and ally.hp and Grid.dist(u.pos,ally.pos)==1:
						_grant(u,ally,150)
			for v in targets(u,false):
				if not v.code.begins_with("B") and grid.in_range(u.pos,v.pos,1):
					_taunts.append(Vector2i(u.id,v.id))
			if u.branch=="B":
				var friend:=unit(u.ward) if u.cmd=="C05" and alive(u.ward) else _weakest(units.filter(func(v):return v!=u and not v.enemy and v.hp>0))
				if friend:
					_grant(u,friend,300)
		"U02":
			var hits:=0
			for v in targets(u,false):
				if grid.in_range(u.pos,v.pos,1):
					hits+=1
					_queue(u,v,160,act)
					if v==t and u.branch=="A":
						_queue(u,v,120,act)
						_aid.append([v,"stun",15])
			if u.branch=="B":
				u.combo_until=tick+80
			if u.star==3:
				_heal(u,u,roundi(u.max_hp*mini(hits,4)*0.05))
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
				if u.star==3 and t.hp*10<4*t.max_hp:
					_queue(u,t,100,"execute")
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
				if u.star==3:
					first.pulse_by=u.id
					first.pulse_at=tick+20
					first.pulse_left=3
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
			if u.star==3:
				hazards.pools.append({"p":u.mark,"left":3,"next":tick+20,"power":50,"src":u})
				blast(u,u.mark)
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
		"U09":
			for v in targets(u,false):
				if Grid.dist(t.pos,v.pos)<=1:
					_queue(u,v,135,act)
					if u.star==3:
						v.cracked=tick+100
					_aid.append([v,"freeze",50 if u.branch=="A" and t==v else 20,u.id if u.branch=="B" else 0])
		"U11":
			_queue(u,t,120,act)
			for i in (3 if u.branch=="A" else 2):
				_spawn(u,"S02",t.pos)
			if u.star==3:
				for v in units:
					if v.code=="S02" and not v.enemy and v.hp:
						v.wrath=tick+100
						v.atk=roundi(v.saved_attack*1.3)
		"U12":
			_queue(u,t,180+roundi(200.0*(t.max_hp-t.hp)/t.max_hp),act)
			if u.star==3:
				for v in targets(u,false):
					if v!=t and Grid.dist(t.pos,v.pos)<=1:
						_queue(u,v,roundi(0.7*(180+200.0*(v.max_hp-v.hp)/v.max_hp)),"reap")
						break
		"U10":
			var hits:=0
			for v in targets(u,false):
				if Grid.dist(u.pos,v.pos)<=2:
					_queue(u,v,125,act)
					hits+=1
					impulses.append([v,(u.pos-v.pos).sign(),1])
					if u.branch=="A":
						_aid.append([v,"silence",30])
			if u.star==3 and hits:
				_heal(u,u,roundi(u.max_hp*mini(4,hits)*0.06))
			if u.branch=="B":
				for v in units:
					if not v.enemy and v.hp>0 and Grid.dist(u.pos,v.pos)<=2:
						_grant(u,v,180)

func _commit_actions() -> void:
	if hazards.pools:hazards.terrain(self)
	for part in delayed:
		if part[0]==tick:
			_pierce(part[1],part[2],part[3],true)
	for u in units:
		if u.hp==0 or not u.burns:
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
	if h.act=="execute":
		h.magic=false
		return roundi(h.raw/100.0)
	var bonus:=0
	if h.act not in SECONDARY:
		if ("I19" in u.gear or u.code=="E10") and v.hp*100<v.max_hp*35:
			bonus+=30
		if bond(u,"J04") and v.focus!=u.id:
			bonus+=25
		if bond(u,"J06") and (v.burns or v.frost>tick):
			bonus+=15
	var reduction:=40 if v.fortify>tick else 0
	var magic: bool=h.act in ["U07","U09","U10","U11","E05","burn","reflect","barrel","west","E08","E13","breath","pool","alchemy","shatter","skeleton","thaw","flare"] or (h.act=="U08" and bond(u,"F03"))
	var d:=Grid.dist(h.origin,v.pos)
	h.magic=magic
	if h.act not in SECONDARY:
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
	var armor:=v.resist-(25 if v.cracked>tick else 0) if magic else v.armor-(30 if v.sunder>tick else 0)-(8*v.cuts if v.immune_until>tick else 0)
	if armor>0 and h.get("piercing",false):
		armor=roundi(armor*0.5)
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
	if not u or h.act in SECONDARY:
		return
	if h.act=="attack" and "I15" in u.gear:
		v.cuts=mini(4,v.cuts+1) if v.immune_until>tick else 1
		v.immune_until=tick+80
	if h.act==u.code and not u.enemy:
		if not u.spell_hits.has(v.id):
			u.spell_hits[v.id]=true
			if "I10" in u.gear:
				_aid.append([v,"slow",60])
			elif u.code=="U04" and u.star==3:
				_aid.append([v,"slow",40,30])
			if u.spell_hits.size()==3 and u.code in ["U02","U03","U04","U07","U08","U09","U10"] and artifact(u,"R25"):
				u.tempo_until=tick+80
				_update_auras()
				u.mana(15)
	if v.frost>tick and v.last_thaw<=tick and artifact(u,"R09") and (h.act=="U07" or (h.act=="U08" and bond(u,"F03"))):
		if v.stun==v.frost:
			v.stun=0
		v.frost=0
		v.frost_source=0
		v.last_thaw=tick+20
		_queue(u,v,160,"shatter")
	if not lost:
		return
	if tick>=v.next_gain:
		v.mana(5)
		v.next_gain=tick+10
	var life:=18 if "I04" in u.gear else 0
	if bond(u,"J02") and u.hp*2<u.max_hp:
		life+=15
	if u.fury_until>tick:
		life+=35
	if life:
		_heal(u,u,roundi(lost*life/100.0),"drain")
	if h.act in ["U12","reap"] and u.branch=="B":
		_heal(u,u,roundi(lost*0.65),"drain")
	var spines: int=(25 if "I03" in v.gear else 0)+(20 if artifact(v,"R13") else 0)
	# Old simulations returned early here on execution before queuing thorns.
	if v.code=="E11" and h.act=="execute" and not direct_execution:return
	if v.code=="E11" and not h.magic:
		spines+=20
	if spines:
		_queue(v,u,100,"reflect")
		_hits.back().raw=lost*spines

func _apply() -> void:
	reaction_count=0
	reaction_depth=0
	if not _hits and not heals and not _taunts and not _aid and not impulses:
		if not boss_id or fractured or unit(boss_id).hp*2>unit(boss_id).max_hp:
			reaction_depth=1
			return
	while true:
		reaction_depth+=1
		reaction_count+=_hits.size()+heals.size()
		if reaction_depth>8 or reaction_count>512:
			broken_chain=true
			push_error("Reaction limit at seed %d step %d : %s"%[seed_id,tick,_hits])
			_hits.clear()
			heals.clear()
			break
		_apply_wave()
		if not _hits and not heals:
			break

func _apply_wave() -> void:
	var killer: Dictionary={}
	if _hits:
		var batch:=_hits
		_hits=[]
		batch.sort_custom(func(a,b):return [a.src,a.order,a.dst,a.sequence]<[b.src,b.order,b.dst,b.sequence])
		for h in batch:
			var u:=unit(h.src)
			var v:=unit(h.dst)
			if v.stopped or v.death>=0:
				continue
			var damage:=_damage(u,v,h)
			var hp:=v.hp
			var shield:=v.shield()
			v.hp=maxi(0,v.hp-v.absorb(damage))
			var lost:=hp-v.hp
			if u and h.act!="barrel":
				u.damage+=lost
			var attack: String={"execute":"处决","alchemy":"炼金","shatter":"碎冰","skeleton":"种骨","thaw":"解冻","pool":"火池","flare":"爆燃","west":"西钟","breath":"龙息","wing":"翼击","reap":"索命","smash":"砸地","barrel":"油桶","burn":"燃烧","follow":"连击","extra":"追箭","reflect":"反伤","ricochet":"弹射"}.get(h.act,action_title(h.act))
			var text:=((u.title+"·"+attack) if u else "残火")+" → "+v.title+"  −"+str(damage)
			if h.has("prevented"):
				text+="  正面减免 "+str(h.prevented)
			var event:=record("hit",h.src,h.dst,text,h.act,{"amount":damage,"absorbed":shield-v.shield(),"lost":lost,"before":hp,"after":v.hp,"shield_before":shield,"shield_after":v.shield(),"parent":h.parent,"from":h.origin})
			if hp and not v.hp:
				killer[v.id]=[h.src,event,h.act]
			_reactions(u,v,h,lost)
	if heals:_heal_batch()
	for pair in _taunts:
		if alive(pair.x) and alive(pair.y):
			var v:=unit(pair.y)
			v.taunt_id=pair.x
			v.taunt_end=tick+30
			if v.act=="walk":
				_cancel(v,"嘲讽")
	_taunts.clear()
	for a in _aid:
		_control(a[0],a[1],a[2],a[3] if a.size()>3 else 0)
	_aid.clear()
	for entry in impulses:
		var v: Unit=entry[0]
		if v.hp>0 and not v.code.begins_with("B"):
			if "I13" in v.gear and not v.planted:
				v.planted=true
				continue
			for i in entry[2]:
				var q: Vector2i=v.pos+entry[1]
				if not grid.can_step(v.pos,q) or occupied(v.id).has(q):
					break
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
		if artifact(v,"R11") and not coffin:
			coffin=true
			v.hp=1
			v.grant("R11",roundi(v.max_hp*0.60),tick+60)
			record("shield",id,id,"空棺 · 留下 1 生命")
			continue
		if v.code in ["B02","B02E"]:
			hazards.stop(self,v)
			continue
		var source: int=killer[id][0]
		if source and killer[id][2] in ["U12","reap"] and unit(source).branch=="A":
			unit(source).mana(unit(source).cap)
		v.act=""
		v.death=tick
		if source:
			unit(source).kills+=1
		record("death",source,id,v.title+"阵亡 · "+Grid.label(v.pos),"",{"parent":killer[id][1]})
		_on_death(v,source,killer[id][2])
	if killer:
		_update_auras()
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
	if hazards.resolve(self) or (boss_id and not alive(boss_id)):
		enemies=false
	if not party or not enemies or tick>=1500:
		outcome="win" if party and not enemies else "loss"
		record("end",0,0,"战斗胜利" if outcome=="win" else ("战斗超时" if party else "我方全灭"))

func _update_auras() -> void:
	var flags: Array=units.filter(func(u):return u.hp and "I17" in u.gear) if has_flags else []
	var members: Array=units.filter(func(u):return not u.enemy and not u.derived and u.hp)
	if "R20" in relics and not endgame_hero and members.size()==1:
		var hero: Unit=members[0]
		endgame_hero=hero.id
		hero.fury_until=tick+100
		record("alert",hero.id,0,"最后一封信 · 独自迎战")
	for u in units:
		if u.enemy or not u.hp or not u.saved_attack:
			continue
		var boost: int=altar*4 if not u.derived else (30 if u.wrath>tick else 0)
		if u.tempo_until>tick:
			boost+=35
		if flags.any(func(v):return Grid.dist(u.pos,v.pos)<=1):
			boost+=12
		u.atk=roundi(u.saved_attack*(100+u.base_bonus+boost)/100.0)

func _rewind() -> void:
	var heroes:=units.filter(func(v):return not v.enemy and not v.derived and v.hp)
	var taken:=occupied()
	for u in heroes:
		taken.erase(u.pos)
		if u.act=="walk":
			taken.erase(u.dest)
		_cancel(u,"时间沙漏")
		u.next_ai=tick
		u.stationary=tick
	var reserved: Dictionary={}
	for u in heroes:
		if not taken.has(u.anchor):
			reserved[u.id]=u.anchor
			taken[u.anchor]=u.id
	for u in heroes:
		if not reserved.has(u.id):
			var distance:=100
			for y in 8:
				for x in 10:
					var p:=Vector2i(x,y)
					if grid.valid(p) and not taken.has(p) and Grid.dist(p,u.anchor)<distance:
						reserved[u.id]=p
						distance=Grid.dist(p,u.anchor)
			taken[reserved[u.id]]=u.id
		u.pos=reserved[u.id]
		u.old_pos=u.pos
		record("teleport",u.id,0,u.title+"随沙漏回到 "+Grid.label(u.pos))

func _refresh() -> void:
	for u in units:
		if not u.hp:
			continue
		if u.wrath==tick or u.tempo_until==tick:
			_update_auras()
		if tick%20==0 and grid.at(u.pos)=="rune":
			u.mana(4)
		if tick%80==0 and "I18" in u.gear:
			_heal(u,u,roundi(u.max_hp*0.06),"regen")
		if u.pulse_at==tick and u.pulse_left:
			u.pulse_left-=1
			u.pulse_at+=20
			_heal(unit(u.pulse_by),u,roundi(unit(u.pulse_by).atk*0.6))
		if u.frost and u.frost==tick:
			u.frost=0
			if u.frost_source:
				_queue(unit(u.frost_source),u,100,"thaw")
				u.frost_source=0
	super._refresh()

func ignite(source: Unit,v: Unit) -> void:
	var enhanced:=source.code=="U07" and source.branch=="A"
	var duration:=4 if enhanced else 3
	if not source.enemy and "R14" in relics:
		duration+=2
	v.burns[source.id]={"src":source.id,"amount":source.atk*(55 if enhanced else 30),"left":duration,
		"next":tick+20,"origin":source.pos}
	if v.burns.size()>2:
		var weak: int=source.id
		for k in v.burns:
			if v.burns[k].amount<v.burns[weak].amount:
				weak=k
		v.burns.erase(weak)

func _successful_cast(u: Unit) -> void:
	if "I20" in u.gear:
		u.glove_until=tick+60
		u.grant("I20",100,tick+100)
	if u.derived:
		return
	chorus+=1
	if u.first_cast and bond(u,"F04"):
		for ally in units:
			if not ally.enemy and ally.hp and not ally.derived:
				ally.grant("F04-"+str(u.id),120,tick+100)
	u.first_cast=false
	var recipient: Unit
	for ally in units:
		if ally==u or ally.enemy or ally.derived or not ally.hp:
			continue
		if "R21" in relics:
			ally.gains=ally.gains.filter(func(t):return tick-t<20)
			if ally.gains.size()<3:
				ally.gains.append(tick)
				ally.mana(3)
		if not recipient or ally.mp*recipient.cap<recipient.mp*ally.cap:
			recipient=ally
	if "R24" in relics and chorus%4==0 and constellations<3 and recipient:
		recipient.mana(recipient.cap)
		constellations+=1
		record("alert",u.id,recipient.id,"灰烬星盘 · "+recipient.title+"法力充满")

func _on_death(v: Unit,source: int,act: String) -> void:
	var attacker:=unit(source)
	if attacker and v.enemy and not v.derived and artifact(attacker,"R10") and attacker.next_formation<=tick:
		attacker.next_formation=tick+20
		attacker.mana(30)
		attacker.execution_until=tick+40
	if attacker and attacker.star==3 and act=="U07" and attacker.surge_count<3:
		attacker.surge_count+=1
		for t in targets(attacker,false):
			if Grid.dist(v.pos,t.pos)<=1:
				_queue(attacker,t,100,"flare")
		blast(attacker,v.pos)
	if v.enemy:
		return
	if "R03" in relics:
		altar=mini(10,altar+1)
	for u in units:
		if not u.hp or u.enemy:
			continue
		if bond(u,"F05"):
			u.soul_times=u.soul_times.filter(func(t):return tick-t<20)
			if u.soul_times.size()<2:
				u.soul_times.append(tick)
				u.mana(8)
		if u.code=="U11" and u.branch=="B" and v.code=="S02" and v.owner==u.id:
			var weak:=_weakest(_wounded(u))
			if weak:
				_heal(u,weak,roundi(u.atk*0.9))
	if v.code in ["S01","S02"] and "R12" in relics:
		for t in targets(v,false):
			if Grid.dist(v.pos,t.pos)<=1:
				_queue(v,t,100,"skeleton")
				_hits.back().raw=v.max_hp*25
	if "R01" in relics and not v.is_copy and v.code!="S04" and contract_count<8:
		contract_count+=1
		_spawn(v,"S04",v.pos)

func _heal_batch() -> void:
	var jobs:=heals
	heals=[]
	for pack in jobs:
		var src: Unit=pack[0]
		var v: Unit=pack[1]
		if v.death>=0 or v.stopped:
			continue
		var value: int=pack[2]
		if v.enemy and v.burns and "R14" in relics:
			value=roundi(value*0.6)
		var gain:=mini(v.max_hp-v.hp,value)
		v.hp+=gain
		src.healed+=gain
		if gain:
			record("heal",src.id,v.id,src.title+"治疗"+v.title+" +"+str(gain))
			if pack[3]=="heal" and artifact(src,"R07"):
				for target in targets(src,false):
					if Grid.dist(v.pos,target.pos)<=1:
						_queue(src,target,100,"alchemy")
						_hits.back().raw=gain*60
						_hits.back().origin=v.pos
		if value>gain and artifact(v,"R17"):
			var amount:=roundi(minf((value-gain)*0.60,v.max_hp*0.25))
			if amount:
				v.grant("R17",amount,tick+80)
				record("shield",src.id,v.id,"静水瓶 · 过量治疗转化 "+str(amount))
