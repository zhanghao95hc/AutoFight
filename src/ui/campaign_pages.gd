extends "res://src/ui/interface.gd"

const DB=preload("res://src/core/chapter.gd")
const NODES=["风口驿道","分岔路","路边歇脚","灰栈桥腹地","炼油场悬赏","渡口营地","关税石像"]
const CAPTIONS=["前哨","岔路","事件","腹地","精英","营地","首领"]
const GILT=Color("#c39d5c")
const PANEL=Color("#11242bed")
const EDGE=Color("#58625b")
var state: Dictionary
var journey

func panel_box(x: float,y: float,w: float,h: float,c:=PANEL) -> void:
	rect(x,y,w,h,c)
	rim(Rect2(x,y,w,h),EDGE)
	for edge in [x,x+w-24]:
		for line_y in [y,y+h-1]:
			rect(edge,line_y,24,1,GOLD)

func heading(s: String,x: float,y: float,size:=26) -> void:
	diamond(x+6,y-size*0.36,5,GOLD)
	tx(s,x+24,y,size,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)

func _banner(subtitle: String, in_field:=false) -> void:
	rect(0,0,1600,74,DEEP)
	rule(0,73,1600,GILT)
	flame(43,37)
	tx("余烬远征",78,48,30,PAPER,145,HORIZONTAL_ALIGNMENT_LEFT,2)
	rect(228,20,1,34,RULE)
	tx(subtitle,253,45,21,GOLD,339 if in_field else 456,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("火种",730,45,16,DIM)
	for i in 3:
		diamond(793+25*i,38,9,Color("#ffac58") if state.fire>i else RULE)
		diamond(793+25*i,38,3,PAPER if state.fire>i else NIGHT)
	tx("金币",900,45,16,DIM)
	tx(str(state.gold),953,47,25,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("上阵",1030,45,16,DIM)
	tx("%d / %d"%[journey.front().size(),journey.cap()],1082,46,21,TEAL)
	if game.official:
		button("trial_back",1194,17,114,41,"退出试摆",1)
	elif game.replay_only:
		button("records",1194,17,114,41,"全部战斗",3)
	elif in_field:
		button("map",1194,17,114,41,"路线",3)
	else:
		button("party",1194,17,114,41,"队伍",3)
	button("help",1320,17,110,41,"玩法",3)
	button("pause",1442,17,132,41,"菜单",0)

func _shade(strength:=0.8) -> void:
	rect(0,0,1600,900,Color(DEEP,strength))

func title_page() -> void:
	for i in 160:
		var alpha:=clampf(1.30-i/86.0,0.0,1.0)
		rect(i*10,0,10,900,Color(DEEP,alpha*0.94))
	for i in 36:
		var t: float=game.table.ambient
		var y:=fposmod(i*97.5-t*(12+i%7),830.0)
		var x:=fposmod(i*271.0,1090.0)+452.0+sin(t*0.35+i)*8.0
		diamond(x,y,1.4+i%3,Color(GOLD,0.27+0.16*sin(i+t)))
	flame(125,154)
	tx("渡 灰 河    /    停 钟 夜    /    复 燃",171,162,21,GOLD)
	tx("余烬远征",97,288,101,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rule(104,327,428,GILT)
	diamond(534,327,5,GOLD)
	tx("带着三粒火种，去点亮山顶的烽台。",106,379,23,PAPER)
	var resume: Dictionary=game.resume_data
	var open: bool=resume and resume.phase not in ["won","lost"]
	if open:
		var scene: String=DB.TITLES[resume.act-1]
		button("continue",106,450,406,68,"继续远征    ·    "+scene,2,22)
		var legacy: String="    ·    旧版规则" if resume.rules==game.Journey.LEGACY else ""
		tx("火种 %s    /    %s 金    /    种子 %s%s"%[resume.fire,resume.gold,resume.seed,legacy],108,548,16,DIM)
		button("begin",106,577,195,56,"新远征",0,20)
		button("drill",316,577,196,56,"战术演练",0,20)
	else:
		button("begin",106,456,406,68,"开始远征",2,24)
		button("drill",106,544,195,55,"战术演练",0,19)
		if resume:
			button("continue",317,544,195,55,"上局纪要",0,19)
		else:
			button("help",317,544,195,55,"操作说明",0,19)
	if game.archive.message:
		wrap_text(game.archive.message,108,739,560,16,DANGER)
	button("chapter",106,653,172,45,"第一幕独立演练",3,16)
	button("settings",288,653,107,45,"设置",0,17)
	button("atlas",405,653,107,45,"图鉴",0,17)
	if game.book.rows:
		button("book",346,769,166,44,"远征纪要",0,16)
	if not resume and not game.archive.message:
		button("continue",106,711,406,39,"继续远征  ·  暂无进行中的远征",3,15,false)
	button("quit",106,768,140,45,"退出游戏",3,16)
	tx("0.5.0    /    三幕远征 Demo",106,856,15,DULL)

func contract_page() -> void:
	_shade(0.83)
	panel_box(128,48,1344,804)
	var selected: int=maxi(0,game.company)
	var full: bool=game.company>=0
	tx("三  幕  远  征    /    选择委托" if full else "第一幕独立演练    /    守桥人",181,111,22,GOLD)
	tx("10 金   ·   火种 3 / 3   ·   3 名团员",1000,111,18,PAPER,411,END)
	for i in 3:
		var x:=183+417*i
		if full:
			button("company:"+str(i),x,146,400,62,DB.CONTRACTS[i],1 if i==selected else 0,22)
		else:
			tx(["风口驿道","灰栈桥","关税石像"][i],x,194,25,PAPER)
	tx(["铁誓  ·  剑士守桥，盾卫回身护后。","逐风  ·  让鹿灵牵制敌人，猎刃进后排，林哨占高地。","炉火  ·  用钟盾聚敌，炮击和掷灯引爆油桶。"][selected],184,263,22,PAPER)
	for i in 3:
		var code: String=DB.STARTERS[selected][i]
		var x:=183+i*417
		panel_box(x,305,400,232,STORM)
		insignia(code,Vector2(x+50,364),31,TEAL)
		tx(DB.name_of(code),x+101,373,27,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
		tx(DB.ROLES[code],x+216,372,17,DIM)
		tx(Roster.STATS[code][8],x+28,439,20,GOLD)
		wrap_text(Roster.STATS[code][9].replace("，嘲讽","，\n嘲讽"),x+28,477,345,16,PAPER,25)
	tx("首店可以买两份盾卫契约，合成二星团员。" if not selected else "第一场悬赏保底为"+DB.name_of(DB.STARTERS[selected][0])+"，可在备战时改换悬赏。",184,591,18,TEAL)
	rule(185,637,1226)
	tx("远征种子",186,693,17,DIM)
	tx(game.seed_text+"▏",185,738,26,PAPER)
	tx("用退格和数字键修改",186,785,15,DIM)
	button("random",426,695,141,52,"换一组")
	button("home",919,694,145,57,"返回",3)
	button("new",1085,689,325,67,"接受委托",2,23)

func act_name() -> String:
	return ["第一幕","第二幕","第三幕"][state.act-1]+"   ·   "+DB.TITLES[state.act-1]

func cross_page() -> void:
	_shade(0.55)
	panel_box(235,154,1130,574)
	flame(319,244)
	tx(act_name()+"   /   完成",371,251,21,GOLD)
	tx("渡船灯火" if state.act==1 else "停钟之夜",298,359,55,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("「看，渡船亮灯了。沿着车辙走，下一站是修院。」" if state.act==1 else "「两口钟都停了。雾散了，山顶还有最后一处火光。」",301,426,22,PAPER)
	tx("保留当前团员、装备、遗物和火种。下一战可上阵 %d 人。"%DB.encounter(state.act+1,"N1")[3],302,498,19,TEAL)
	button("pause",304,575,165,59,"菜单")
	button("records",490,575,187,59,"回看战斗")
	button("cross",905,566,387,76,"前往 · "+DB.TITLES[state.act],2,23)

func _event_route() -> void:
	var info: Array=DB.EVENTS[state.event]
	var story: PackedStringArray=info[0].split("　")
	panel_box(540,268,478,356)
	heading(story[0],572,332)
	wrap_text(story[1],574,385,402,19,DIM,26)
	wrap_text(info[1],574,466,406,17,PAPER,27)
	wrap_text("或   "+info[2],574,546,406,17,PAPER,27)
	panel_box(1044,268,478,356)
	heading("路边工坊",1076,337)
	wrap_text("带一件已有装备进工坊，在三件新装备中任选一件替换，或保留原件。",1076,407,397,19,DIM,36)
	button("event",540,652,478,57,"查看事件",2,20)
	button("forge_list",1044,652,478,57,"前往工坊",0,20,journey.equipment().size()>0)
	button("visit:pass",1160,740,244,46,"继续赶路",3)

func _route(stage: int) -> void:
	panel_box(49,115,425,730)
	tx(["灰河驿道","双钟修院","山顶铸炉"][state.act-1],89,185,36,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(act_name()+"    /    种子 "+str(state.seed),90,223,17,GOLD)
	rule(90,249,340)
	for i in 7:
		var y:=305+i*78
		var here:=i==stage
		var passed:=i<stage
		var color:=GOLD if here else (TEAL if passed else DULL)
		if i<6:
			rect(109,y,2,79,TEAL if passed else RULE)
		if here:
			rect(141,y-27,297,55,Color("#35403a"))
		diamond(110,y,13 if here else 9,color)
		diamond(110,y,5 if here else 4,DEEP)
		var name: String=["前哨","分岔路","路边歇脚","腹地","精英悬赏","营地",journey.encounter("B")[0]][i]
		if i==1 and passed:
			name=journey.encounter("N2A" if "N2A" in state.journey else "N2B")[0]
		elif i==2:
			name=DB.EVENTS[state.event][0].split("　")[0]
		if i==4 and passed and "X" not in state.journey:
			name="绕过悬赏"
		tx(name,158,y+7,20,PAPER if here or passed else DIM)
		tx(CAPTIONS[i],343,y+6,15,color,76,END)

func _encounter(key: String,x: int,y: int,w: int, act: bool) -> void:
	var row: Array=journey.encounter(key)
	var name: String=DB.MAPS[row[1]]
	panel_box(x,y,w,408)
	tx(row[0]+"    /    "+name,x+26,y+52,24,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("上阵 8 人    ·    击倒巨龙，重燃烽火" if not row[4] else "上阵 %s    ·    胜利 +%s 金"%[row[3],row[4]],x+27,y+91,17,GOLD)
	wrap_text(row[6],x+27,y+140,w-54,17,DIM)
	var names:=PackedStringArray()
	for foe in DB.foes(key,state.flip,state.act):
		names.append(DB.name_of(foe.code)+("★" if foe.elite else "")+" "+foe.cell)
	tx("敌军",x+28,y+205,15,DANGER)
	wrap_text("   ".join(names),x+28,y+236,w-54,16,PAPER,23)
	rule(x+28,y+277,w-56)
	tx("胜利后任选一件" if row[4] else "终战   ·   至少一名正式团员生还",x+28,y+310,15,DIM)
	var choices:=PackedStringArray()
	for item in state.candidates.get(key,[]):
		choices.append(DB.name_of(item))
	wrap_text("   /   ".join(choices),x+28,y+348,w-56,17,TEAL)
	if act:
		button("enter:"+key,x,y+438,w,62,"前往"+row[0] if key!="X" else "接受悬赏",2,21)

func map_page() -> void:
	_shade()
	_banner(act_name()+"   /   路线")
	var stage: int=state.stage
	_route(stage)
	if state.history:
		button("records",1224,151,201,46,"远征战报",0)
	var title: String=["前往"+DB.MAPS[journey.encounter("N1")[1]],"选择一条路","路边歇脚","深入腹地","多走一程？","扎营整备","最后的关口"][stage]
	tx(title,536,194,44,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	if stage==2:
		_event_route()
	elif stage==5:
		tx("进入本幕首领战前，选择一项补给。",539,249,19,DIM)
		for i in 3:
			var x:=540+331*i
			panel_box(x,315,307,374)
			if i==0:
				flame(x+151,396)
			else:
				emblem(Vector2(x+151,396),29,TEAL if i==2 else GOLD)
			tx(["添一把火","领取军饷","免费重铸"][i],x,489,26,PAPER,307,MID,2)
			tx(["恢复 1 火种","获得 5 金","替换一件装备"][i],x,534,18,DIM,307,MID)
			var use: bool=[state.fire<3,true,journey.equipment().size()>0][i]
			button(["visit:heal","visit:pay","forge_list"][i],x+24,590,259,62,"选择" if use else ("火种已满" if i==0 else "无装备"),1,20,use)
	else:
		var options: Array=journey.MARCH[stage]
		for i in options.size():
			_encounter(options[i],540+507*i,259,483 if options.size()>1 else 888,true)
		if stage==4:
			button("visit:skip",1053,774,375,48,"绕过悬赏，直接去营地")
		elif stage==1:
			tx("两条路通往同一处驿站。确认后无法改道。",540,805,17,DIM)

func choices_page() -> void:
	_shade()
	_banner(act_name()+"   /   "+("工坊" if game.page=="forge" else "战利品"))
	var forge: bool=game.page=="forge"
	var choices: Array=state.forge if forge else state.candidates[state.node]
	tx("重铸 · "+DB.name_of(state.reforge.item) if forge else "选择你的战利品",115,199,46,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("保留原件也会消耗本次机会。" if forge else "本战已结算 +%s 金。领取后自动保存进度。"%state.last.coins,118,253,19,DIM)
	for i in 3:
		var id: String=choices[i]
		var info: Array=DB.RELICS[id] if id in DB.RELICS else DB.ITEMS[id]
		var x:=115+466*i
		panel_box(x,310,437,404)
		insignia(id,Vector2(x+66,389),41,GOLD if id in DB.RELICS else TEAL)
		tx(info[0],x+132,388,26,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
		tx(("遗物 · 全队" if id in DB.RELICS else "装备 · 可拆卸")+"    "+id,x+132,423,16,DIM)
		rule(x+32,465,373)
		wrap_text(info[1],x+32,506,377,18,PAPER,28)
		button("prize_info:"+str(i),x+32,557,373,42,"与持有物对照",3,16)
		button(("recast:" if forge else "claim:")+str(i),x+32,613,373,62,"替换" if forge else "获得遗物" if id in DB.RELICS else "收入行囊",1,20)
	if forge:
		button("recast:-1",640,762,320,52,"保留原件")
	else:
		tx("已持有    "+"   ·   ".join(state.relics.map(func(id):return DB.name_of(id))) if state.relics else "右上角可查看队伍与现有装备",117,782,17,DIM)

func final_page() -> void:
	_shade(0.75)
	var win: bool=game.page=="won"
	panel_box(272,93,1056,712)
	flame(346,162)
	tx(act_name(),399,168,20,GOLD)
	tx(("山巅复燃" if state.full else "渡船灯火") if win else "火种熄灭",324,267,58,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(("火光越过山脊，修院钟楼与灰河的渡船依次回应。" if state.full else "石像的甲板崩落。河面上，渡船亮起了灯。") if win else "最后一粒火种熄灭了。可以回看这次远征，换一套战术再试。",327,323,21,DIM)
	rule(329,366,939)
	var won: int=state.history.filter(func(item):return item.win).size()
	tx("胜场  %s      败退  %s      火种  %s      金币  %s      种子  %s"%[won,state.history.size()-won,state.fire,state.gold,state.seed],327,423,21,GOLD)
	var steps: Array=state.trail+[state.journey]
	var path: Array=[]
	for i in steps.size():
		var fork: String="N2A" if "N2A" in steps[i] else "N2B" if "N2B" in steps[i] else ""
		path.append(DB.TITLES[i]+(" · "+DB.encounter(i+1,fork)[0] if fork else "")+(" + 悬赏" if "X" in steps[i] else ""))
	tx("行程    "+"   /   ".join(path),327,485,18,PAPER)
	wrap_text("阵容    "+"  /  ".join(journey.front().map(func(u):return DB.title(u))),327,536,922,18,DIM)
	wrap_text("遗物    "+"  /  ".join(state.relics.map(func(r):return DB.name_of(r))),327,587,922,18,DIM)
	var worst: Dictionary=state.history[0]
	for entry in state.history:
		if entry.casualties>worst.casualties or (entry.casualties==worst.casualties and entry.tick>worst.tick):
			worst=entry
	tx("最险一战    %s    /    阵亡 %d 人    /    %.2f 秒"%[DB.encounter(worst.act,worst.node)[0],worst.casualties,worst.tick*0.05],327,636,17,GOLD)
	button("home",327,681,223,61,"返回标题")
	button("review",568,681,203,61,"回看末战")
	button("records",1050,606,218,42,"全部战斗")
	button("party",791,681,185,61,"队伍")
	button("same",995,681,270,61,"同种子再出发",2,20)

# Vector pictograms use a 48-unit design square so shop, roster and loot share the same marks.
func _stroke(values: Array,tint: Color,weight:=2.5) -> void:
	var points:=PackedVector2Array()
	for i in range(0,values.size(),2):
		points.append(Vector2(values[i],values[i+1]))
	draw_polyline(points,tint,weight,true)

func insignia(id: String,p: Vector2,radius: float,c: Color) -> void:
	draw_set_transform(sheet_origin+p*sheet_scale,0,Vector2.ONE*radius*sheet_scale/24.0)
	var origin:=Vector2.ZERO
	draw_circle(origin,24,DEEP)
	draw_arc(origin,22,0,TAU,42,Color(c,0.54),1.4,true)
	var variant:="" if not id.begins_with("U") or id.length()!=4 else id.right(1)
	if variant:id=id.left(3)
	var role: String={
		"E01":"U02","E02":"U03","E03":"U01","E04":"wing","E05":"U07","E06":"silent","E07":"I11",
		"E08":"U10","E09":"U11","E10":"fang","E11":"I03","E12":"U08","E13":"wing","E14":"R14",
		"E15":"I19","B01":"gate","B02":"U10","B02E":"U10","B03":"dragon",
		"S01":"U06","S02":"U11","S03":"U08","S04":"U12"}.get(id,id)
	match role:
		"U01","I01","R08","R13":
			_stroke([-13,-11,0,-16,13,-11,11,5,0,16,-11,5,-13,-11],c)
			if id=="R13":
				_stroke([-7,3,3,-7,-1,1,7,-3,-3,8],GOLD)
			elif id=="R08":
				_stroke([-7,3,-7,-4,7,-4,7,3],PAPER)
				_stroke([-3,5,-3,0,3,0,3,5],PAPER)
			elif id=="I01":
				draw_circle(origin,6,c)
				draw_circle(origin,3,DEEP)
			else:
				diamond(0,-1,7,c)
		"U02","U05","I04":
			_stroke([-8,4,7,-12,15,-14,12,-6,-4,9],c,3)
			_stroke([-12,0,0,12],PAPER)
			_stroke([-14,15,-6,7],PAPER,4)
			if id=="I04":
				diamond(9,9,4,DANGER)
			elif id=="U05":
				_stroke([-15,-14,-7,-12,14,10,10,14,-12,-7,-15,-14],PAPER,2)
		"U03","U04","I06","R06":
			_stroke([-15,1,14,1,7,-5],PAPER)
			_stroke([14,1,7,7],PAPER)
			_stroke([-11,-15,6,-8,8,1,6,9,-11,16,-11,-15],c)
			if id!="U04":
				_stroke([-5,12,-5,-12],c)
			if id in ["R06","I06"]:
				_stroke([-15,-5,4,-5],PAPER,2)
				_stroke([-15,7,4,7],PAPER,2)
		"U06":
			for d in [-1,1]:
				_stroke([0,15,6*d,7,6*d,-4,13*d,-10,13*d,-16],c)
				_stroke([14*d,2,6*d,4,3*d,-13],c)
			diamond(0,2,4,PAPER)
		"U07","I16":
			_stroke([-12,7,-11,-5,-6,-1,1,-16,5,-4,10,-8,13,6,5,14,-5,14,-12,7],c)
			diamond(0,6,5,GOLD)
		"U08":
			_stroke([-12,0,7,-14,15,-4,-3,8],c,4)
			draw_circle(Vector2(-7,7),9,c)
			draw_circle(Vector2(-7,7),5,DEEP)
			_stroke([0,9,12,14],PAPER,3)
		"U10","R18":
			_stroke([-14,9,-9,4,-8,-8,0,-14,8,-8,9,4,14,9,-14,9],c)
			draw_circle(Vector2(0,13),3,PAPER)
		"I03":
			_stroke([-15,-10,-7,-15,0,-7,7,-15,15,-10,10,-4,10,12,-10,12,-10,-4,-15,-10],c)
			_stroke([-5,-2,0,5,5,-2],PAPER)
		"I08":
			_stroke([-6,-15,6,-15,5,-6,14,6,9,14,-9,14,-14,6,-5,-6,-6,-15],c)
			_stroke([-8,5,8,5],SKY,4)
		"I11":
			rect(-15,-9,30,22,c)
			_stroke([-6,-9,-6,-14,6,-14,6,-9],c)
			_stroke([0,-5,0,9],DEEP,4)
			_stroke([-7,2,7,2],DEEP,4)
		"I14":
			for d in [-1,1]:
				draw_arc(Vector2(d*6,d*5),8,0,TAU,24,c,3,true)
			_stroke([-14,13,14,-13],PAPER)
		"R02":
			draw_arc(Vector2.ZERO,12,0,TAU,28,c,3,true)
			_stroke([0,-12,0,12],c)
			diamond(-6,-2,3,c)
			diamond(6,2,3,PAPER)
		"R05":
			_stroke([-14,-9,-6,-1,0,-13,6,-1,14,-9,10,10,-10,10,-14,-9],c,3)
			_stroke([-9,5,9,5],PAPER)
		"R16":
			_stroke([-15,-11,-2,-8,0,-5,2,-8,15,-11,15,10,3,12,0,15,-3,12,-15,10,-15,-11],c)
			_stroke([0,-6,0,13],PAPER)
		"R23":
			draw_arc(Vector2.ZERO,14,0,TAU,28,c,3,true)
			rim(Rect2(-5,-5,10,10),c,3)
		"U09","I10","R09":
			for i in 6:
				var direction:=Vector2.RIGHT.rotated(i*PI/3)
				draw_line(origin,direction*16,c,2.3,true)
				for d in [-1,1]:draw_line(direction*9,direction*12+direction.orthogonal()*4*d,c,1.7,true)
			diamond(0,0,5,DANGER if role=="R09" else GOLD if role=="I10" else SKY)
		"U11","R12":
			_stroke([-8,13,-8,6,-14,2,-14,-7,-7,-14,7,-14,14,-7,14,2,8,6,8,13,-8,13],c)
			for sign_x in [-1,1]:
				draw_circle(Vector2(sign_x*6,-2),3.4,PAPER)
				rect(sign_x*3-1,8,2,5,c)
			if role=="R12":_stroke([-8,-10,-11,-16,11,-16,8,-10],GOLD)
		"U12","I19":
			_stroke([-8,15,-1,-13],PAPER,3.2)
			if role=="U12":
				_stroke([-12,-12,2,-12,12,-7,16,4,9,-2,-3,-6,-12,-5],c,3)
			else:
				_stroke([-12,-15,-1,-10,12,-12,14,0,8,6,1,-3,-15,-7,-12,-15],c)
		"I02":
			_stroke([-6,-15,6,-15,11,-5,16,13,4,10,-1,15,-16,12,-11,-4,-6,-15],c)
			_stroke([-5,-10,0,0,5,-10],PAPER)
		"I05","I15":
			_stroke([-13,14,5,-4],PAPER,4)
			_stroke([0,-7,14,-15,12,-2,6,0,0,-7],c)
			if role=="I15":_stroke([-5,-2,6,8],GOLD,4)
		"I07","R21","R24":
			draw_arc(origin,11,0,TAU,28,c,3,true)
			for i in 8:
				var d:=Vector2.RIGHT.rotated(i*PI/4.0)
				draw_line(d*10,d*16,c,4 if role=="I07" else 2,true)
			if role=="R21":draw_arc(origin,5,0,TAU,16,PAPER,2,true)
			elif role=="R24":_stroke([-8,8,-2,-2,8,-8,2,2,-8,8],GOLD)
		"I09","R15":
			draw_arc(Vector2(-4,4),9,.5,TAU,26,c,3,true)
			_stroke([3,9,10,6,10,-8],c)
			if role=="I09":
				diamond(10,-11,5,DANGER)
				_stroke([1,-14,4,-11],GOLD)
			else:_stroke([-13,-6,10,-12,14,-7,5,0],PAPER)
		"I12":
			_stroke([-14,9,-6,3,2,-12,15,-8,9,6,0,13,-14,13,-14,9],c)
			_stroke([-2,-7,13,-1,-1,9],PAPER)
		"I13":
			_stroke([-11,-14,3,-14,4,0,15,5,15,10,-11,10,-11,-14],c)
			for i in 4:diamond(i*7-9,13,2.6,GOLD)
		"I17":
			_stroke([-11,15,-11,-16],PAPER,3.2)
			_stroke([-10,-12,3,-15,14,-11,8,-5,13,2,0,-1,-10,3],c)
		"I18","R03":
			_stroke([0,-15,10,2,9,9,3,14,-4,14,-10,7,-9,1,0,-15],c)
			diamond(0,5,5,DANGER)
			if role=="R03":_stroke([-14,4,-10,14,10,14,14,4],GOLD)
		"I20","R04":
			_stroke([-11,-14,11,-14,-9,13,9,13,-11,-14],c)
			_stroke([-6,11,0,5,6,11],GOLD)
			if role=="I20":_stroke([-13,-5,-15,5,15,5,13,-5],PAPER,1.7)
		"R01","R20":
			rim(Rect2(-15,-10,30,21),c,2.5)
			_stroke([-14,-9,0,2,14,-9],PAPER)
			diamond(0,3,5,DANGER if role=="R01" else GOLD)
		"R07","R17":
			_stroke([-7,-15,7,-15,4,-14,4,-5,13,8,9,14,-10,14,-13,8,-4,-5,-4,-14],c)
			_stroke([-8,4,8,4],SKY)
			if role=="R07":
				draw_circle(Vector2(-3,8),3,GOLD)
				draw_circle(Vector2(2,-5),2,DANGER)
		"R10","silent":
			_stroke([-14,6,-10,3,-8,-9,0,-14,8,-9,10,3,14,6,-14,6],c)
			_stroke([-14,13,13,-13],DANGER if role=="silent" else GOLD,3)
		"R11":
			_stroke([-7,-15,7,-15,11,-7,7,15,-7,15,-11,-7,-7,-15],c)
			_stroke([-5,-4,5,-4,0,-4,0,7],PAPER)
		"R14","gate":
			_stroke([-14,13,-14,-13,-8,-13,-8,-8,-3,-8,-3,-14,3,-14,3,-8,9,-8,9,-13,14,-13,14,13,6,13,6,2,0,-2,-6,2,-6,13,-14,13],c)
			if role=="R14":diamond(0,8,4,DANGER)
		"R19":
			_stroke([-10,14,5,-3,-4,-11,-12,-6,8,9,15,0,4,-9],c,4)
		"R22":
			for i in [-1,0,1]:_stroke([-15,7*i+1,-6,7*i-3,6,7*i+1,14,7*i-2],c if i else PAPER)
		"R25":
			_stroke([-15,10,-8,-11,6,-12,14,-3,10,9,-8,9,-15,10],c)
			_stroke([-7,-9,0,8,6,-10,8,9],GOLD)
		"wing","dragon","fang":
			for d in [-1,1]:
				_stroke([0,12,5*d,-6,16*d,-14,12*d,0,6*d,11,0,12],c)
				if role=="dragon":_stroke([0,11,2*d,-9,7*d,-16],GOLD)
			if role=="fang":diamond(0,0,6,PAPER)
		_:diamond(0,0,10,c)
	if variant:
		draw_circle(Vector2(15,14),8,DEEP)
		if variant=="A":diamond(15,14,6,GOLD)
		else:_stroke([9,11,15,17,21,11],TEAL,3.5)
	elif id!=role:
		var count:=2 if id=="B02E" else 1
		for i in count:diamond(14+i*5,-15+i*6,3,DANGER if id[0]=="E" else GOLD)
	draw_set_transform(sheet_origin,0,Vector2.ONE*sheet_scale)
