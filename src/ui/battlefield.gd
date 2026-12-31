extends "res://src/ui/ink.gd"

var show_numbers:=true
var coordinates:=false
var low_flash:=false
var overlay_hits: Array=[]
var tag_count:=0
var label_rects: Array[Rect2]=[]
var faces: Array[Rect2]=[]
var keep_clear: Array[Rect2]=[]
var callouts: Array=[]

const FX=preload("res://src/art/board_fx.gd")
const Kit=preload("res://src/art/field_kit.gd")
var crowded:=false
var active_count:=0

func tile(q: Vector2i,col: Color,edge: Color,thickness:=1.0,_margin:=.48) -> void:
	game.table.signals.cell(q,FX.Ground.TINT,edge,col.a,thickness)

func warning(q: Vector2i,kind: int,remaining: int,dir:=0.) -> void:
	var pulse:=.5 if low_flash else .5+.5*sin(remaining*.37)
	var hue:=Color("#ff6328") if kind!=FX.Ground.POOL else Color("#ff9925")
	var fill:=.32 if kind!=FX.Ground.POOL else .21
	fill*=.52
	game.table.signals.cell(q,kind,hue,fill,pulse,dir)

func foot(id: int) -> Vector2:
	return game.table.project(game.table.pieces[id].position)

func ring(p: Vector2, radius: float, color: Color, width := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(p+Vector2(cos(i*TAU/40),sin(i*TAU/40)*0.71)*radius*game.table.zoom)
	draw_polyline(pts,color,width,true)

func _cells() -> void:
	var sim = game.sim
	var u = sim.unit(game.selected)
	var show_reach: bool = game.preview or game.drag_id!=0 or game.show_all
	var ready: bool = game.phase=="ready"
	var center: Vector2i = game.hover_cell if game.drag_id and game.hover_cell!=Grid.NONE else u.pos
	var reach: int = sim.grid.radius(center,u.reach)
	for y in 8:
		for x in 10:
			var p := Vector2i(x,y)
			var shade := Color.TRANSPARENT
			var edge := Color("#ffefb42c") if ready else Color("#12292026")
			if ready and y>=5 and not sim.drill:
				shade=Color("#158e9d29")
				edge=Color("#beffef8a")
			if show_reach and u.hp>0 and sim.grid.in_range(center,p,reach):
				shade=Color("#fcce7f48") if u.enemy else Color("#0ab0b63b")
				edge=Color("#fff6ce99")
			if game.hover_cell==p:
				var legal: bool=not game.drag_id or y>=5
				shade=Color("#fff6c554") if legal else Color("#fb352956")
				edge=PAPER if legal else DANGER
			if ready or show_reach or p==game.hover_cell:
				var frontier:=1. if ready and not sim.drill and y==5 else 0.
				game.table.signals.cell(p,FX.Ground.TINT,edge,shade.a,2.5 if p==game.hover_cell else 1.,frontier)
	if coordinates or game.preview or game.show_all or game.drag_id or sim.drill:
		for x in 10:
			var pos: Vector2=game.table.screen(Vector2i(x,0),Vector3(0,0,-0.66))
			stroked(char(65+x),Vector2(pos.x,clampf(pos.y+4,98,631 if ready else 765)),15,PAPER)
		for y in 8:
			var pos: Vector2=game.table.screen(Vector2i(0,y),Vector3(-0.67,0,0))
			stroked(str(y+1),Vector2(pos.x,clampf(pos.y+4,98,631 if ready else 765)),15,PAPER)
	if u.hp>0:
		game.table.signals.select_piece(game.table.pieces[u.id].position,_team_ink(true) if u.enemy else GOLD,u.code.begins_with("B"))
		if game.choosing:
			for v in sim.units:
				if not v.enemy and v!=u:
					ring(foot(v.id),42,TEAL,3.0)
	for v in sim.units:
		if v.hp<=0:
			continue
		if v.cmd=="C05" and sim.alive(v.ward) and (ready or game.show_all):
			arrow(foot(v.id),foot(v.ward),TEAL,true)
		if (game.preview or game.show_all) and ready:
			if v.code=="E04":
				continue
			var plan: Dictionary=game.plans.get(v.id,{})
			if plan.is_empty():
				continue
			var p := foot(v.id)
			var color := DANGER if v.enemy else Color("#e5fff6")
			for q in plan.path.slice(0,2):
				var next: Vector2=game.table.screen(q)
				arrow(p,next,color)
				p=next
			if not plan.path and plan.focus:
				arrow(p,foot(plan.focus),color,true)
		elif (game.preview or game.show_all) and sim.alive(v.focus):
			arrow(foot(v.id),foot(v.focus),DANGER if v.enemy else TEAL,true)

# Project the track in the same 3D batch as the impact. The action is read-only,
# and expires on the original release tick regardless of playback speed.
func _flight(u,fx:FX) -> void:
	if not game.sim.alive(u.target):return
	var victim=game.sim.unit(u.target)
	var a:Vector3=game.table.pieces[u.id].launch_point()
	var place:Vector3=game.table.pieces[victim.id].position
	var b:=place+Vector3.UP*(.56*Kit.ratio(victim))
	var t:=clampf(1.-(u.due-game.sim_time)/3.,0.,1.)
	var id:=FX.Spark.CRYSTAL
	var arc:=.08
	var radius:=.5
	match u.code:
		"U03","U04","E02","E12":
			id=FX.Spark.QUARREL
			arc=.0
			radius=.64
		"U07","E05","E14","B03":
			id=FX.Spark.EMBER
			arc=.36
			radius=.56
		"U08","S03","B01":
			id=FX.Spark.BOMB
			arc=.71
			radius=.59
		"U06","E07":
			id=FX.Spark.LEAF
			arc=.22
	var loc:=a.lerp(b,t)+Vector3.UP*arc*4.*t*(1.-t)
	var tangent:Vector3=b-a+Vector3.UP*arc*(4.-8.*t)
	var roll:=atan2(tangent.dot(fx.camera_basis.y),tangent.dot(fx.camera_basis.x))
	fx.burst(id,loc+fx.camera_basis.z*.16,radius,.80,roll,t,u.enemy)

func _signature(e:Dictionary,code:String,branch:="") -> int:
	if e.skill=="reflect":return FX.Spark.THORNS
	if e.skill=="wing":return FX.Spark.WINGS
	if e.skill=="thaw" or e.skill=="shatter":return FX.Spark.ICE
	if e.skill=="U11":return FX.Spark.BONE
	if e.skill in ["attack","follow",code,"stab","west","execute","reap"]:
		match code:
			"U03","U04":
				if branch=="B":return FX.Spark.VOLLEY
			"U02":
				if branch=="B":return FX.Spark.DOUBLE
				if branch=="A":return FX.Spark.SWEEP
			"U06","S01","E07":return FX.Spark.ANTLERS
			"U10","B02","B02E":return FX.Spark.CHIME
			"U12","S04":return FX.Spark.CRESCENT
			"E10","E04","E13":return FX.Spark.CLAW
			"U07","E05","E14","B03":return FX.Spark.FLAME
			"E01","S02":return FX.Spark.HIT
	match e.skill:
		"U02":return FX.Spark.ARC
		"U03","U04","E02","E12","ricochet","extra":return FX.Spark.PIERCE
		"U05","stab":return FX.Spark.DOUBLE
		"U09":return FX.Spark.SHARD
		"E15","smash":return FX.Spark.THUMP
		"U07","E05","barrel","U08","S03","flare","alchemy":return FX.Spark.FLARE
		"attack","follow":
			match code:
				"U01","E03","E11","E15","B01":return FX.Spark.THUMP
				"U02":return FX.Spark.ARC
				"U05":return FX.Spark.DOUBLE
				"U03","U04","E02","E12":return FX.Spark.PIERCE
				"U08","S03":return FX.Spark.FLARE
				"U09":return FX.Spark.SHARD
	return FX.Spark.RUNE

func _impact(e:Dictionary,fx:FX,world:Vector3,t:float,basic:bool) -> void:
	var source=game.sim.unit(e.src) if e.src!=0 else null
	var kind:=_signature(e,source.code if source else "",source.branch if source else "")
	var d:Vector3=world-game.table.pos(e.from) if source else Vector3.RIGHT
	var axis:=Vector2(d.dot(fx.camera_basis.x),d.dot(fx.camera_basis.y)).normalized()
	if axis==Vector2.ZERO:axis=Vector2.RIGHT
	var direction:=fx.camera_basis.x*axis.x+fx.camera_basis.y*axis.y
	var roll:=axis.angle()
	var diameter:=.57 if basic else .93
	var anchor:=world+Vector3.UP*.55-direction*.245+fx.camera_basis.z*.38
	match kind:
		FX.Spark.ARC,FX.Spark.CRESCENT:
			roll+=lerpf(-.93,.65,t)
			diameter*=1.16
		FX.Spark.DOUBLE:
			roll+=.34
		FX.Spark.PIERCE,FX.Spark.VOLLEY:
			anchor+=direction*(.3*t-.10)
			diameter*=1.15
		FX.Spark.THUMP:
			anchor+=direction*(t-.22)*.23
		FX.Spark.FLAME,FX.Spark.SWEEP,FX.Spark.BONE,FX.Spark.ANTLERS,FX.Spark.CHIME,FX.Spark.WINGS:
			roll=0.
		FX.Spark.SHARD,FX.Spark.RUNE:
			roll=.38*t
		FX.Spark.FLARE:
			roll=t*.45
			diameter*=1.20
	var fade:float=(.64 if basic else .86)*(1.-t*t)
	if kind==FX.Spark.THORNS:
		fade*=.61
		diameter=.42
	if crowded and basic:fade*=.79
	fx.burst(kind,anchor,diameter*(.86+.22*t),fade,roll,t,source.enemy if source else true)

func _alarms() -> void:
	var b = game.sim
	for u in b.units:
		if u.hp<=0:
			continue
		if u.code=="E04" and b.tick<60:
			var victim = b.unit(u.target) if u.act=="leap" else b.lock_target(u)
			if victim==null:
				continue
			var landing: Vector2i=b.landing(u,victim)
			if landing!=Grid.NONE:
				var p: Vector2=game.table.screen(landing)
				tile(landing,Color.TRANSPARENT,Color("#ff8056"),2.3,0.44)
				if game.preview or u.act=="leap" or game.show_all:
					arrow(foot(u.id),p,DANGER,true)
				var text:=Grid.label(landing)+("  落点" if game.phase=="ready" else "  %.1f 秒"%((60-b.tick)*0.05))
				var side: float=-1. if p.x<612 else 1.
				var gap:=92. if ready_for_small_board() else 123.
				var origin:=p+Vector2(gap*side,14.)
				var length:=strong.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(16)).x+24
				var box:=_label_area(origin,length,34.,632 if ready_for_small_board() else 760)
				var tip:=box.get_center()
				draw_line(p+p.direction_to(tip)*22,tip,Color("#291319"),4.5,true)
				draw_line(p+p.direction_to(tip)*22,tip,_team_ink(true),2.5,true)
				callouts.append([box,text,_team_ink(true)])
				keep_clear.append(box)
		if u.act=="E02" or u.act=="stab":
			arrow(foot(u.id),foot(u.target),DANGER)
			ring(foot(u.target),39,DANGER,3)
		if u.act=="attack" and u.reach>1 and u.due-game.sim_time<3.0:
			_flight(u,game.table.signals)
		if u.fortify>b.tick:
			ring(foot(u.id),36,Color("#ffc569"),4.2)

