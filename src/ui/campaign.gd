extends "res://src/ui/campaign_pages.gd"

func _draw() -> void:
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
		"reward","forge":choices_page()
		"lost","won":final_page()
		"field":
			draw_field()
			var data: Array=DB.FIGHTS[state.node]
			_banner("渡灰河    /    "+data[0]+"   ·   "+DB.MAPS[data[1]],true)
			if game.phase=="ready":
				_prepare_panel()
				_market()
				_guide()
			else:
				_in_battle()
	if game.overlay:
		buttons.clear()
		_shade()
		_modal()
	if game.last_error:
		rect(451,8,684,44,NIGHT)
		tx(game.last_error,451,37,18,DANGER,684,MID)
	if game.notice_sec>0 and (game.phase=="ready" or game.overlay):
		rect(319,537,577,46,DEEP)
		tx(game.notice,319,567,18,GOLD,577,MID)
	var hit:=action_at(game.cursor)
	if hit!=hovered:
		hovered=hit
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)

func _alarms() -> void:
	super._alarms()
	if game.page!="field":
		return
	var b=game.sim
	if b.boss_id and b.alive(b.boss_id) and (game.selected==b.boss_id or game.preview):
		for y in 3:
			for x in 10:
				tile(Vector2i(x,y),Color("#21d6c32a"),Color("#73e2d0bb"),1)
	if b.boss_id and b.alive(b.boss_id) and (b.smash_due or game.phase=="ready"):
		var impact: bool=b.smash_due>0
		for y in range(3,6):
			for x in [4,5]:
				tile(Vector2i(x,y),Color("#ea3a0ca1" if impact else "#e5391022"),DANGER,2.0)
		if impact:
			stroked("砸地   %.1f 秒"%((b.smash_due-b.tick)/20.0),game.table.screen(Grid.cell("E5"))+Vector2(40,-20),21,PAPER)
	for u in b.units:
		if u.hp>0 and u.code=="E05" and (u.act=="E05" or game.phase=="ready"):
			var mark: Vector2i=u.mark if u.act=="E05" else b._dense(u,20)
			if mark==Grid.NONE:
				continue
			for y in range(maxi(0,mark.y-1),mini(8,mark.y+2)):
				for x in range(maxi(0,mark.x-1),mini(10,mark.x+2)):
					tile(Vector2i(x,y),Color("#ff92442a" if game.phase=="ready" else "#fb52117a"),Color("#ffa047"),2)
			stroked("火祭",game.table.screen(mark)+Vector2(0,25),16,GOLD)
		if u.id==game.selected and game.phase=="ready" and u.enemy and not game.preview:
			var focus: int=game.plans[u.id].get("focus",0)
			if focus and u.code not in ["E04","E05"]:
				arrow(foot(u.id),foot(focus),DANGER,true)
		if u.cmd=="C06" and b.alive(u.ward) and (game.phase=="ready" or game.show_all):
			arrow(foot(u.id),foot(u.ward),SKY,true)
	for i in range(b.events.size()-1,-1,-1):
		var e: Dictionary=b.events[i]
		var age: int=b.tick-e.tick
		if age>12:
			break
		if e.key=="blast":
			ring(game.table.screen(e.cell),20+age*8.0,Color(GOLD,1-age/13.0),6)

