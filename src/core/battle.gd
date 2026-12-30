extends RefCounted

const Unit = preload("res://src/core/fighter.gd")
const Grid = preload("res://src/core/grid.gd")
const Roster = preload("res://src/core/roster.gd")

var grid: Grid
var units: Array[Unit] = []
var by_id := {}
var events: Array[Dictionary] = []
var tick := 0
var outcome := ""
var drill := false
var oath := false
var _hits := []
var _taunts := []
var _cancelled := []
var _adjacent := {}

func _init(data: Dictionary) -> void:
	grid = Grid.new(data.map,data.get("flipped",false))
	drill = data.get("drill",false)
	var iron := {}
	var encounter: String = data.node if data.get("tuning") == Unit.Balance.TAG else ""
	for spec in data.army:
		var u := Unit.new(spec, data.get("rate",100), encounter)
		assert(grid.valid(u.pos) and not by_id.has(u.id) and not occupied().has(u.pos))
		units.append(u)
		by_id[u.id] = u
		if u.code in ["U01","U02","U03"]:
			iron[u.code] = true
		u.hidden = grid.at(u.pos)=="meadow"
	units.sort_custom(func(a,b): return a.id < b.id)
	oath = iron.size()>=2
	if oath:
		for u in units:
			if iron.has(u.code):
				u.grant("F01", roundi(u.hp*0.15),160)
		record("shield",0,0,"铁誓生效 · 开场护盾持续 8 秒","F01")
	if drill:
		tick = 59
		_start(unit(12),"leap",3,1)
		unit(12).start = 40
	_adjacent = _proximity()

func unit(id: int) -> Unit:
	return by_id.get(id)

func alive(id: int) -> bool:
	return by_id.has(id) and by_id[id].hp > 0

func targets(u: Unit, visible := true) -> Array[Unit]:
	var result: Array[Unit] = []
	for v in units:
		if v.hp>0 and v.enemy!=u.enemy and (not visible or not v.hidden):
			result.append(v)
	return result

func occupied(except := 0) -> Dictionary:
	var taken := {}
	for u in units:
		if (u.hp<=0 and not u.stopped) or u.id==except:
			continue
		taken[u.pos] = u.id
		if u.act=="walk":
			taken[u.dest] = u.id
	return taken

func record(key: String, src: int, dst: int, msg: String, skill := "", extra := {}) -> int:
	var n := events.size()+1
	var e := {"id":n, "tick":tick,"key":key,"src":src,"dst":dst,"msg":msg,"skill":skill}
	if by_id.has(src):
		e.from = unit(src).pos
	if by_id.has(dst):
		e.to = unit(dst).pos
	e.merge(extra,true)
	events.append(e)
	return n

func _start(u: Unit, act: String, target: int, duration: int) -> void:
	u.act = act
	u.start = tick
	u.due = tick+duration
	u.target = target
	u.hidden = false

func _cancel(u: Unit, cause: String) -> void:
	if u.act == "":
		return
	if u.act == "stab" and cause == "护卫拦截":
		_cancelled.append([u.id,u.target,u.due,u.parent_event])
	elif u.act.begins_with("U"):
		u.next_skill = tick+10
	if u.act!="walk":
		record("interrupt",u.id,u.target,u.title+"的"+action_title(u.act)+"被打断 · "+cause,u.act)
	u.act = ""
	u.dest = Grid.NONE
	u.next_ai = tick

static func action_title(act: String) -> String:
	if Roster.STATS.has(act):
		return Roster.STATS[act][8]
	return {"attack":"普攻","leap":"飞跃","stab":"突刺","walk":"移动"}.get(act,"待命")

func lock_target(raven: Unit) -> Unit:
	var pick: Unit = null
	for t in targets(raven):
		if pick==null or t.pos.y>pick.pos.y or (t.pos.y==pick.pos.y and t.max_hp<pick.max_hp):
			pick = t
	return pick

func landing(raven: Unit, victim: Unit) -> Vector2i:
	var dest := Grid.NONE
	if victim==null or victim.hp<=0:
		return dest
	var taken := occupied(raven.id)
	var best := 99
	for dir in Grid.DIRS:
		var q: Vector2i = victim.pos + dir
		if grid.valid(q) and not taken.has(q) and Grid.dist(q,raven.pos)<best:
			dest = q
			best = Grid.dist(q,raven.pos)
	return dest

