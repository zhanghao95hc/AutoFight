extends "res://src/ui/journal.gd"

func _draw() -> void:
	scouted_cell=Grid.NONE
	ui_percent=game.profile.prefs.scale
	font_percent=game.profile.prefs.font
	accessible=game.profile.prefs.colors
	low_flash=game.profile.prefs.calm
	coordinates=game.profile.prefs.coords
	show_numbers=game.profile.prefs.numbers
	if game.page=="drill":
		super._draw()
		if not game.overlay:
			button("home",1321,20,119,39,"返回标题",3,16)
		return
	journey=game.run
	state=journey.s
	buttons.clear()
	match game.page:
		"title":title_page()
		"contract":contract_page()
		"map":map_page()
		"cross":cross_page()
		"reward","forge":choices_page()
		"lost","won":final_page()
		"beacon":
			rect(0,0,1600,91,DEEP)
			rect(0,721,1600,179,Color("#100f22ee"))
			rule(0,721,1600,GILT)
			flame(104,792)
			tx("山巅复燃",152,812,45,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
			var lit: float=game.finale.elapsed
			tx("渡船与钟楼，依次亮了。" if lit>1.85 else "灰河上，渡船亮起一盏灯。" if lit>0.9 else "山顶的火，终于燃起来了。",436,805,22,GOLD)
			tx("旅团生还   %d   /   %d"%[game.sim.units.filter(func(u):return u.hp>0 and not u.enemy and not u.derived).size(),journey.front().size()],75,59,19,TEAL)
			button("finish",1200,766,303,70,"查看远征总结",2,20)
		"field":
			draw_field()
			var data: Array=DB.encounter(game.review_entry.act,game.review_entry.node) if game.replay_only else journey.encounter()
			var region: int=game.review_entry.act if game.replay_only else state.act
			_banner(DB.TITLES[region-1]+"  /  "+data[0]+"  ·  "+DB.MAPS[data[1]],true)
			var compact: bool=get_window().size.x<1440 or ui_percent>=120
			if game.phase=="ready":
				var offer:=_hover_offer()
				if offer>=0:
					_offer_detail(offer)
					_prepare_actions()
				elif game.details_open and (not compact or game.drawer!="hint"):
					_prepare_panel()
				else:
					button("panel",1251,110,318,53,"展开团员详情",1)
					button("primary",1251,829,318,55,"确认开战  ↵" if game.primary_focused else ("重试本战" if state.attempt else "敲钟开战"),2,22,journey.front().size()>0 and not game.choosing)
				if game.official:
					_trial_deck()
				else:
					_market()
				_guide(compact)
				if state.node=="B" and (not compact or game.drawer!="hint"):
					button("tactics:0",24,156 if compact else 311,199,39,"首领布阵参考",1,16)
				if not game.official and not game.overlay:_shop_forecast()
			else:
				_in_battle()
			if game.changes and not game.official and not game.replay_only and state.token==game.trial_token and state.phase in ["report","prep"]:
				button("adjustments",258,82,195,38,"试摆调整清单",1,15)
			_camera_pad()
	if game.overlay:
		buttons.clear()
		_shade()
		var bound:=1.0 if game.overlay in ["map","scout"] else 1.12 if game.overlay=="log" else 1.225
		resize_sheet(minf(bound,ui_percent*.01))
		_modal()
		resize_sheet(1.0)
	if game.persistence.pending:
		buttons.clear()
		_save_prompt()
		return
	if game.last_error:
		rect(451,8,684,44,NIGHT)
		tx(game.last_error,451,37,18,DANGER,515,MID)
		button("save_extras",976,12,143,36,"补写记录",1,16)
	if game.notice_sec>0 and not game.overlay and game.page=="map":
		rect(546,817,938,48,DEEP)
		tx(game.notice,546,849,18,GOLD,938,MID)
	if game.notice_sec>0 and not game.overlay and game.page=="field" and game.phase=="ready" and not game.drag_trade and not game.drag_id:
		rect(319,537,577,46,DEEP)
		tx(game.notice,319,567,18,GOLD,577,MID)
	var hit:=action_at(game.cursor)
	if hit!=hovered:
		hovered=hit
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)

func _save_prompt() -> void:
	var saving=game.persistence
	if saving.panel=="stay":
		panel_box(420,15,760,64)
		tx("未保存，进度已暂停",450,56,20,DANGER)
		button("save_options",940,25,216,44,"处理存档",2)
		return
	_shade()
	panel_box(405,246,790,405)
	var confirm: bool=saving.panel=="confirm"
	tx("放弃未保存的进度？" if confirm else "进度未能保存",450,319,32,DANGER)
	tx("将回到上次保存的位置，未写入的操作会丢失。" if confirm else "本局已暂停。请检查磁盘空间与写入权限，再重试。",450,378,19,PAPER,700)
	rule(450,409,700)
	tx("上次成功保存",450,451,17,DIM)
	tx(saving.last,450,494,20,GOLD,695)
	if confirm:
		button("save_cancel",450,548,255,58,"取消",1)
		button("save_confirm",779,548,371,58,"放弃未保存进度并回标题",2)
	else:
		button("save_discard",450,548,286,58,"放弃未保存进度…",0)
		button("save_stay",754,548,175,58,"留在本页",1)
		button("save_again",947,548,203,58,"重试保存",2)

# A selected enemy's opening target must be legible across grass, river and a busy front line.
func _aim(src: Vector2,dst: Vector2) -> void:
	var tone:=Color("#ffc654") if accessible else Color("#ff654b")
	var dir:=src.direction_to(dst)
	var axis:=dir.orthogonal()
	var start:=src+dir*14
	var end:=dst-dir*12
	ring(dst,28,Color("#3c1518"),5.)
	ring(dst,28,tone,2.6)
	if start.distance_to(end)<23:return
	draw_line(start,end,Color("#441d21cb"),5.5,true)
	draw_line(start,end,tone,2.5,true)
	var pulse:=.5 if low_flash else fposmod(motion_time*.55,1.)
	for ratio in [pulse,1.]:
		var tip: Vector2=start.lerp(end,ratio)
		var mark:=PackedVector2Array([tip-dir*10+axis*6,tip,tip-dir*10-axis*6])
		draw_polyline(mark,Color("#4b141c"),5,true)
		draw_polyline(mark,PAPER if ratio==pulse else tone,2.6,true)

var field_alarms: Array=[]

# Copy only the presentation data. The encounter reports active pools and upcoming
# ignitions under the same name, with active pools at the end of the array.
func _threats(b) -> Array:
	var list: Array=b.hazards.warnings(b)
	var active: int=list.size()-b.hazards.pools.size()
	for i in list.size():
		var a: Array=list[i]
		if i>=active:
			a[2]="余火"
			a.append(b.hazards.pools[i-active].p)
		elif a[0]:
			var center: Vector2i=a[0][floori(a[0].size()*.5)]
			for u in b.units:
				if u.hp and u.act==u.code and u.aim_line==a[0]:
					center=u.mark if u.code=="E14" else u.pos if u.code in ["E06","E15"] else center
					break
			a.append(center)
	if b.smash_due:
		list.push_front([[],b.smash_due,"砸地"])
	for u in b.units:
		if u.hp>0 and u.act=="E05":list.insert(list.size()-b.hazards.pools.size(),[[],u.due,"火祭",u.mark])
	return list

