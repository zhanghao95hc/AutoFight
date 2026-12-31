extends "res://src/ui/campaign_pages.gd"

var miniatures: Array[Portrait]=[]
const ACTIONS=["待机","行进","普攻","技能","受击","退场"]
var showing_action:=false
var actor_motion:=3
var actor_tick:=0.
var actor_playing:=true
var actor_slow:=false

func actor_action(arg:String) -> void:
	if game.overlay!="atlas" or game.tab_index not in [0,1,4,5]:return
	var id:String=game.profile.catalog[game.tab_index][game.atlas_index]
	if not game.profile.found.has(id):return
	match arg:
		"open":
			showing_action=true
			actor_slow=false
			actor_motion=3
			actor_tick=0.
			actor_playing=true
		"play":actor_playing=not actor_playing
		"speed":actor_slow=not actor_slow
		"step":
			actor_playing=false
			actor_tick=fmod(floorf(actor_tick)+1.,Portrait.DURATIONS[actor_motion])
		_:
			if not arg.is_valid_int() or int(arg)<0 or int(arg)>=ACTIONS.size():return
			if int(arg)==1 and id.begins_with("B"):return
			actor_motion=int(arg)
			actor_tick=0.
			actor_playing=true
	queue_redraw()

func update_gallery(dt: float) -> void:
	update_motion(dt,game.profile.prefs.calm)
	var lineup: Array=[]
	if game.page=="contract":
		lineup=DB.STARTERS[maxi(0,game.company)]
	elif game.page=="field" and game.phase=="ready" and not game.official:
		lineup=game.run.s.shop
	update_recruits(lineup)
	var ids: Array=[]
	if game.overlay=="atlas" and game.tab_index in [0,1,4,5]:
		var id: String=game.profile.catalog[game.tab_index][game.atlas_index]
		if id in game.profile.found:ids=[id]
	elif game.overlay=="merge" and "id" in game.pending:
		var hero: Dictionary=game.run.find(game.pending.id)
		if hero and hero.star==1:ids=[hero.code+"A",hero.code+"B"]
	if game.overlay!="atlas" or ids.is_empty():showing_action=false
	while miniatures.size()>ids.size():miniatures.pop_back().queue_free()
	for i in ids.size():
		if miniatures.size()==i:
			var instance:=Portrait.new()
			add_child(instance)
			miniatures.append(instance)
		miniatures[i].show_model(ids[i])
		miniatures[i].figure.calm=game.profile.prefs.calm
		var target:=Vector2i(510,510) if showing_action else Vector2i(300,300)
		if miniatures[i].size!=target:miniatures[i].size=target
		if showing_action:
			if actor_playing:
				actor_tick=fmod(actor_tick+dt*(10. if actor_slow else 20.),Portrait.DURATIONS[actor_motion])
			miniatures[i].preview(actor_motion,actor_tick,game.profile.prefs.colors)
		else:miniatures[i].pose(dt)

func portrait_or_icon(idx: int,id: String,point: Vector2,radius: float,c: Color) -> void:
	if idx>=miniatures.size() or miniatures[idx].code!=id:
		insignia(id,point,radius,c)
		return
	cartouche(point,radius,c)
	var pad:=Vector2.ONE*radius*1.22
	draw_texture_rect(miniatures[idx].get_texture(),Rect2(point-pad,pad*2),false)

func _window(title: String,sub: String="") -> void:
	panel_box(234,94,1132,715,Color("#171c35fc"))
	tx(title,286,168,34,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,2)
	tx(sub,288,208,17,DIM,1000)
	button("close",1191,131,123,47,"关闭",0)
	rule(286,235,1028)