func _schedule(u: Unit) -> void:
	if u.stun>tick:
		return
	if u.code=="E04" and tick==40:
		var target := lock_target(u)
		if target!=null:
			_start(u,"leap",target.id,20)
			u.parent_event = record("lock",u.id,target.id,"刃鸦锁定"+target.title+" · 1 秒后落地","E04")
		return
	if u.code=="E03" and tick>=60 and (tick-60)%180==0:
		_cancel(u,"架盾")
		_cast(u,u.id)
	elif u.code=="E02" and tick>=100 and (tick-100)%140==0:
		var pick: Unit = null
		for t in targets(u):
			if grid.in_range(u.pos,t.pos,u.reach) and (pick==null or t.hp*pick.max_hp<pick.hp*t.max_hp):
				pick = t
		if pick!=null:
			_cancel(u,"瞄准")
			_cast(u,pick.id)

func _arrivals() -> void:
	for u in units:
		if u.hp>0 and u.act=="walk" and u.due==tick:
			u.pos = u.dest
			u.dest = Grid.NONE
			u.act = ""
	for u in units:
		if u.hp<=0 or u.act!="leap" or u.due!=tick:
			continue
		var q := landing(u,unit(u.target))
		if q == Grid.NONE:
			_cancel(u,"无可用落点")
			continue
		var origin := u.pos
		u.pos = q
		_start(u,"stab",u.target,8)
		u.parent_event = record("land",u.id,u.target,"刃鸦落在 "+Grid.label(q)+" · 蓄力突刺","E04",
			{"origin":origin,"cell":q,"parent":u.parent_event})

func _proximity() -> Dictionary:
	# Only a living guard's ward can trigger interception. Retain proximity
	# even while that guard is stunned or cooling down, including hidden foes.
	var result := {}
	var wards: Dictionary={}
	for g in units:
		if g.hp>0 and g.cmd=="C05":wards[g.ward]=true
	if not wards:return result
	for u in units:
		if u.hp<=0 or u.enemy or not wards.has(u.id):
			continue
		for t in units:
			if t.hp>0 and t.enemy and Grid.dist(t.pos,u.pos)<=1:
				result[Vector2i(u.id,t.id)] = true
	return result

func _intercepts() -> void:
	var now := _proximity()
	if not now:
		_adjacent=now
		return
	var chances := []
	for pair in now:
		if _adjacent.has(pair):
			continue
		var t := unit(pair.y)
		for g in units:
			if g.hp<=0 or g.cmd!="C05" or g.ward!=pair.x or g.stun>tick or g.guard_ready>tick:
				continue
			var d := Grid.dist(g.pos,t.pos)
			if d<=2 and g.act in ["","walk","attack"]:
				chances.append([0 if t.target==pair.x else 1,t.id,d,g.id])
	chances.sort_custom(func(a,b): return a<b)
	var handled := {}
	for choice in chances:
		var g := unit(choice[3])
		var t := unit(choice[1])
		if handled.has(t.id) or g.guard_ready>tick:
			continue
		var step := g.pos
		if not grid.in_range(g.pos,t.pos,1):
			step = Grid.NONE
			var taken := occupied(g.id)
			for dir in Grid.DIRS:
				var q: Vector2i = g.pos+dir
				if not taken.has(q) and grid.can_step(g.pos,q) and grid.in_range(q,t.pos,1):
					step = q
					break
		if step == Grid.NONE:
			continue
		handled[t.id] = true
		_cancel(g,"护卫")
		g.pos = step
		g.hidden = false
		g.guard_ready = tick+120
		_on_guard(g,t)
		t.stun = maxi(t.stun,tick+20)
		record("guard",g.id,t.id,g.title+"拦截"+t.title+" · 眩晕 1 秒","C05",{"ward":g.ward,"until":t.stun})
		_cancel(t,"护卫拦截")
	_adjacent = _proximity() if handled else now

func _on_guard(_g: Unit,_t: Unit) -> void:
	pass

