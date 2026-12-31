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
func insignia(id:String,p:Vector2,radius:float,c:Color) -> void:
	cartouche(p,radius,c)
	if id in DB.ITEMS or id in DB.RELICS:
		glyph((20 if id in DB.RELICS else 0)+int(id.substr(1))-1,p,radius*.96)
	elif id in Folio.BOOK:
		# A directly cropped neutral pose keeps small roster icons crisp.
		var entry:Dictionary=Folio.BOOK[id]
		var rest:Array=entry.rest
		var start:=Vector2(Folio.cell(entry.row)*Folio.CELL)
		var area:=Rect2(start+Vector2(Folio.FOOT)+Vector2(rest[0],-rest[1]),Vector2(rest[2]-rest[0]+1,rest[3]+rest[1]+1))
		var half:=area.size*radius*.94/maxf(area.size.x,area.size.y)
		draw_texture_rect_region(Pixels.sheet("company"),Rect2((p-half).round(),(half*2).round()),area)
	else:
		glyph(47,p,radius*.96)