func _prepare_panel() -> void:
	rect(1226,74,374,826,Color("#0e1d23fc"))
	rect(1226,74,1,826,GILT)
	var spec: Dictionary=journey.find(game.inspect_id)
	var u=game.sim.unit(game.inspect_id)
	var code: String=spec.code if spec else u.code
	var stats: Array=Roster.STATS[code]
	var color:=TEAL if spec else DANGER
	insignia(code,Vector2(X+24,127),26,color)
	tx(DB.title(spec) if spec else u.title,X+63,135,26,PAPER,-1,MID,1)
	tx(("二星" if spec.branch else "一星") if spec else ("精英" if u.elite else "敌军" if u.enemy else "镜像" if u.is_copy else "召唤"),X,134,17,GOLD,W,END)
	var cell: String=Grid.label(u.pos) if u else "待命"
	tx((DB.ROLES[code] if spec else "敌军情报" if u.enemy else "双生之镜")+"    /    "+cell,X,176,16,color)
	if spec:
		button("bag",X+211,149,108,38,"装备  %d/2"%spec.gear.size(),0,15)
	rule(X,201,W)
	var row: Array=[u.max_hp,u.atk,u.armor,game.sim.grid.radius(u.pos,u.reach)] if u else [stats[1],stats[2],stats[3],stats[5]]
	for i in 4:
		tx(["生命","攻击","护甲","射程"][i],X+81*i,232,15,DIM,74,MID)
		tx(str(row[i]),X+81*i,262,22,GOLD if i==3 and u and row[i]>u.reach else PAPER,74,MID,1)
	tx(stats[8],X,303,20,GOLD,-1,MID,1)
	if spec and code in ["U02","U03","U04","U07","U08","U10"]:
		button("hold",X+164,277,155,35,"蓄势 · 等多目标" if spec.hold else "满蓝施法",1 if spec.hold else 3,15)
	wrap_text(stats[9].replace("，嘲讽","，\n嘲讽"),X,337,W,16,PAPER,23)
	if spec and spec.branch:
		wrap_text(DB.PATHS[code][int(spec.branch=="B")][1],X,386,W,15,TEAL,21)
	elif spec:
		tx("同名一星    %d / 3"%journey.copies(code).size(),X,400,16,DIM)
	rule(X,421,W)
	if spec:
		if spec.cell:
			_order_buttons(spec)
		else:
			tx("正在待命",X,468,21,GOLD)
			wrap_text("点上阵自动寻找空位。也可从待命区拖到第 6～8 行，与场上团员交换。",X,509,W,17,DIM,28)
		button("bench" if spec.cell else "deploy",X,623,97,42,"待命" if spec.cell else "上阵",0 if spec.cell else 1)
		button("merge",X+108,623,102,42,"进阶",2 if not spec.branch and journey.copies(code).size()>=3 else 0,17,not spec.branch and journey.copies(code).size()>=3)
		button("sell",X+221,623,97,42,"解约 +%d"%(6 if spec.branch else 2),3,15,state.army.size()>1)
		var mirror: bool="R02" in state.relics and spec.cell!=""
		button("bounty",X,675,152 if mirror else W,37,"悬赏中 · "+DB.name_of(code) if state.bounty==code else "悬赏 · "+DB.name_of(code),1 if state.bounty==code else 3,15)
		if mirror:
			button("mirror",X+164,675,154,37,"优先复制",1 if state.mirror==spec.id else 3,15)
	else:
		tx("战场情报",X,465,21,GOLD)
		wrap_text(DB.FIGHTS[state.node][6],X,507,W,18,PAPER,30)
		var focus: int=game.plans.get(u.id,{}).get("focus",0)
		if focus:
			tx("初动目标    "+game.sim.unit(focus).title,X,630,17,DANGER)
		tx("选择己方团员可下达指令",X,690,16,DIM)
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
	tx("  ·  ".join(notes) if notes else "准备就绪",X,816,15,GOLD if notes else TEAL)
	tx("预计利息  +%s"%mini(2,floori(state.gold/10.0)),X,816,15,DIM,W,END)
	button("primary",X,829,W,55,"敲钟开战",2,22,journey.front().size()>0 and not game.choosing)

func _order_buttons(u: Dictionary) -> void:
	if game.choosing:
		tx("为"+Roster.COMMANDS[game.link_mode]+"选择目标",X,461,19,GOLD)
		var i:=0
		for v in journey.front():
			if v.id==u.id:
				continue
			button("choose:"+str(v.id),X+163*(i%2),478+floori(i/2.0)*45,155,37,DB.title(v)+"  "+v.cell,0,16)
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
	wrap_text(DB.ORDERS[key],X,587,W,16,DIM,22)

