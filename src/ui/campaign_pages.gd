extends "res://src/ui/illustration.gd"

const Voices=preload("res://src/run/voices.gd")
const Formation=preload("res://src/run/formation.gd")
const Advice=preload("res://src/run/advice.gd")
const DB=preload("res://src/core/chapter.gd")
const NODES=["风口驿道","分岔路","路边歇脚","灰栈桥腹地","炼油场悬赏","渡口营地","关税石像"]
const CAPTIONS=["前哨","岔路","事件","腹地","精英","营地","首领"]
const GILT=Color("#c39d5c")
const PANEL=Color("#0f2330f7")
const EDGE=Color("#49616a")
var state: Dictionary
var journey

func panel_box(x: float,y: float,w: float,h: float,c:=PANEL) -> void:
	var box:=Rect2(x,y,w,h)
	draw_rect(Rect2(x+3,y+6,w,h),Color("#030c1466"))
	wash(box,c.lightened(.022),c.darkened(.14))
	rim(box,EDGE)
	for end_x in [x,x+w-30]:
		rule(end_x,y,30,GOLD)
		rule(end_x,y+h-1,30,GILT)
	for end_x in [x,x+w-1]:
		rect(end_x,y,1,12,GILT)
		rect(end_x,y+h-12,1,12,GILT)

func heading(s: String,x: float,y: float,size:=26) -> void:
	diamond(x+6,y-size*0.36,5,GOLD)
	tx(s,x+24,y,size,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)