func _settings() -> void:
	var cfg=game.profile
	var tab: int=game.tab_index
	_window("游戏设置",cfg.warning if cfg.warning else "更改即时生效，独立于远征存档。按键冲突时自动互换。")
	for i in 3:
		button("settings_tab:%d"%i,286+i*204,252,190,46,["画面与辅助","声音","快捷键"][i],1 if tab==i else 0)
	button("defaults",1126,252,188,46,"恢复默认",3)
	if tab==0:
		_range_option("scale","界面缩放",286,321)
		_range_option("font","文字大小",810,321)
		var ids:=["shake","calm","numbers","slow","colors","coords","tips"]
		var labels:=["镜头震动","减弱闪光","伤害与治疗数字","预警时降至 1×","色觉辅助","常显棋盘坐标","新手提示"]
		for i in ids.size():
			var enabled: bool=cfg.prefs[ids[i]]
			var x: int=286+524*(i%2)
			var y:=407+83*floori(i/2.0)
			rule(x,y-8,498)
			tx(labels[i],x+4,y+34,19,PAPER,328)
			button("toggle:"+ids[i],x+352,y,146,52,"开启" if enabled else "关闭",1 if enabled else 3)
		button("fullscreen",810,656,498,52,"切换全屏 / 窗口")
		button("quality",286,726,300,48,"画质    /    "+("低负载" if cfg.prefs.low else "标准"),1 if cfg.prefs.low else 0,17)
		for i in 4:
			button("resolution:"+str(i),598+i*179,726,168,48,["1280×720","1600×900","1920×1080","2560×1440"][i],3,16)
	elif tab==1:
		for i in 5:
			_range_option(["master","music","ambience","combat","ui"][i],["总音量","音乐","环境","战斗","界面"][i],286,320+i*82,true)
		tx("战报会降低音乐和环境声。拖动回放进度条时不会补播之前的音效。",286,764,16,DIM)
	else:
		for i in cfg.keys.size():
			var x: int=286+524*(i%2)
			var y:=322+58*floori(i/2.0)
			var picking: bool=game.bind_key==i
			tx(cfg.LABELS[i],x,y+30,17,PAPER,273)
			button("bind:%d"%i,x+276,y,222,43,"请按新键" if picking else OS.get_keycode_string(cfg.keys[i]),2 if picking else 0)
		tx("选择一项后按下新键。Esc 取消，右键或 Esc 始终可以返回。",286,764,16,DIM)

func _range_option(id: String,label: String,x: int,y: int,wide:=false) -> void:
	var v: int=game.profile.prefs[id]
	var off:=520 if wide else 0
	var step:=5 if wide else 10
	tx(label,x+4,y+36,19,PAPER,182)
	if wide:
		meter(x+179,y+24,488,8,v/100.0,TEAL)
		diamond(x+179+4.88*v,y+28,7,GOLD)
	button("adjust:"+id+":-"+str(step),x+192+off,y,70,55,"−",0,23,v>(0 if wide else 90))
	tx("%d%%"%v,x+262+off,y+37,21,GOLD,164,MID,1)
	button("adjust:"+id+":"+str(step),x+428+off,y,70,55,"＋",0,21,v<(100 if wide else 130))

func _actor_view(id:String) -> void:
	var profile=game.profile
	var info:Array=profile.info(id)
	var enemy:=id.begins_with("E") or id.begins_with("B")
	var color:=DANGER if enemy else TEAL
	var boss:=id.begins_with("B")
	panel_box(234,94,1132,715,Color("#161c32fc"))
	tx("棋子动作",286,169,33,GOLD,236,0,2)
	tx(id,545,167,18,DIM,110)
	rule(644,158,419,Color(GILT,.46))
	diamond(644,158,4,GILT)
	button("close",1106,130,209,50,"‹ 返回图鉴")
	var scene:=Rect2(286,205,526,518)
	landscape("M05" if boss else "M03" if enemy else "camp",scene)
	wash(scene,Color(DEEP,.25),Color(DEEP,.94))
	draw_rect(scene,Color(GILT,.76),false,2)
	for dx in [-1,1]:
		for dy in [-1,1]:
			var corner:=scene.get_center()+scene.size*.5*Vector2(dx,dy)
			draw_line(corner,corner-Vector2(dx*24,0),GOLD,3)
			draw_line(corner,corner-Vector2(0,dy*24),GOLD,3)
			diamond(corner.x-dx*8,corner.y-dy*8,3,GOLD)
	if miniatures.size() and miniatures[0].code==id:
		draw_texture_rect(miniatures[0].get_texture(),Rect2(294,210,510,510),false)
	tx(profile.title(id),855,257,35,PAPER,451,0,2)
	tx(info[0],856,305,18,color,450)
	wrap_text(info[1],856,353,448,17,PAPER,27,4)
	rule(856,457,456)
	for i in ACTIONS.size():
		button("actor:"+str(i),856+(i%3)*156,486+68*floori(i/3.),144,54,ACTIONS[i],1 if i==actor_motion else 0,18,i!=1 or not boss)
	button("actor:play",856,661,144,56,"暂停" if actor_playing else "播放",1)
	button("actor:step",1012,661,144,56,"下一帧")
	button("actor:speed",1168,661,144,56,"恢复常速" if actor_slow else "半速播放",1 if actor_slow else 0)
	var ratio:float=actor_tick/Portrait.DURATIONS[actor_motion]
	rect(286,749,526,5,RULE)
	rect(286,749,526*ratio,5,GOLD)
	diamond(286+526*ratio,751,6,GOLD)
	tx(("循环预览" if actor_playing else "已暂停")+"   /   "+ACTIONS[actor_motion],856,760,16,DIM,231)
	tx("%02d / %02d     %s"%[floori(actor_tick)+1,int(Portrait.DURATIONS[actor_motion]),"0.5×" if actor_slow else "1×"],1065,760,17,TEAL,247,END)

