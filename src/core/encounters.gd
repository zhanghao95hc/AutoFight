extends RefCounted

# Enemy clocks and targeted terrain are separate from the units' own attack timers.
const Grid=preload("res://src/core/grid.gd")
const Unit=preload("res://src/core/fighter.gd")
const ACTIONS={
	"E06":[80,160,12],"E07":[60,120,12],"E08":[100,160,24],"E09":[40,140,12],
	"E12":[120,180,30],"E13":[60,160,12],"E14":[100,160,25],"E15":[100,180,20]}
var bells: Array[Unit]=[]
var dragon: Unit
var stops:=0
var declining:=false
var revivals:=0

func next_percent() -> int:
	var curve:=preload("res://src/core/balance.gd").REVIVAL
	return curve[mini(revivals,curve.size()-1)] if declining else 35

func recovery(bell: Unit) -> int:
	return roundi(bell.max_hp*next_percent()/100.0)

var closest_miss:=-1
var west_due:=0
var west_col:=-1
var breath_due:=0
var breath_rows: Array=[]
# Retain the last resolved footprint for the fading impact and for replay seeks.
var scorch_rows: Array=[]
var scorch_tick:=-100
var toll_tick:=-100
var furious:=false
var pools: Array=[]
var sprays: Array=[]

func register(u: Unit) -> void:
	if u.code in ["B02","B02E"]:
		bells.append(u)
	if u.code=="B03":
		dragon=u

func stop(b,u: Unit) -> void:
	for other in bells:
		if other!=u and not other.stopped and other.revival>0:
			var late: int=b.tick-other.revival
			closest_miss=late if closest_miss<0 else mini(late,closest_miss)
	u.stopped=b.tick+100
	u.act=""
	u.focus=0
	u.shields.clear()
	u.burns.clear()
	stops+=1
	if u.code=="B02":
		west_due=0
	var peer: Unit=bells[1] if bells.size()>1 and bells[0]==u else bells[0]
	b.record("alert",u.id,0,u.title+"停钟 · 5 秒内击倒另一人","",
		{"stop_hp":peer.hp,"stop_shield":peer.shield(),"peer":peer.id})

func resolve(b) -> bool:
	if bells.size()==2:
		if bells[0].stopped and bells[1].stopped:
			return true
		for bell in bells:
			if bell.stopped and bell.stopped<=b.tick:
				bell.stopped=0
				bell.hp=recovery(bell)
				revivals+=1
				bell.stun=0
				bell.revival=b.tick
				bell.free_at=b.tick+1
				bell.next_ai=b.tick
				b.record("alert",bell.id,0,bell.title+"复苏 · 生命 +%d"%bell.hp,"",{"revived":true,"restored":bell.hp} if declining else {"revived":true})
	if dragon and dragon.hp*2<dragon.max_hp:
		furious=true
	return dragon!=null and dragon.hp<=0

func _column(b,u: Unit) -> int:
	var weights: Array=[0,0,0,0,0,0,0,0,0,0]
	for v in b.targets(u,false):
		weights[v.pos.x]+=1
	return weights.find(weights.max())

func _row_cells(rows: Array) -> Array:
	var cells: Array=[]
	for y in rows:
		for x in 10:
			cells.append(Vector2i(x,y))
	return cells

func _column_cells(x: int) -> Array:
	var cells: Array=[]
	for y in 8:
		cells.append(Vector2i(x,y))
	return cells

func _area(p: Vector2i,r: int) -> Array:
	var cells: Array=[]
	for y in range(maxi(0,p.y-r),mini(8,p.y+r+1)):
		for x in range(maxi(0,p.x-r),mini(10,p.x+r+1)):
			cells.append(Vector2i(x,y))
	return cells

func target_rows(b) -> Array:
	var counts: Array=[0,0,0,0,0,0,0,0]
	var health: Array=counts.duplicate()
	for v in b.targets(dragon,false):
		if not v.derived:
			counts[v.pos.y]+=1
			health[v.pos.y]+=v.hp

	var first:=0
	for y in range(1,8):
		if [counts[y],health[y]]>[counts[first],health[first]]:
			first=y
	var rows:=[first]
	if furious:
		var next:=first-1
		if first==0 or (first<7 and counts[first+1]>counts[first-1]):
			next=first+1
		rows.append(next)
	return rows