func _market() -> void:
	rect(0,641,1226,259,Color("#0c1a20fc"))
	rule(0,641,1226,GILT)
	var bench: Array=journey.bench()
	tx("待命  %s/8"%bench.size(),28,687,17,DIM)
	for i in 8:
		var x:=126+i*135
		if i<bench.size():
			var u: Dictionary=bench[i]
			button("reserve:"+str(u.id),x,657,126,46,DB.title(u)+(" ★" if u.branch else ""),1 if u.id==game.inspect_id else 0,16)
		else:
			rect(x,657,126,46,Color("#12242b"))
			rim(Rect2(x,657,126,46),RULE)
			diamond(x+63,680,4,RULE)
	rule(27,717,1170)
	for i in 5:
		var x:=27+i*189
		var r:=Rect2(x,731,178,144)
		var id: String=state.shop[i]
		if not id:
			draw_rect(r,Color("#11232a"))
			rim(r,RULE)
			tx("已招募",x,810,16,DULL,178,MID)
			continue
		var count: int=journey.copies(id).size()
		var hot:=r.has_point(game.cursor)
		buttons["buy:"+str(i)]=r
		draw_rect(r,Color("#2e453f") if hot else Color("#1a3037"))
		rim(r,PAPER if hot else GILT if count else RULE)
		rect(x,731,178,3,GOLD if count else DULL)
		insignia(id,Vector2(x+25,766),18,TEAL if not count else GOLD)
		tx(DB.name_of(id),x+50,774,20,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
		tx("3 金",x+105,774,17,GOLD if state.gold>=3 else DANGER,58,END)
		tx(DB.ROLES[id],x+16,807,16,DIM)
		rule(x+17,825,144)
		if count:
			tx("可进阶" if count>=2 else "已持有",x+16,857,15,TEAL if count>=2 else GOLD)
			for j in 3:
				diamond(x+120+j*18,851,5,GOLD if count>j else DULL)
		else:
			tx(Roster.STATS[id][8],x+16,857,15,TEAL)
	button("roll",976,731,220,48,"免费刷新" if state.free else "刷新    2 金",0,18)
	button("lock",976,789,220,46,"已锁店   ·   解锁" if state.locked else "锁店至下一战",1 if state.locked else 0)
	tx("悬赏   "+(DB.name_of(state.bounty) if state.bounty else "无"),976,864,16,GOLD,220,MID)

func _guide() -> void:
	var info: Array=DB.FIGHTS[state.node]
	panel_box(24,99,219,207,Color("#101f26ec"))
	tx(info[0],43,138,23,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rule(43,156,177)
	var hint: String=info[6]
	if state.node=="N1" and not game.skip_tips and state.roll==0:
		if journey.copies("U01").size()>=3:
			hint="选中盾卫，点右侧进阶。保留主人的位置和装备。"
		elif not state.shop[0] and not state.shop[1]:
			hint="将林哨拖到右翼 I7 高地，激活射手羁绊。也可点开战。"
		else:
			hint="招募下方两位盾卫，合成二星。可先点敌方哨弩查看威胁。"
	wrap_text(hint,43,185,180,16,DIM,23)
	if state.node=="N1":
		button("intro_tip",43,260,176,32,"查看引导" if game.skip_tips else "跳过引导",3,15)
	elif state.node=="B":
		tx("正面 10   /   侧面 100",43,282,16,GOLD)
	else:
		tx("普通敌军  %d%%"%info[2],43,282,16,GOLD)
	var y:=338
	for id in journey.links():
		rect(24,y-24,135,34,Color("#0d2629de"))
		diamond(42,y-7,5,TEAL)
		var codes: Array=[]
		for u in journey.front():
			if u.code in DB.LINKS[id][1] and u.code not in codes:
				codes.append(u.code)
		tx(DB.LINKS[id][0]+"   "+str(codes.size()),59,y,16,TEAL)
		y+=40
	for i in state.bag.size():
		button("carry:"+str(i),1032,105+51*i,168,41,DB.name_of(state.bag[i]),1 if i==game.gear_idx else 0,16)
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
		tx(item[1],783,403,16,PAPER)
	elif hit.begins_with("buy:"):
		var code: String=state.shop[int(hit.split(":")[1])]
		var info_row: Array=Roster.STATS[code]
		var x:=clampf(game.cursor.x-165,27,855)
		panel_box(x,493,340,150)
		tx(info_row[0]+"   ·   "+info_row[8],x+18,527,19,GOLD)
		wrap_text(info_row[9],x+18,557,303,16,PAPER,23)
		tx("点选招募   /   拖至场上直接部署",x+18,619,15,TEAL)
	elif game.hover_cell!=Grid.NONE:
		var p: Vector2i=game.hover_cell
		var ground: String=game.sim.grid.at(p)
		var tip: String={"hill":"远程射程 +1","river":"步行时间加倍","meadow":"开场隐蔽","wall":"阻挡射线","barrel":"遇火连爆"}.get(ground,"")
		rect(19,586,242,40,Color("#08181eee"))
		tx(Grid.label(p)+"   "+Grid.NAMES[ground]+"  "+tip,33,612,16,PAPER)

func _in_battle() -> void:
	_side()
	var done: bool=game.phase=="done"
	if game.replay_only:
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
	tx("存活   %s 对 %s"%[allies,foes],606,44,16,DIM)
	if not done:
		_prompts()
		if game.sim.boss_id:
			var b=game.sim
			var boss=b.unit(b.boss_id)
			panel_box(25,99,321,115)
			tx("关税石像",44,132,19,GOLD)
			tx("%d / %d"%[boss.hp,boss.max_hp],162,132,16,PAPER,163,END)
			meter(44,148,281,8,boss.hp/float(boss.max_hp),DANGER)
			tx("甲板已碎    正面 65   侧面 100" if b.fractured else "重甲    正面 10   侧面 100",44,190,17,PAPER)
	else:
		_summary()
	rect(0,814,1600,86,DEEP)
	rule(0,814,1600,GILT)
	button("log",25,834,142,46,"战斗记录",0)
	button("preview",180,834,112,46,"目标",1 if game.preview else 3)
	button("camera",304,834,112,46,"复位",3)
	for i in 4:
		button("speed:"+str(i),466+i*90,834,79,46,["0.5×","1×","2×","4×"][i],1 if game.clock.speed==game.SPEEDS[i] else 0,17,not done)
	if done:
		button("review",952,834,232,46,"回看全场" if state.last.win else "回看首次减员",1)
	else:
		button("quit_battle",1028,834,154,46,"认输",3)
	var label: String="继续战斗" if game.clock.paused else "暂停战斗"
	if game.phase=="intro":
		label="跳过出征"
	elif done:
		label="选择战利品" if state.last.win else "重新布阵" if state.fire else "查看结局"
	button("primary",1229,827,342,60,label,2,21)

func _review_bar() -> void:
	var b=game.sim
	rect(0,776,1600,124,DEEP)
	rule(0,776,1600,GOLD)
	tx("战斗回看",27,822,21,GOLD)
	tx("%.2f / %.2f 秒"%[b.tick/20.0,state.tick/20.0],27,862,17,DIM)
	buttons.timeline=Rect2(236,786,640,40)
	meter(236,803,640,9,b.tick/float(maxi(1,state.tick)),TEAL)
	diamond(236+640*b.tick/float(maxi(1,state.tick)),807,7,GOLD)
	button("seek:0",236,832,100,43,"开场",0,16)
	button("jump_loss",344,832,161,43,"减员前 3 秒",0,16,game.review_loss>=0)
	button("seek:80",512,832,146,43,"石像砸地",0,16,state.node=="B" and state.tick>=80)
	button("jump_end",666,832,121,43,"末 5 秒",0,16)
	button("log",804,832,119,43,"记录",3)
	for i in 4:
		button("speed:"+str(i),963+i*68,788,62,41,["0.5×","1×","2×","4×"][i],1 if game.clock.speed==game.SPEEDS[i] else 0,16)
	button("primary",963,837,266,39,"重新播放" if b.tick>=state.tick else "继续" if game.clock.paused else "暂停")
	button("review_back",1266,801,299,66,"返回战报",2,20)

func _summary() -> void:
	var b=game.sim
	var won: bool=state.last.win
	var stats: Dictionary={}
	var first:=""
	for e in b.events:
		if e.key=="death" and not first:
			first="%.2f 秒   "%(e.tick/20.0)+e.msg
		if e.key=="hit" and not b.unit(e.dst).enemy:
			stats[e.dst]=stats.get(e.dst,0)+e.amount
	var most: int=stats.values().max() if stats else 0
	panel_box(30,106,412,365)
	tx("战斗胜利" if won else "撤退" if state.last.yielded else "战斗失利",55,162,34,GOLD if won else DANGER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("%.2f 秒"%(b.tick/20.0),290,160,18,DIM,122,END)
	tx("获得 %d 金    含利息 %d 金"%[state.last.coins,state.income] if won else "失去 1 火种    剩余 %d 颗"%state.fire,56,206,19,TEAL if won else DANGER)
	rule(55,231,360)
	tx(first if first else "未发生减员",55,270,17,PAPER)
	if most:
		tx("承伤最多    "+b.unit(stats.find_key(most)).title+"   %s"%most,55,311,17,PAPER)
	var impact: String=DB.FIGHTS[state.node][6]
	if b.boss_id:
		impact="石像正面甲板共抵消 %d 点伤害。突袭可绕到侧后方。"%b.front_loss
		if b.front_loss*2>b.boss_total:
			var origin: Vector2i=b.front_cells.find_key(b.front_cells.values().max())
			var target: String="D3" if origin.x<=4 else "G3"
			impact="%s 被减免最多。给输出手下达突袭，试着从 %s 一侧进攻。"%[Grid.label(origin),target]
	elif state.node=="N1":
		var count: int=journey.front().filter(func(u):return u.cell in ["B7","I7"] and Roster.STATS[u.code][5]>1).size()
		impact="%d 名远程团员从高地出发，站在高地上时普攻射程增加 1 格。"%count
	wrap_text(impact,55,360,353,17,DIM,26)
	if not won and state.fire>0:
		tx("保留商店和队伍，可免费改阵",55,444,16,GOLD)

func _window(title: String,sub: String="") -> void:
	panel_box(234,94,1132,715,Color("#102229fc"))
	tx(title,286,168,34,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(sub,288,208,17,DIM)
	button("close",1191,131,123,47,"关闭",0)
	rule(286,235,1028)

func _modal() -> void:
	match game.overlay:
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
			tx("返回标题或退出时保留进度",515,304,18,DIM,570,MID)
			button("close",586,362,428,61,"继续",2,21)
			button("home",586,447,428,58,"保存并返回标题")
			button("quit",586,530,428,58,"保存并退出游戏")
			tx("种子   %s    /    第 %d 战"%[state.seed,state.journey.size()],515,671,17,DIM,570,MID)
		"map":
			_route(state.stage)
			_encounter(state.node,537,199,906,false)
			button("party",844,672,283,57,"查看队伍")
			button("close",1148,672,293,57,"回到战场",2,20)
		"party":_party()
		"merge":_paths()
		"bag":_equipment()
		"forge_list","trade_list":
			var forge: bool=game.overlay=="forge_list"
			_window("路边工坊" if forge else "交给老兵","选择一件装备重铸，之后可从三个候选中选一或保留原件。" if forge else "交出后恢复一颗火种，无法取回。")
			var all: Array=journey.equipment()
			for i in all.size():
				var item: Dictionary=all[i]
				var y:=292+98*i
				var row: Array=DB.ITEMS[item.item]
				tx(row[0],289,y,23,PAPER)
				tx(DB.title(journey.find(item.id)) if item.id else "行囊",290,y+31,16,TEAL)
				tx(row[1],493,y+14,17,DIM)
				button(("forge:" if forge else "trade:")+str(i),1120,y-27,187,56,"重铸" if forge else "交出",1)
		"event":_event_card()
		"bonds":
			_window("羁绊","上阵两名不同的对应团员即可激活。同名团员和召唤物不重复计数。")
			for i in DB.LINKS.size():
				var id: String=DB.LINKS.keys()[i]
				var line: Array=DB.LINKS[id]
				var active: bool=id in journey.links()
				var y:=293+82*i
				tx(line[0],288,y,21,TEAL if active else PAPER)
				tx("已激活" if active else "未激活",380,y,16,TEAL if active else DULL)
				tx("   ".join(line[1].map(func(code):return DB.name_of(code))),503,y,17,DIM)
				tx(line[2],819,y,17,PAPER)
				rule(286,y+28,1028)

func _manual() -> void:
	_window("远征手册","前哨 → 岔路 → 事件或工坊 → 腹地 → 可选悬赏 → 营地 → 关税石像")
	var lines: Array=[
		["胜负","75 秒内歼敌，首领战只需击败石像。失利扣一颗火种，火尽则远征结束。"],
		["招募","购买契约进入待命区。直接拖至战场可立即上阵。悬赏让下次新店保底出现指定团员。"],
		["进阶","三名同名一星团员可进阶。先选想保留的团员，再点进阶选择分支。"],
		["布阵","第 6～8 行为我方。可对调位置或拖到待命区。站上高地远程射程 +1，水中移动慢。"],
		["指令","点己方角色下令。护卫或集火要再选一人。首领战用突袭从侧后进攻。"],
		["装备","选中团员，点装备穿戴或卸下。每人最多两件，遗物全队生效。"],
		["经济","开战时每持有 10 金获 1 金利息，最多 2 金，仅胜利发放。重试保留原店。"],
		["操作","回车开战，空格预览或暂停，按住 Tab 看目标，1～4 调速，L 查记录，右键取消。"],
		["镜头","滚轮缩放，中键平移，Q / E 转向，R 复位。F11 全屏。Esc 关闭当前窗口或打开菜单。"]]
	for i in lines.size():
		var y:=286+58*i
		tx(lines[i][0],287,y,18,TEAL)
		tx(lines[i][1],399,y,17,PAPER)

func _party() -> void:
	_window("旅团名册","路线和领奖时点击名字可换装。    行囊    "+"   /   ".join(state.bag.map(func(id):return DB.name_of(id))))
	for i in state.army.size():
		var u: Dictionary=state.army[i]
		var y: int=276+i*39
		if state.phase in ["map","reward"]:
			button("outfit:"+str(u.id),354,y-24,151,35,DB.title(u)+"  +",3,16)
		else:
			tx(DB.title(u),365,y,18,GOLD if u.branch else PAPER)
		tx(u.cell if u.cell else "待命",288,y,16,TEAL if u.cell else DULL)
		tx(Roster.COMMANDS[u.cmd] if u.cell else "—",538,y,16,DIM)
		tx("  /  ".join(u.gear.map(func(id):return DB.name_of(id))),622,y,16,DIM)
	rect(859,264,1,484,RULE)
	tx("全队遗物    %s"%state.relics.size(),894,278,20,GOLD)
	for i in state.relics.size():
		var info: Array=DB.RELICS[state.relics[i]]
		tx(info[0],896,330+109*i,18,TEAL)
		wrap_text(info[1],896,362+109*i,407,16,PAPER)
	button("bonds",1053,721,253,48,"查看羁绊")

func _equipment() -> void:
	var u: Dictionary=journey.find(game.inspect_id)
	_window("整备 · "+DB.title(u),"点已装备物品卸下。槽位已满时，先选择行囊物品，再点要替换的装备。")
	for i in 2:
		var x:=289+517*i
		panel_box(x,266,502,139,STORM)
		if u.gear.size()<=i:
			tx("空槽   "+str(i+1),x,340,19,DIM,502,MID)
			continue
		var info: Array=DB.ITEMS[u.gear[i]]
		tx(info[0],x+22,318,23,GOLD)
		tx(info[1],x+22,367,16,PAPER)
		button("gear:"+str(i),x+344,284,136,45,"卸下" if game.gear_idx<0 else "替换",0 if game.gear_idx<0 else 1)
	tx("行囊   ·   "+str(state.bag.size()),289,455,19,TEAL)
	for i in state.bag.size():
		var id: String=state.bag[i]
		var y: int=510+i*63
		tx(DB.name_of(id),290,y,19,PAPER)
		tx(DB.ITEMS[id][1],528,y,17,DIM)
		button("wear:"+str(i),1114,y-30,195,44,"已穿戴" if id in u.gear else "穿戴",1 if game.gear_idx==i else 0,17,id not in u.gear)

func _paths() -> void:
	var u: Dictionary=journey.find(game.pending.id)
	var pending: Dictionary=game.pending
	var ingredients: Array=journey.materials(u.id,1 if pending.slot>=0 or pending.gift else 2)
	var loss: int=ingredients.filter(func(part):return part.cell!="").size()
	var links:=PackedStringArray()
	var new_links: Array=DB.links(state.army.filter(func(part):return part not in ingredients))
	for id in journey.links():
		if id not in new_links:
			links.append(DB.LINKS[id][0])
	_window("进阶 · "+DB.name_of(u.code),"保留主体站位、装备与有效指令。材料装备返还行囊。基础生命与攻击提升至 165%。")
	var summary: String="上阵人数  %d → %d    /    "%[journey.front().size(),journey.front().size()-loss]
	summary+=("失去  "+"、".join(links)) if links else "羁绊不变"
	summary+="    /    消耗 3 金并合成" if pending.slot>=0 else "    /    招募老兵并合成" if pending.gift else ""
	tx(summary,289,762,18,DANGER if links else TEAL)
	for i in 2:
		var path: Array=DB.PATHS[u.code][i]
		var x:=287+i*525
		panel_box(x,282,499,421,STORM)
		insignia(u.code,Vector2(x+68,364),38,TEAL if i==0 else GOLD)
		tx(path[0],x+128,375,30,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
		tx("二星   /   "+Roster.STATS[u.code][8],x+37,453,19,GOLD)
		wrap_text(path[1],x+37,502,419,20,PAPER,33)
		button("branch:"+("A" if i==0 else "B"),x+37,599,425,62,"进阶为"+path[0],1,20)

func _event_card() -> void:
	if state.event=="V01":
		_window("渡口遗箱","火种 %d / 3    ·    现有 %d 金    ·    "%[state.fire,state.gold]+("买下后剩 %d 金"%(state.gold-3) if state.gold>=3 else "还差 %d 金"%(3-state.gold)))
		for i in 3:
			var info: Array=DB.ITEMS[state.candidates.event[i]]
			var y:=318+i*104
			tx(info[0],288,y,22,GOLD)
			tx(info[1],497,y,18,PAPER)
			button("crate:"+str(i),1097,y-35,209,53,"购买    3 金",1,18,state.gold>=3)
		button("visit:boat",290,647,1016,60,"交给船夫    +4 金    /    共 %d 金"%(state.gold+4),0,19)
	else:
		_window("桥头老兵","火种 %d / 3    ·    现有 %d 金    ·    选择一位老兵入队，或用装备换回火种。"%[state.fire,state.gold])
		for i in 2:
			var code: String=["U01","U02"][i]
			var free: bool=journey.bench().size()<8 or journey.copies(code).size()>=2
			button("visit:"+code,290+i*519,321,497,126,("招募 "+DB.name_of(code)) if free else "待命区已满",1,21,free)
		button("trade_list",290,538,1016,65,"火种已满" if state.fire>=3 else ("交出装备    ·    火种恢复至 %d 颗"%(state.fire+1) if journey.equipment() else "没有可交出的装备"),0,19,state.fire<3 and journey.equipment().size()>0)
	button("visit:pass",562,732,476,48,"继续赶路",3,17)
