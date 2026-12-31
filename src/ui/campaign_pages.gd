extends "res://src/ui/illustration.gd"

const Voices=preload("res://src/run/voices.gd")
const Formation=preload("res://src/run/formation.gd")
const Advice=preload("res://src/run/advice.gd")
const DB=preload("res://src/core/chapter.gd")
const NODES=["风口驿道","分岔路","路边歇脚","灰栈桥腹地","炼油场悬赏","渡口营地","关税石像"]
const CAPTIONS=["前哨","岔路","事件","腹地","精英","营地","首领"]
const GILT=Color("#c39d5c")
const PANEL=Color("#191e38fa")
const EDGE=Color("#596183")
var state: Dictionary
var journey
var scouted_cell:=Grid.NONE

func panel_box(x: float,y: float,w: float,h: float,c:=PANEL) -> void:
	var box:=Rect2(x,y,w,h)
	chip(Rect2(x+4,y+6,w,h),Color("#07071999"),5.)
	chip(box,EDGE,5.)
	chip(box.grow(-2),c,4.)
	for u in [x+6,x+w-25]:
		rect(u,y,19,2,GOLD)
		rect(u,y+h-2,19,2,GILT)
		for v in [y+4,y+h-8]:
			rect(u if u==x+6 else u+15,v,4,4,GILT)

func heading(s: String,x: float,y: float,size:=26) -> void:
	diamond(x+6,y-size*0.36,5,GOLD)
	tx(s,x+24,y,size,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)

func _banner(subtitle: String, in_field:=false) -> void:
	wash(Rect2(0,0,1600,74),Color("#252a48"),DEEP)
	rule(0,73,1600,GILT)
	flame(43,37)
	tx("余烬远征",78,48,30,PAPER,135,HORIZONTAL_ALIGNMENT_LEFT,2)
	rect(226,20,1,34,RULE)
	tx(subtitle,248,45,21,GOLD,347 if in_field else 447,HORIZONTAL_ALIGNMENT_LEFT,1)
	var resources: Dictionary=game.review_entry.get("opening",{}) if game.replay_only else state
	var count: int=journey.front().size()
	var limit: int=journey.cap()
	if game.replay_only:
		var input: Dictionary=game.review_entry.input
		count=input.army.filter(func(u):return u.code in DB.POOL).size()
		limit=input.cap
		tx("第 %d 战"%game.review_number,605,33,16,GOLD,104,MID)
		tx("开战时",605,57,14,DIM,104,MID)
	for start in [714,880,1015]:
		rect(start,21,1,32,RULE)
	tx("火种",729,45,16,DIM,47)
	if not resources:tx("未记录",788,45,16,DIM)
	for i in (3 if resources else 0):
		var x:=794+29*i
		var live: bool=resources.fire>i
		glyph(46,Vector2(x,36),16,Color.WHITE if live else Color("#626382"))
		if not live:rect(x-8,48,16,2,DULL)
	coin(Vector2(904,38),13)
	tx("金币",924,45,15,DIM,36)
	tx(str(resources.get("gold","—")),966,46,23,GOLD,41,MID,1)
	mark(Mark.PARTY,Vector2(1039,37),16)
	tx("上阵",1060,45,16,DIM,39)
	tx("%d/%d"%[count,limit],1106,46,21,TEAL,64,MID,1)
	if game.official:
		button("trial_back",1194,17,114,41,"退出试摆",1)
	elif game.replay_only:
		button("records",1194,17,114,41,"全部战斗",3)
	elif in_field:
		button("map",1194,17,114,41,"路线",3,17,true,Mark.FORK)
	else:
		button("party",1194,17,114,41,"队伍",3,17,true,Mark.OUTPOST)
	button("help",1320,17,110,41,"玩法",3)
	button("pause",1442,17,132,41,"菜单",0)

func _shade(strength:=0.8) -> void:
	rect(0,0,1600,900,Color(DEEP,strength))