func _refresh() -> void:
	for u in units:
		if u.hp<=0:
			continue
		while not u.shields.is_empty() and u.shields[0].expires<=tick:
			u.shields.pop_front()
		if u.taunt_id and (u.taunt_end<=tick or not alive(u.taunt_id)):
			u.taunt_id = 0
			u.focus = 0
		if u.cmd=="C05" and not alive(u.ward):
			u.cmd = "C00"
			record("order",u.id,0,u.title+"失去护卫目标，恢复自主")
		if tick%20==0:
			u.mana(4)
			if tick>=1220:
				_queue(null,u,100,"ember")
		if u.enemy:_schedule(u)
	if tick==1100:
		record("alert",0,0,"还剩 5 秒进入残火阶段")
	if tick==1200:
		record("alert",0,0,"残火 · 每秒损失 4% 最大生命")

func _reveal() -> void:
	for u in units:
		if not u.hidden:
			continue
		if tick>=80:
			u.hidden = false
		else:
			for v in targets(u,false):
				if Grid.dist(u.pos,v.pos)<=1:
					u.hidden = false
					break

static func hit_amount(atk: int, power: int, armor: int, vulnerability := 0, reduction := 0, bonus := 0) -> int:
	if atk<=0 or power<=0:
		return 0
	var raw := atk * power * (100+bonus) * (100+vulnerability) * (100-clampi(reduction,0,80))
	return maxi(1, roundi(raw/(1000000.0*(100+clampi(armor,-50,200)))))

func _queue(u: Unit, v: Unit, power: int, act: String, vulnerability := 0) -> void:
	var order := 0 if act=="attack" else 1
	_hits.append({"src":u.id if u else 0,"dst":v.id,"order":order,"power":power,"act":act,
		"vuln":vulnerability,"parent":u.parent_event if u else 0})

func _apply() -> void:
	_hits.sort_custom(func(a,b): return [a.src,a.order,a.dst]<[b.src,b.order,b.dst])
	var killer := {}
	for h in _hits:
		var u := unit(h.src)
		var v := unit(h.dst)
		var value := roundi(v.max_hp*0.04) if u==null else hit_amount(u.atk,h.power,v.armor,h.vuln,40 if v.fortify>tick else 0)
		var before := v.hp
		var shield_before := v.shield()
		var left := v.absorb(value)
		v.hp = maxi(0,v.hp-left)
		var lost := before-v.hp
		if u:
			u.damage += lost
			if lost>0 and tick>=v.next_gain:
				v.mana(5)
				v.next_gain = tick+10
		var label := (u.title+"·"+action_title(h.act)) if u else "残火"
		var text := label+" → "+v.title+"  −"+str(value)
		if value>left:
			text += "（盾 "+str(value-left)+"）"
		var event := record("hit",h.src,v.id,text,h.act,{"amount":value,"absorbed":value-left,"lost":lost,
			"before":before,"after":v.hp,"shield_before":shield_before,"shield_after":v.shield(),"parent":h.parent})
		if v.hp==0 and before>0:
			killer[v.id] = [h.src,event]
	_hits.clear()
	for pair in _taunts:
		if alive(pair.x) and alive(pair.y):
			var t := unit(pair.y)
			t.taunt_id = pair.x
			t.taunt_end = tick+30
			t.next_ai = tick
			if t.act=="walk" and t.focus!=pair.x:
				_cancel(t,"嘲讽")
	_taunts.clear()
	for id in killer:
		var victim := unit(id)
		var source: int = killer[id][0]
		victim.act = ""
		victim.death = tick
		if source:
			unit(source).kills += 1
		record("death",source,id,victim.title+"阵亡 · "+Grid.label(victim.pos),"",{"parent":killer[id][1]})
	if not killer.is_empty():
		for u in units:
			if killer.has(u.focus):
				u.next_ai = tick
				u.focus = 0
				if u.act=="walk":
					_cancel(u,"目标阵亡")

func _cast(u: Unit, id: int) -> void:
	_start(u,u.code,id,12 if u.enemy else 8)
	u.parent_event = record("cast",u.id,id,u.title+"准备"+action_title(u.act),u.act)

