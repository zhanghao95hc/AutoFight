extends "res://src/ui/ink.gd"

var show_numbers:=true
var coordinates:=false
var low_flash:=false
var overlay_hits: Array=[]
var tag_count:=0
var label_rects: Array[Rect2]=[]

func tile(q: Vector2i, col: Color, edge: Color, thickness := 1.0, margin := 0.48) -> void:
	var points:=PackedVector2Array()
	for d in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		points.append(game.table.screen(q,Vector3(d.x*margin,0.025,d.y*margin)))
	if col.a:
		draw_colored_polygon(points,col)
	points.append(points[0])
	draw_polyline(points,edge,thickness,true)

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
				shade=Color("#4dbca211")
				edge=Color("#c0ffed7a")
			if show_reach and u.hp>0 and sim.grid.in_range(center,p,reach):
				shade=Color("#fcce7f48") if u.enemy else Color("#0ab0b63b")
				edge=Color("#fff6ce99")
			if game.hover_cell==p:
				var legal: bool=not game.drag_id or y>=5
				shade=Color("#fff6c554") if legal else Color("#fb352956")
				edge=PAPER if legal else DANGER
			if ready or show_reach or p==game.hover_cell:
				tile(p,shade,edge,2.5 if p==game.hover_cell else 1.0,0.493)
	if coordinates or game.preview or game.show_all or game.drag_id or sim.drill:
		for x in 10:
			var pos: Vector2=game.table.screen(Vector2i(x,0),Vector3(0,0,-0.66))
			stroked(char(65+x),Vector2(pos.x,clampf(pos.y+4,98,631 if ready else 765)),15,PAPER)
		for y in 8:
			var pos: Vector2=game.table.screen(Vector2i(0,y),Vector3(-0.67,0,0))
			stroked(str(y+1),Vector2(pos.x,clampf(pos.y+4,98,631 if ready else 765)),15,PAPER)
	if u.hp>0:
		var point := foot(u.id)
		ring(point,42,Color("#142022bb"),6)
		ring(point,42,GOLD if not u.enemy else DANGER,3)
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
				var x:=p.x+60 if p.x<1030 else p.x-154
				var y:=p.y-18
				if ready_for_small_board():
					x=p.x-222 if p.x<612 else p.x+126
					y=p.y+7
				var edge:=x if x>p.x else x+94
				draw_line(p+Vector2(31 if x>p.x else -31,0),Vector2(edge,y+14),Color("#ff8056"),2.5,true)
				rect(x,y,94,28,Color("#471d18eb"))
				rim(Rect2(x,y,94,28),DANGER)
				tx(Grid.label(landing)+("  落点" if game.phase=="ready" else "  %.1f 秒"%((60-b.tick)*0.05)),x,y+19,14,PAPER,94,MID,1)
		if u.act=="E02" or u.act=="stab":
			arrow(foot(u.id),foot(u.target),DANGER)
			ring(foot(u.target),39,DANGER,3)
		if u.act=="attack" and u.reach>1 and u.due-game.sim_time<3.0:
			var a := foot(u.id)+Vector2(0,-50)
			var v := foot(u.target)+Vector2(0,-38)
			var bpos := a.lerp(v,clampf(1-(u.due-game.sim_time)/3.0,0,1))
			draw_line(bpos,bpos-a.direction_to(v)*27,PAPER,2.8,true)
			draw_circle(bpos,3.5,GOLD)
		if u.fortify>b.tick:
			ring(foot(u.id),36,Color("#ffc569"),4.2)

func ready_for_small_board() -> bool:
	return game.table.framing=="prep"

func _tags() -> void:
	var b = game.sim
	label_rects.clear()
	var ready: bool=game.phase=="ready"
	for u in b.units:
		if u.hp<=0:
			continue
		var p: Vector2=game.table.project(game.table.pieces[u.id].position+Vector3.UP*(2.15 if u.code.begins_with("B") else 1.41))
		var hp_color := (Color("#ffb548") if u.enemy else SKY) if accessible else DANGER if u.enemy else TEAL
		var name_on: bool=game.show_all or game.selected==u.id or ((ready or game.clock.paused) and not u.derived)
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
		var w:=maxf(64.0,label.length()*15+6) if name_on or status else 64.0
		var h:=31.0 if name_on or status else 12.0
		var r := Rect2(roundf(p.x-w/2),maxf(82,roundf(p.y-h+9)),w,h)
		var initial:=r.position
		var floor_y:=636 if ready else 772 if game.table.reviewing else 810
		for j in 42:
			var row:=ceili((j%7)*0.5)*(-1 if j%2 else 1)
			var col:=ceili(floori(j/7.0)*0.5)*(-1 if floori(j/7.0)%2 else 1)
			r.position=initial+Vector2(col*(w+3),row*(h+2))
			if r.position.y<82 or r.end.y>floor_y or r.position.x<6 or r.end.x>1220:continue
			var taken:=false
			for other in label_rects:
				if r.intersects(other):
					taken=true
					break
			if not taken:break
		if r.position.distance_to(initial)>25:
			draw_line(r.get_center(),p+Vector2(0,10),Color(hp_color,0.76),1.5)
		label_rects.append(r)
		var y:=r.end.y
		draw_rect(r,Color("#09171bf0"))
		if game.selected==u.id:
			rim(r,GOLD,1.4)
		if u.enemy:
			diamond(r.position.x+1,y-6,5,hp_color)
		elif accessible:
			draw_circle(Vector2(r.position.x+1,y-6),4,hp_color)
		if name_on or status:
			tx(label,r.position.x,r.position.y+16,14,GOLD if status else PAPER,w,MID,1)
		meter(r.position.x+2,y-10,w-4,7,float(u.hp)/u.max_hp,hp_color)
		if u.cap:
			rect(r.position.x+3,y-3,(w-6)*u.mp/u.cap,2,SKY)
		if u.shield()>0:
			rect(r.position.x+3,y-9,minf(1,float(u.shield())/u.max_hp)*(w-6),5,PAPER)
		if u.cmd=="C05":
			emblem(Vector2(r.position.x-7,r.position.y+6),8,TEAL)