func title_page() -> void:
	landscape("cover",Rect2(0,0,1600,900))
	wash(Rect2(0,0,751,900),Color("#060d22f7"),Color("#090f2700"),true)
	wash(Rect2(0,0,596,900),Color("#0a102466"),Color("#0a102400"),true)
	wash(Rect2(0,688,1600,212),Color("#05172700"),Color("#03121c7d"))
	cinders(514,390,610,503)
	cinders(1303,0,154,114)
	cinders(1253,470,121,231)
	# Reserve the bright right half for the beacon and the campfire.
	for side in [-1,1]:
		var start:=92 if side<0 else 354
		wash(Rect2(start,100,164,2),Color(GILT,.1 if side<0 else .97),Color(GILT,.97 if side<0 else .1),true)
		diamond(305+side*49,101,5,GOLD)
		diamond(305+side*64,101,3,GILT)
	flame(305,101)
	tx("渡 灰 河     ·     停 钟 夜     ·     复 燃",90,174,18,GOLD,430,MID,1)
	draw_string_outline(serif,Vector2(63,306),"余烬远征",MID,484,114,10,Color("#0a1024"))
	tx("余烬远征",63,309,114,Color("#97452c"),484,MID,2)
	tx("余烬远征",63,306,114,GOLD,484,MID,2)
	tx("余烬远征",63,302,114,Color("#fff1cc"),484,MID,2)
	tx("带着三粒火种，去点亮山顶的烽台。",87,376,20,PAPER,436,MID)
	var resume: Dictionary=game.resume_data
	var open: bool=resume and resume.phase not in ["won","lost"]
	if open:
		var scene: String=DB.TITLES[resume.act-1]
		button("continue",90,434,430,73,("继续演练    ·    " if game.resume_practice else "继续远征    ·    ")+scene,2,23)
		var legacy: String="    ·    旧版规则" if resume.rules in [game.Journey.LEGACY,game.Journey.PRIOR] else ""
		tx("火种 %s    /    %s 金    /    种子 %s%s"%[resume.fire,resume.gold,resume.seed,legacy],93,545,17,GOLD,428)
		button("begin",90,568,207,55,"新远征",0,19,true,Mark.OUTPOST)
		button("drill",313,568,207,55,"战术演练",0,19,true,Mark.BATTLE)
	else:
		button("begin",90,434,430,73,"开始远征",2,25)
		button("drill",90,526,207,55,"战术演练",0,19,true,Mark.BATTLE)
		if resume:
			button("continue",313,526,207,55,"上局纪要",0,19,true,Mark.LETTER)
		else:
			button("help",313,526,207,55,"操作说明",0,19,true,Mark.LETTER)
	button("chapter",90,644 if open else 599,198,48,"第一幕独立演练",3,16)
	button("atlas",302,644 if open else 599,102,48,"图鉴",3)
	button("settings",418,644 if open else 599,102,48,"设置",3)
	if game.archive.message:
		wrap_text(game.archive.message,91,724,580,16,DANGER,23)
	elif not game.resume_practice and game.practice.saved:
		button("practice_continue",90,710,430,42,"继续本次演练    ·    退出游戏后清除",3,16)
	elif not resume:
		button("continue",90,667,430,42,"继续远征   ·   暂无进行中的远征",3,16,false)
	if game.book.rows:
		button("book",338,782,182,43,"远征纪要",0,16)
	button("quit",90,782,135,43,"退出游戏",3,16)
	tx("%s    /    三幕远征 · 封闭测试"%ProjectSettings.get_setting("application/config/version"),92,862,16,DIM)

func contract_page() -> void:
	vista("camp",.74)
	var selected: int=maxi(0,game.company)
	var full: bool=game.company>=0
	var hue:Color=[_team_ink(false),Color("#c5e887"),GOLD][selected]
	mark(Mark.LETTER,Vector2(89,57),24)
	tx("选择委托" if full else "第一幕独立演练",131,71,36,PAPER,-1,0,2)
	tx("三幕远征" if full else "仅本次有效，退出后清除",311 if full else 414,67,18,GOLD)
	coin(Vector2(1083,58),14)
	tx("10 金",1111,66,19,GOLD,82,0,1)
	glyph(46,Vector2(1212,56),20)
	tx("火种  3 / 3",1239,66,18,PAPER,127)
	mark(Mark.PARTY,Vector2(1405,58),18)
	tx("3 名团员",1432,66,18,PAPER,110)
	rule(65,98,1470,GILT)

	# A roster can be compared without changing the seed or creating a save.
	for i in 3:
		var y:=120+i*126
		var chosen:=i==selected
		var area:=Rect2(65,y,327,112)
		var hot:bool=full and register_hit("company:"+str(i),area)
		var edge:=GOLD if chosen and full else PAPER if hot else EDGE
		chip(area,edge,6)
		var inside:=area.grow(-3)
		if full:company_art(i,inside,true)
		else:landscape("M01" if i==0 else "M02",inside)
		wash(inside,Color("#10132afa"),Color(DEEP,.24 if hot or (chosen and full) else .70),true)
		if full and chosen:
			rect(65,y+7,5,98,GOLD)
			diamond(363,y+56,11,DEEP)
			diamond(363,y+56,8,GOLD)
			diamond(363,y+56,4,Color("#c56e31"))
		tx(DB.CONTRACTS[i] if full else [DB.MAPS.M01,DB.MAPS.M02,DB.name_of("B01")][i],93,y+50,26,GOLD if chosen and full else PAPER,244,0,1)
		tx(["守住前线","绕后突袭","聚敌爆破"][i] if full else ["前哨","岔路","首领"][i],94,y+86,17,PAPER,232)
	var art:=Rect2(413,120,1122,364)
	chip(art,GILT,6)
	company_art(selected,art.grow(-2))
	cinders(439,131,365,308)
	var team:String=DB.CONTRACTS[selected]
	var bond:Array=DB.LINKS[["F01","F02","F03"][selected]]
	tx("起始阵容",453,185,18,GOLD)
	tx(team,454,262,54,DEEP,-1,0,2)
	tx(team,452,258,54,PAPER,-1,0,2)
	var advice:String=["剑士守住桥头，盾卫回身保护弩手。","林哨抢占高地，鹿灵牵制，猎刃绕后。","钟盾聚拢敌人，灯火和炮弹一齐落下。"][selected]
	wrap_text(advice,455,307,375,19,PAPER,29,2)
	var ribbon:=Rect2(436,368,419,94)
	chip(ribbon,Color("#0c1027ed"))
	rect(436,372,4,86,hue)
	tx("开局羁绊   ·   "+bond[0],456,401,18,hue,375,0,1)
	tx(bond[2],456,438,17,PAPER,382)

	for i in 3:
		_starter(DB.STARTERS[selected][i],65+496*i,hue)
	mark(Mark.OUTPOST,Vector2(85,789),17)
	tx("首店可招募两名盾卫，合成二星。" if not selected else "首店保底招募"+DB.name_of(DB.STARTERS[selected][0])+"，可在备战时更改悬赏。",115,798,17,hue,858)
	tx("种子",66,859,17,DIM,62)
	chip(Rect2(133,823,190,52),EDGE)
	chip(Rect2(135,825,186,48),DEEP)
	tx(game.seed_text+"▏",151,857,21,PAPER,161)
	button("random",337,823,149,52,"换一组",0,17,true,Mark.ROLL)
	tx("退格删除，数字键输入",505,858,16,DIM,393)
	button("home",1007,803,168,65,"返回",3,20)
	button("new",1194,801,341,69,"接受委托" if full else "开始演练",2,23)