func _alarms() -> void:
	if game.page!="field":
		super._alarms()
		return
	var b=game.sim
	if game.phase=="ready":
		keep_clear.append(Rect2(22,94,221,379))
	else:
		_boss_impacts(b)
		if game.warning_active:keep_clear.append(Rect2(381,80,468,49))
		if b.hazards.bells or b.hazards.dragon or b.boss_id and not game.replay_only:
			keep_clear.append(Rect2(23,93,346,150 if b.hazards.bells else 125))
		if game.table.reviewing:keep_clear.append(Rect2(0,767,1226,50))
	super._alarms()
	if game.phase=="battle" and b.tick%20<6 and not game.profile.prefs.calm:
		for cell in b.grid.tiles:
			if b.grid.tiles[cell]=="rune":
				game.table.signals.cell(cell,FX.Ground.RIPPLE,TEAL,.45,1.-b.tick%20/6.)
	if game.phase=="ready" and (game.preview or b.unit(game.selected).code.begins_with("B")):
		var predicted: Array=[]
		if b.hazards.dragon and journey.front():
			var rows: Array=b.hazards.target_rows(b)
			predicted=b.hazards._row_cells(rows)
			var hero=b.unit(game.selected)
			if hero and not hero.enemy and not hero.derived and hero.pos.y in rows:
				var options:=Advice.exits(b,hero,rows)
				var conflict:={}
				for friend in b.units:
					if friend!=hero:
						for p in Advice.exits(b,friend,rows):
							if options.has(p):conflict[p]=true
				for p in options:
					var col:=GOLD if conflict.has(p) else TEAL
					tile(p,Color(col,.24),col,2.3)
					stroked("争" if conflict.has(p) else str(options[p])+"步",game.table.screen(p),14,col)
				panel_box(357,91,648,46)
				tx("当前站位估算   /   "+hero.title+"   ·   两步内 %d 格   ·   可能争用 %d 格"%[options.size(),conflict.size()],372,121,16,PAPER,618,MID)
		elif b.hazards.bells and journey.front():
			predicted=b.hazards._column_cells(b.hazards._column(b,b.hazards.bells[0]))
		for p in predicted:
			tile(p,Color("#ff881444"),GOLD,1.8)
		if predicted:
			stroked("当前站位预测",game.table.screen(predicted[0])+Vector2(0,-14),15,GOLD)
	field_alarms=_threats(b)
	for i in field_alarms.size():
		var alarm: Array=field_alarms[i]
		var type: int={"龙息":FX.Ground.BREATH,"西钟":FX.Ground.TOLL,"拨钟":FX.Ground.TOLL,"缄默":FX.Ground.HUSH,"震地":FX.Ground.SMASH,"余火":FX.Ground.POOL}.get(alarm[2],FX.Ground.CAST)
		for p in alarm[0]:
			var dir:=0.
			if type==FX.Ground.BREATH and b.hazards.breath_rows.size()>1:
				dir=1. if p.y==b.hazards.breath_rows.max() else -1.
			warning(p,type,alarm[1]-b.tick,dir)
		if i>0 and alarm.size()>3:
			var loc: Vector2i=alarm[3]
			_callout("%s  %s  %.1f 秒"%[alarm[2],Grid.label(loc),maxi(0,alarm[1]-b.tick)*.05],Vector2(1045,131+42*(i-1)))
	for bell in b.hazards.bells:
		if bell.stopped:
			_callout("停钟  %.2f"%((bell.stopped-b.tick)/20.0),game.table.screen(bell.pos),TEAL)
	if b.boss_id and b.alive(b.boss_id) and (game.selected==b.boss_id or game.preview):
		for y in 3:
			for x in 10:
				tile(Vector2i(x,y),Color("#21d6c32a"),Color("#73e2d0bb"),1)
	if b.boss_id and b.alive(b.boss_id) and (b.smash_due or game.phase=="ready"):
		var impact: bool=b.smash_due>0
		for y in range(3,6):
			for x in [4,5]:
				if impact:warning(Vector2i(x,y),FX.Ground.SMASH,b.smash_due-b.tick)
				else:tile(Vector2i(x,y),Color("#e5391022"),DANGER,2.0)
	for u in b.units:
		if u.hp>0 and u.code=="E05" and (u.act=="E05" or game.phase=="ready"):
			var mark: Vector2i=u.mark if u.act=="E05" else b._dense(u,20)
			if mark==Grid.NONE:
				continue
			for y in range(maxi(0,mark.y-1),mini(8,mark.y+2)):
				for x in range(maxi(0,mark.x-1),mini(10,mark.x+2)):
					if game.phase=="ready":tile(Vector2i(x,y),Color("#ff92442a"),Color("#ffa047"),2)
					else:warning(Vector2i(x,y),FX.Ground.CAST,u.due-b.tick)
			if game.phase=="ready":_callout("火祭",game.table.screen(mark)+Vector2(0,25))
		if game.details_open and u.id==game.selected and game.phase=="ready" and u.enemy and not game.preview:
			var focus: int=game.plans[u.id].get("focus",0)
			if focus and u.code not in ["E04","E05"]:
				_aim(foot(u.id),foot(focus))
		if u.act=="E07" and b.alive(u.target):
			arrow(foot(u.id),foot(u.target),Color("#a1ffc0"),true)
		if u.cmd=="C06" and b.alive(u.ward) and (game.phase=="ready" or game.show_all):
			arrow(foot(u.id),foot(u.ward),SKY,true)
	var b_fx: FX=game.table.signals
	for i in range(b.events.size()-1,-1,-1):
		var e: Dictionary=b.events[i]
		var age: int=b.tick-e.tick
		if age>12:break
		var smash: bool=e.key=="cast" and e.skill=="smash"
		if not smash and e.key!="blast":continue
		var cells: Array=[e.cell] if not smash else [Vector2i(4,3),Vector2i(5,3),Vector2i(4,4),Vector2i(5,4),Vector2i(4,5),Vector2i(5,5)]
		var fade:=1.-age/13.
		for q in cells:
			b_fx.cell(q,FX.Ground.RIPPLE,GOLD,fade,fade)
			if age<7 and not low_flash:
				b_fx.burst(FX.Spark.HIT if smash else FX.Spark.FLAME,game.table.pos(q)+Vector3.UP*(.18+age*.05),.8 if smash else 1.45,.62*(1.-age/7.))