func _release(u: Unit) -> void:
	var t := unit(u.target)
	var act := u.act
	u.act = ""
	if act=="attack":
		_queue(u,t,100,act)
		u.mana(10)
		return
	if act=="stab":
		_queue(u,t,240,act)
		return
	if not u.enemy:
		u.mp = 0
		u.next_skill = tick+30
		u.free_at = tick+6
	match act:
		"U01":
			u.grant("U01",u.atk*4,tick+100)
			record("shield",u.id,u.id,"盾卫架盾 +%d · 嘲讽相邻敌人" % (u.atk*4),act)
			for v in targets(u,false):
				if grid.in_range(u.pos,v.pos,1):
					_taunts.append(Vector2i(u.id,v.id))
		"U02":
			for v in targets(u,false):
				if grid.in_range(u.pos,v.pos,1):
					_queue(u,v,160,act)
		"U03":
			_queue(u,t,220,act)
			var dir := (t.pos-u.pos).sign()
			for i in [1,2]:
				var q: Vector2i = t.pos+i*dir
				if not grid.valid(q) or not grid.sight(t.pos,q):
					break
				for v in targets(u,false):
					if v.pos==q:
						_queue(u,v,120,act)
		"U04":
			_queue(u,t,140,act)
			var arrows := 2
			for v in targets(u):
				if v!=t and arrows>0 and grid.in_range(u.pos,v.pos,u.reach):
					_queue(u,v,140,act)
					arrows -= 1
		"E02":
			_queue(u,t,170,act)
		"E03":
			u.fortify = tick+80
			record("shield",u.id,u.id,"关门兵架盾 · 减伤 40%",act)

func _legal_release(u: Unit) -> bool:
	var reach := grid.radius(u.pos,u.reach) if u.act=="attack" else u.reach
	return alive(u.target) and grid.in_range(u.pos,unit(u.target).pos,reach)

func _commit_actions() -> void:
	for mark in _cancelled:
		if mark[2]==tick:
			record("cancel",mark[0],mark[1],"突刺取消 · 护卫拦截成功","stab",{"parent":mark[3]})
	for u in units:
		if u.hp<=0 or not u.act or u.act=="walk" or u.act=="leap" or u.stun>tick:
			continue
		if u.act not in ["U01","U02","E03"]:
			if not _legal_release(u):
				var old := u.act
				_cancel(u,"目标消失或离开射程")
				u.next_ai = tick+2
				if old=="attack":
					u.next_attack = tick+2
				continue
		if u.due<=tick:
			_release(u)

func _finish() -> void:
	var allies := 0
	var foes := 0
	for u in units:
		if u.hp>0:
			if u.enemy:
				foes += 1
			else:
				allies += 1
	if allies==0 or foes==0 or tick>=1500:
		outcome = "win" if allies>0 and foes==0 else "loss"
		var why := "全歼敌军" if outcome=="win" else ("超时" if allies>0 else "我方全灭")
		record("end",0,0,why+" · 战斗结束")

# Decide a first step without mutating state. The same query drives deployment previews.
func plan(u: Unit, taken: Dictionary) -> Dictionary:
	var leash := Grid.NONE
	var forced := u.taunt_id if alive(u.taunt_id) else 0
	if not forced:
		if u.cmd=="C01":
			leash = u.anchor
		elif u.cmd=="C05" and alive(u.ward):
			leash = unit(u.ward).pos
			if Grid.dist(leash,u.pos)>1:
				var escort := grid.route(u.pos,leash,1,taken,Grid.NONE,false)
				if not escort.is_empty():
					return {"focus":0,"path":escort.path,"reason":"靠近被护者"}
				leash = Grid.NONE
	var best := {}
	var rank := []
	var choices := targets(u)
	for t in choices:
		var priority := 0 if forced==t.id else (1 if u.focus==t.id and u.blocked<20 else 2)
		if not rank.is_empty() and priority>rank[0]:
			continue
		var d := Grid.dist(u.pos,t.pos)
		var path := []
		var travel := 0
		if not grid.in_range(u.pos,t.pos,grid.radius(u.pos,u.reach)):
			if not rank.is_empty() and rank[0]==priority and rank[1]==0:
				continue
			var route := grid.route(u.pos,t.pos,u.reach,taken,leash)
			if route.is_empty():
				continue
			path = route.path
			travel = route.g
		var score := [priority,travel,d,float(t.hp)/t.max_hp,t.id]
		if rank.is_empty() or score<rank:
			rank = score
			best = {"focus":t.id,"path":path,"reason":"受到嘲讽" if priority==0 else "优先可接敌目标"}
	if best.is_empty() and u.cmd=="C01" and u.pos!=u.anchor:
		var home := grid.route(u.pos,u.anchor,0,taken,u.anchor,false)
		if not home.is_empty():
			return {"focus":0,"path":home.path,"reason":"回到坚守位置"}
	return best