func _starter(code:String,x:int,hue:Color) -> void:
	var stats:Array=Roster.STATS[code]
	panel_box(x,507,478,239)
	wash(Rect2(x+3,509,472,129),Color(hue,.13),Color(hue,0))
	miniature(code,Vector2(x+80,573),61,hue,false)
	tx(DB.name_of(code),x+157,558,26,PAPER,133,0,1)
	role_icon(code,Vector2(x+310,549),11,hue)
	tx(DB.ROLES[code],x+333,556,17,hue,125)
	tx("生命  %d     攻击  %d     射程  %d"%[stats[1],stats[2],stats[5]],x+158,605,16,DIM,298)
	rule(x+24,635,430,RULE)
	skill_icon(code,"",Vector2(x+45,668),18)
	tx(stats[8],x+77,677,18,GOLD,346,0,1)
	wrap_text(stats[9],x+25,706,429,16,PAPER,23,2)

func act_name() -> String:
	return ["第一幕","第二幕","第三幕"][state.act-1]+"   ·   "+DB.TITLES[state.act-1]

func cross_page() -> void:
	vista("M02" if state.act==1 else "M03",.37)
	panel_box(235,154,1130,574)
	landscape("M02" if state.act==1 else "M03",Rect2(236,155,1128,260))
	wash(Rect2(236,155,1128,260),Color(DEEP,.15),Color(NIGHT))
	wash(Rect2(236,155,820,260),Color(DEEP,.93),Color(DEEP,0),true)
	flame(319,244)
	tx(act_name()+"   /   完成",371,251,21,GOLD)
	tx("渡船灯火" if state.act==1 else "停钟之夜",298,359,55,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("「看，渡船亮灯了。沿着车辙走，下一站是修院。」" if state.act==1 else "「两口钟都停了。雾散了，山顶还有最后一处火光。」",301,426,22,PAPER)
	tx("保留当前团员、装备、遗物和火种。下一战可上阵 %d 人。"%game.Journey.encounter_for(state.rules,state.act+1,"N1")[3],302,498,19,TEAL)
	button("pause",304,575,165,59,"菜单")
	button("records",490,575,187,59,"回看战斗")
	button("cross",905,566,387,76,"前往 · "+DB.TITLES[state.act],2,23)

func _event_choice(line:String) -> String:
	for code in ["U01","U02","I04","I11","I15","I19"]:
		line=line.replace(code,DB.name_of(code))
	return line

func _event_route() -> void:
	var info: Array=DB.EVENTS[state.event]
	var story: PackedStringArray=info[0].split("　")
	panel_box(540,268,478,356)
	heading(story[0],572,332)
	wrap_text(story[1],574,385,402,19,DIM,26)
	wrap_text(_event_choice(info[1]),574,466,406,17,PAPER,27)
	wrap_text("或   "+_event_choice(info[2]),574,546,406,17,PAPER,27)
	panel_box(1044,268,478,356)
	heading("路边工坊",1076,337)
	wrap_text("带一件已有装备进工坊，在三件新装备中任选一件替换，或保留原件。",1076,407,397,19,DIM,36)
	button("event",540,652,478,57,"查看事件",2,20)
	button("forge_list",1044,652,478,57,"前往工坊",0,20,journey.equipment().size()>0)
	button("visit:pass",1160,740,244,46,"继续赶路",3)

func _route(stage: int) -> void:
	panel_box(49,115,425,730)
	var header:=Rect2(51,117,421,142)
	landscape(["M02","M03","M05"][state.act-1],header)
	wash(header,Color(DEEP,.23),NIGHT)
	wash(header,Color(DEEP,.50),Color(DEEP,0),true)
	tx(["灰河驿道","双钟修院","山顶铸炉"][state.act-1],80,179,35,PAPER,-1,0,2)
	tx(act_name()+"    /    种子 "+str(state.seed),81,217,16,GOLD,359)
	if state.full:
		for act in 3:
			var tone:=GOLD if act==state.act-1 else TEAL if act<state.act-1 else RULE
			rect(81+act*122,240,114,4,tone)
	var names:=[DB.MAPS[journey.encounter("N1")[1]],"选择路线",DB.EVENTS[state.event][0].split("　")[0],DB.MAPS[journey.encounter("N3")[1]],DB.MAPS[journey.encounter("X")[1]],"补给整备",journey.encounter("B")[0]]
	for path in ["N2A","N2B"]:
		if path in state.journey:names[1]=journey.encounter(path)[0]
	if state.stage>4 and "X" not in state.journey:names[4]="绕过悬赏"
	for i in 7:
		var y:=299+i*77
		var selected:=stage==i
		var current:bool=state.stage==i
		var passed:bool=i<state.stage
		var hue:=GOLD if current else _team_ink(false) if passed else DULL
		var hit:=Rect2(67,y-32,389,64)
		var hot:=register_hit("scout:"+str(i),hit)
		if selected or hot:
			var accent:=GOLD if selected else PAPER
			wash(hit,Color(accent,.21 if selected else .1),Color(accent,.02),true)
			rect(67,y-32,4,64,accent)
		var p:=Vector2(108,y)
		if i<6:
			rect(107,y+19,3,39,hue if passed else RULE)
			diamond(108,y+39,4,hue if passed else EDGE)
		if current:
			var wave:=.5+.5*sin(motion_time*3.)
			diamond(108,y,31+wave*3,Color(hue,.26-.14*wave))
			diamond(108,y,26,GILT)
			diamond(108,y,24,DEEP)
			glyph(46,p+Vector2(0,-2),20)
		else:
			cartouche(p,21,hue if passed or selected else EDGE)
			mark(i,p,16,Color.WHITE if selected or hot or passed else Color("#b9c3df"))
			if passed:
				var pos:=p+Vector2(18,13)
				chip(Rect2(pos-Vector2(11,9),Vector2(22,18)),DEEP,3)
				draw_polyline(PackedVector2Array([pos+Vector2(-6,0),pos+Vector2(-2,4),pos+Vector2(6,-5)]),hue,3)
		tx("%02d"%(i+1),152,y+6,14,hue,33,MID,1)
		tx(names[i],199,y+8,19,PAPER if selected or current or hot else DIM,149,0,1 if selected or current else 0)
		tx("所在站" if current and not selected else CAPTIONS[i],349,y+6,16,hue,84,END)
	rule(84,797,356)
	tx("点选各站侦察   ·   第 6 站可补火" if state.stage<=5 else "点选沿途各站查看详情",76,830,16,TEAL,371,MID)

func _threat(foes: Array) -> String:
	var threat:=Advice.threat(foes)
	if "刃鸦" in threat:return "刃鸦  2 秒锁定，3 秒落地，3.4 秒突刺"
	return threat

func _encounter(key: String,x: int,y: int,w: int,act: bool) -> void:
	var row: Array=journey.encounter(key)
	var prefix:="scout:%d:%d"%[state.stage,int(key=="N2B")]
	var foes:=DB.foes(key,state.flip,state.act)
	var hot:Vector2=game.cursor if not game.overlay or game.overlay=="map" else Vector2(-1,-1)
	panel_box(x,y,w,454)
	var box:=Rect2(x+2,y+2,w-4,139)
	landscape(row[1],box,Vector2(.5,.32 if row[1]=="M05" else .49))
	wash(box,Color(DEEP,.08),NIGHT)
	wash(box,Color(DEEP,.74),Color(DEEP,0),true)
	mark(state.stage,Vector2(x+42,y+43),18)
	tx(row[0]+"  ·  "+DB.MAPS[row[1]],x+72,y+53,27,PAPER,w-246,0,2)
	button(prefix+":map",x+w-155,y+22,132,44,"侦察地形",0,17)
	mark(Mark.PARTY,Vector2(x+40,y+93),15)
	tx("上阵 %d 人"%row[3],x+65,y+101,18,PAPER,109)
	if row[4]:
		coin(Vector2(x+206,y+94),12)
		tx("胜利 +%d 金"%row[4],x+232,y+101,18,GOLD,w-256)
	else:
		tx("击倒巨龙，重燃烽火",x+203,y+101,18,GOLD,w-227)
	wrap_text(Voices.fork(state.act,key,row[6]),x+26,y+149,w-52,18,PAPER,26,2)
	var stripe:=Rect2(x+22,y+192,w-44,41)
	chip(stripe,Color("#362437"))
	rect(x+22,y+196,3,33,_team_ink(true))
	tx("敌军 %d    /    "%foes.size()+_threat(foes),x+38,y+219,16,DANGER,w-76,0,1)
	# Four per row at a fork, five per row in a single destination. Keep names and cells paired.
	var cols:=5 if w>600 else 4
	var slot:float=(w-40.0)/cols
	var rows:=1 if foes.size()<=cols else 2
	for i in foes.size():
		var u:Dictionary=foes[i]
		var left:=x+22+(i%cols)*slot
		var cy:=y+295 if rows==1 else y+268+floori(float(i)/cols)*54
		var large:=rows==1 and w>600
		var r:=32 if large else 21
		var p:=Vector2(left+r,cy)
		faceplate(u.code,p,r)
		if u.elite:glyph(48,p+Vector2(-r+6,-r+6),12)
		tx(DB.name_of(u.code),left+2*r+5,cy-2,18 if large else 16,GOLD if u.elite else PAPER,slot-2*r-10,0,1)
		tx(("精英  " if u.elite else "")+u.cell,left+2*r+5,cy+20,15,GOLD if u.elite else DIM,slot-2*r-10)
	rule(x+25,y+350,w-50)
	tx("战利品   ·   胜后选一件" if row[4] else "终战   ·   至少一名正式团员生还",x+26,y+378,16,GOLD,w-156)
	var choices:Array=state.candidates.get(key,[])
	if choices:
		var area:=Rect2(x+21,y+390,w-42,49)
		var over:=register_hit(prefix,Rect2(x+21,y+352,w-42,87))
		chip(area,PAPER if over else Color("#427680"))
		chip(area.grow(-2),Color("#245360") if over else Color("#162f43"))
		tx("查看详情  ›",x+w-147,y+378,15,PAPER if over else TEAL,120,END)
		var width:float=area.size.x/choices.size()
		for i in choices.size():
			var px:=area.position.x+i*width
			if i:rect(px,y+400,1,29,Color("#427680"))
			item_icon(choices[i],Vector2(px+24,y+415),17)
			tx(DB.name_of(choices[i]),px+47,y+421,16,PAPER,width-54)
	else:
		button(prefix,x+22,y+390,w-44,49,"查看战场与终战目标   ›",1,17)
	if act:
		var entry:="enter:"+key
		button(entry,x,y+472,w,62,"前往"+row[0] if key!="X" else "接受悬赏",2,21)
		if buttons[entry].has_point(hot) or buttons[prefix].has_point(hot) or buttons[prefix+":map"].has_point(hot):
			rect(x+6,y,w-12,3,GOLD)
			rect(x+6,y+451,w-12,3,GOLD)

const SCOUT_AREA:=Rect2(555,270,460,320)
const SCOUT_TILE:=Vector2(46,40)
const TERRAIN_TIPS:={
	"ground":"正常通行","bridge":"正常通行，不受河水减速",
	"hill":"基础射程 ≥ 3 时，普攻射程 +1",
	"meadow":"开战时隐蔽，最迟第 4 秒显形",
	"river":"走入河格的耗时翻倍","wall":"阻挡移动与直射",
	"barrel":"遇火引爆，周围一格敌我均受伤",
	"rune":"每秒回复 4 法力"
}

func _foe_row(index:int) -> Rect2:
	return Rect2(1043+(index%2)*233,398+floori(index/2.)*44,225,41)

# Both the roster and the field point into the *actual*, possibly mirrored grid.
# Hover is transient. Scouting never selects a unit on the live battlefield.
func scout_focus(foes:Array) -> Vector2i:
	var mouse:Vector2=(game.cursor-sheet_origin)/sheet_scale
	if SCOUT_AREA.has_point(mouse):
		return Vector2i((mouse-SCOUT_AREA.position)/SCOUT_TILE)
	for i in foes.size():
		if _foe_row(i).has_point(mouse):return Grid.cell(foes[i].cell)
	return Grid.NONE

func _scout_tile(board,cell:Vector2i,box:Rect2) -> void:
	var kind:String=board.at(cell)
	var center:=box.get_center()
	var stamp:int={"M03":2,"M04":3,"M05":4}.get(board.map_id,1 if cell.x in [4,5] else 0)
	stamp={"meadow":6,"river":8,"wall":7,"bridge":5,"hill":1}.get(kind,stamp)
	var src:=Rect2(stamp%3*32,floori(stamp/3.)*32,32,32)
	var color:=Color("#a6acbe") if kind=="ground" else Color.WHITE
	draw_texture_rect_region(Pixels.sheet("tiles"),box,src,color)
	if cell.y>=5:draw_rect(box,Color(_team_ink(false),.18))
	match kind:
		"hill":
			for dy in [-3,4]:
				var p:=center+Vector2(0,dy)
				var steps:=PackedVector2Array([p+Vector2(-10,4),p+Vector2(0,-2),p+Vector2(10,4)])
				draw_polyline(steps,Color("#603d33"),6)
				draw_polyline(steps,Color("#fff2bb"),3)
		"barrel":
			chip(Rect2(center-Vector2(13,17),Vector2(26,34)),Color("#421d2a"))
			for offset in [-12,10]:rect(center.x-12,center.y+offset,24,3,Color("#d8a671"))
			glyph(46,center,12)
		"rune":
			diamond(center.x,center.y,16,DEEP)
			diamond(center.x,center.y,14,SKY)
			diamond(center.x,center.y,11,STORM)
			glyph(53,center,10)
		"bridge":
			for offset in [-11,0,11]:rect(box.position.x,center.y+offset,box.size.x,2,Color("#633e31"))
			for offset in [-17,15]:rect(center.x+offset,center.y-16,3,31,Color("#79422b"))
		"river":
			for offset in [-7,4]:
				rect(center.x-11+offset,center.y+offset,18,2,Color("#a8e6f4"))

func _scout_grid(key:String,foes:Array,hot:Vector2i) -> void:
	var board:=Grid.new(journey.encounter(key)[1],key=="N3" and state.flip)
	var origin:=SCOUT_AREA.position
	draw_rect(SCOUT_AREA.grow(3),DEEP)
	for x in 10:
		tx(char(65+x),origin.x+x*SCOUT_TILE.x,260,15,GOLD if x==hot.x else DIM,45,MID,1)
	for y in 8:
		tx(str(y+1),517,origin.y+y*SCOUT_TILE.y+26,15,GOLD if y==hot.y else DIM,32,MID,1)
		for x in 10:
			var cell:=Vector2i(x,y)
			var box:=Rect2(origin+Vector2(cell)*SCOUT_TILE,SCOUT_TILE).grow(-1)
			_scout_tile(board,cell,box)
	rim(Rect2(origin+Vector2(0,200),Vector2(460,120)),_team_ink(false),2)
	for foe in foes:
		var cell:=Grid.cell(foe.cell)
		var spot:=Rect2(origin+Vector2(cell)*SCOUT_TILE,SCOUT_TILE).grow(-1)
		var elite:bool=foe.elite
		draw_rect(spot,Color("#431d31bc"))
		rim(spot.grow(-1),GOLD if elite else _team_ink(true),2)
		faceplate(foe.code,spot.get_center(),18)
		if elite:glyph(48,spot.position+Vector2(6,4),10)
	if hot!=Grid.NONE:
		var tile:=Rect2(origin+Vector2(hot)*SCOUT_TILE,SCOUT_TILE)
		rim(tile.grow(-1),PAPER,3)
		var kind:=board.at(hot)
		tx(Grid.label(hot)+"  "+Grid.NAMES[kind]+"   ·   "+TERRAIN_TIPS[kind],530,622,16,GOLD,490,MID)
	else:
		tx("第 6～8 行可布阵    ·    悬停查看地形或敌军技能",530,622,16,TEAL,490,MID)

func _scout_roster(row:Array,key:String,foes:Array,hot:Vector2i) -> void:
	mark(Mark.PARTY,Vector2(1060,218),16)
	tx("上阵 %d 人"%row[3],1086,226,19,PAPER,140)
	coin(Vector2(1274,219),12)
	tx("胜利 +%d 金"%row[4] if row[4] else "终战",1302,226,19,GOLD,200)
	var alert:=Rect2(1043,245,458,44)
	chip(alert,Color("#3c2534"))
	rect(1043,249,3,36,_team_ink(true))
	tx("最早威胁    "+_threat(foes),1056,274,16,DANGER,435,0,1)
	var selected:=""
	for n in foes.size():
		var u:Dictionary=foes[n]
		var area:=_foe_row(n)
		var chosen:=Grid.cell(u.cell)==hot
		if chosen:selected=u.code
		chip(area,Color("#584635") if chosen else Color("#212943"))
		var pos:=area.position
		faceplate(u.code,pos+Vector2(23,20),18)
		tx(u.cell,pos.x+49,pos.y+27,15,GOLD if chosen else DIM,37,0,1)
		tx(("★ " if u.elite else "")+DB.name_of(u.code),pos.x+92,pos.y+27,16,GOLD if chosen or u.elite else PAPER,126)
	if selected:
		var stats:Array=Roster.STATS[selected]
		skill_icon(selected,"",Vector2(1060,316),16)
		tx(DB.name_of(selected)+"  ·  "+stats[8],1087,322,17,GOLD,403,0,1)
		wrap_text(stats[9],1044,355,452,16,PAPER,23,2)
	else:
		wrap_text(Voices.fork(state.act,key,row[6]),1044,327,455,17,PAPER,26,3)

func _scout() -> void:
	var i:int=game.scout_station
	_route(i)
	panel_box(498,115,1050,730)
	heading("本幕侦察    /    只读",537,173,26)
	button("close",1354,136,151,49,"返回",1)
	if i in [2,5]:
		var event:Array=DB.EVENTS[state.event] if i==2 else ["营地","恢复一颗火种，最多三颗","领取 5 金军饷"]
		var scene:=Rect2(536,210,971,214)
		landscape("camp",scene)
		wash(scene,Color(DEEP,.1),Color(NIGHT,.95))
		mark(i,Vector2(573,363),24)
		tx(event[0],615,371,24,PAPER,842,0,2)
		for n in 2:
			tx(_event_choice(event[1+n]),563,488+82*n,21,PAPER,900)
		rule(562,629,914)
		tx("也可以前往工坊，免费重铸一件装备。" if i==2 else "也可免费重铸一件装备。三项只选一项。",563,701,19,TEAL,910)
		return
	var key:String=journey.MARCH[i][game.scout_branch if i==1 else 0]
	var row:Array=journey.encounter(key)
	var foes:=DB.foes(key,state.flip,state.act)
	if i==1:
		for k in 2:
			var path:String=journey.MARCH[1][k]
			var used:bool=path in state.journey
			var skipped:bool=journey.MARCH[1][1-k] in state.journey
			var label:String=journey.encounter(path)[0]+(" · 已选" if used else " · 已放弃" if skipped else "")
			button("scout:1:"+str(k),869+k*220,137,204,46,label,1 if k==game.scout_branch else 3 if skipped else 0)
	tx(row[0]+"   /   "+DB.MAPS[row[1]]+("   ·   镜像" if key=="N3" and state.flip else ""),539,225,22,GOLD,483)
	scouted_cell=scout_focus(foes)
	_scout_grid(key,foes,scouted_cell)
	_scout_roster(row,key,foes,scouted_cell)
	rule(534,643,972)
	var choices:Array=state.candidates.get(key,[])
	if choices:
		for k in choices.size():
			var id:String=choices[k]
			var value:Array=game.profile.info(id)
			var x:=533+k*330
			var relic:=id in DB.RELICS
			wash(Rect2(x,659,315,165),Color(STORM,.85),Color(STORM,.12))
			item_icon(id,Vector2(x+32,691),24)
			tx(DB.name_of(id),x+70,686 if relic else 702,18,TEAL,235,0,1)
			if relic:tx(Voices.fit(id),x+70,714,15,GOLD,235)
			wrap_text(value[1],x+12,744,293,15,PAPER,21,4)
	else:
		var prize:="装备三选一" if i in [0,3] else "遗物三选一"
		var line:=prize+"   ·   候选到达后揭示"
		if i<state.stage:line=prize+"   ·   已经过此站"
		if not row[4]:line="击倒巨龙，至少一名正式团员生还。"
		mark(Mark.CHEST if row[4] else Mark.KEEP,Vector2(572,733),28)
		tx(line,632,740,20,TEAL,823)

func map_page() -> void:
	var backdrop: String=["M01","M03","M04"][state.act-1]
	if state.stage in [2,5]:backdrop="camp"
	elif state.stage!=1:backdrop=journey.encounter(journey.MARCH[state.stage][0])[1]
	vista(backdrop,.78)
	_banner(act_name()+"   /   路线")
	var stage: int=state.stage
	_route(stage)
	if state.history:
		button("records",1324,130,206,46,"远征战报",0,17,true,Mark.LETTER)
	var title: String=["整队出发","选择一条路","路边歇脚","深入腹地","多走一程？","扎营整备","最后的关口"][stage]
	tx(title,518,170,40,PAPER,-1,0,2)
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
				if i==1:coin(Vector2(x+151,396),29)
				else:insignia("I04",Vector2(x+151,396),35,TEAL)
			tx(["添一把火","领取军饷","免费重铸"][i],x,489,26,PAPER,307,MID,2)
			tx(["恢复 1 火种","获得 5 金","替换一件装备"][i],x,534,18,DIM,307,MID)
			var use: bool=[state.fire<3,true,journey.equipment().size()>0][i]
			button(["visit:heal","visit:pay","forge_list"][i],x+24,590,259,62,"选择" if use else ("火种已满" if i==0 else "无装备"),1,20,use)
	else:
		var options: Array=journey.MARCH[stage]
		for i in options.size():
			_encounter(options[i],518+518*i,210,494 if options.size()>1 else 1012,true)
		if stage==4:
			tx("余火 %d  ·  接受后不可撤回  ·  胜后仍可扎营"%state.fire,520,795,16,GOLD,555)
			button("visit:skip",1128,764,402,48,"绕过悬赏，直接去营地",0,17,true,Mark.CAMP)
		elif stage==1:
			tx("两条路通往同一处驿站。确认后无法改道。",519,795,17,DIM)

func _prize_badge(id:String,p:Vector2,hue:Color,glow:=0.) -> void:
	diamond(p.x,p.y,78,Color(hue,.18))
	diamond(p.x,p.y,75,DEEP)
	diamond(p.x,p.y,72,Color(hue,.56))
	diamond(p.x,p.y,70,Color("#171c36"))
	for sign_x in [-1,1]:
		var left:float=p.x+sign_x*93
		wash(Rect2(left if sign_x>0 else left-99,p.y,99,2),Color(hue,.63 if sign_x>0 else .02),Color(hue,.63 if sign_x<0 else .02),true)
		diamond(left,p.y,4,hue)
		diamond(left+sign_x*14,p.y,2,hue)
		for sign_y in [-1,1]:
			diamond(p.x+sign_x*62,p.y+sign_y*43,3,Color(hue,.52+glow*.39))
	item_icon(id,p,54+glow*3)

func _reward_card(id:String,i:int,forge:bool) -> void:
	var x:=115+466*i
	var relic:=id in DB.RELICS
	var info:Array=DB.RELICS[id] if relic else DB.ITEMS[id]
	var hue:=GOLD if relic else _team_ink(false)
	var compare:="prize_info:"+str(i)
	var take:=("recast:" if forge else "claim:")+str(i)
	var glow:=maxf(focus(take),focus(compare)) if not game.overlay else 0.
	panel_box(x,257,437,490)
	wash(Rect2(x+3,260,431,189),Color(hue,.12+glow*.10),Color(hue,0))
	rect(x+9,257,419,3,hue if glow>0 else Color(hue,.66))
	_prize_badge(id,Vector2(x+218,347),hue,glow)
	tx(id,x+26,302,15,DIM,73,0,1)
	tx(info[0],x+28,460,27,PAPER,230,0,2)
	tx("遗物  ·  "+info[2] if relic else "装备  ·  可拆卸",x+254,456,16,hue,154,END,1)
	rule(x+28,478,381)
	wrap_text(info[1],x+28,511,381,18,PAPER,26,3)
	if relic:
		tx(Voices.fit(id),x+28,595,16,GOLD,380)
	elif not forge:
		var available:int=journey.front().filter(func(u):return u.gear.size()<2 and id not in u.gear).size()
		tx("上阵团员中有 %d 人可直接穿戴"%available if available else "当前上阵团员需先调整装备",x+28,595,16,hue,380)
	else:
		tx("替换后交还原持有者" if state.reforge.id else "替换后放回行囊",x+28,595,16,hue,380)
	button(compare,x+29,613,379,43,"与持有物对照",3,16)
	button(take,x+29,670,379,56,"替换" if forge else "获得遗物" if relic else "收入行囊",1,20)

func choices_page() -> void:
	var forge:bool=game.page=="forge"
	vista("camp" if forge else journey.encounter()[1],.77)
	_banner(act_name()+"   /   "+("工坊" if forge else "战利品"))
	var choices:Array=state.forge if forge else state.candidates[state.node]
	mark(Mark.CHEST,Vector2(146,153),30)
	tx("重铸 · "+DB.name_of(state.reforge.item) if forge else "选择战利品",201,170,42,PAPER,-1,0,2)
	tx("保留原件也会消耗本次机会。" if forge else "本战已结算 +%s 金。任选一件，领取后自动保存。"%state.last.coins,117,218,18,PAPER,1200)
	for i in 3:_reward_card(choices[i],i,forge)
	if forge:
		button("recast:-1",640,786,320,57,"保留原件")
	else:
		tx("已持有    "+"   ·   ".join(state.relics.map(func(id):return DB.name_of(id))) if state.relics else "右上角可查看队伍与现有装备",117,814,17,DIM,1360)

func final_page() -> void:
	var win: bool=game.page=="won"
	var scene: String=("cover" if state.full else "M02") if win else "camp"
	vista("camp" if win else "cover",.79)
	panel_box(272,93,1056,712)
	var box:=Rect2(273,94,1054,271)
	landscape(scene,box,Vector2(.5,.04 if scene=="cover" else .60))
	wash(box,Color(NIGHT,.97),Color(NIGHT,0),true)
	wash(box,Color(NIGHT,.02),NIGHT)
	if win:cinders(815,104,412,218)
	flame(346,162)
	tx(act_name(),399,168,20,GOLD)
	tx(("山巅复燃" if state.full else "渡船灯火") if win else "火种熄灭",324,267,58,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(("火光越过山脊，修院钟楼与灰河的渡船依次回应。" if state.full else "石像的甲板崩落。河面上，渡船亮起了灯。") if win else "最后一粒火种熄灭了。可以回看这次远征，换一套战术再试。",327,323,21,PAPER,953)
	var squad: Array=journey.front()
	var gear:=0
	for u in squad:gear+=u.gear.size()
	var final_battle: Dictionary=state.history.back()
	var alive:=maxi(0,squad.size()-int(final_battle.casualties))
	rect(849,134,418,49,Color("#081c27df"))
	tx("末战生还 %d / %d    ·    携带 %d 件装备"%[alive,squad.size(),gear],855,166,16,PAPER,406,MID)
	var moment: int=-1
	var weight: int=-1
	for i in state.history.size():
		var battle: Dictionary=state.history[i]
		if not battle.has("moment"):continue
		var score: int=(4 if battle.moment[1].contains("拦截") else 0)+(2 if battle.node=="B" else 0)+int(battle.win)
		if score>=weight:
			moment=i
			weight=score
	if moment>=0:
		var sample: Array=state.history[moment].moment
		button("moment:"+str(moment),849,193,418,66,"第 %d 战 · "%(moment+1)+sample[1]+"  ›",1,16)
	rule(329,366,939)
	var won: int=state.history.filter(func(item):return item.win).size()
	var metrics: Array=[won,state.history.size()-won,state.fire,state.gold,state.seed]
	for i in metrics.size():
		var x:=327+167*i
		if i>0:rect(x-23,389,1,43,RULE)
		tx(["胜场","败退","火种","金币","种子"][i],x,418,17,DIM)
		tx(str(metrics[i]),x+55,421,25,GOLD if i>1 else (TEAL if i==0 else PAPER),203 if i==4 else 86,HORIZONTAL_ALIGNMENT_LEFT,1)
	var steps: Array=state.trail+[state.journey]
	var path: Array=[]
	for i in steps.size():
		var fork: String="N2A" if "N2A" in steps[i] else "N2B" if "N2B" in steps[i] else ""
		path.append(DB.TITLES[i]+(" · "+DB.encounter(i+1,fork)[0] if fork else "")+(" + 悬赏" if "X" in steps[i] else ""))
	tx("行程    "+"   /   ".join(path),327,485,18,PAPER,938)
	tx("阵容    "+"  /  ".join(journey.front().map(func(u):return DB.title(u))),327,533,18,DIM,938)
	tx("遗物    "+"  /  ".join(state.relics.map(func(r):return DB.name_of(r))),327,581,18,DIM,938)
	var worst: Dictionary=state.history[0]
	var formed:=-1
	var rescued:=-1
	for i in state.history.size():
		var entry: Dictionary=state.history[i]
		var army: Array=entry.input.army.filter(func(u):return u.code in DB.POOL)
		if formed<0 and entry.input.links and army.any(func(u):return u.get("star",1)>=2 or u.get("branch","")!=""):formed=i
		if rescued<0 and entry.win and i>0 and not state.history[i-1].win:rescued=i
		if entry.casualties>worst.casualties or (entry.casualties==worst.casualties and entry.tick>worst.tick):
			worst=entry
	var risky: int=state.history.find(worst)
	var highlights: Array=[]
	if formed>=0:highlights.append([formed,"formed","初成型 · 第 %d 战"%(formed+1)])
	if rescued>=0:highlights.append([rescued,"rescued","扳回一局 · 第 %d 战"%(rescued+1)])
	highlights.append([risky,"risk","最多减员 · 第 %d 战  %d 人"%[risky+1,worst.casualties] if worst.casualties else "耗时最长 · 第 %d 战"%(risky+1)])
	var width:=712.0/highlights.size()
	for i in highlights.size():
		var entry: Array=highlights[i]
		button("playback:%d:%s"%[entry[0],entry[1]],327+width*i,619,width-10,42,entry[2],1 if entry[1]!="risk" else 0,16)
	button("home",327,681,223,61,"返回标题")
	button("review",568,681,203,61,"回看末战")
	button("records",1050,619,218,42,"全部战斗")
	button("party",791,681,185,61,"队伍")
	button("same",995,681,270,61,"同种子再出发",2,20)
	var stamps:=PackedStringArray()
	for h in state.history:
		if h.has("keepsake"):
			var short_name: String=DB.EVENTS[h.keepsake][0].get_slice("　",0)
			stamps.append(short_name)
	var other: String=""
	if steps.size()>=2:
		if "N2A" in steps[1]:other="再走旧炼油场，试试引爆油桶。"
		elif "N2B" in steps[1]:other="再走双钟庭，试试分兵破沉默。"
	tx("纪念章    "+"  ·  ".join(stamps) if stamps else "同一种子也可以换一份委托。" if state.full else "独立演练",328,782,16,TEAL,514)
	tx(other,852,782,16,GOLD,412,END)

# Vector pictograms use a 48-unit design square so shop, roster and loot share the same marks.
func item_icon(id:String,p:Vector2,radius:float) -> void:
	glyph((20 if id in DB.RELICS else 0)+int(id.substr(1))-1,p,radius)

func insignia(id:String,p:Vector2,radius:float,c:Color) -> void:
	cartouche(p,radius,c)
	if id in DB.ITEMS or id in DB.RELICS:
		item_icon(id,p,radius*.96)
	elif id in Folio.BOOK:
		faceplate(id,p,radius*.94)
	else:
		glyph(47,p,radius*.96)
