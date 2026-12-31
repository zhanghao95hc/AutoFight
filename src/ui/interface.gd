extends "res://src/ui/battlefield.gd"

const X := 1253
const W := 318

func _draw() -> void:
	if game.sim==null:
		return
	buttons.clear()
	draw_field()
	_header()
	_side()
	_footer()
	_prompts()
	if game.overlay!="":
		buttons.clear()
		rect(0,0,1600,900,Color("#04131cd8"))
		if game.overlay=="help":
			_help()
		else:
			_log()
	var hit:=action_at(game.cursor)
	if hit!=hovered:
		hovered=hit
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)

func _header() -> void:
	rect(0,0,1600,79,Color("#0c191ef9"))
	rule(0,78,1600,Color("#997744"))
	flame(47,39)
	tx("余烬远征",83,50,32,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	rect(248,19,1,40,RULE)
	tx("第一幕",273,32,15,DIM)
	tx("渡灰河",272,59,20,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	for i in 4:
		var x:=401+i*164
		var stage: Dictionary=Roster.SCENES[i]
		var r:=Rect2(x,1,156,76)
		buttons["stage:"+str(i)]=r
		var active: bool=game.scenario==i
		if active or r.has_point(game.cursor):
			draw_rect(r,Color("#273536") if active else STORM)
		if active:
			rect(x,75,156,3,GOLD)
			diamond(x+78,75,5,GOLD)
		tx(stage.tag,x,29,14,GOLD if active else DULL,156,MID)
		tx(stage.name,x,56,21,PAPER if active else DIM,156,MID,1 if active else 0)
	var a:=0
	var b:=0
	for u in game.sim.units:
		if u.hp>0:
			if u.enemy:
				b+=1
			else:
				a+=1
	tx("我方",1108,45,17,DIM)
	tx(str(a),1157,49,26,TEAL,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	draw_line(Vector2(1201,50),Vector2(1213,29),DULL,1.5,true)
	tx(str(b),1233,49,26,DANGER,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("敌军",1267,45,17,DIM)
	button("help",1455,20,116,39,"操作说明",3,16)

func _battle_badge(_u,p: Vector2,c: Color) -> void:
	emblem(p,26,c)

func _side() -> void:
	var b = game.sim
	var u = b.unit(game.selected)
	var ready: bool=game.phase=="ready"
	wash(Rect2(1226,74,374,740),Color("#112935"),DEEP)
	rect(1226,74,1,740,Color("#8c774e"))
	var header := "战术部署" if ready else ("战斗结束" if game.phase=="done" else "交战中")
	if game.clock.paused:
		header="对照结果" if game.checkpoint else "已暂停"
	elif game.phase=="intro":
		header="出征"
	diamond(X+6,116,6,GOLD)
	tx(header,X+23,125,24,PAPER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	var seconds: float=(1500-b.tick)/20.0
	tx("剩余  %02d:%02d"%[int(ceil(seconds)/60.0),ceili(seconds)%60],X,123,18,DANGER if seconds<=20 else DIM,W,END)
	rule(X,145,W)
	var actor=game.table.pieces[u.id]
	var live:bool=game.phase=="battle" and u.hp>0 and not u.stopped and u.stun<=b.tick
	var winding:bool=live and actor.wind>=0.
	var flying:bool=winding and Skill.flight(u,game.sim_time)>=0.
	var released:bool=live and actor.release_age>=0. and actor.release_age<Skill.SPAN
	var auto_hit:bool=live and not winding and not released and (u.act=="attack" or actor.swing_type=="attack" and game.sim_time-actor.last_swing<4.)
	var color := _team_ink(u.enemy)
	wash(Rect2(1227,146,373,88),Color(color,.13),Color(color,0),true)
	_battle_badge(u,Vector2(X+27,191),color)
	tx(u.title,X+73,189,26,PAPER,166,HORIZONTAL_ALIGNMENT_LEFT,1)
	if winding or released or auto_hit:
		var tone:=DIM if auto_hit else GOLD
		var badge:=Rect2(X+242,161,76,32)
		chip(badge,tone,4)
		chip(badge.grow(-1.5),Color("#202a42") if auto_hit else Color("#503421"),3)
		tx("普攻" if auto_hit else "飞行" if flying else "蓄力" if winding else "释放" if actor.frame_index in [18,20] else "收势",X+244,183,16,tone,72,MID,1)
	tx(("敌军" if u.enemy else "我方")+" · "+Kit.NAMES[Kit.badge(u.code)],X+70,221,15,color,136)
	tx(Grid.label(u.pos)+"   "+Grid.NAMES[b.grid.at(u.pos)],X+201,221,16,DIM,117,END)
	var s: int=u.shield()
	tx("生命",X,257,16,DIM)
	tx("%d / %d"%[u.hp,u.max_hp],X+53,257,18,PAPER,155 if s else 262)
	if s:
		tx("护盾 +%d"%s,X+208,257,16,GOLD,110,END)
	meter(X,266,W,12,float(u.hp)/u.max_hp,color)
	if u.cap:
		tx("法力",X,304,16,DIM)
		tx("%d / %d"%[u.mp,u.cap],X+53,304,17,SKY,94)
		meter(X+150,294,168,8,float(u.mp)/u.cap,SKY)
	else:
		tx("召唤单位  ·  自动行动" if u.derived else "敌方依据战斗时间行动",X,304,16,DIM)
	var r: int=b.grid.radius(u.pos,u.reach)
	var stats: Array=[u.atk,u.armor,r,"%.2f"%[u.period/20.0]]
	for j in 4:
		var left:=X+81*j
		tx(["攻击","护甲","射程","间隔 / 秒"][j],left,346,15,DIM,74,MID)
		tx(str(stats[j]),left,376,22,GOLD if j==2 and r>u.reach else PAPER,74,MID,1)
		if j<3:
			rect(left+77,332,1,44,RULE)
	var hot_skill:=winding or released
	var hue:=Skill.hue(u.code)
	var box:=Rect2(X-8,391,W+16,120)
	chip(box,Color(hue,.75) if hot_skill else RULE,5)
	chip(box.grow(-1.5),Color("#181f37"),4)
	wash(Rect2(X-6,393,W+12,45),Color(hue,.24 if hot_skill else .08),Color(hue,.0),true)
	var wings:bool=released and u.code=="B03" and actor.swing_type=="wing"
	skill_icon("wing" if wings else u.code,u.branch,Vector2(X+20,416),20)
	var title:String="翼击" if wings else Roster.STATS[u.code][8]
	tx(title,X+51,424,20,hue,120,HORIZONTAL_ALIGNMENT_LEFT,1)
	var state_text:String="敌方行动" if u.enemy else "召唤能力" if u.derived else ["","一星技能","二星技能","三星技能"][clampi(u.star,1,3)]
	if flying:state_text="弹道飞行中"
	elif winding:
		state_text="蓄力中" if actor.charge>0. else "还需 %.2f 秒"%maxf(0.,(u.due-game.sim_time)*.05)
	elif released:state_text="技能释放" if actor.frame_index in [18,20] else "收势中"
	tx(state_text,X+170,423,15,GOLD if hot_skill else DIM,146,END)
	if winding:
		meter(X+51,431,W-53,6,actor.wind,GOLD)
	elif released:
		rect(X+51,432,W-53,2,Color(hue,1.-actor.release_age/Skill.SPAN))
	else:rule(X+51,432,W-53,RULE)
	var description:String="挥翼扫击 2 格内的目标。\n命中后尝试击退 1 格。" if wings else Roster.STATS[u.code][9]
	wrap_text(description,X,457,W,16,PAPER,21,3)
	if ready:
		_orders(u)
	else:
		_report(u)
	rule(X,648,W)
	if ready:
		tx("战场情报",X,684,19,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
		tx("铁誓  ·  已激活" if b.oath else "",X,683,15,TEAL,W,END)
		wrap_text(Roster.SCENES[game.scenario].tip,X,715,W,17,PAPER,26)
		if b.drill:
			tx("本次只改盾卫指令",X,788,15,DIM)
		else:
			tx("拖动己方棋子   ·   可交换站位",X,788,15,DIM)
	else:
		_feed()

func _orders(u) -> void:
	if game.sim.drill:
		tx("盾卫指令",X,539,17,DIM)
		var cmd: String=game.sim.unit(1).cmd
		button("cmd:C01",X,555,151,44,"坚守此处",1 if cmd=="C01" else 0)
		button("cmd:C05",X+162,555,156,44,"护卫弩手",1 if cmd=="C05" else 0)
		tx("两次演练的棋子、位置与数值相同",X,628,15,DIM)
	elif u.enemy:
		tx("敌方目标",X,542,18,DIM)
		var v=game.sim.lock_target(u) if u.code=="E04" else game.sim.unit(game.plans.get(u.id,{}).get("focus",0))
		if v:
			tx("预计锁定  "+v.title+"   ·   "+Grid.label(v.pos),X,580,21,DANGER)
		else:
			tx("等待可见目标",X,580,18,DIM)
		tx("选择己方团员下达指令",X,620,16,DIM)
	else:
		tx("选择被护者" if game.choosing else "战术指令",X,539,17,DIM)
		if u.cmd=="C05":
			tx("保护 "+game.sim.unit(u.ward).title,X,539,16,TEAL,W,END)
		var commands: Array=Roster.COMMANDS.keys()
		for j in 3:
			var id: String=commands[j]
			button("cmd:"+id,X+j*109,553,100,42,Roster.COMMANDS[id],1 if id==("C05" if game.choosing else u.cmd) else 0)
		if game.choosing:
			var x:=X
			for v in game.sim.units:
				if v.id!=u.id and not v.enemy:
					button("ward:"+str(v.id),x,604,100,34,v.title,0,16)
					x+=109
		else:
			tx({"C00":"自动选择易于接敌的目标","C01":"留在开战位置周围 1 格内","C05":"贴身拦截，眩晕入侵者 1 秒"}[u.cmd],X,626,16,DIM)

func _report(u) -> void:
	tx("作战记录",X,542,17,DIM)
	var cmd: String=Roster.COMMANDS[u.cmd]
	if u.cmd=="C05":
		cmd+=" "+game.sim.unit(u.ward).title
	tx("停钟" if u.stopped else "阵亡" if u.hp<=0 else cmd,X,542,16,TEAL if u.hp>0 else DANGER,W,END)
	tx("伤害  %d"%u.damage,X,582,17,PAPER,117)
	tx("治疗  %d"%u.healed,X+122,582,17,PAPER,112)
	tx("击杀  %d"%u.kills,X+239,582,17,PAPER,79,END)
	var status := "待命"
	if u.stopped:
		status="停钟    %.2f 秒"%((u.stopped-game.sim.tick)/20.0)
	elif u.hp==0:
		status="%.2f 秒阵亡"%(u.death/20.0)
	elif game.phase=="done":
		status="存活至终局"
	elif game.sim.tick<u.stun:
		status="眩晕中"
	elif u.act!="":
		status=game.sim.action_title(u.act)
		if game.sim.alive(u.target) and u.target!=u.id:
			status+=" → "+game.sim.unit(u.target).title
	elif game.table.pieces[u.id].release_age>=0.:
		status="技能出手" if game.table.pieces[u.id].frame_index in [18,20] else "技能收势"
	elif u.focus and game.sim.alive(u.focus):
		status="锁定 "+game.sim.unit(u.focus).title
	tx(status,X,622,17,GOLD,W)

# Fold only consecutive victims of the same release in the four-line HUD.
# The full log and the replay keep the unmodified, per-target events.
static func volley(events:Array,i:int) -> Vector2i:
	var last:Dictionary=events[i]
	var begin:=i
	var total:int=last.amount
	while begin>0:
		var e:Dictionary=events[begin-1]
		if e.tick!=last.tick or e.key!="hit" or e.src!=last.src or e.skill!=last.skill or e.get("parent",0)!=last.get("parent",0):break
		begin-=1
		total+=e.amount
	return Vector2i(i-begin+1,total)

func _feed() -> void:
	var b=game.sim
	tx("战斗事件",X,681,18,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
	tx("%.2f 秒"%(b.tick*0.05),X,681,16,DIM,W,END)
	var count:=0
	var skip:=0
	for i in range(b.events.size()-1,-1,-1):
		if skip>0:
			skip-=1
			continue
		var e: Dictionary=b.events[i]
		if e.key not in ["land","cast","hit","guard","cancel","shield","death","end","alert","lock","warning","avoid","control","heal"]:
			continue
		if game.checkpoint and e.key=="hit" and e.skill!="stab":
			continue
		tx("%.2f"%(e.tick*0.05),X,712+count*27,14,DIM,46)
		var col:=GOLD if e.key in ["guard","cancel","end"] else DANGER if e.key in ["death","warning","alert","lock"] else TEAL if e.key in ["heal","shield","avoid"] else PAPER
		var special:bool=e.key in ["hit","shield","cast"] and e.skill in Skill.BADGE
		if special:
			var owner=b.unit(e.src)
			var branch:String=owner.branch if owner else ""
			skill_icon(e.skill,branch,Vector2(X+61,706+count*27),11,false)
			var message:String=e.msg
			if e.key=="hit" and owner:
				var group:=volley(b.events,i)
				if group.x>1:
					skip=group.x-1
					var name_text:String={"wing":"翼击","west":"钟摆","breath":"龙息","smash":"砸地"}.get(e.skill,b.action_title(e.skill))
					message="%s·%s  %d 击  −%d"%[owner.title,name_text,group.x,group.y]
			tx(message,X+76,712+count*27,15,GOLD if e.key=="cast" else PAPER,W-76)
		else:
			tx(e.msg,X+51,712+count*27,15,col,W-51)
		count+=1
		if count==4:
			break

func _footer() -> void:
	var ready: bool=game.phase=="ready"
	rect(0,814,1600,86,Color("#0b191ffa"))
	rule(0,814,1600,Color("#766342"))
	button("turn:-1",24,836,48,42,"Q")
	button("camera",80,836,100,42,"复位视角",3,16)
	button("turn:1",188,836,48,42,"E")
	button("preview",256,836,124,42,"战术预览",1 if game.preview else 0,16)
	button("log",393,836,120,42,"战斗记录",0,16)
	tx("战斗速度",579,864,16,DIM)
	for i in 4:
		var speed: float=game.SPEEDS[i]
		button("speed:"+str(i),665+75*i,836,68,42,["0.5×","1×","2×","4×"][i],1 if speed==game.clock.speed else 3)
	if ready:
		button("reset",1057,836,145,42,"重置阵型" if not game.sim.drill else "重置指令",0)
	elif game.phase=="done":
		button("reset",1057,836,145,42,"初始阵型",0)
	else:
		button("back",1057,836,145,42,"返回布阵",0)
	var title: String={"ready":"敲钟开战","intro":"跳过出征","battle":"继续战斗" if game.clock.paused else "暂停战斗","done":"重新布阵"}[game.phase]
	if game.sim.drill and ready:
		title="开始演练"
	button("primary",X,829,W,56,title,2,22)

func _prompts() -> void:
	var b=game.sim
	if game.checkpoint:
		rect(32,111,371,235,Color("#0e1224f6"))
		rim(Rect2(32,111,371,235),GOLD)
		tx("第三秒  ·  3.40 秒定格",54,151,21,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,1)
		for i in 2:
			var cmd:= "C01" if i==0 else "C05"
			var current: bool=game.last_command==cmd
			var info: Array=game.comparison.get(cmd,[])
			tx(["坚守","护卫"][i],54,194+i*35,18,TEAL if current else DIM)
			tx("弩手生命 %d    护盾 %d"%info if info else "尚未演练",119,194+i*35,18,PAPER if current else DIM)
		tx("拦截成功，突刺取消" if game.last_command=="C05" else "突刺命中，先消耗护盾",54,262,16,DIM)
		button("compare",54,280,326,44,"切换"+("护卫" if game.last_command=="C01" else "坚守")+"再试",1)
	elif game.phase=="done":
		rect(35,115,344,278,Color("#0c1a21f4"))
		rim(Rect2(35,115,344,278),GOLD)
		var win: bool=b.outcome=="win"
		tx("战斗胜利" if win else "战斗失利",58,166,30,GOLD if win else DANGER,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
		tx("%.2f 秒"%(b.tick*0.05),236,166,18,DIM,115,END)
		rule(58,183,293)
		var i:=0
		for u in b.units:
			if u.enemy:
				continue
			var y:=216+i*34
			tx(u.title,58,y,17,PAPER)
			tx("伤害 %d"%u.damage,125,y,16,DIM)
			tx("生命 %d"%u.hp if u.hp else "阵亡",226,y,16,TEAL if u.hp else DANGER,125,END)
			i+=1
		tx("可查看战斗记录或调整阵型再战",58,368,16,DIM)
	elif game.phase=="intro":
		rect(435,98,366,49,Color("#0b1a21ee"))
		tx("刃鸦即将落地" if b.drill else "出   征",435,131,23,GOLD,366,MID,2)
	elif game.phase=="battle" and game.clock.paused:
		rect(511,98,210,44,Color("#0a181eee"))
		tx("战斗暂停",511,127,20,GOLD,210,MID)
	elif b.tick>=1100:
		rect(445,97,340,45,Color("#3b1218e6"))
		tx("残火 · 每秒损失 4% 最大生命" if b.tick>=1200 else "%.1f 秒后进入残火"%((1200-b.tick)/20.0),445,128,19,DANGER,340,MID)
	if game.notice_sec>0 or game.choosing:
		rect(369,743,493,50,Color("#091b20ed"))
		tx(game.notice if game.notice_sec>0 else "点选另一名己方团员作为护卫对象",369,776,18,PAPER,493,MID)
	if game.hover_cell!=Grid.NONE and not game.choosing:
		var p: Vector2i=game.hover_cell
		var c: String=Grid.NAMES[b.grid.at(p)]
		var tip: String={"hill":"远程普攻 +1","river":"步行耗时翻倍","meadow":"开场隐蔽","bridge":"正常通行"}.get(b.grid.at(p),"")
		var w:=256 if tip else 122
		rect(22,755,w,40,Color("#12162bee"))
		tx(Grid.label(p)+"   "+c+"  "+tip,38,781,16,PAPER)

func _help() -> void:
	rect(345,97,910,704,NIGHT)
	rim(Rect2(345,97,910,704),GOLD)
	tx("远征手册",393,158,31,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	button("close",1095,120,122,47,"关闭",0)
	var lines: Array=[
		["目标","在 75 秒内消灭敌军。第 61 秒起，双方每秒损失 4% 最大生命。"],
		["布阵","拖动蓝色棋子到第 6～8 行，或选人后点空格。拖到队友脚下即可交换。"],
		["下令","自主接敌，坚守原地 1 格范围，护卫则拦截靠近同伴的敌人。"],
		["地形","高地增加远程普攻射程。入水移动慢一倍。草丛提供开场隐蔽。"],
		["演练","选择「第三秒」固定阵型，分别试用坚守和护卫，在落地后比较结果。"],
		["观察","按住 Tab 查看射程和目标。战术预览显示将要走的前两步。"],
		["战斗","回车开战。空格切换预览或暂停。数字 1～4 调速，L 打开战斗记录。"],
		["视角","Q / E 旋转，滚轮缩放，中键拖动，R 复位，F11 切换全屏。"],
		["返回","右键取消选择。Esc 关闭详情或暂停。返回布阵会保留本场的站位和命令。"]]
	for i in lines.size():
		var y:=226+i*63
		rule(391,y-38,814)
		tx(lines[i][0],393,y,19,TEAL)
		tx(lines[i][1],498,y,17,PAPER)

func _log() -> void:
	var b=game.sim
	rect(250,64,1100,772,NIGHT)
	rim(Rect2(250,64,1100,772),GOLD)
	tx("战斗记录",292,122,30,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx("第 %d 步    /    %.2f 秒"%[b.tick,b.tick/20.0],501,121,18,DIM)
	button("close",1197,91,114,42,"关闭")
	var rows: Array=[]
	for e in b.events:
		if game.filter==0 and e.key in ["move","focus","windup"]:
			continue
		if game.filter==2 and e.src!=game.selected and e.dst!=game.selected:
			continue
		rows.append(e)
	max_scroll=maxi(0,rows.size()-14)
	game.scroll=clampi(game.scroll,0,max_scroll)
	for i in 3:
		button("filter:"+str(i),292+i*172,153,158,40,["关键事件","全部事件",b.unit(game.selected).title+"相关"][i],1 if game.filter==i else 0)
	tx("共 %d 条"%rows.size(),1030,181,17,DIM,278,END)
	for i in 14:
		var n: int=rows.size()-1-i-game.scroll
		if n<0:
			break
		var e: Dictionary=rows[n]
		var y:=239+37*i
		rule(292,y-25,1014)
		tx("%6.2f 秒"%(e.tick/20.0),286,y,16,DIM,102,END)
		tx(e.msg,431,y,17,GOLD if e.key in ["guard","cancel","death","land","end"] else PAPER,443 if e.key=="hit" else 863)
		if e.key=="hit":
			tx("生命 %d → %d    护盾 %d → %d    吸收 %d"%[e.before,e.after,e.shield_before,e.shield_after,e.absorbed],891,y,16,TEAL,411,END)
	tx("最新事件在上方   ·   滚轮翻阅",294,793,16,DIM)
	button("scroll:-12",1020,762,132,43,"较新事件",0,16,game.scroll>0)
	button("scroll:12",1174,762,132,43,"较早事件",0,16,game.scroll<max_scroll)