static func exits(b,u,rows: Array) -> Dictionary:
	var cells:={}
	if not u or u.hp<=0 or u.enemy or u.derived or u.pos.y not in rows:return cells
	var taken: Dictionary=b.occupied()
	for d in Grid.DIRS:
		var first: Vector2i=u.pos+d
		if taken.has(first) or not b.grid.can_step(u.pos,first) or b._crosses_reserved_edge(u.pos,first):continue
		if not first.y in rows:
			cells[first]=1
			continue
		for v in Grid.DIRS:
			var next: Vector2i=first+v
			if not next.y in rows and not taken.has(next) and b.grid.can_step(first,next) and not cells.has(next):
				cells[next]=2
	return cells

func _select_rows(b) -> void:
	breath_rows=target_rows(b)
	for v in b.targets(dragon,false):
		if not v.derived:
			v.next_ai=b.tick
			v.movement_notes=""
	breath_due=b.tick+36
	var exposed: Array=[]
	var available:={}
	var owners:={}
	var shared: Array=[]
	for u in b.targets(dragon,false):
		if u.derived or u.pos.y not in breath_rows:continue
		exposed.append(u.id)
		available[u.id]=[]
		for cell in exits(b,u,breath_rows):
			var label:=Grid.label(cell)
			available[u.id].append(label)
			if owners.has(cell) and label not in shared:shared.append(label)
			owners[cell]=u.id
	sprays.append({"start":b.tick,"rows":breath_rows.duplicate(),"exposed":exposed,"due":0,"safe":[],"trapped":[],
		"exits":available,"shared":shared})
	b.record("warning",dragon.id,0,"龙息锁定第 "+"、".join(breath_rows.map(func(n):return str(n+1)))+" 行 · 1.8 秒","breath")

func _breath(b) -> void:
	if sprays and sprays.back().start==b.tick-36:
		var info: Dictionary=sprays.back()
		info.due=b.tick
		for id in info.exposed:
			if not b.alive(id):continue
			if b.unit(id).pos.y in breath_rows:info.trapped.append(id)
			else:info.safe.append(id)
	scorch_tick=b.tick
	scorch_rows=breath_rows.duplicate()
	for t in b.targets(dragon,false):
		if t.pos.y not in breath_rows:
			continue
		var reason: String=t.movement_notes
		if t.derived:
			reason="衍生单位不主动避险"
		elif t.root_until>b.tick:
			reason="被定身"
		elif t.stun>b.tick:
			reason="受到控制"
		elif not reason:
			reason="出手尚未结束" if t.act and t.act!="walk" else "来不及离开"
		b.record("alert",dragon.id,t.id,t.title+"未避开龙息 · "+reason,"breath")
		b._queue(dragon,t,300,"breath")
		b.ignite(dragon,t)
	breath_due=0
	breath_rows.clear()
	for u in b.units:
		u.next_ai=b.tick

func avoid(b,u: Unit,taken: Dictionary) -> Vector2i:
	if not breath_due or u.enemy or u.derived or u.pos.y not in breath_rows:
		return Grid.NONE
	if u.root_until>b.tick:
		u.movement_notes="被定身"
		return Grid.NONE
	var target: Vector2i=b.unit(u.focus).pos if b.alive(u.focus) else dragon.pos
	var best: Array=[]
	var result:=Grid.NONE
	for dir in Grid.DIRS:
		var p: Vector2i=u.pos+dir
		if taken.has(p) or not b.grid.can_step(u.pos,p) or b._crosses_reserved_edge(u.pos,p):
			continue
		var moves: Array=[p]
		if p.y in breath_rows:
			moves.clear()
			for d in Grid.DIRS:
				var dest: Vector2i=p+d
				if dest.y not in breath_rows and not taken.has(dest) and b.grid.can_step(p,dest):
					moves.append(dest)
		for q in moves:
			var cost: int=b._move_cost(u,p)+(0 if p==q else b._move_cost(u,q))
			var rank:=[cost,Grid.dist(q,target),Grid.rank_cell(q),Grid.rank_cell(p)]
			if not best or rank<best:
				best=rank
				result=p
	u.movement_notes="无空格" if result==Grid.NONE else "正在撤离"
	if result!=Grid.NONE:
		b.record("avoid",u.id,dragon.id,u.title+"避开龙息 → "+Grid.label(result))
	return result