func ready_for_small_board() -> bool:
	return game.table.framing=="prep"

func _reserved(r: Rect2) -> bool:
	for item in keep_clear:
		if item.intersects(r):return true
	for item in label_rects:
		if item.intersects(r):return true
	return false

func _obscures(r: Rect2) -> bool:
	for box in faces:
		if box.intersects(r):return true
	return false

# Keep the bar over its owner. A small sideways shift is preferable to covering a
# neighboring face. In tight groups a second pass relaxes only the face margin.
func _label_area(p: Vector2,w: float,h: float,limit: float) -> Rect2:
	var origin:=Vector2(clampf(roundf(p.x-w*.5),11,1219-w),clampf(roundf(p.y-h+7),82,limit-h))
	var r:=Rect2(origin,Vector2(w,h))
	var fallback:=Rect2()
	var choices:=[Vector2.ZERO,Vector2(-.25,0),Vector2(.25,0),Vector2(0,-.5),Vector2(-.5,0),Vector2(.5,0),Vector2(0,-1),Vector2(-.5,-1),Vector2(.5,-1),Vector2(0,.35),Vector2(-.8,0),Vector2(.8,0),Vector2(0,-1.5)]
	if crowded:
		choices=[Vector2.ZERO,Vector2(0,-.30),Vector2(0,.30),Vector2(-.22,0),Vector2(.22,0),Vector2(0,-.62),Vector2(.22,-.4),Vector2(-.22,-.4),Vector2(.22,.4),Vector2(-.22,.4),
			Vector2(0,.65),Vector2(-.22,-.74),Vector2(.22,-.74),Vector2(0,-1.),Vector2(-.45,0),Vector2(.45,0)]
	if h<=10.:
		# Wrap a short summon bar around its own base before trying another column.
		choices.append_array([Vector2(-.55,-.74),Vector2(.55,-.74),Vector2(-.55,.74),Vector2(.55,.74),
			Vector2(0,1.),Vector2(0,-1.35),Vector2(-.7,0),Vector2(.7,0)])
	var max_side:float=(game.table.project(Vector3.RIGHT)-game.table.project(Vector3.ZERO)).length()*.36 if crowded else w+6.
	for offset in choices:
		var shift:Vector2=offset*Vector2(w+6,h+5)
		shift.x=clampf(shift.x,-max_side,max_side)
		r.position=origin+shift.round()
		if r.position.y<82 or r.end.y>limit or r.position.x<11 or r.end.x>1219:continue
		if _reserved(r.grow(2)):continue
		if not _obscures(r):return r
		if not fallback.has_area():fallback=r
	if fallback.has_area():return fallback
	if crowded and h<=10.:
		# A tall status label can consume the whole first ring around a summon.
		# Prefer a short vertical leader to crossing the adjacent cell boundary.
		for dy in [0.,-4.,4.,-8.,8.,-12.,12.,-16.,16.,-20.,20.,-24.,24.,-28.,28.,-32.,32.]:
			for dx in [0.,-.33,.33,-.67,.67,-1.,1.]:
				r.position=origin+Vector2(dx*max_side,dy).round()
				if r.position.y<82 or r.end.y>limit or r.position.x<11 or r.end.x>1219:continue
				if not _reserved(r.grow(2)) and not _obscures(r):return r
	for i in range(1,13):
		for col in range(-i,i+1):
			var row:=i-absi(col)
			for d in [-1,1]:
				if row==0 and d==1:continue
				r.position=origin+Vector2(col*(w+7),row*(h+5)*d)
				if r.position.y<82 or r.end.y>limit or r.position.x<11 or r.end.x>1219:continue
				if not _reserved(r.grow(2)):return r
	return Rect2(origin,r.size)