func _atlas() -> void:
	var p=game.profile
	var tab: int=game.tab_index
	if tab==6:
		_window("构筑手册","三种可以从第一幕开始准备的队伍。没有指定遗物也可以换装。")
		button("atlas_tab:0",286,251,210,47,"‹ 返回图鉴")
		for i in Voices.BUILDS.size():
			var guide: Array=Voices.BUILDS[i]
			var y:=318+i*145
			panel_box(286,y,1028,132,STORM)
			insignia(["R13","R16","R01"][i],Vector2(336,y+60),34,GOLD)
			tx(guide[0],395,y+41,21,GOLD,235)
			tx(guide[1],662,y+41,18,TEAL,614)
			wrap_text(guide[2],395,y+77,885,16,PAPER,22,2)
			tx(guide[3],395,y+115,15,DIM,884)
		return
	var ids: Array=p.catalog[tab]
	if showing_action and p.found.has(ids[game.atlas_index]):
		_actor_view(ids[game.atlas_index])
		return
	var known:=ids.filter(func(k):return p.found.has(k)).size()
	_window("远征图鉴","已见   %d / %d      ·      %s"%[known,ids.size(),p.HINTS[tab]])
	if tab in [0,1,4,5] and p.found.has(ids[game.atlas_index]):
		button("actor:open",970,131,200,47,"预览动作",1,18)
	for i in p.CATEGORIES.size():
		button("atlas_tab:%d"%i,286+173*i,251,162,47,p.CATEGORIES[i],1 if tab==i else 0)
	for i in ids.size():
		var x: int=286+(i%5)*111
		var y:=317+floori(i/5.0)*89
		var id: String=ids[i]
		var seen: bool=p.found.has(id)
		button("atlas_id:%d"%i,x,y,101,80,"",1 if i==game.atlas_index else 3)
		if seen:
			insignia(id,Vector2(x+50,y+27),22,GOLD if tab in [3,5] else TEAL)
		else:
			diamond(x+50,y+28,8,DULL)
			diamond(x+50,y+28,5,NIGHT)
		tx(p.title(id) if seen else id,x+3,y+70,14,PAPER if seen else DIM,95,MID)
	var code: String=ids[game.atlas_index]
	var unlocked: bool=p.found.has(code)
	panel_box(858,317,456,348)
	if unlocked:
		var info: Array=p.info(code)
		portrait_or_icon(0,code,Vector2(929,390),57,GOLD)
		tx(code,1011,369,16,DIM)
		tx(p.title(code),1010,410,26,GOLD,276,HORIZONTAL_ALIGNMENT_LEFT,2)
		tx(info[0],886,468,17,TEAL,398)
		rule(886,486,395)
		wrap_text(info[1],886,519,397,16,PAPER,24)
		if info[2].begins_with("基础生命"):
			tx(info[2],886,611,14,DIM,397)
		else:wrap_text(info[2],886,611,397,14,DIM,22)
	else:
		tx("未发现    /    "+code,889,398,24,GOLD)
		wrap_text(p.HINTS[tab],889,455,375,18,DIM,30)
		tx("试摆与回放不改变图鉴。",889,609,16,DIM)
	button("atlas_tab:6",858,676,456,44,"构筑手册    ·    三套阵容与替代品",1,17)
	button("guide",858,730,456,53,"重新开启提示与操作说明")