func _banner(subtitle: String, in_field:=false) -> void:
	wash(Rect2(0,0,1600,74),Color("#142936"),DEEP)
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
	tx("火种",732,45,16,DIM)
	if not resources:tx("未记录",788,45,16,DIM)
	for i in (3 if resources else 0):
		var x:=796+26*i
		var live: bool=resources.fire>i
		diamond(x,38,11,Color("#ff9a41") if live else DULL)
		diamond(x,38,8,Color("#af4325") if live else NIGHT)
		if live:diamond(x,39,5,Color("#ffedac"))
	coin(Vector2(909,38),12)
	tx("金币",928,45,15,DIM)
	tx(str(resources.get("gold","—")),965,46,23,GOLD,43,MID,1)
	tx("上阵",1032,45,16,DIM)
	tx("%d / %d"%[count,limit],1084,46,21,TEAL,84,MID,1)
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
	landscape("cover",Rect2(0,0,1600,900))
	wash(Rect2(0,0,812,900),Color("#041723e6"),Color("#05172700"),true)
	wash(Rect2(0,688,1600,212),Color("#05172700"),Color("#03121c7d"))
	cinders(514,390,610,503)
	cinders(964,0,224,158)
	cartouche(Vector2(124,126),41,GILT)
	flame(124,126)
	tx("渡 灰 河     ·     停 钟 夜     ·     复 燃",195,134,21,GOLD,354)
	tx("余烬远征",80,293,110,Color("#041420"),-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("余烬远征",79,288,110,Color("#ffe7b6"),-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rule(88,329,432,GILT)
	for x in [88,304,520]:diamond(x,329,5,GOLD)
	tx("带着三粒火种，去点亮山顶的烽台。",91,379,22,PAPER,428)
	var resume: Dictionary=game.resume_data
	var open: bool=resume and resume.phase not in ["won","lost"]
	if open:
		var scene: String=DB.TITLES[resume.act-1]
		button("continue",90,434,430,73,("继续演练    ·    " if game.resume_practice else "继续远征    ·    ")+scene,2,23)
		var legacy: String="    ·    旧版规则" if resume.rules in [game.Journey.LEGACY,game.Journey.PRIOR] else ""
		tx("火种 %s    /    %s 金    /    种子 %s%s"%[resume.fire,resume.gold,resume.seed,legacy],93,545,17,GOLD,428)
		button("begin",90,568,207,55,"新远征",0,19)
		button("drill",313,568,207,55,"战术演练",0,19)
	else:
		button("begin",90,434,430,73,"开始远征",2,25)
		button("drill",90,526,207,55,"战术演练",0,19)
		if resume:
			button("continue",313,526,207,55,"上局纪要",0,19)
		else:
			button("help",313,526,207,55,"操作说明",0,19)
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
	vista("camp",.49)
	panel_box(128,48,1344,804,Color("#0b1b27ef"))
	var selected: int=maxi(0,game.company)
	var full: bool=game.company>=0
	tx("三  幕  远  征    /    选择委托" if full else "独立演练    /    不影响远征，关闭游戏后清除",181,111,22,GOLD)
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
		var hue: Color=[TEAL,Color("#bdde80"),GOLD][selected]
		panel_box(x,296,400,254,Color("#1a3341"))
		wash(Rect2(x+1,297,398,130),Color(hue,.12),Color(hue,0))
		miniature(code,Vector2(x+76,374),58,hue)
		tx(DB.name_of(code),x+158,362,28,PAPER,219,HORIZONTAL_ALIGNMENT_LEFT,1)
		tx(DB.ROLES[code],x+158,401,18,hue,217)
		insignia(code,Vector2(x+32,454),16,GOLD)
		tx(Roster.STATS[code][8],x+60,461,19,GOLD,314)
		wrap_text(Roster.STATS[code][9],x+21,493,359,16,PAPER,22,3)
	tx("首店可以买两份盾卫契约，合成二星团员。" if not selected else "第一场悬赏保底为"+DB.name_of(DB.STARTERS[selected][0])+"，可在备战时改换悬赏。",184,591,18,TEAL)
	rule(185,637,1226)
	tx("远征种子",186,679,17,DIM)
	rect(185,694,222,54,DEEP)
	rim(Rect2(185,694,222,54),EDGE)
	tx(game.seed_text+"▏",198,730,24,PAPER,193)
	tx("用退格和数字键修改",186,785,15,DIM)
	button("random",426,695,141,52,"换一组")
	button("home",919,694,145,57,"返回",3)
	button("new",1085,689,325,67,"接受委托",2,23)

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

func _event_route() -> void:
	var info: Array=DB.EVENTS[state.event]
	var story: PackedStringArray=info[0].split("　")
	panel_box(540,268,478,356)
	heading(story[0],572,332)
	wrap_text(story[1],574,385,402,19,DIM,26)
	var offers: Array=info.slice(1)
	for k in 2:
		for code in ["U01","U02","I04","I11","I15","I19"]:
			if code in offers[k]:offers[k]=offers[k].replace(code,DB.name_of(code))
	wrap_text(offers[0],574,466,406,17,PAPER,27)
	wrap_text("或   "+offers[1],574,546,406,17,PAPER,27)
	panel_box(1044,268,478,356)
	heading("路边工坊",1076,337)
	wrap_text("带一件已有装备进工坊，在三件新装备中任选一件替换，或保留原件。",1076,407,397,19,DIM,36)
	button("event",540,652,478,57,"查看事件",2,20)
	button("forge_list",1044,652,478,57,"前往工坊",0,20,journey.equipment().size()>0)
	button("visit:pass",1160,740,244,46,"继续赶路",3)

func _route(stage: int) -> void:
	panel_box(49,115,425,730)
	landscape(["M02","M03","M05"][state.act-1],Rect2(50,116,423,149))
	wash(Rect2(50,116,423,149),Color(DEEP,.38),Color(NIGHT))
	tx(["灰河驿道","双钟修院","山顶铸炉"][state.act-1],85,187,37,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(act_name()+"    /    种子 "+str(state.seed),87,227,17,GOLD,353)
	for i in 7:
		var y:=301+i*77
		var here:=i==stage
		var passed: bool=i<state.stage
		var hue:=GOLD if here else (TEAL if passed else DULL)
		if i<6:rect(107,y,3,77,TEAL if passed else RULE)
		var hit:=Rect2(71,y-32,381,64)
		var id:="scout:"+str(i)
		buttons[id]=Rect2(sheet_origin+hit.position*sheet_scale,hit.size*sheet_scale)
		if here or buttons[id].has_point(game.cursor):
			wash(hit,Color(hue,.25),Color(hue,.055),true)
			rect(hit.position.x,hit.position.y,3,64,hue)
		var p:=Vector2(108,y)
		if here:
			var wave:=.5+.5*sin(motion_time*3.)
			draw_circle(p,26+3*wave,Color(GOLD,.45-.21*wave),false,1.6,true)
		cartouche(p,21,hue)
		if passed:
			draw_polyline(PackedVector2Array([p+Vector2(-9,0),p+Vector2(-3,6),p+Vector2(10,-7)]),hue,2.5,true)
		else:
			tx("0%d"%(i+1),84,y+6,15,hue,48,MID,1)
		var name: String=[DB.MAPS[journey.encounter("N1")[1]],"选择路线","路边歇脚",DB.MAPS[journey.encounter("N3")[1]],DB.MAPS[journey.encounter("X")[1]],"补给整备",journey.encounter("B")[0]][i]
		if i==1 and passed:
			name=journey.encounter("N2A" if "N2A" in state.journey else "N2B")[0]
		elif i==2:
			name=DB.EVENTS[state.event][0].split("　")[0]
		if i==4 and passed and "X" not in state.journey:
			name="绕过悬赏"
		tx(name,155,y+8,20,PAPER if here or passed else DIM,183,HORIZONTAL_ALIGNMENT_LEFT,1 if here else 0)
		tx("所在站" if i==state.stage and stage!=i else CAPTIONS[i],345,y+6,16,hue,84,END)
	rule(84,800,356)
	tx("点选沿途各站   ·   查看详情",82,831,16,TEAL,360,MID)

func _threat(foes: Array) -> String:
	var threat:=Advice.threat(foes)
	if "刃鸦" in threat:return "刃鸦  2 秒锁定，3 秒落地，3.4 秒突刺"
	return threat

func _encounter(key: String,x: int,y: int,w: int,act: bool) -> void:
	var row: Array=journey.encounter(key)
	var prefix:="scout:%d:%d"%[state.stage,int(key=="N2B")]
	var large:=w>600
	var h:=426
	var foes:=DB.foes(key,state.flip,state.act)
	panel_box(x,y,w,h)
	var box:=Rect2(x+1,y+1,w-2,139)
	landscape(row[1],box,Vector2(.5,.32 if row[1]=="M05" else .49))
	wash(box,Color(NIGHT,.06),Color(NIGHT,.98))
	wash(box,Color(DEEP,.66),Color(DEEP,0),true)
	tx(row[0]+"    /    "+DB.MAPS[row[1]],x+26,y+74,27,PAPER,w-180,HORIZONTAL_ALIGNMENT_LEFT,2)
	button(prefix+":map",x+w-143,y+26,118,43,"看地形",0,16)
	tx("上阵 8 人    ·    击倒巨龙，重燃烽火" if not row[4] else "上阵 %s 人    ·    胜利 +%s 金"%[row[3],row[4]],x+27,y+115,18,GOLD,w-54)
	wrap_text(Voices.fork(state.act,key,row[6]),x+27,y+162,w-54,18,PAPER,26,2)
	var names:=PackedStringArray()
	for foe in foes:
		names.append(DB.name_of(foe.code)+("★" if foe.elite else "")+" "+foe.cell)
	diamond(x+31,y+219,5,DANGER)
	tx("敌军 %d    /    "%foes.size()+_threat(foes),x+47,y+225,16,DANGER,w-74)
	# Keep each name and cell together even on eight-enemy forks with larger text.
	var columns:=5 if large else 4
	var slot: float=(w-51.0)/columns
	for i in names.size():
		tx(names[i],x+27+(i%columns)*slot,y+259+floori(float(i)/columns)*29,16,DIM,slot-5)
	rule(x+27,y+306,w-54)
	tx("胜利后任选一件" if row[4] else "终战   ·   至少一名正式团员生还",x+27,y+337,16,GOLD,w-54)
	var choices:=PackedStringArray()
	for item in state.candidates.get(key,[]):
		choices.append(DB.name_of(item))
	button(prefix,x+24,y+353,w-48,50,"  /  ".join(choices)+"   ›" if choices else "查看战场与终战目标   ›",1,17)
	if act:
		button("enter:"+key,x,y+445,w,62,"前往"+row[0] if key!="X" else "接受悬赏",2,21)

func _scout_grid(key: String,foes: Array) -> void:
	var row: Array=journey.encounter(key)
	var grid:=Grid.new(row[1],key=="N3" and state.flip)
	var marks:={"hill":"高","river":"水","barrel":"桶","meadow":"草","wall":"墙","bridge":"桥","rune":"阵"}
	for x in 10:
		tx(char(65+x),567+x*43,297,14,DIM,41,MID)
		for y in 8:
			if x==0:tx(str(y+1),537,326+y*35,14,DIM)
			var kind:=grid.at(Vector2i(x,y))
			var tint: Color={"river":Color("#224769"),"hill":Color("#5d4e2c"),"wall":DEEP,"barrel":Color("#653832"),"meadow":Color("#244335")}.get(kind,STORM)
			rect(567+x*43,305+y*35,41,33,tint)
			tx(marks.get(kind,""),567+x*43,328+y*35,13,DIM,41,MID)
	for foe in foes:
		var cell:=Grid.cell(foe.cell)
		var x:=567+cell.x*43
		var y:=305+cell.y*35
		rect(x,y,41,33,Color("#622f2a"))
		rim(Rect2(x,y,41,33),GOLD if foe.elite else DANGER)
		tx(foe.code,x,y+23,13,PAPER,41,MID)
	tx("红框为敌军    ·    金框为精英    ·    第 6～8 行可布阵",533,621,15,DIM,478)

func _scout() -> void:
	var i: int=game.scout_station
	_route(i)
	panel_box(498,115,1050,730)
	heading("本幕侦察    /    只读",543,178,27)
	button("close",1338,138,166,51,"返回",1)
	if i in [2,5]:
		var event: Array=DB.EVENTS[state.event] if i==2 else ["营地","恢复一颗火种，最多三颗","领取 5 金军饷"]
		tx(event[0],543,292,25,GOLD,932)
		for n in 2:tx(event[1+n],543,374+85*n,21,PAPER,932)
		tx("另可选择工坊，免费重铸一件装备。" if i==2 else "也可免费重铸一件装备。三项只选一项。",543,559,19,TEAL,910)
		return
	var key: String=journey.MARCH[i][game.scout_branch if i==1 else 0]
	var row: Array=journey.encounter(key)
	var foes:=DB.foes(key,state.flip,state.act)
	if i==1:
		for k in 2:
			button("scout:1:"+str(k),899+k*186,140,169,46,journey.encounter(["N2A","N2B"][k])[0],1 if k==game.scout_branch else 0)
	tx(row[0]+"    /    "+DB.MAPS[row[1]]+("   ·   镜像" if key=="N3" and state.flip else ""),541,243,24,GOLD,504)
	_scout_grid(key,foes)
	tx("上阵 %d 人   ·   "%row[3]+("胜利 +%d 金"%row[4] if row[4] else "终战"),1040,242,20,PAPER,450)
	tx("最早威胁   /   "+_threat(foes),1040,294,16,DANGER,454)
	wrap_text(Voices.fork(state.act,key,row[6]),1040,339,447,16,PAPER,26)
	for n in foes.size():
		var u: Dictionary=foes[n]
		tx(u.cell+"   "+DB.name_of(u.code),1040+(n%2)*224,428+floori(n/2.0)*37,16,GOLD if u.elite else DIM,215)
	rule(540,647,962)
	var choices: Array=state.candidates.get(key,[])
	if choices:
		for k in choices.size():
			var id: String=choices[k]
			var value: Array=game.profile.info(id)
			tx(DB.name_of(id),542+k*325,682,19,TEAL,300)
			if id in DB.RELICS:tx(Voices.fit(id),542+k*325,709,15,GOLD,298)
			wrap_text(value[1],542+k*325,737,298,15,PAPER,22,4)
	else:
		var prize:="装备三选一" if i in [0,3] else "遗物三选一"
		var line: String=prize+"   ·   候选到达后揭示"
		if i<state.stage:line=prize+"   ·   已经过此站"
		if not row[4]:line="击倒巨龙，至少一名正式团员生还。"
		tx(line,540,735,20,TEAL,933)

func map_page() -> void:
	var backdrop: String=["M01","M03","M04"][state.act-1]
	if state.stage in [2,5]:backdrop="camp"
	elif state.stage!=1:backdrop=journey.encounter(journey.MARCH[state.stage][0])[1]
	vista(backdrop,.77)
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
				if i==1:coin(Vector2(x+151,396),29)
				else:insignia("I04",Vector2(x+151,396),35,TEAL)
			tx(["添一把火","领取军饷","免费重铸"][i],x,489,26,PAPER,307,MID,2)
			tx(["恢复 1 火种","获得 5 金","替换一件装备"][i],x,534,18,DIM,307,MID)
			var use: bool=[state.fire<3,true,journey.equipment().size()>0][i]
			button(["visit:heal","visit:pay","forge_list"][i],x+24,590,259,62,"选择" if use else ("火种已满" if i==0 else "无装备"),1,20,use)
	else:
		var options: Array=journey.MARCH[stage]
		for i in options.size():
			_encounter(options[i],540+507*i,242,483 if options.size()>1 else 888,true)
		if stage==4:
			tx("余火 %d  ·  接受后不可撤回  ·  胜后仍可扎营"%state.fire,542,802,16,GOLD,488)
			button("visit:skip",1053,774,375,48,"绕过悬赏，直接去营地")
		elif stage==1:
			tx("两条路通往同一处驿站。确认后无法改道。",540,805,17,DIM)

func choices_page() -> void:
	vista("camp" if game.page=="forge" else journey.encounter()[1],.68)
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
		var hue:=GOLD if id in DB.RELICS else TEAL
		var p:=Vector2(x+76,390)
		wash(Rect2(x+1,311,435,151),Color(hue,.14),Color(hue,0))
		cartouche(p,50,hue)
		insignia(id,p,43,hue)
		tx(info[0],x+149,387,27,PAPER,260,HORIZONTAL_ALIGNMENT_LEFT,2)
		tx(("遗物 · 全队" if id in DB.RELICS else "装备 · 可拆卸")+"    "+id,x+149,423,16,DIM,268)
		if id in DB.RELICS:tx(Voices.fit(id),x+31,453,16,GOLD,378)
		rule(x+32,465,373)
		wrap_text(info[1],x+32,490,377,17,PAPER,25,3)
		button("prize_info:"+str(i),x+32,565,373,41,"与持有物对照",3,16)
		button(("recast:" if forge else "claim:")+str(i),x+32,622,373,62,"替换" if forge else "获得遗物" if id in DB.RELICS else "收入行囊",1,20)
	if forge:
		button("recast:-1",640,762,320,52,"保留原件")
	else:
		tx("已持有    "+"   ·   ".join(state.relics.map(func(id):return DB.name_of(id))) if state.relics else "右上角可查看队伍与现有装备",117,782,17,DIM)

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