# Filled silhouettes stay legible on the 720p board, the shop and the inspection card.
func _team_ink(enemy: bool) -> Color:
	if accessible:return Color("#ffb548") if enemy else Color("#73dcff")
	return DANGER if enemy else TEAL

func role_icon(code: String,p: Vector2,r: float,c: Color) -> void:
	var role:=Kit.badge(code)
	var size:=Vector2.ONE*roundf(2*r)
	draw_texture_rect_region(Pixels.sheet("seals"),Rect2((p-size*.5).round(),size),Rect2(15*role,0,15,15),c)

func crest(code: String,p: Vector2,r: float,enemy: bool,highlight:=false) -> void:
	var color:=_team_ink(enemy)
	var dark:=Color("#06131c")
	var inner:=Color("#381f1d") if enemy else Color("#0e303b")
	if enemy:
		diamond(p.x,p.y,1.17*r+1.,dark)
		diamond(p.x,p.y,1.16*r,color)
		diamond(p.x,p.y,.96*r,inner)
	else:
		draw_circle(p,r+1,dark,true,-1,true)
		draw_circle(p,r,color,true,-1,true)
		draw_circle(p,.82*r,inner,true,-1,true)
	role_icon(code,p,.58*r,GOLD if highlight else PAPER)

func _tags() -> void:
	var b = game.sim
	var ready: bool=game.phase=="ready"
	for u in b.units:
		if u.hp<=0:
			continue
		var is_boss: bool=u.code.begins_with("B")
		var chosen: bool=game.selected==u.id
		var small: bool=u.derived and not chosen and not game.show_all
		var actor=game.table.pieces[u.id]
		var height:float=actor.tag_height*actor.scale.y
		var compact:bool=game.table.in_campaign and not ready and not game.show_all
		var p: Vector2=game.table.project(actor.position+Vector3.UP*height)
		if compact and small:
			# A summon keeps a distinct tiny bar on its own plinth, out of the row behind.
			p=game.table.project(game.table.pieces[u.id].position)+Vector2(0,12)
			var pill:=_label_area(p,29.,10.,770 if game.table.reviewing else 807)
			var mid:=pill.get_center()
			var team:=_team_ink(u.enemy)
			var dark:=Color("#07121e")
			var tail:=Vector2(mid.x-10,mid.y)
			if mid.distance_to(p)>14:draw_line(mid,p-Vector2(0,8),team,1.2,true)
			label_rects.append(pill)
			rect(mid.x-11,mid.y-4,25,8,dark)
			rect(mid.x-5,mid.y-2,17,4,Color("#45525e"))
			rect(mid.x-5,mid.y-2,maxf(1.,17.*u.hp/u.max_hp),4,team)
			if u.shield()>0:rect(mid.x-5,mid.y-2,17.*minf(1.,float(u.shield())/u.max_hp),1.6,PAPER)
			if u.enemy:
				diamond(tail.x,tail.y,5.,dark)
				diamond(tail.x,tail.y,3.2,team)
			else:
				draw_circle(tail,5.,dark)
				draw_circle(tail,3.,team)
			continue
		var hp_color:=_team_ink(u.enemy)
		var name_on: bool=game.show_all or chosen or is_boss or (ready or (game.clock.paused and not crowded)) and not u.derived
		var status := ""
		if u.frost>b.tick:
			status="冻结"
		elif u.root_until>b.tick:
			status="定身"
		elif u.stun>b.tick:
			status="眩晕"
		elif u.silenced>b.tick:
			status="沉默"
		elif u.burns and not u.act.begins_with("U"):
			status="燃烧"
		elif u.hidden:
			status="隐蔽"
		elif u.act in ["stab","leap"] and not ready:
			status="突刺" if u.act=="stab" else "锁定"
		elif u.act.begins_with("U") or u.act.begins_with("E"):
			status=Roster.STATS[u.code][8]
		elif u.taunt_id>0:
			status="嘲讽"
		if u.derived and not name_on:status=""
		var label: String=status if status else u.title
		var named: bool=name_on or status!=""
		var radius:=6. if small else 12. if named else 10.
		if compact:radius=10. if named else 9.
		var icon_space:=roundf(radius*2.4)
		var length:=maxf(34.,strong.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(15)).x+7) if named else 23. if small else 34. if crowded else 42.
		if compact and not named:length=27. if crowded else 35.
		var w:=icon_space+length+3
		var h:=_size_pt(15)+17. if named else ceilf(2.4*radius)
		var floor_y:=635 if ready else 770 if game.table.reviewing else 807
		if compact and not named:
			h=20.
			p.y-=1.
		var r:=_label_area(p,w,h,floor_y)
		var y:=r.end.y
		if Vector2(r.get_center().x,y).distance_to(p)>(16 if compact else 22):
			draw_line(r.get_center(),p+Vector2(0,9),Color("#06111dc9"),3,true)
			draw_line(r.get_center(),p+Vector2(0,9),hp_color,1.4,true)
		label_rects.append(r)
		var dark:=Color("#05121bf5")
		var left:=r.position.x+icon_space
		var center:=Vector2(r.position.x+icon_space*.5,r.get_center().y)
		var bar_y:=y-12. if named else roundf(r.get_center().y)-4.
		var back:=Rect2(center.x,r.position.y,length+icon_space*.5+3,h) if named else Rect2(center.x,bar_y-2,length+icon_space*.5+3,13)
		draw_rect(back,dark)
		if chosen:
			rim(back,GOLD,1.6)
		elif status:
			rule(back.position.x,back.position.y,back.size.x,GOLD)
		if named:tx(label,left,bar_y-4,15,GOLD if status else PAPER,length,MID,1)
		rect(left,bar_y,length,6,Color("#47505c"))
		rect(left,bar_y,maxf(1.,length*u.hp/u.max_hp),6,hp_color)
		if u.cap:rect(left,bar_y+7,length*u.mp/u.cap,2,SKY)
		if u.shield()>0:rect(left,bar_y,minf(1,float(u.shield())/u.max_hp)*length,2,PAPER)
		crest(u.code,center,radius,u.enemy,is_boss or u.elite)
		if not u.enemy and not u.derived:
			for j in u.star:
				var x: float=center.x+(float(j)-.5*(u.star-1))*7
				diamond(x,y-3.,4.3,DEEP)
				diamond(x,y-3.,3.,GOLD)
		elif u.elite:
			diamond(center.x,y-3,4,GOLD)
		if u.cmd=="C05":emblem(Vector2(left+length,bar_y),6,TEAL)