func _prepare_panel() -> void:
	wash(Rect2(1226,74,374,826),Color("#202849"),DEEP)
	rect(1226,74,1,826,GILT)
	var spec: Dictionary=journey.find(game.inspect_id)
	var u=game.sim.unit(game.inspect_id)
	var code: String=spec.code if spec else u.code
	var stats: Array=Roster.STATS[code]
	var color:=_team_ink(not spec and u.enemy)
	wash(Rect2(1227,74,373,126),Color(color,.13),Color(color,0),true)
	framed_unit(code,spec.branch if spec else u.branch,Vector2(X+26,120),not spec and u.enemy,code.begins_with("B"))
	tx(DB.title(spec) if spec else u.title,X+66,135,26,PAPER,188,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx(["","一星","二星","三星"][spec.star] if spec else ("精英" if u.elite else "敌军" if u.enemy else "镜像" if u.is_copy else "召唤"),X,134,17,GOLD,W,END)
	var cell: String=Grid.label(u.pos) if u else "待命"
	tx((DB.ROLES[code] if spec else Kit.NAMES[Kit.badge(code)]+" · 敌军" if u.enemy else "双生之镜")+"    /    "+cell,X,176,16,color,207)
	if spec:
		button("bag",X+211,149,108,38,"装备  %d/2"%spec.gear.size(),0,15)
	rule(X,201,W)
	var row: Array=[u.max_hp,u.atk,u.armor,game.sim.grid.radius(u.pos,u.reach)] if u else [stats[1],stats[2],stats[3],stats[5]]
	for i in 4:
		if i>0:rect(X-3+i*81,219,1,43,RULE)
		tx(["生命","攻击","护甲","射程"][i],X+81*i,232,16,DIM,74,MID)
		tx(str(row[i]),X+81*i,262,22,GOLD if i==3 and u and row[i]>u.reach else PAPER,74,MID,1)
	skill_icon(code,spec.branch if spec else u.branch,Vector2(X+18,294),17)
	tx(stats[8],X+45,302,19,Skill.hue(code),113,0,1)
	if spec and code in ["U02","U03","U04","U07","U08","U09","U10"]:
		button("hold",X+164,277,155,35,"蓄势 · 等多目标" if spec.hold else "满蓝施法",1 if spec.hold else 3,15)
	wrap_text(stats[9],X,334,W,16,PAPER,22,2)
	if spec and spec.branch:
		wrap_text(DB.STARS[code] if spec.star==3 else DB.PATHS[code][int(spec.branch=="B")][1],X,384,W,15,TEAL,21,2)
	elif spec:
		tx("同名一星    %d / 3"%journey.copies(code).size(),X,400,16,DIM)
	rule(X,421,W)
	if spec:
		if spec.cell:
			_order_buttons(spec)
		else:
			tx("正在待命",X,468,21,GOLD)
			wrap_text("点上阵自动寻找空位。也可从待命区拖到第 6～8 行，与场上团员交换。",X,509,W,17,DIM,28)
		if not game.official:
			button("bench" if spec.cell else "deploy",X,623,97,42,"待命" if spec.cell else "上阵",0 if spec.cell else 1)
			var can: bool=spec.star<(3 if state.full else 2) and journey.copies(code,spec.star).size()>=3
			button("merge",X+108,623,102,42,"升三星" if spec.star==2 and state.full else "进阶",2 if can else 0,17,can)
			button("sell",X+221,623,97,42,"解约 +%d"%[0,2,6,18][spec.star],3,15,state.army.size()>1)
			var mirror: bool="R02" in state.relics and spec.cell!=""
			button("bounty",X,675,152 if mirror else W,37,"招募悬赏中 · "+DB.name_of(code) if state.bounty==code else "招募悬赏 · "+DB.name_of(code),1 if state.bounty==code else 3,15)
			if mirror:
				button("mirror",X+164,675,154,37,"优先复制",1 if state.mirror==spec.id else 3,15)
	else:
		mark(Mark.BATTLE,Vector2(X+18,456),17)
		tx("战场情报",X+48,465,21,GOLD)
		wrap_text(Voices.fork(state.act,state.node,journey.encounter()[6]),X,509,W,18,PAPER,28,3)
		var focus: int=game.plans.get(u.id,{}).get("focus",0)
		var detail:=Rect2(X,590,W,119)
		chip(detail,Color("#272439"))
		rect(X,595,3,109,color)
		if focus:
			var enemy_target=game.sim.unit(focus)
			faceplate(enemy_target.code+enemy_target.branch if enemy_target.code+enemy_target.branch in Folio.BOOK else enemy_target.code,Vector2(X+35,625),23)
			tx("初动目标    "+enemy_target.title,X+71,633,17,PAPER,W-84)
		else:
			tx("接敌后选择目标",X+18,633,17,PAPER,W-36)
		var timing: Array=game.sim.hazards.ACTIONS.get(u.code,[])
		var leads: Dictionary={"E02":100,"E03":60,"E04":40,"E05":80,"B01":80,"B02":80,"B02E":120,"B03":100}
		var opening: int=timing[0] if timing else leads.get(code,0)
		var cue: String="首招 %.1f 秒"%(opening*.05) if opening else "随接敌行动"
		tx(cue+"   /   "+("首领技能" if code.begins_with("B") else "护卫可断突刺" if code=="E04" else "留意起手"),X+18,685,16,DANGER,W-36)
	_prepare_actions()

func _prepare_actions() -> void:
	rule(X,730,W)
	button("bonds",X,746,151,42,"羁绊  %d"%journey.links().size(),0,17)
	button("preview",X+163,746,155,42,"战术预览",1 if game.preview else 0)
	var notes: Array=[]
	if journey.front().size()<journey.cap():
		notes.append("缺员")
	if state.bag:
		notes.append("闲置装备")
	if state.broken:
		notes.append("指令断开")
	if journey.front().all(func(v):return v.cmd=="C01"):
		notes.append("全员坚守")
	tx(" · ".join(notes) if notes else "准备就绪",X,816,15,GOLD if notes else TEAL,195)
	if not game.official and journey.encounter()[4]:
		tx("预计利息  +%s"%mini(2,floori(state.gold/10.0)),X+196,816,15,DIM,W-196,END)
	button("primary",X,829,W,55,"确认开战  ↵" if game.primary_focused else ("重试本战" if state.attempt else "敲钟开战"),2,22,journey.front().size()>0 and not game.choosing)

func _order_buttons(u: Dictionary) -> void:
	if game.choosing:
		tx("为"+Roster.COMMANDS[game.link_mode]+"选择目标",X,461,19,GOLD)
		var i:=0
		for v in journey.front():
			if v.id==u.id:
				continue
			button("choose:"+str(v.id),X+108*(i%3),469+floori(i/3.0)*35,103,32,DB.title(v)+" "+v.cell,0,13)
			i+=1
		button("close",X,572,W,36,"取消选择",3,16)
		return
	tx("目标离队，请重新下令" if u.id in state.broken else "战术指令",X,455,17,GOLD)
	if u.ward:
		tx(Roster.COMMANDS[u.cmd]+"  "+DB.title(journey.find(u.ward)),X,455,16,TEAL,W,END)
	for i in 7:
		var cmd: String=DB.ORDERS.keys()[i]
		button("cmd:"+cmd,X+i%4*82,470+floori(i/4.0)*46,72,37,Roster.COMMANDS[cmd],1 if u.cmd==cmd else 0,16)
	var hit:=action_at(game.cursor)
	var key: String=hit.split(":")[1] if hit.begins_with("cmd:") else u.cmd
	wrap_text(DB.ORDERS[key],X,585,W,16,DIM,22,2)

# Keep the hover panel and drag source on exactly the same five fixed targets.
func _offer_bounds(slot:int) -> Rect2:
	return Rect2(25+slot*190,727,180,157)

func _hover_offer() -> int:
	if game.official or game.overlay or game.drag_trade or game.drag_id or game.carry_slot>=0 or game.troop_slot:return -1
	for i in state.shop.size():
		if state.shop[i] and _offer_bounds(i).has_point(game.cursor):return i
	return -1

func _reserve(u:Dictionary,x:int) -> void:
	var id:="reserve:"+str(u.id)
	var area:=Rect2(x,653,126,53)
	var hot:=register_hit(id,area)
	var tone:=_team_ink(false) if u.id==game.inspect_id else PAPER if hot else EDGE
	chip(area,tone)
	chip(area.grow(-2),Color("#1c4350") if u.id==game.inspect_id else STORM)
	faceplate(u.code+u.branch,Vector2(x+26,680),21)
	tx(DB.name_of(u.code) if u.star==1 else DB.PATHS[u.code][int(u.branch=="B")][0],x+51,680,16,PAPER,68,MID,1)
	for j in u.star:diamond(x+85+(j-(u.star-1)*.5)*15,695,5,GOLD)

func _offer_card(slot:int) -> void:
	var area:=_offer_bounds(slot)
	var x:=area.position.x
	var id:String=state.shop[slot]
	if not id:
		chip(area,Color("#2d3450"))
		chip(area.grow(-2),Color("#141a31"))
		mark(Mark.LETTER,Vector2(x+90,788),22,Color("#8b89a6"))
		tx("已招募",x,846,16,DULL,180,MID)
		return
	var action:="buy:"+str(slot)
	var hot:=register_hit(action,area)
	var glow:=focus(action)
	var count:int=journey.copies(id).size()
	var affordable:bool=state.gold>=3
	var tone:=_team_ink(false) if count>=2 else GOLD if count else Color("#8fadd4")
	var base:=Color("#1c494f") if count>=2 else Color("#4e3842") if count else Color("#27365b")
	chip(area,PAPER if hot else tone if count else EDGE,6)
	chip(area.grow(-2),NIGHT)
	wash(Rect2(x+3,730,174,112),base.lightened(.12*glow),NIGHT)
	rect(x+7,727,166,3,tone)
	miniature(id,Vector2(x+48,775),39+2*glow,tone,false)
	tx(DB.name_of(id),x+93,768,19,PAPER,79,0,1)
	coin(Vector2(x+104,794),10)
	tx("3 金",x+120,800,17,GOLD if affordable else DANGER,54,0,1)
	role_icon(id,Vector2(x+24,829),10,tone)
	tx(DB.ROLES[id],x+41,836,16,PAPER,128,MID)
	rect(x+3,848,174,32,Color("#10162b"))
	rule(x+8,847,164,Color(tone,.45))
	if not affordable:
		tx("还差 %d 金"%(3-state.gold),x+9,871,16,DANGER,162,MID,1)
	elif count:
		var detail:="已集齐" if count>=3 else "购入可进阶" if count==2 else "已有 1 份"
		tx(detail,x+10,871,15,tone,98,MID,1)
		for j in 3:
			var cx:=x+121+j*19
			diamond(cx,864,6,tone if count>j else DULL)
			if count<=j:diamond(cx,864,3,NIGHT)
	else:
		skill_icon(id,"",Vector2(x+26,863),14,false)
		tx(Roster.STATS[id][8],x+45,870,16,Skill.hue(id),120,MID)
	if hot:rect(x+7,881,166,3,GOLD)

func _market() -> void:
	rect(0,641,1226,259,Color("#10132afc"))
	rule(0,641,1226,GILT)
	var bench:Array=journey.bench()
	tx("待命",20,674,16,DIM,90,MID)
	tx("%s / 8"%bench.size(),20,698,16,TEAL if bench else DULL,90,MID,1)
	for i in 8:
		var x:=126+i*135
		if i<bench.size():
			_reserve(bench[i],x)
		else:
			var target:=Rect2(x,653,126,53)
			chip(target,_team_ink(false) if game.drag_id else RULE)
			chip(target.grow(-1),Color("#1a3341") if game.drag_id else Color("#181e37"))
			if game.drag_id:tx("下阵",x,686,16,TEAL,126,MID)
			else:diamond(x+63,680,4,RULE)
	rule(27,716,1170)
	for i in 5:_offer_card(i)
	button("roll",977,729,220,48,"免费刷新" if state.free else "刷新    2 金",0,18,true,Mark.ROLL)
	button("lock",977,790,220,46,"已锁店   ·   解锁" if state.locked else "锁店至下一战",1 if state.locked else 0,17,true,Mark.LOCK if state.locked else Mark.UNLOCK)
	tx("招募悬赏   "+(DB.name_of(state.bounty) if state.bounty else "无"),977,872,16,GOLD,220,MID)

func _offer_detail(slot:int) -> void:
	var code:String=state.shop[slot]
	var stats:Array=Roster.STATS[code]
	var copies:int=journey.copies(code).size()
	var hue:=_team_ink(false)
	wash(Rect2(1226,74,374,826),Color("#233759"),DEEP)
	rect(1226,74,1,826,GILT)
	mark(Mark.LETTER,Vector2(X+18,114),16)
	tx("招募预览",X+47,121,19,GOLD,155,0,1)
	coin(Vector2(X+241,114),12)
	tx("3 金",X+264,121,18,GOLD,54,0,1)
	rule(X,145,W)
	miniature(code,Vector2(X+68,228),63,hue,false)
	tx(DB.name_of(code),X+155,215,26,PAPER,W-159,0,1)
	tx(DB.ROLES[code],X+155,259,18,hue,W-159)
	tx(Voices.line(code),X,322,16,DIM,W,MID)
	rule(X,343,W)
	skill_icon(code,"",Vector2(X+20,380),18)
	tx(stats[8],X+54,388,19,Skill.hue(code),153,0,1)
	tx("射程 %d"%stats[5],X+211,387,16,DIM,W-211,END)
	wrap_text(stats[9],X,427,W,16,PAPER,24,3)
	var lines:=Advice.shop(journey,slot)
	chip(Rect2(X,517,W,192),Color("#161d35"))
	rect(X+5,517,W-10,2,GILT)
	var label:="已集齐三份" if copies>=3 else "购入可进阶" if copies==2 else "同名一星  %d / 3"%copies
	tx(label,X+15,555,17,hue,W-30,0,1)
	tx(Advice.cost(journey,3),X+15,597,17,GOLD if state.gold>=3 else DANGER,W-30,0,1)
	wrap_text(lines[1],X+15,648,W-30,16,PAPER,24,3)

func _shop_forecast() -> void:
	var hit:=action_at(game.cursor)
	var lines:Array=[]
	var cell:String=Grid.label(game.hover_cell) if game.hover_cell!=Grid.NONE else ""
	if game.drag_trade and game.market_slot>=0:
		lines=Advice.shop(journey,game.market_slot,cell)
	elif game.drag_trade and game.troop_slot and cell:
		var u:Dictionary=journey.find(game.troop_slot)
		lines=[DB.title(u)+"   →   "+cell,Advice.placement(journey,u.code,cell,u.id) if journey.legal_cell(cell) else "只能布阵在第 6～8 行"]
	elif hit=="roll":
		lines=[("免费刷新" if state.free else "刷新 2 金")+"   /   "+Advice.cost(journey,0 if state.free else 2),"重抽整排，会取消锁定。招募悬赏只在免费新店保底。"]
	elif hit=="lock":
		lines=["锁店不花金币，空位也会保留。","锁定后，招募悬赏将顺延到下次免费新店。"]
	elif hit=="bounty":
		lines=["招募悬赏免费指定，下一间免费新店首格保底。","付费刷新不会触发保底。锁店时顺延。"]
	if not lines:return
	if game.drag_trade:
		# Keep both the destination and its neighbours visible during the drop.
		chip(Rect2(23,650,1178,59),Color("#1b2d44"))
		tx(lines[0],43,687,17,GOLD,592,0,1)
		rect(651,663,1,32,EDGE)
		tx(lines[1],674,687,17,PAPER,506)
	else:
		panel_box(321,542,658,86)
		tx(lines[0],343,576,17,GOLD,615)
		tx(lines[1],343,607,16,PAPER,615)

func _guide(compact: bool) -> void:
	if compact and game.drawer!="hint":
		var short: String=Advice.tutorial(journey,game.guide_step)[0] if _is_tutorial() else "战场提示"
		button("drawer:hint",24,98,207,44,short+"  ＋",1,15)
	else:
		_hint(compact)
	if compact and game.drawer!="hint":
		panel_box(24,386,218,82,Color("#101529e5"))
		_legend(59,409)
		tx("金点表示星级",39,454,15,GOLD,188,MID)
	_inventory()

func _is_tutorial() -> bool:
	return state.node=="N1" and state.act==1 and not game.official and not game.skip_tips

func _hint(compact: bool) -> void:
	var info: Array=journey.encounter()
	panel_box(24,99,219,207,Color("#191c34ec"))
	tx(info[0],43,138,23,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rule(43,156,177)
	var hint: String=Voices.fork(state.act,state.node,info[6])
	if _is_tutorial():
		hint=Advice.tutorial(journey,game.guide_step)[1]
	elif state.act==1 and not game.skip_tips and state.node=="N2B":
		hint="火祭覆盖九格。把远程分放两翼，避免多人一起被烧。"
	elif state.act==1 and not game.skip_tips and state.node in ["N2A","N3"]:
		hint="看刃鸦落点。给前排下达护卫指令，再指定要保护的后排。"
	wrap_text(hint,43,181,182,15,DIM,22)
	if state.node=="N1" and state.act==1 and not game.official:
		button("intro_tip",43,260,176,32,"查看引导" if game.skip_tips else "跳过引导",3,15)
	elif state.node=="B":
		tx(["正面 10   /   侧面 100","复苏 35 → 35 → 15%" if game.sim.hazards.declining else "复苏 35% · 5 秒","龙息   /   半血锁两行"][state.act-1],43,282,16,GOLD)
	elif game.config.has("tuning"):
		var scale: Array=game.Journey.Balance.ENEMIES[state.act-1][state.node]
		tx("生命 %d%% · 攻击 %d%%"%scale,43,282,15,GOLD,181)
	else:
		tx("普通敌军  %d%%"%info[2],43,282,16,GOLD)
	if compact:
		button("drawer:hint",25,316,193,40,"收起提示",3)
		return
	var y:=381 if state.node=="B" else 338
	for id in journey.links():
		rect(24,y-24,135,34,Color("#191d37de"))
		diamond(42,y-7,5,TEAL)
		var codes: Array=[]
		for u in journey.front():
			if u.code in DB.LINKS[id][1] and u.code not in codes:
				codes.append(u.code)
		tx(DB.LINKS[id][0]+"   "+str(codes.size()),59,y,16,TEAL)
		y+=clampi(155/maxi(1,journey.links().size()),16,36)

func _inventory() -> void:
	for i in mini(9,state.bag.size()):
		button("carry:"+str(i),1032,105+51*i,168,41,DB.name_of(state.bag[i]),1 if i==game.gear_idx else 0,16)
		insignia(state.bag[i],Vector2(1051,125+51*i),15,TEAL)
	if game.gear_idx>=0 and not game.overlay:
		stroked("点选穿戴者",Vector2(1113,137+51*state.bag.size()),17,GOLD)
	var hit:=action_at(game.cursor)
	if game.drag_trade:
		var text: String
		if game.carry_slot>=0:
			text=DB.name_of(state.bag[game.carry_slot])
		elif game.market_slot>=0:
			text=DB.name_of(state.shop[game.market_slot])
		else:
			text=DB.title(journey.find(game.troop_slot))
		stroked(text,game.cursor+Vector2(0,-23),20,GOLD)
	elif hit.begins_with("carry:"):
		var item: Array=DB.ITEMS[state.bag[int(hit.split(":")[1])]]
		panel_box(762,324,437,108)
		tx("拖动装备至团员，或点装备再点人",783,362,17,GOLD)
		tx(item[1],783,403,16,PAPER,394)
	elif game.hover_cell!=Grid.NONE:
		var p: Vector2i=game.hover_cell
		var ground: String=game.sim.grid.at(p)
		var tip: String={"hill":"远程射程 +1","river":"步行时间加倍","meadow":"开场隐蔽","wall":"阻挡射线","barrel":"遇火连爆","rune":"每秒 +4 法力"}.get(ground,"")
		rect(19,586,242,40,Color("#12162bee"))
		tx(Grid.label(p)+"   "+Grid.NAMES[ground]+"  "+tip,33,612,16,PAPER,220)

func _battle_badge(u,p: Vector2,_c: Color) -> void:
	framed_unit(u.code,u.branch,p,u.enemy,u.code.begins_with("B") or u.elite)
	if not u.enemy and not u.derived:
		for j in u.star:
			var left:float=p.x+12*(j-.5*(u.star-1))
			diamond(left,p.y+31,7,DEEP)
			diamond(left,p.y+31,5,GOLD)

func _legend(x: int,y: int) -> void:
	draw_circle(Vector2(x,y),9,_team_ink(false),false,3.,true)
	tx("我方",x+18,y+7,16,PAPER,52)
	diamond(x+85,y,11,_team_ink(true))
	diamond(x+85,y,6,DEEP)
	tx("敌军",x+105,y+7,16,PAPER,52)

func _in_battle() -> void:
	_side()
	var done: bool=game.phase=="done"
	if game.replay_only:
		_boss_status()
		_review_bar()
		return
	var allies:=0
	var foes:=0
	for unit in game.sim.units:
		if unit.hp>0 and not unit.derived:
			if unit.enemy:
				foes+=1
			else:
				allies+=1
	tx("存活 %s 对 %s"%[allies,foes],598,44,15,DIM,106,MID)
	if not done:
		if not game.warning_active:_prompts()
		_boss_status()
		if game.sim.boss_id:
			var b=game.sim
			var boss=b.unit(b.boss_id)
			panel_box(25,99,321,115)
			tx("关税石像",44,132,19,GOLD)
			tx("%d / %d"%[boss.hp,boss.max_hp],162,132,16,PAPER,163,END)
			meter(44,148,281,8,boss.hp/float(boss.max_hp),DANGER)
			tx("甲板已碎    正面 65   侧面 100" if b.fractured else "重甲    正面 10   侧面 100",44,190,17,PAPER)
	elif game.official:
		_compare()
	else:
		_summary()
	rect(0,814,1600,86,DEEP)
	rule(0,814,1600,GILT)
	button("log",25,834,142,46,"战斗记录",0)
	button("preview",180,834,112,46,"目标",1 if game.preview else 3)
	button("camera",304,834,112,46,"复位",3)
	if done:
		if not game.official:
			_battle_strip()
			if state.node=="B":button("notes",30,483,412,51,"首领复盘   ›",1,18)
			button("trial",466,834,174,46,"试摆 · 不扣火",1,16)
			button("stats",833,834,107,46,"数据",0)
			button("records",656,834,166,46,"全部战斗",0)
			button("review",952,834,232,46,"回看全场" if state.last.win else ("回看首次减员" if game.evidence().lost>=0 else "回看最后五秒"),1 if state.last.win else 2)
	else:
		_legend(846,857)
		for i in 4:
			button("speed:"+str(i),466+i*90,834,79,46,["0.5×","1×","2×","4×"][i],1 if game.clock.speed==game.SPEEDS[i] else 0,17)
		if not game.official:
			button("quit_battle",1028,834,154,46,"认输",3)
	var label: String="继续战斗" if game.clock.paused else "暂停战斗"
	if game.phase=="intro":
		label="跳过出征"
	elif done:
		label="再次试摆" if game.official else "点燃烽火" if state.last.win and state.act==3 and state.node=="B" else "选择战利品" if state.last.win else "重新布阵" if state.fire else "查看结局"
	button("primary",1229,827,342,60,label,1 if done and not game.official and not state.last.win else 2,21)

func _tactic_panel() -> void:
	var first: bool=game.tactic_view==0
	var index: int=state.act-1
	var options: Array=[["两岸侧射","桥头坚守"],["长射程坚守","两翼斩首"],["错行留空","前排接战"]][index]
	var text: Array=[
		["近战自主牵制，远程突袭至侧射位，避免对正面甲板浪费火力。","近战坚守初始位置附近，给突袭射手留出河岸通路。若无法接敌，试着前移。"],
		[Formation.note(journey.front()),"全员斩首靠近各自的钟。先查看哪侧先停钟，再把一名输出移到较慢的一翼。"],
		["分散到三行，保留退路。选中主力打开战术预览，检查争用同一空格的队友。","近战自主承接随从，远程斩首。高魔抗和护盾能减轻来不及撤离时的损失。"]
	][index]
	_window("布阵参考    /    "+journey.encounter()[0],"东西钟共用次数。五秒内双停获胜，第三次起复苏只回 15%。" if index==1 and game.sim.hazards.declining else "按当前上阵顺序给出两套思路。位置和指令由你调整，不会自动改阵。")
	for col in 2:
		button("tactics:"+str(col),285+col*521,258,510,53,options[col],1 if col==game.tactic_view else 0,20)
	wrap_text(text[game.tactic_view],291,353,1007,18,PAPER,28)
	var rows: Array=journey.front()
	var plan:=Formation.layout(rows,not first) if index==1 else []
	for i in rows.size():
		var u: Dictionary=rows[i]
		var x:=285+521*(i%2)
		var y:=410+78*floori(i/2.0)
		var reach: int=Roster.STATS[u.code][5]
		var cell: String=u.cell
		var order:="C02"
		if index==0:order="C04" if reach>1 else ("C00" if first else "C01")
		elif index==1:
			cell=plan[i][0]
			order=plan[i][1]
		else:
			cell=char(66+i)+str(6+i%3) if first else ["E6","F6","B7","I7","C8","H8","D6","G6"][i]
			if not first and reach<3:order="C00"
		panel_box(x,y,510,68,STORM)
		tx(DB.title(u),x+18,y+43,18,GOLD,192)
		tx(u.cell+"  →  "+cell,x+220,y+43,18,PAPER,121)
		tx(Roster.COMMANDS[order],x+362,y+43,17,TEAL,130,END)
	tx("换位会交换两个格子的成员。战后试摆可比较这次调整的效果。",290,768,16,DIM,994)

func _notes() -> void:
	var trial: bool=game.notes==game.changes and not game.notes.is_empty()
	var tip: String="未改动正式阵容，可在备战时照此调整。" if trial else "东西按伤害来源格划分，移动时间按正式团员累加。点时间查看现场。"
	_window("试摆调整" if trial else "首领复盘",tip)
	if not game.notes:tx("战斗结束时尚无可回看的首领动作。",290,330,22,PAPER)
	var base: int=game.note_page*5
	for n in mini(5,game.notes.size()-base):
		var line: Array=game.notes[base+n]
		var y:=264+n*91
		panel_box(284,y,1031,82,STORM)
		var x:=310
		if line[0]>=0:
			button("revisit:"+str(line[0]),301,y+15,135,52,"%.2f 秒  ›"%(line[0]*.05),1)
			x=458
		tx(line[1],x,y+33,18,GOLD,1288-x)
		tx(line[2],x,y+64,16,PAPER,1288-x)
	if not trial and state.node=="B":button("tactics:0",658,735,272,46,"查看两种布阵",1)
	if base>0:button("note_page:"+str(game.note_page-1),285,735,191,46,"上一页")
	if game.notes.size()>base+5:button("note_page:"+str(game.note_page+1),1120,735,191,46,"下一页")

func _battle_strip() -> void:
	var b=game.sim
	panel_box(255,736,948,68,Color("#10142af5"))
	tx("战斗时间轴",276,766,16,GOLD)
	tx("秒",370,790,14,DIM)
	var seen_loss:=false
	var points: Array=[]
	for e in b.events:
		if e.key=="death" and not seen_loss:
			var unit=b.unit(e.dst)
			if not unit.enemy and not unit.derived:
				seen_loss=true
				points.append([maxi(0,e.tick-60),"减员前",DANGER])
		if e.key=="warning" and points.size()<2:
			points.append([e.tick,"预警",GOLD])
	if points.is_empty():points.append([0,"开场",TEAL])
	points.append([maxi(0,b.tick-100),"末段",SKY])
	meter(409,755,765,7,1,TEAL)
	for i in points.size():
		var d: Array=points[i]
		diamond(409+765.0*d[0]/maxi(1,b.tick),760,7,d[2])
		button("cue:"+str(d[0])+"-"+str(i),409+190*i,768,176,30,"%s   %.2f"%[d[1],d[0]*.05],3,15)
		rect(410+190*i,769,3,28,d[2])
	if points.size()<=3:tx("%.2f"%(b.tick*.05),1067,791,15,DIM,108,END)

func _review_bar() -> void:
	var b=game.sim
	wash(Rect2(0,776,1600,124),Color("#292f50"),DEEP)
	rule(0,776,1600,GILT)
	var entry: Dictionary=game.review_entry
	var attempt: int=entry.get("opening",{}).get("attempt",0)
	var duration: int=maxi(1,entry.tick)
	var at: int=game.tape.cursor if game.dragging_time or game.tape.working else b.tick
	tx("回看"+("  ·  第 %d 次"%attempt if attempt else ""),27,813,18,GOLD,185)
	tx("%.2f / %.2f 秒"%[at/20.0,entry.tick/20.0],27,847,18,PAPER,185)
	if game.tape.working:tx("定位中   %d%%"%mini(99,100*game.tape.progress()/maxi(1,at)),27,877,15,GOLD,185)
	elif game.clock.paused:tx("第 %d 步"%at,27,877,15,TEAL,185)
	for split in [220,943,1244]:rect(split,796,1,83,RULE)
	# Same 640-unit scrubber as Expedition, with landmarks from the recorded run.
	buttons.timeline=Rect2(236,786,640,40)
	var track:=buttons.timeline as Rect2
	var ratio:=at/float(duration)
	var fill_x:=track.position.x+track.size.x*ratio
	rect(236,802,640,9,Color("#485277"))
	rect(236,802,640*ratio,9,TEAL if not accessible else SKY)
	for time in range(100,duration,100):
		rect(236+640.*time/duration,798,1,17,Color(PAPER,.39))
	for time in entry.get("alerts",[]):
		var x: float=236+640.*time/duration
		diamond(x,806,7,DEEP)
		diamond(x,806,5,GOLD)
	if game.review_loss>=0:
		var x: float=236+640.*game.review_loss/duration
		rect(x-2,792,4,27,DANGER)
		diamond(x,792,6,DANGER)
	draw_circle(Vector2(fill_x,806),9,DEEP,true,-1,true)
	draw_circle(Vector2(fill_x,806),6,PAPER,true,-1,true)
	if track.has_point(game.cursor):
		var at_cursor: int=roundi((game.cursor.x-236)*duration/640.)
		var x: float=clampf(game.cursor.x,311,818)
		var caption:="%.2f 秒"%(at_cursor/20.)
		for time in entry.get("alerts",[]):
			if absf(time-at_cursor)<duration*.014:caption="预警  %.2f 秒"%(time*.05)
		if game.review_loss>=0 and absf(game.review_loss-at_cursor)<duration*.014:
			caption="减员  %.2f 秒"%(game.review_loss*.05)
		rect(x-78,739,156,35,DEEP)
		tx(caption,x-76,763,16,GOLD,152,MID,1)
		rect(game.cursor.x,791,2,30,GOLD)
	button("seek:0",236,832,100,43,"开场",0,16)
	button("jump_loss",344,832,161,43,"减员前 3 秒",0,16,game.review_loss>=0)
	button("boss_jump",512,832,146,43,"首领预警",0,16,game.review_entry.node=="B" and game.review_entry.tick>=80)
	button("jump_end",666,832,121,43,"末 5 秒",0,16)
	button("log",804,832,119,43,"记录",3)
	for i in 4:
		button("speed:"+str(i),963+i*68,788,62,41,["0.5×","1×","2×","4×"][i],1 if game.clock.speed==game.SPEEDS[i] else 0,16)
	var play_label: String="重新播放" if b.tick>=game.review_entry.tick else "继续" if game.clock.paused else "暂停"
	if game.tape.working:play_label="定位后播放" if game.clock.paused else "定位后暂停"
	button("primary",963,837,266,39,play_label)
	button("review_back",1266,801,299,66,"返回战报",2,20)

func _summary() -> void:
	var b=game.sim
	var won: bool=state.last.win
	var stats: Dictionary={}
	var first:=""
	var fatal: Dictionary={}
	for e in b.events:
		if e.key=="death" and not first and not b.unit(e.dst).enemy and not b.unit(e.dst).derived:
			if e.get("parent",0)>0:fatal=b.events[e.parent-1]
			first="%.2f 秒   "%(e.tick/20.0)+e.msg
		if e.key=="hit" and not b.unit(e.dst).enemy and not b.unit(e.dst).derived:
			stats[e.dst]=stats.get(e.dst,0)+e.lost
	var most: int=stats.values().max() if stats else 0
	panel_box(30,106,412,365,Color("#1b203bf7"))
	var hue:=GOLD if won else DANGER
	var banner:=Rect2(31,107,410,123)
	landscape(journey.encounter()[1],banner)
	wash(banner,Color(DEEP,.65),Color(NIGHT,.96))
	rect(30,106,5,124,hue)
	tx("战斗胜利" if won else "撤退" if state.last.yielded else "战斗失利",55,162,34,hue,222,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("%.2f 秒"%(b.tick/20.0),281,160,18,PAPER,134,END)
	tx("烽火台就在眼前" if won and state.act==3 and state.node=="B" else "获得 %d 金    含利息 %d 金"%[state.last.coins,state.income] if won else "失去 1 火种    剩余 %d 颗"%state.fire,56,206,19,TEAL if won else DANGER,356)
	rule(55,231,360)
	var facts: Dictionary=game.evidence()
	var lesson: bool=won and state.node=="N1" and state.act==1
	if not won and facts.lost>=0:first=facts.cause
	if lesson:first=facts.kill if facts.kill else "本场没有敌方正式单位阵亡"
	diamond(60,255,5,DANGER if first and not lesson else TEAL)
	tx(first if first else "我方团员全员生还",78,262,17,PAPER,338)
	if most:
		var tank=b.unit(stats.find_key(most))
		insignia(tank.code+tank.branch,Vector2(69,296),19,TEAL)
		tx("承伤最多    "+tank.title,100,303,17,DIM,219)
		tx(str(most),317,303,19,PAPER,97,END,1)
	rule(54,324,362)
	var impact: String=journey.encounter()[6]
	if b.boss_id:
		impact="石像正面甲板共抵消 %d 点伤害。突袭可绕到侧后方。"%b.front_loss
		if b.front_loss*2>b.boss_total:
			var origin: Vector2i=b.front_cells.find_key(b.front_cells.values().max())
			var target: String="D3" if origin.x<=4 else "G3"
			impact="%s 被减免最多。给输出手下达突袭，试着从 %s 一侧进攻。"%[Grid.label(origin),target]
	elif b.hazards.bells:
		impact="停钟 %d 次，复苏 %d 次。"%[b.hazards.stops,b.hazards.revivals]
		if b.hazards.closest_miss>=0:
			impact+="最接近的一次晚了 %.2f 秒。"%(b.hazards.closest_miss/20.0)
		impact+=("试摆中查看「长射程坚守」，将长射程团员分至两翼坚守。" if b.tick>1300 or not won else "停钟后 5 秒内击倒另一人。")
	elif b.hazards.dragon:
		for e in b.events:
			if e.key=="alert" and e.skill=="breath" and not b.unit(e.dst).derived:
				impact="%.2f 秒    "%(e.tick/20.0)+e.msg+"。尝试分散站位，预留空格。"
				break
	elif state.node=="N1" and state.act==1:
		var count: int=journey.front().filter(func(u):return u.cell in ["B7","I7"] and Roster.STATS[u.code][5]>1).size()
		impact="%d 名远程团员从高地出发，站在高地上时普攻射程增加 1 格。"%count
	var intercept: Dictionary={}
	for e in b.events:
		if e.key=="guard":intercept=e
		elif e.key=="cancel" and e.skill=="stab" and intercept and e.src==intercept.dst:
			impact="%.2f 秒 %s拦下刃鸦，%.2f 秒突刺取消。"%[intercept.tick*.05,b.unit(intercept.src).title,e.tick*.05]
			break
	if not won and state.node!="B" and not state.last.yielded:
		var gaps: int=journey.cap()-journey.front().size()
		if gaps>0:
			impact="还有 %d 个空位。可将待命团员拖上棋盘，或从商店直接招募上阵。"%gaps
		elif fatal and fatal.key=="hit":
			var counter: String={
				"pool":"把后排分到两翼，避开重叠火池。",
				"burn":"把后排分到两翼，减少同时被点燃的人数。",
				"barrel":"远离油桶，等敌军先进入爆炸范围。",
				"stab":"让护卫站在后排身旁，拦截刃鸦。",
				"ember":"战斗拖入残火。换上输出手，优先处理治疗者。"
			}.get(fatal.skill,journey.encounter()[6])
			impact="致命一击    "+fatal.msg+"。"+counter
	if lesson and facts.position:impact=facts.position
	if not won and not state.last.yielded and facts.lost<0:impact="到时仍有敌人存活。回看最后五秒，检查集火目标。"
	var retry: bool=not won and state.fire>0
	tx("战术观察" if not retry else "改阵建议   ·   保留商店和队伍，免费改阵",55,353,16,GOLD,360)
	wrap_text(impact,55,384,360,17,PAPER,24,4)
	if state.node!="B":
		var focus_tick: int=facts.lost if not won else (facts.at if lesson else -1)
		var action_name: String="回看这次出手" if won else "追查首次减员"
		if won and not lesson and facts.facts:
			focus_tick=facts.facts[0][0]
			action_name=facts.facts[0][1]
		if focus_tick>=0:
			button("cue:%d-fact"%maxi(0,focus_tick-60),30,481,412,48,action_name+"   ›",1,16)

func _modal() -> void:
	match game.overlay:
		"scout":_scout()
		"notes":_notes()
		"tactics":_tactic_panel()
		"settings":_settings()
		"atlas":_atlas()
		"stats":_statistics()
		"prize_info":_prize_info()
		"log":_log()
		"help":_manual()
		"ask":
			panel_box(441,288,718,322)
			tx(game.pending.title,491,361,29,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
			wrap_text(game.pending.message,491,419,618,19,PAPER,30)
			button("close",491,511,211,54,"取消")
			button("yes",880,511,232,54,"确认",2,19)
		"pause":
			panel_box(515,172,570,556)
			tx("远征暂停",515,259,35,GOLD,570,MID,2)
			tx("演练只在本次运行保留，关闭游戏后清除" if game.archive==game.practice else "返回标题或退出时保留进度",515,304,18,DIM,570,MID)
			button("close",586,362,428,61,"继续",2,21)
			button("settings",586,438,208,54,"游戏设置",1)
			button("atlas",806,438,208,54,"远征图鉴")
			button("home",586,506,428,58,"保存并返回标题")
			button("quit",586,578,428,58,"退出并结束演练" if game.archive==game.practice else "保存并退出游戏")
			var number: int=state.get("history",[]).find(game.review_entry)+1 if game.replay_only else state.get("history",[]).size()+int(state.get("phase") in ["prep","combat"])
			tx("种子   %s    /    第 %d 战"%[state.get("seed",game.seed_text),number],515,671,17,DIM,570,MID)
		"map":
			_route(state.stage)
			_encounter(state.node,537,199,906,false)
			button("party",844,672,283,57,"查看队伍")
			button("close",1148,672,293,57,"回到战场",2,20)
		"party":_party()
		"book":_book()
		"merge":_paths()
		"bag":_equipment()
		"records":_records()
		"forge_list","trade_list","beacon_list","exchange_list":_list_gear()
		"replacement":
			_window("换回新装备","交出"+DB.name_of(journey.equipment()[game.pending.index].item)+"，新装备放入行囊。")
			for i in 3:
				var id: String=["I04","I15","I19"][i]
				button("exchange:"+id,289,296+134*i,237,61,DB.name_of(id),1,20)
				tx(DB.ITEMS[id][1],567,334+134*i,18,PAPER)
		"event":_event_card()
		"bonds":
			_window("羁绊","上阵两名不同的对应团员即可激活。同名团员和召唤物不重复计数。")
			for i in DB.LINKS.size():
				var id: String=DB.LINKS.keys()[i]
				var line: Array=DB.LINKS[id]
				var active: bool=id in journey.links()
				var y:=272+47*i
				tx(line[0],288,y,21,TEAL if active else PAPER)
				tx("已激活" if active else "未激活",380,y,16,TEAL if active else DULL)
				tx("   ".join(line[1].map(func(code):return DB.name_of(code))),503,y,17,DIM)
				tx(line[2],801,y,15,PAPER)
				rule(286,y+15,1028)

func _manual() -> void:
	var k: Array=game.profile.keys.map(func(code):return OS.get_keycode_string(code))
	_window("远征手册","前哨 → 岔路 → 事件或工坊 → 腹地 → 可选悬赏 → 营地 → 首领 → 下一幕")
	var lines: Array=[
		["胜负","75 秒内歼敌，首领战击倒首领即可，双钟须在 5 秒内同时停摆。失利扣一颗火种，火尽则远征结束。"],
		["招募","单击契约入待命，拖到空格直接上阵。招募悬赏保底下一间免费新店首格，锁店会顺延。"],
		["进阶","同职业三人合一。二星选分支，三星继承主体分支。素材的装备自动入库。"],
		["布阵","第 6～8 行为我方。可对调位置或拖到待命区。站上高地远程射程 +1，水中移动慢。"],
		["指令","点己方角色下令。护卫或集火要再选一人。战后可免费试摆，比较不同战术。"],
		["装备","选中团员，点装备穿戴或卸下。每人最多两件，遗物全队生效。"],
		["经济","开战时每持有 10 金获 1 金利息，最多 2 金，仅胜利发放。重试保留原店。"],
		["操作","%s 开战，%s 预览或暂停，按住 %s 看目标，%s 调速，%s 查记录。"%[k[1],k[0],k[5],"/".join(k.slice(9)),k[6]]],
		["镜头","滚轮缩放，中键平移，%s / %s 转向，%s 复位。%s 全屏。Esc 关闭窗口或打开菜单。"%[k[2],k[3],k[4],k[8]]]]
	for i in lines.size():
		var y:=286+58*i
		tx(lines[i][0],287,y,18,TEAL)
		tx(lines[i][1],399,y,17,PAPER,913)

func _party() -> void:
	_window("旅团名册","路线和领奖时点击名字可换装。    行囊    "+"   /   ".join(state.bag.map(func(id):return DB.name_of(id))))
	for i in state.army.size():
		var u: Dictionary=state.army[i]
		var y: int=268+i*32
		insignia(u.code+u.branch,Vector2(342,y-6),13,GOLD if u.branch else TEAL)
		if state.phase in ["map","reward"]:
			button("outfit:"+str(u.id),354,y-21,151,29,DB.title(u)+"  +",3,16)
		else:
			tx(DB.title(u),365,y,18,GOLD if u.branch else PAPER)
		tx(u.cell if u.cell else "待命",288,y,16,TEAL if u.cell else DULL)
		tx(Roster.COMMANDS[u.cmd] if u.cell else "—",538,y,16,DIM)
		tx("  /  ".join(u.gear.map(func(id):return DB.name_of(id))),622,y,16,DIM)
	rect(859,264,1,484,RULE)
	tx("全队遗物    %s"%state.relics.size(),894,278,20,GOLD)
	for i in state.relics.size():
		button("relic:"+str(i),894+211*(i%2),301+floori(i/2.0)*57,201,47,DB.name_of(state.relics[i]),1 if i==game.relic_index else 0,17)
		insignia(state.relics[i],Vector2(916+211*(i%2),324+floori(i/2.)*57),16,GOLD)
	if state.relics:
		var details: Array=DB.RELICS[state.relics[game.relic_index]]
		tx(details[0]+"   /   "+details[2],894,571,19,TEAL)
		wrap_text(details[1],894,609,413,17,PAPER,25)
	button("bonds",1053,721,253,48,"查看羁绊")

func _equipment() -> void:
	var u: Dictionary=journey.find(game.inspect_id)
	_window("整备 · "+DB.title(u),"点已装备物品卸下。槽位已满时，先选择行囊物品，再点要替换的装备。")
	for i in 2:
		var x:=289+517*i
		if u.gear.size()<=i:
			var box:=Rect2(x,266,502,139)
			wash(box,Color("#222b4a"),DEEP)
			rim(box,RULE)
			var p:=Vector2(x+72,335)
			cartouche(p,35,DULL)
			draw_line(p+Vector2(0,-12),p+Vector2(0,12),DULL,3)
			draw_line(p+Vector2(-12,0),p+Vector2(12,0),DULL,3)
			tx("装备槽 0%d"%(i+1),x+134,326,22,PAPER,330,HORIZONTAL_ALIGNMENT_LEFT,1)
			tx("从下方行囊选择装备" if state.bag else "尚无可穿戴的装备",x+134,363,17,DIM,339)
			continue
		panel_box(x,266,502,139,STORM)
		rect(x,266,4,139,TEAL)
		var info: Array=DB.ITEMS[u.gear[i]]
		insignia(u.gear[i],Vector2(x+47,310),22,TEAL)
		tx(info[0],x+86,318,23,GOLD,243)
		wrap_text(info[1],x+22,357,457,16,PAPER,22,2)
		button("gear:"+str(i),x+344,284,136,45,"卸下" if game.gear_idx<0 else "替换",0 if game.gear_idx<0 else 1)
	tx("行囊   ·   "+str(state.bag.size()),289,455,19,TEAL)
	_arrows(state.bag.size(),5,424)
	for i in range(game.page_offset*5,mini(state.bag.size(),game.page_offset*5+5)):
		var id: String=state.bag[i]
		var y: int=510+(i%5)*63
		var selected: bool=game.gear_idx==i
		var equipped: bool=id in u.gear
		var active: bool=selected or focus("wear:"+str(i))>0
		wash(Rect2(287,y-36,1026,57),Color("#1e4c56") if active else Color("#2a3655"),Color("#131a2f"),true)
		if selected:rect(287,y-36,4,57,TEAL)
		insignia(id,Vector2(321,y-7),24,GOLD)
		tx(DB.name_of(id),360,y,19,PAPER,158)
		wrap_text(DB.ITEMS[id][1],528,y-6,562,16,DIM,22,2)
		button("wear:"+str(i),1114,y-30,195,44,"已穿戴" if equipped else ("选择替换槽" if selected else "替换装备") if u.gear.size()>=2 else "穿戴",1 if selected or u.gear.size()<2 else 0,17,not equipped)

func _paths() -> void:
	var u: Dictionary=journey.find(game.pending.id)
	var pending: Dictionary=game.pending
	var ingredients: Array=journey.materials(u.id,0 if pending.gift and state.event=="V04" else 1 if pending.slot>=0 or pending.gift else 2)
	var loss: int=ingredients.filter(func(part):return part.cell!="").size()
	var links:=PackedStringArray()
	var new_links: Array=DB.links(state.army.filter(func(part):return part not in ingredients))
	for id in journey.links():
		if id not in new_links:
			links.append(DB.LINKS[id][0])
	_window("进阶 · "+DB.name_of(u.code),"保留主体站位、装备与有效指令。材料装备返还行囊。三星继承主体分支。")
	var returned: Array[String]=[]
	for part in ingredients:
		for item in part.gear:returned.append(DB.name_of(item))
	if returned:tx("返还行囊   "+"、".join(returned),289,732,16,TEAL,1012)
	var summary: String="上阵人数  %d → %d    /    "%[journey.front().size(),journey.front().size()-loss]
	summary+=("失去  "+"、".join(links)) if links else "羁绊不变"
	summary+="    /    "+Advice.cost(journey,3) if pending.slot>=0 else "    /    获得契约并合成" if pending.gift else ""
	tx(summary,289,762,18,DANGER if links else TEAL)
	if u.star==2:
		panel_box(287,282,1024,421,STORM)
		framed_unit(u.code,u.branch,Vector2(369,365),false,false)
		tx("三星   /   "+DB.title(u),427,375,30,GOLD)
		wrap_text(DB.STARS[u.code],337,457,903,22,PAPER,31)
		button("branch:"+u.branch,337,599,923,62,"合成三星   ·   保留当前分支",2,20)
		return
	for i in 2:
		var path: Array=DB.PATHS[u.code][i]
		var x:=287+i*525
		panel_box(x,282,499,421,STORM)
		portrait_or_icon(i,u.code+("A" if i==0 else "B"),Vector2(x+86,363),66,TEAL if i==0 else GOLD)
		tx(path[0],x+181,375,30,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
		skill_icon(u.code,"A" if i==0 else "B",Vector2(x+53,447),19)
		tx(Advice.ROLES[u.code][i]+"   /   "+Roster.STATS[u.code][8],x+86,453,19,GOLD,371)
		wrap_text(path[1],x+37,497,419,19,PAPER,28,2)
		tx(Voices.line(u.code,"A" if i==0 else "B"),x+36,570,16,TEAL,427)
		button("branch:"+("A" if i==0 else "B"),x+37,599,425,62,"进阶为"+path[0],1,20)

func _event_card() -> void:
	if state.event=="V01":
		_window("渡口遗箱","火种 %d / 3    ·    现有 %d 金    ·    "%[state.fire,state.gold]+("买下后剩 %d 金"%(state.gold-3) if state.gold>=3 else "还差 %d 金"%(3-state.gold)))
		for i in 3:
			var info: Array=DB.ITEMS[state.candidates.event[i]]
			var y:=318+i*104
			tx(info[0],288,y,22,GOLD)
			wrap_text(info[1],497,y,577,17,PAPER,23)
			button("crate:"+str(i),1097,y-35,209,53,"购买    3 金",1,18,state.gold>=3)
		button("visit:boat",290,647,1016,60,"交给船夫    +4 金    /    共 %d 金"%(state.gold+4),0,19)
	elif state.event!="V02":
		_later_event()
	else:
		_window("桥头老兵","火种 %d / 3    ·    现有 %d 金    ·    选择一位老兵入队，或用装备换回火种。"%[state.fire,state.gold])
		for i in 2:
			var code: String=["U01","U02"][i]
			var free: bool=journey.bench().size()<8 or journey.copies(code).size()>=2
			button("visit:"+code,290+i*519,321,497,126,("招募 "+DB.name_of(code)) if free else "待命区已满",1,21,free)
		button("trade_list",290,538,1016,65,"火种已满" if state.fire>=3 else ("交出装备    ·    火种恢复至 %d 颗"%(state.fire+1) if journey.equipment() else "没有可交出的装备"),0,19,state.fire<3 and journey.equipment().size()>0)
	button("visit:pass",562,732,476,48,"继续赶路",3,17)
func _boss_status() -> void:
	var b=game.sim
	var h=b.hazards
	if h.bells:
		panel_box(25,97,340,144)
		for i in h.bells.size():
			var bell=h.bells[i]
			var x: int=43+i*161
			tx(bell.title,x,131,18,GOLD)
			tx("停钟 %.2f 秒"%((bell.stopped-b.tick)/20.0) if bell.stopped else "%d / %d"%[bell.hp,bell.max_hp],x,158,16,TEAL if bell.stopped else PAPER,146)
			meter(x,170,142,6,float(bell.hp)/bell.max_hp,DANGER)
		var gap: int=absi(h.bells[0].hp-h.bells[1].hp)
		var active: bool=h.bells[0].stopped or h.bells[1].stopped
		var target=h.bells[0] if h.bells[0].hp>h.bells[1].hp else h.bells[1]
		if active:
			tx("追击%s   ·   超时复苏 %d 生命"%[target.title,h.recovery(target)],43,213,16,GOLD,307)
		else:
			tx("差 %d  ·  限时 5 秒  ·  复苏 %d%%"%[gap,h.next_percent()],43,213,16,GOLD if h.next_percent()==15 else DIM,307)
	elif h.dragon:
		panel_box(25,97,313,118)
		tx("深渊巨龙",43,130,19,GOLD)
		tx("%d / %d"%[h.dragon.hp,h.dragon.max_hp],141,130,16,PAPER,178,END)
		meter(43,144,276,7,float(h.dragon.hp)/h.dragon.max_hp,DANGER)
		var next: int=posmod(100-b.tick,180)
		tx("撤离第 "+"、".join(h.breath_rows.map(func(y):return str(y+1)))+" 行" if h.breath_due else ("狂怒 · 双行" if h.furious else "龙息")+"   %.1f 秒后锁行"%(next/20.0),43,189,16,GOLD if h.breath_due else DIM)

func _trial_deck() -> void:
	rect(0,641,1226,259,DEEP)
	rule(0,641,1226,GOLD)
	tx("战后试摆",45,713,26,GOLD)
	tx("仅调整原阵站位、指令与随身装备。反复试摆不会改变战果、火种和金币。",45,759,19,PAPER)
	tx("原战报    "+("胜利" if game.trial_base.win else "失利")+"    /    %.2f 秒    /    %d 人生还"%[game.trial_base.tick/20.0,game.trial_base.alive],45,835,18,TEAL)

func _compare() -> void:
	panel_box(27,102,440,310)
	tx("战局对比",51,154,26,GOLD)
	for i in 4:
		tx(["胜负","耗时","首次减员","存活人数"][i],52,244+i*42,17,DIM)
	for i in 2:
		var result: Dictionary=[game.trial_base,game.trial_outcome][i]
		var x:=161+i*135
		tx(["原战报","试摆"][i],x,198,19,TEAL,134,MID)
		var rows:=["胜利" if result.win else "失利","%.2f 秒"%(result.tick/20.0),"%.2f 秒"%(result.first/20.0) if result.first>=0 else "无","%d 人"%result.alive]
		for j in 4:
			tx(rows[j],x,244+j*42,18,PAPER,134,MID)
func _records() -> void:
	_window("远征战报","选择战斗回看。拖动时间轴可跳到任意时刻，回看不消耗火种。")
	for i in state.history.size():
		var e: Dictionary=state.history[i]
		var title: String=["一","二","三"][e.act-1]+" · "+DB.encounter(e.act,e.node)[0]
		button("playback:"+str(i),288+345*floori(i/8.0),260+i%8*62,329,53,"%02d   %s   %s   %.1f 秒"%[i+1,title,"胜" if e.win else "败",e.tick/20.0],1 if e.win else 0,16,e.has("input"))

func _list_gear() -> void:
	var mode: String=game.overlay
	var labels: Array={
		"forge_list":["路边工坊","选择一件装备重铸，之后可从三个候选中选一或保留原件。","forge:","重铸"],
		"trade_list":["交给老兵","交出后恢复一颗火种，无法取回。","trade:","交出"],
		"beacon_list":["山脊信标","重铸随身装备，另得 2 金。行囊中的物品须先穿戴。","beacon:","重铸"],
		"exchange_list":["熔炉弃件","选择要交出的装备，再挑选一件替换品。","choose_item:","选择"]
	}[mode]
	_window(labels[0],labels[1])
	var all: Array=journey.equipment()
	_arrows(all.size(),5,186)
	for i in range(game.page_offset*5,mini(all.size(),game.page_offset*5+5)):
		var item: Dictionary=all[i]
		var y:=292+98*(i%5)
		var row: Array=DB.ITEMS[item.item]
		tx(row[0],289,y,23,PAPER)
		tx(DB.title(journey.find(item.id)) if item.id else "行囊",290,y+31,16,TEAL)
		wrap_text(row[1],493,y+4,595,17,DIM,24)
		button(labels[2]+str(i),1120,y-27,187,56,labels[3],1,17,mode!="beacon_list" or item.id!=0)

func _later_event() -> void:
	var info: Array=DB.EVENTS[state.event]
	_window(info[0].split("　")[0],"火种 %d / 3    ·    现有 %d 金    ·    选择后离开此处"%[state.fire,state.gold])
	wrap_text(info[1],290,296,995,20,PAPER,29)
	tx(info[2],290,566,20,PAPER)
	match state.event:
		"V03":
			button("visit:cure",290,364,1016,70,"恢复火种    −6 金" if state.fire<3 else "火种已满",1,20,state.fire<3 and state.gold>=6)
			button("visit:kit",290,604,1016,65,"买下"+DB.name_of("I11")+"    −3 金",0,19,state.gold>=3)
		"V04":
			var key: String=state.bounty
			button("commission:"+key,290,364,1016,70,"招募两名"+DB.name_of(key)+"    −5 金" if key else "尚未指定悬赏",1,20,state.gold>=5 and journey.offer(key,2))
			button("visit:sacrifice",290,604,1016,65,"支付一颗火种    +12 金" if state.fire>1 else "须保留最后一颗火种",0,19,state.fire>1)
		"V05":
			button("exchange_list",290,364,1016,70,"挑选旧装备",1,20,journey.equipment().size()>0)
			button("visit:scrap",290,604,1016,65,"出售    +5 金",0,19)
		"V06":
			var owned: Array=[]
			for u in state.army:
				if u.code not in owned:
					owned.append(u.code)
			for i in owned.size():
				button("commission:"+owned[i],290+257*(i%4),328+floori(i/4.0)*63,242,53,DB.name_of(owned[i]),1,18,state.gold>=8 and journey.offer(owned[i],1))
			button("beacon_list",290,604,1016,65,"挑选随身装备",0,19,journey.equipment().any(func(e):return e.id!=0))
func _book() -> void:
	_window("远征纪要","保留最近 20 局简表。最近完成的一局可查看战报及逐战回放。")
	var index: int=game.book_index
	var sheet: int=floori(index/8.0)
	for i in range(8*sheet,mini(game.book.rows.size(),8*sheet+8)):
		var entry: Dictionary=game.book.rows[i]
		button("past:"+str(i),288,262+54*(i%8),355,46,entry.title,1 if index==i else 0,17)
	button("past:"+str(8*sheet-1),288,720,167,46,"上一页",3,16,sheet>0)
	button("past:"+str(8*sheet+8),476,720,167,46,"下一页",3,16,8*sheet+8<game.book.rows.size())
	var row: Dictionary=game.book.rows[index]
	tx("战斗总时长    %.2f 秒"%(row.time/20.0),694,293,22,GOLD)
	tx("路线    ·    × 表示失利",694,342,16,TEAL)
	wrap_text(row.route,694,376,603,16,PAPER,23)
	tx("最后阵型",694,454,16,TEAL)
	wrap_text(row.party,694,486,603,16,PAPER,23)
	tx("伤害贡献",694,561,16,TEAL)
	wrap_text(row.damage if row.damage else "暂无记录",694,593,605,16,PAPER,23)
	if row.has("summary"):
		tx(row.summary,694,688,16,GOLD,604)
	if index==0:
		var compatible: bool=game.archive.valid(game.book.latest)
		button("latest",696,708,602,58,"回看这次远征" if compatible else "规则版本不兼容，保留简报",2,18,compatible)

func _camera_pad() -> void:
	var y:=479 if game.phase=="ready" else 667
	panel_box(24,y,218,99,Color("#171f39ec"))
	var dirs:=["北 ↑","北 →","北 ↓","北 ←"]
	button("turn:-1",32,y+8,47,38,"↶",0,22)
	button("camera",85,y+8,96,38,dirs[game.table.rotation_index],3,16)
	button("turn:1",187,y+8,47,38,"↷",0,22)
	button("zoom:-0.08",32,y+53,47,38,"−",0,21)
	button("all",85,y+53,96,38,"全场",1 if game.show_all else 3,16)
	button("zoom:0.08",187,y+53,47,38,"＋",0,19)
	if game.warning_active and game.phase=="battle":
		var alarms:=field_alarms
		var mark: String=alarms[0][2] if alarms else "砸地" if game.sim.smash_due else "突袭 / 范围攻击"
		var due: int=alarms[0][1] if alarms else game.sim.smash_due
		if not due:
			for u in game.sim.units:
				if u.hp>0 and u.act in ["leap","E05"]:
					mark="火祭" if u.act=="E05" else "刃鸦落地"
					due=u.due
					break
		if mark=="龙息":
			var rows:=PackedStringArray()
			for row in game.sim.hazards.breath_rows:rows.append(str(row+1))
			mark+="  第"+"、".join(rows)+"行"
		elif mark in ["西钟","拨钟"]:mark+="  "+char(65+alarms[0][3].x)+"列"
		elif mark=="砸地":mark+="  E4–F6"
		elif alarms and alarms[0].size()>3:
			mark+="  "+Grid.label(alarms[0][3])
		var interval: String="   %.2f 秒"%((due-game.sim.tick)*.05) if due else ""
		var signal_color:=Color("#ffb548") if accessible else Color("#ff905d")
		var strip:=Rect2(389,84,450,41)
		wash(strip,Color("#7f271b"),Color("#341b1de8"),true)
		rim(strip,signal_color)
		diamond(416,104,14,signal_color)
		tx("!",405,112,18,DEEP,22,MID,1)
		tx(mark+interval+("    ·    暂停" if game.clock.paused else "    ·    降至 1×" if game.slow_active else ""),440,111,18,PAPER,383,MID,1)

func _boss_impacts(b) -> void:
	var h=b.hazards
	var time: float=game.sim_time
	var fx: FX=game.table.signals
	var strike: float=time-h.toll_tick
	if strike>=0 and strike<12 and h.west_col>=0:
		var strength: float=1.-strike/12.
		for y in 8:
			fx.cell(Vector2i(h.west_col,y),FX.Ground.RIPPLE,SKY,strength,strength)
	var age: float=time-h.scorch_tick
	if not h.dragon or age<0 or age>=16:return
	var fade:=1.-age/16.
	for row in h.scorch_rows:
		# One continuous front along the row the dragon actually scorched.
		# The existing warning and collision timing stay on the grid.
		if age<Skill.BUSY:
			var t:=age/Skill.BUSY
			var start:Vector3=game.table.pos(Vector2i(0,row))
			var finish:Vector3=game.table.pos(Vector2i(9,row))
			var at:=start.lerp(finish,.16+.68*smoothstep(.0,.94,t))
			var axis:=fx.camera_basis
			var roll:=Cast.axis(fx,finish-start).angle()
			var shape:=axis*Basis(Vector3.BACK,roll)*Basis.from_scale(Vector3(5.8,1.86,1.))
			fx.place(Skill.BASE+Skill.Art.BREATH,at+axis.y*.24+axis.z*.37,shape,.88*fade,t,true)
		for x in 10:
			var q:=Vector2i(x,row)
			fx.cell(q,FX.Ground.SCORCH,Color("#ff5524"),fade,fade)
			if low_flash or age>=11:continue
			var size: float=(.76+.18*sin(x*34.+row*8.))*(1.-age/17.)
			var origin: Vector3=game.table.pos(q)+Vector3.UP*(size*.34+age*.014)
			fx.burst(FX.Spark.FLAME,origin,size,.66*fade,.15*sin(x*3.+age*.2),age/11.,true)
