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
	tx("余烬远征",78,48,30,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rect(228,20,1,34,RULE)
	tx(subtitle,253,45,21,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("火种",730,45,16,DIM)
	for i in 3:
		diamond(793+25*i,38,9,Color("#ffac58") if state.fire>i else RULE)
		diamond(793+25*i,38,3,PAPER if state.fire>i else NIGHT)
	tx("金币",900,45,16,DIM)
	tx(str(state.gold),953,47,25,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("上阵",1030,45,16,DIM)
	tx("%d / %d"%[journey.front().size(),journey.cap()],1082,46,21,TEAL)
	if in_field:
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
	tx("第  一  幕    /    渡  灰  河",171,162,21,GOLD)
	tx("余烬远征",97,288,101,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rule(104,327,428,GILT)
	diamond(534,327,5,GOLD)
	tx("带着三粒火种，去点亮对岸的烽台。",106,379,23,PAPER)
	var resume: Dictionary=game.resume_data
	var open: bool=resume and resume.phase not in ["won","lost"]
	if open:
		var scene: String=NODES[mini(6,resume.stage)]
		button("continue",106,450,406,68,"继续远征    ·    "+scene,2,22)
		tx("火种 %s    /    %s 金    /    种子 %s"%[resume.fire,resume.gold,resume.seed],108,548,16,DIM)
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
		wrap_text(game.archive.message,108,690,460,16,DANGER)
	button("quit",106,768,140,45,"退出游戏",3,16)
	tx("0.2.0    /    守桥人",270,798,15,DULL)

func contract_page() -> void:
	_shade(0.80)
	panel_box(180,79,1240,742)
	tx("渡  灰  河     /     初  始  委  托",239,147,18,GOLD)
	tx("守桥人",233,230,58,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("「桥那头等的，是一盏还亮着的灯。」",239,281,23,DIM)
	flame(1163,178)
	tx("3 颗火种",1206,186,20,GOLD)
	tx("10 金   /   3 名团员",1145,230,17,PAPER)
	for i in 3:
		var code: String=DB.POOL[i]
		var x:=238+i*383
		panel_box(x,331,354,201,STORM)
		insignia(code,Vector2(x+45,381),29,TEAL)
		tx(DB.name_of(code),x+89,390,27,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
		tx(DB.ROLES[code],x+186,389,17,DIM)
		tx(Roster.STATS[code][8],x+24,446,20,GOLD)
		wrap_text(Roster.STATS[code][9].replace("，嘲讽","，\n嘲讽"),x+24,476,306,16,PAPER,25)
	tx("铁誓已激活。首店可以买两份盾卫契约，合成二星团员。",241,579,18,TEAL)
	rule(239,624,1120)
	tx("远征种子",240,678,17,DIM)
	tx(game.seed_text+"▏",238,725,26,PAPER)
	tx("用退格和数字键修改",239,763,15,DIM)
	button("random",470,680,136,50,"换一组",0,17)
	button("home",904,680,146,57,"返回",3)
	button("new",1068,675,294,67,"接受委托",2,23)

func _route(stage: int) -> void:
	panel_box(49,115,425,730)
	tx("灰河驿道",89,185,36,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("第 一 幕    /    种子  %s"%state.seed,90,223,17,GOLD)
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
		var name: String=NODES[i]
		if i==1 and passed:
			name="灰栈桥" if "N2A" in state.journey else "风口火雨"
		if i==4 and passed and "X" not in state.journey:
			name="绕过悬赏"
		tx(name,158,y+7,20,PAPER if here or passed else DIM)
		tx(CAPTIONS[i],343,y+6,15,color,76,END)

func _encounter(key: String,x: int,y: int,w: int, act: bool) -> void:
	var row: Array=DB.FIGHTS[key]
	var name: String=DB.MAPS[row[1]]
	panel_box(x,y,w,408)
	tx(row[0]+"    /    "+name,x+26,y+52,24,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("上阵 %s    ·    胜利 +%s 金"%[row[3],row[4]],x+27,y+91,17,GOLD)
	wrap_text(row[6],x+27,y+140,w-54,17,DIM)
	var names:=PackedStringArray()
	for foe in DB.foes(key,state.flip):
		names.append(DB.name_of(foe.code)+("★" if foe.elite else "")+" "+foe.cell)
	tx("敌军",x+28,y+205,15,DANGER)
	wrap_text("   ".join(names),x+28,y+236,w-54,16,PAPER,23)
	rule(x+28,y+277,w-56)
	tx("胜利后任选一件",x+28,y+310,15,DIM)
	var choices:=PackedStringArray()
	for item in state.candidates.get(key,[]):
		choices.append(DB.name_of(item))
	wrap_text("   /   ".join(choices),x+28,y+348,w-56,17,TEAL)
	if act:
		button("enter:"+key,x,y+438,w,62,"前往"+row[0] if key!="X" else "接受悬赏",2,21)

func map_page() -> void:
	_shade()
	_banner("第一幕   /   路线")
	var stage: int=state.stage
	_route(stage)
	var title: String=["沿驿道出发","选择一条路","渡口歇脚","守住腹地","多走一程？","桥头营地","最后的关口"][stage]
	tx(title,536,194,44,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	if stage==2:
		var box: bool=state.event=="V01"
		panel_box(540,268,478,356)
		heading("渡口遗箱" if box else "桥头老兵",572,337)
		wrap_text("「锁是从里面扣上的。」" if box else "「你们往山上走？替我捎句话。」",574,400,407,20)
		wrap_text("花 3 金任选一件装备，或把箱子交给船夫得 4 金。" if box else "免费招一名盾卫或剑士，或交出一件装备恢复 1 颗火种。",574,480,402,18,PAPER,32)
		panel_box(1044,268,478,356)
		heading("路边工坊",1076,337)
		wrap_text("带一件已有装备进工坊，在三件新装备中任选一件替换，或保留原件。",1076,407,397,19,DIM,36)
		button("event",540,652,478,57,"查看事件",2,20)
		button("forge_list",1044,652,478,57,"前往工坊",0,20,bool(journey.equipment().size()))
		button("visit:pass",1160,740,244,46,"继续赶路",3)
	elif stage==5:
		tx("进入最后一战前，选择一项补给。",539,249,19,DIM)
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
			tx("两条路都通往渡口。确认后无法改道。",540,805,17,DIM)

func choices_page() -> void:
	_shade()
	_banner("第一幕   /   "+("工坊" if game.page=="forge" else "战利品"))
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
		wrap_text(info[1],x+32,519,377,20,PAPER,35)
		button(("recast:" if forge else "claim:")+str(i),x+32,613,373,62,"替换" if forge else "收入行囊",1,20)
	if forge:
		button("recast:-1",640,762,320,52,"保留原件")
	else:
		tx("已持有    "+"   ·   ".join(state.relics.map(func(id):return DB.name_of(id))) if state.relics else "右上角可查看队伍与现有装备",117,782,17,DIM)

func final_page() -> void:
	_shade(0.75)
	var win: bool=game.page=="won"
	panel_box(272,93,1056,712)
	flame(346,162)
	tx("第 一 幕    /    渡 灰 河",399,168,20,GOLD)
	tx("渡船灯火" if win else "灰河夜尽",324,267,58,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("石像的甲板崩落。河面上，一艘又一艘渡船亮起了灯。" if win else "最后一粒火种熄灭了。下一次，从桥头换个位置试试。",327,323,21,DIM)
	rule(329,366,939)
	var won: int=state.history.filter(func(item):return item.win).size()
	tx("胜场  %s      败退  %s      火种  %s      金币  %s      种子  %s"%[won,state.history.size()-won,state.fire,state.gold,state.seed],327,423,21,GOLD)
	tx("行程    "+"  ·  ".join(state.journey.map(func(key):return DB.FIGHTS[key][0])),327,485,19,PAPER)
	wrap_text("阵容    "+"  /  ".join(journey.front().map(func(u):return DB.title(u))),327,536,922,18,DIM)
	wrap_text("遗物    "+"  /  ".join(state.relics.map(func(r):return DB.name_of(r))),327,587,922,18,DIM)
	var worst: Dictionary=state.history[0]
	for entry in state.history:
		if entry.casualties>worst.casualties or (entry.casualties==worst.casualties and entry.tick>worst.tick):
			worst=entry
	tx("最险一战    %s    /    阵亡 %d 人    /    %.2f 秒"%[DB.FIGHTS[worst.node][0],worst.casualties,worst.tick*0.05],327,636,17,GOLD)
	button("home",327,681,223,61,"返回标题")
	button("review",568,681,203,61,"回看末战")
	button("party",791,681,185,61,"队伍")
	button("same",995,681,270,61,"同种子再出发",2,20)

# Vector pictograms use a 48-unit design square so shop, roster and loot share the same marks.
func _stroke(values: Array,tint: Color,weight:=2.5) -> void:
	var points:=PackedVector2Array()
	for i in range(0,values.size(),2):
		points.append(Vector2(values[i],values[i+1]))
	draw_polyline(points,tint,weight,true)

func insignia(id: String,p: Vector2,radius: float,c: Color) -> void:
	draw_set_transform(p,0,Vector2.ONE*radius/24.0)
	var origin:=Vector2.ZERO
	draw_circle(origin,24,DEEP)
	draw_arc(origin,22,0,TAU,42,Color(c,0.54),1.4,true)
	match id:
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
		_:diamond(0,0,11,c)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