func _float_text(text: String,origin: Vector2,pt: int,c: Color) -> void:
	overlay_hits.append([text,origin,pt,c])

func _number(text: String,origin: Vector2,pt: int,c: Color) -> void:
	var w:=strong.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(pt)).x+9.
	var h:=_size_pt(pt)+6.
	for offset in [Vector2.ZERO,Vector2(0,-1),Vector2(-1,0),Vector2(1,0),Vector2(-1,-1),Vector2(1,-1)]:
		var p: Vector2=origin+offset*Vector2(w,h)
		var bounds:=Rect2(p.x-w*.5,p.y-h+3,w,h)
		if bounds.position.y<83 or bounds.end.y>769 or bounds.end.x>1220 or bounds.position.x<6 or _reserved(bounds) or _obscures(bounds):continue
		label_rects.append(bounds)
		stroked(text,p,pt,c)
		return

func _callout(text: String,point: Vector2,hue:=GOLD) -> void:
	var w:=strong.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(16)).x+24
	var box:=_label_area(point,w,34.0,760)
	callouts.append([box,text,hue])
	keep_clear.append(box)

func _effects() -> void:
	var b=game.sim
	var fx: FX=game.table.signals
	var t: float=game.sim_time
	var seen: Dictionary={}
	var budget:=4 if crowded else 7
	var order:=[]
	var normals:=[]
	for idx in range(b.events.size()-1,-1,-1):
		var item: Dictionary=b.events[idx]
		if t-item.tick>=15:break
		if item.key=="hit":
			if item.skill in ["attack","reflect","follow","extra","ricochet","burn","pool","breath"] or t-item.tick>=8:
				normals.append(idx)
				continue
		order.append(idx)
	order.append_array(normals)
	for i in order:
		var e: Dictionary=b.events[i]
		var age:=t-float(e.tick)
		if age>=15:break
		if age<0 or e.key not in ["guard","shield","hit","land","heal"] or e.src==0 and e.dst==0:continue
		var q: Vector2i=e.cell if e.key=="land" else e.to
		var world: Vector3=game.table.pos(q)
		var anchor: Vector2=game.table.screen(q)
		var kind: String=e.key
		var key:=Vector3i(e.dst,q.x,q.y) if kind=="hit" else Vector3i(-1-kind.hash(),q.x,q.y)
		if key in seen:continue
		seen[key]=true
		var fade:=1.-age/15.
		if kind in ["land","guard"]:
			fx.cell(q,FX.Ground.RIPPLE,TEAL if kind=="guard" else DANGER,fade,fade)
			if kind=="guard":
				fx.burst(FX.Spark.WARD,world+Vector3.UP*.35,1.35,.48*fade,0.,1.-fade)
				_float_text("护卫拦截",anchor-Vector2(0,105+age*2),19,TEAL)
		elif kind=="shield":
			fx.burst(FX.Spark.WARD,world+Vector3.UP*.31,1.35,.51*fade,0.,1.-fade)
		elif kind=="heal":
			fx.burst(FX.Spark.HEAL,world+Vector3.UP*(.51+age*.032),1.03,.71*fade,0.,1.-fade)
			if show_numbers and "+" in e.msg:
				_float_text("+"+e.msg.get_slice("+",1),anchor-Vector2(0,74+age*2),17,Color("#9bffbe",fade))
		elif kind=="hit":
			var basic: bool=e.skill=="attack" or e.skill in ["reflect","follow","extra","ricochet"]
			var victim=b.unit(e.dst)
			var priority: bool=e.dst==game.selected or e.src==game.selected or e.skill=="stab"
			var tint:=GOLD if e.absorbed else PAPER if victim.enemy else Color("#ffb98d")
			if e.skill in ["U09","thaw","shatter"]:
				tint=SKY
			elif e.skill in ["U07","E05","barrel","pool","burn","breath","flare"]:
				tint=Color("#ffc269")
			var span:=5. if basic else 8.
			if basic:span=2.5 if e.skill=="reflect" else 3.5 if crowded else 4.
			if age<span and e.skill not in ["pool","burn","breath"] and (budget>0 or priority):
				_impact(e,fx,world,age/span,basic)
				budget-=1
			if not show_numbers or game.checkpoint and e.skill!="stab":continue
			if age>(8 if basic else 13):continue
			if not priority and (victim.derived or (crowded and basic) or overlay_hits.size()>=(3 if crowded else 6)):continue
			var number:=("挡 " if e.absorbed and not e.lost else "−")+str(e.amount)
			_float_text(number,anchor-Vector2(0,82+age*2.4),17 if basic else 20,Color(tint,minf(1.,(13-age)*.23)))