func _statistics() -> void:
	var b=game.sim
	var enemy: bool=game.report_side==1
	_window("交战明细","按实扣生命统计。受控含眩晕、定身和沉默，重叠时只计一次。选择单位可追查记录。")
	for i in 2:
		button("report_side:%d"%i,733+i*219,129,199,48,["我方","敌方"][i],1 if game.report_side==i else 0)
	var intake: Dictionary={}
	var absorption: Dictionary={}
	for e in b.events:
		if e.key=="hit":
			intake[e.dst]=intake.get(e.dst,0)+e.lost
			absorption[e.dst]=absorption.get(e.dst,0)+e.absorbed
	var rows: Array=b.units.filter(func(u):return u.enemy==enemy)
	rows.sort_custom(func(a,d):return a.damage>d.damage)
	var labels:=["单位","造成伤害","承受伤害","有效治疗","护盾吸收","受控时间"]
	for i in labels.size():
		tx(labels[i],284 if not i else 416+i*151,274,16,DIM,137,MID)
	var start: int=game.page_offset*9
	for i in mini(rows.size()-start,9):
		var u=rows[start+i]
		var y:=291+49*i
		button("report_unit:%d"%u.id,286,y,259,43,"     "+u.title+"   #"+str(u.id),3,16)
		insignia(u.code+u.branch,Vector2(310,y+21),17,DANGER if enemy else TEAL)
		var nums:=[str(u.damage),str(intake.get(u.id,0)),str(u.healed),str(absorption.get(u.id,0)),"%.2f 秒"%(u.controlled_ticks/20.0)]
		for n in 5:
			tx(nums[n],567+n*151,y+28,17,GOLD if n==0 else PAPER,137,MID)
		rule(566,y+44,740)
	_arrows(rows.size(),9,740)

func _prize_info() -> void:
	var choices:Array=state.forge if game.page=="forge" else state.candidates[state.node]
	var id:String=choices[game.report_id]
	var relic:=id in DB.RELICS
	var hue:=GOLD if relic else _team_ink(false)
	var items:Array=state.relics if relic else journey.equipment().map(func(e):return e.item)
	_window("对照战利品","查看候选效果与已有物品，关闭后再作选择。")
	chip(Rect2(286,262,415,504),NIGHT)
	wash(Rect2(289,265,409,206),Color(hue,.11),Color(hue,0))
	rect(296,262,395,2,hue)
	tx("候选",303,298,16,hue,88,0,1)
	_prize_badge(id,Vector2(493,354),hue)
	tx(DB.name_of(id),300,470,26,PAPER,388,MID,2)
	wrap_text(game.profile.info(id)[1],309,513,370,18,PAPER,27,4)
	rule(309,621,370)
	if relic:
		tx("全队生效    ·    "+DB.RELICS[id][2],309,658,17,hue,370)
		tx(Voices.fit(id),309,695,16,PAPER,370)
	else:
		var available:Array=[]
		for u in journey.front():
			if id not in u.gear and u.gear.size()<2:available.append(DB.title(u))
		tx("上阵可直接穿戴" if available else "上阵团员需先调整装备",309,658,17,hue,370)
		if available:wrap_text("、".join(available),309,692,370,16,PAPER,23,3)
	tx("已持有的"+("遗物" if relic else "装备")+"   ·   "+str(items.size()),736,279,18,PAPER,312,0,1)
	if id in items:tx("已拥有同名物品",1065,279,16,GOLD,245,END)
	if items.is_empty():
		mark(Mark.CHEST,Vector2(1014,457),36)
		tx("尚未获得同类物品",737,544,19,DIM,557,MID)
		return
	# A long relic needs three lines at 130% font and interface scale.
	var limit:=4
	var start:int=game.page_offset*limit
	for i in mini(items.size()-start,limit):
		var code:String=items[start+i]
		var y:=296+i*107
		wash(Rect2(730,y,584,104),Color(STORM,.82),Color(STORM,.12),true)
		item_icon(code,Vector2(776,y+51),31)
		tx(DB.name_of(code),828,y+26,18,hue,468,0,1)
		wrap_text(game.profile.info(code)[1],828,y+51,470,15,PAPER,23,3)
	if items.size()>limit:
		tx("%d / %d"%[game.page_offset+1,ceili(float(items.size())/limit)],738,760,16,DIM,184)
	_arrows(items.size(),limit,734)

func _arrows(count: int,limit: int,y: int) -> void:
	var p: int=mini(game.page_offset,maxi(0,ceili(count/float(limit))-1))
	game.page_offset=p
	if count>limit:
		button("equipment_page:"+str(p-1),1030,y,119,36,"上一页",3,15,p>0)
		button("equipment_page:"+str(p+1),1157,y,119,36,"下一页",3,15,(p+1)*limit<count)