func _try_cast(u: Unit) -> bool:
	if u.cap==0 or u.mp<u.cap or tick<u.next_skill:
		return false
	if u.code=="U01":
		_cast(u,u.id)
		return true
	var pick := 0
	for t in targets(u):
		if grid.in_range(u.pos,t.pos,u.reach):
			if not pick or t.id==u.focus:
				pick = t.id
	if pick:
		_cast(u,pick)
		return true
	return false

func _wait(u: Unit, duration: int) -> void:
	u.next_ai = tick+duration
	if u.blocked < 40 and u.blocked+duration>=40:
		record("blocked",u.id,0,u.title+"受阻 · 等待空位")
	u.blocked += duration

func _crosses_reserved_edge(p: Vector2i, q: Vector2i) -> bool:
	# Diagonals through the same square can cross even with four distinct endpoints.
	if p.x==q.x or p.y==q.y:
		return false
	for other in units:
		if other.act=="walk" and p+q==other.pos+other.dest:
			return true
	return false

func _period(u: Unit) -> int:
	return u.period

func _move_cost(_u: Unit,q: Vector2i) -> int:
	return grid.cost(q)

func _avoid(_u: Unit,_taken: Dictionary) -> Vector2i:
	return Grid.NONE

func _decide() -> void:
	var taken := occupied()
	var requests := []
	for u in units:
		if u.hp<=0 or u.act!="" or tick<maxi(u.stun,u.free_at) or (u.code=="E04" and tick<60):
			continue
		var escape:=_avoid(u,taken)
		if escape!=Grid.NONE:
			requests.append({"u":u,"to":escape})
			continue
		if _try_cast(u) or tick<u.next_ai:
			continue
		var choice := plan(u,taken)
		if choice.is_empty():
			if u.cmd=="C00":
				_wait(u,5)
			else:
				u.next_ai = tick+5
			continue
		if choice.focus!=u.focus and choice.focus:
			record("focus",u.id,choice.focus,u.title+"锁定"+unit(choice.focus).title+" · "+choice.reason)
		u.focus = choice.focus
		if not choice.path.is_empty():
			requests.append({"u":u,"to":choice.path[0]})
		elif tick>=u.next_attack and u.focus:
			u.blocked = 0
			var period:=_period(u)
			_start(u,"attack",u.focus,clampi(ceili(period*0.30),3,8))
			u.next_attack = tick+period
			u.parent_event = record("windup",u.id,u.focus,u.title+"准备普攻 → "+unit(u.focus).title,"attack")
		else:
			u.next_ai = mini(tick+10,u.next_attack)
	requests.sort_custom(func(a,b): return a.u.blocked>b.u.blocked if a.u.blocked!=b.u.blocked else a.u.id<b.u.id)
	for req in requests:
		var u: Unit = req.u
		if u.root_until>tick or taken.has(req.to) or _crosses_reserved_edge(u.pos,req.to):
			_wait(u,4)
			continue
		taken[req.to] = u.id
		u.blocked = 0
		_start(u,"walk",0,_move_cost(u,req.to))
		u.dest = req.to
		record("move",u.id,0,u.title+"移动至 "+Grid.label(req.to),"",{"to":req.to,"until":u.due})

func step() -> void:
	if outcome!="":
		return
	tick += 1
	for member in units:
		if member.hp>0 and maxi(member.stun,maxi(member.root_until,member.silenced))>=tick:
			member.controlled_ticks+=1
	_refresh()
	_arrivals()
	_reveal()
	_intercepts()
	_commit_actions()
	_apply()
	_finish()
	if outcome=="":
		_decide()