func draw_field() -> void:
	overlay_hits.clear()
	active_count=0
	faces.clear()
	for unit in game.sim.units:
		if unit.hp<=0:continue
		active_count+=1
		var boss: bool=unit.code.begins_with("B")
		var actor=game.table.pieces[unit.id]
		var height:float=actor.tag_height*actor.scale.y*(.58 if boss else .63)
		var head: Vector2=game.table.project(actor.position+Vector3.UP*height)
		var half:=Vector2(20,16) if boss else Vector2(9,7) if unit.derived else Vector2(13,10)
		faces.append(Rect2(head-half,half*2.))
	crowded=active_count>=13 or game.table.zoom<.87
	game.table.signals.begin(game.table.camera.global_basis,accessible,low_flash)
	_cells()
	keep_clear.clear()
	keep_clear.append(Rect2(22,477 if game.phase=="ready" else 665,222,103))
	callouts.clear()
	label_rects.clear()
	if game.phase!="done":
		if game.phase!="ready":_effects()
		_alarms()
	game.table.signals.flush(game.table)
	_tags()
	for callout in callouts:
		var r: Rect2=callout[0]
		draw_rect(r,Color("#321b19f8"))
		rim(r,callout[2],1.4)
		tx(callout[1],r.position.x,r.end.y-10,16,PAPER,r.size.x,MID,1)
	tag_count=label_rects.size()
	for hit in overlay_hits:_number(hit[0],hit[1],hit[2],hit[3])