func _float_text(text: String,origin: Vector2,pt: int,c: Color) -> void:
	overlay_hits.append([text,origin,pt,c])

func _number(text: String, origin: Vector2, pt: int, c: Color) -> void:
	if origin.y<110 or origin.y>770:return
	# Find a clear lane alongside the target, including on a paused impact frame.
	var w := strong.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,_size_pt(pt)).x+8.0
	var p := origin
	for shift in [0, 58, -58, 110, -110, 168, -168]:
		p.x=origin.x+shift
		var bounds:=Rect2(p.x-w*0.5,p.y-pt,w,pt+5)
		if bounds.end.x<1226 and bounds.position.x>0 and not label_rects.any(func(r): return r.intersects(bounds)):
			label_rects.append(bounds)
			stroked(text,p,pt,c)
			return

func _effects() -> void:
	var b = game.sim
	var t: float=game.sim_time
	var stacks: Dictionary={}
	for i in range(b.events.size()-1,-1,-1):
		var e: Dictionary=b.events[i]
		var age := t-float(e.tick)
		if age>=15:
			break
		if e.key not in ["shield","guard","hit","land","heal"] or e.src==0 and e.dst==0:
			continue
		var p: Vector2=game.table.screen(e.cell if e.key=="land" else e.to)
		if e.key=="land":
			ring(p,16+age*3,Color(DANGER,1-age/15),3)
		elif e.key=="guard":
			ring(p,25+age*3,Color(TEAL,1-age/15),4)
			_float_text("护卫拦截",p-Vector2(0,113+age*2),22,TEAL)
		elif e.key=="shield":
			ring(p,33+age,Color(GOLD,1-age/15),3)
		elif e.key=="heal":
			var hue:=Color("#93ffd1",1-age/15.0)
			ring(p,19+age,hue,2)
			for j in 3:
				var cross:=p+Vector2((j-1)*21,-19-j%2*17-age*3)
				draw_line(cross-Vector2(0,6),cross+Vector2(0,6),hue,3)
				draw_line(cross-Vector2(6,0),cross+Vector2(6,0),hue,3)
			if show_numbers and "+" in e.msg:_float_text("+"+e.msg.get_slice("+",1),p-Vector2(0,83+age*2),17,hue)
		elif e.key=="hit":
			var offset: int=stacks.get(e.dst,0)
			stacks[e.dst]=offset+1
			var color := GOLD if e.absorbed else (PAPER if b.unit(e.dst).enemy else Color("#ffa875"))
			if e.skill in ["U09","E09"]:
				color=SKY
				for j in 5:diamond(p.x+21*cos(TAU*j/5),p.y-6-2*age+sin(TAU*j/5)*16,7-age*.4,Color(SKY,1-age/15.0))
			elif e.skill in ["U07","E05","breath","barrel"]:
				color=Color("#ff8540")
			if e.src and age<5 and not low_flash:
				var f: Vector2=game.table.screen(e.from)-Vector2(0,45)
				var q:=p-Vector2(0,42)
				var fraction:=age/5.0
				if f.distance_to(q)>125 or e.skill in ["U03","U04"]:
					draw_line(f,q,Color(color,0.86-fraction*0.8),2.8,true)
				else:
					draw_arc(q,24+age*3,-1.4+fraction*2.4,0.58+fraction*2.4,12,Color(color,1-fraction),4,true)
				for j in (2 if game.clock.speed>1 else 6):
					var dir:=Vector2.RIGHT.rotated(j*TAU/6.0+age*0.06)
					draw_line(q+dir*age*4,q+dir*(age*4+10),Color(color,1-fraction),2.4,true)
			if show_numbers and (not game.checkpoint or e.skill=="stab"):
				var number := "−"+str(e.amount)
				_float_text(number,p-Vector2(0,54+age*2.6+offset*22),19 if e.skill=="attack" else 22,Color(color,minf(1.0,(15-age)*0.28)))

func draw_field() -> void:
	overlay_hits.clear()
	_cells()
	if game.phase!="ready":_effects()
	_alarms()
	_tags()
	tag_count=label_rects.size()
	for hit in overlay_hits:_number(hit[0],hit[1],hit[2],hit[3])