func schedule(b,u: Unit) -> void:
	var t: int=b.tick
	match u.code:
		"B02":
			if t%160==80:
				west_col=_column(b,u)
				west_due=t+20
				b.record("warning",u.id,0,"西钟锁定 "+char(65+west_col)+" 列")
			if t==west_due:
				toll_tick=t
				for v in b.targets(u,false):
					if v.pos.x==west_col:
						b._queue(u,v,160,"west")
				west_due=0
		"B02E":
			if t%160==120:
				var target: Unit=b._weakest(bells.filter(func(v):return v.hp>0))
				if target:
					target.grant("B02E",400,t+80)
					b.record("shield",u.id,target.id,"东钟赋予"+target.title+" 400 护盾")
		"B03":
			if t%180==100:
				_select_rows(b)
			if t==breath_due:
				_breath(b)
			if t%180==0:
				b.record("cast",u.id,0,"巨龙翼击")
				for v in b.targets(u,false):
					if Grid.dist(u.pos,v.pos)<=2:
						b._queue(u,v,125,"wing")
						b.impulses.append([v,(v.pos-u.pos).sign(),1])
		_:
			var timing: Array=ACTIONS.get(u.code,[])
			if not timing or t<timing[0] or (t-timing[0])%timing[1] or t<maxi(u.silenced,u.stun):
				return
			var target:=u
			u.aim_line=[]
			match u.code:
				"E07":target=b._weakest(b._wounded(u))
				"E08":u.aim_line=_column_cells(_column(b,u))
				"E12":
					target=b.unit(u.focus)
					if target and target.hp:
						var dir: Vector2i=(target.pos-u.pos).sign()
						var p:=u.pos+dir
						while Grid.inside(p) and b.grid.sight(u.pos,p):
							u.aim_line.append(p)
							p+=dir
				"E13":
					target=null
					for v in b.targets(u):
						if not v.derived and (not target or v.reach>target.reach):
							target=v
				"E14":
					u.mark=b._dense(u,20)
					u.aim_line=_area(u.mark,1)
				"E15","E06":
					u.aim_line=_area(u.pos,1 if u.code=="E15" else 2)
			if not target or not target.hp:
				return
			b._cancel(u,"预定行动")
			b._cast(u,target.id)
			u.due=t+timing[2]

func release(b,u: Unit) -> void:
	var t: Unit=b.unit(u.target)
	u.act=""
	match u.code:
		"E09":
			b._spawn(u,"S02",u.pos)
			b._spawn(u,"S02",u.pos)
		"E07":
			if t and t.hp:
				b._heal(u,t,roundi(u.atk*2.9))
		"E13":
			var p: Vector2i=b.landing(u,t)
			if p!=Grid.NONE:
				u.pos=p
				b.record("land",u.id,t.id,"灰翼落地 · "+Grid.label(p),"E13",{"cell":p})
				for v in b.targets(u,false):
					if Grid.dist(v.pos,p)<=1:
						b._queue(u,v,110,"E13")
		"E14":
			pools.append({"src":u,"next":b.tick+20,"left":4,"p":u.mark,"power":55})
			b.blast(u,u.mark)
		_:
			for v in b.targets(u,false):
				if v.pos not in u.aim_line:
					continue
				match u.code:
					"E06":b._aid.append([v,"silence",40])
					"E08":
						b._queue(u,v,150,u.code)
						b._aid.append([v,"root",20])
					"E12":b._queue(u,v,210,u.code)
					"E15":
						b._queue(u,v,180,u.code)
						b.impulses.append([v,(v.pos-u.pos).sign(),2])
	u.aim_line.clear()

func terrain(b) -> void:
	for p in pools.duplicate():
		if p.next!=b.tick:
			continue
		for v in b.targets(p.src,false):
			if Grid.dist(v.pos,p.p)<=1:
				b._queue(p.src,v,p.power,"pool")
				b._hits.back().origin=p.p
		p.left-=1
		p.next+=20
		if p.left==0:
			pools.erase(p)

func warnings(b) -> Array:
	var marks: Array=[]
	if breath_due:
		marks.append([_row_cells(breath_rows),breath_due,"龙息"])
	if west_due:
		marks.append([_column_cells(west_col),west_due,"西钟"])
	for u in b.units:
		if u.hp and u.aim_line and u.act==u.code:
			marks.append([u.aim_line,u.due,b.action_title(u.code)])
	for p in pools:
		marks.append([_area(p.p,1),p.next+20*(p.left-1),"火池"])
	return marks
