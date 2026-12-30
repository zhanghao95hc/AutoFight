extends RefCounted

# Read-only previews. Work on a copy and never advance the shop.
const DB=preload("res://src/core/chapter.gd")
const Grid=preload("res://src/core/grid.gd")
const Hazards=preload("res://src/core/encounters.gd")

const ROLES={
	"U01":["持盾扛伤","保护队友"],"U02":["击晕主目标","连续追击"],
	"U03":["破甲支援","重复穿射"],"U04":["远距离压制","集中射击"],
	"U05":["打断施法","突袭后撤"],"U06":["召唤牵制","群疗净化"],
	"U07":["持续灼烧","引爆燃烧"],"U08":["爆破击退","炮台支援"],
	"U09":["延长控制","解冻追加伤害"],"U10":["近身沉默","范围护盾"],
	"U11":["召唤增援","阵亡治疗"],"U12":["击杀回蓝","吸血续战"]}

static func interest(j,gold: int) -> int:
	return clampi(floori(gold/10.0),0,2) if j.encounter()[4] else 0

static func cost(j,amount: int) -> String:
	var gold: int=j.s.gold
	if gold<amount:return "差 %d 金"%(amount-gold)
	var rest:=gold-amount
	var before:=interest(j,gold)
	var after:=interest(j,rest)
	if not j.encounter()[4]:return "余 %d 金 · 终战无利息"%rest
	return "余 %d 金 · 胜利利息 %d → %d"%[rest,before,after]

static func links_change(before: Array,after: Array) -> String:
	var changes: Array[String]=[]
	for id in before:
		if not id in after:changes.append("失去"+DB.LINKS[id][0])
	for id in after:
		if not id in before:changes.append("激活"+DB.LINKS[id][0])
	return "、".join(changes) if changes else "羁绊不变"

static func placement(j,code: String,cell: String="",member:=0) -> String:
	var team: Array=j.front().duplicate(true)
	if member and j.find(member).cell:return "互换站位 · 羁绊不变"
	var old: String=""
	for u in team:
		if cell and u.cell==cell:
			if not member:return "契约只能拖至空格"
			old=DB.title(u)
			u.cell=""
	if not old and team.size()>=j.cap():return "已满编，可从待命区拖入替换"
	team.append({"code":code,"cell":cell if cell else "A6"})
	return ("替换"+old if old else "上阵")+" · "+links_change(j.links(),DB.links(team))

static func shop(j,slot: int,cell: String="") -> Array:
	var code: String=j.s.shop[slot]
	var count: int=j.copies(code).size()
	var line: String="还差 %d 份进阶"%maxi(0,2-count) if count<2 else "购入可进阶"
	var action: String="单击入待命   /   拖入空格"+placement(j,code) if j.front().size()<j.cap() else "单击入待命   /   已满编，需从待命区替换"
	if cell:
		action=placement(j,code,cell) if j.legal_cell(cell) else "只能上阵到第 6～8 行"
	elif j.bench().size()>=8:
		action="待命已满，选择分支直接合成" if count>=2 else "待命已满，先腾位或拖至空格"
	return [DB.name_of(code)+"   ·   "+line+"   /   "+cost(j,3),action]

static func tutorial(j,step: int) -> Array:
	var s: Dictionary=j.s
	var code: String=DB.STARTERS[s.contract][0]
	if j.copies(code).size()>=3:return ["选择"+DB.name_of(code)+"进阶","三份同名一星可合成。选中要保留的团员，再比较两个分支。"]
	if s.contract==0 and not step and s.gold==10 and not s.roll and j.copies("U01") and j.copies("U03") and j.front().size()<j.cap():
		return ["看哨弩射线","点哨弩看射线。盾卫站前排，弩手站 B7 或 I7 高地。"]
	if not step and s.gold==10 and not s.roll and j.front().size()==3:
		if s.contract==1 and j.front().all(func(u):return u.code in DB.STARTERS[1]):
			return ["林哨抢高地","把林哨移上 B7 或 I7，给鹿灵留空格。猎刃可以突袭后排。"] if not j.front().any(func(u):return u.code=="U04" and u.cell in ["B7","I7"]) else ["猎刃切后排","点猎刃，试试突袭哨弩。也可先招募一名队友。"]
		if s.contract==2 and j.front().all(func(u):return u.code in DB.STARTERS[2]):
			return ["钟盾聚敌","让钟盾守前排，炮匠和燃灯师错开，观察炮击范围。"]
	if not s.roll and code in s.shop and s.gold>=3 and j.copies(code,2).is_empty() and j.copies(code) and (j.bench().size()<8 or j.copies(code).size()>=2):
		var need:=mini(floori(s.gold/3.0),mini(s.shop.count(code),3-j.copies(code).size()))
		return ["招募"+DB.name_of(code),"可买 %d 份%s。三份同名可进阶，也可以先补足上阵人数。"%[need,DB.name_of(code)]]
	if j.front().size()<j.cap():
		if j.bench():return ["拖入待命团员","拖到第 6～8 行的空格，也可选中待命团员后点上阵。"]
		if s.gold>=3 and "U04" in s.shop and s.contract==0 and j.front().any(func(u):return u.code=="U03") and not j.front().any(func(u):return u.code=="U04"):
			var right: bool=not j.front().any(func(u):return u.cell=="I7")
			return ["补一名远程","把林哨拖到"+("I7 高地" if right else "后排空格")+"，与弩手激活射手羁绊。"]
		if s.gold>=3 and s.shop.any(func(c):return c!=""):return ["补足阵容","从商店拖到空格。近战守前排，射手与治疗分居两翼。"]
	return ["准备开战","确认前排保护和远程射程。可按住目标键查看初动，也能直接开战。"]

static func threat(foes: Array) -> String:
	var leads:={"E02":100,"E03":60,"E04":40,"E05":80,"B01":80,"B02":80,"B02E":120,"B03":100}
	var best:=9999
	var action:="接敌后普攻"
	for u in foes:
		var timer: Array=Hazards.ACTIONS.get(u.code,[])
		var start: int=timer[0] if timer else leads.get(u.code,9999)
		if start<best:
			best=start
			action="%.2f 秒起   %s · %s"%[start*.05,DB.name_of(u.code),DB.Roster.STATS[u.code][8]]
	return action

static func exits(b,u,rows: Array) -> Dictionary:
	return Hazards.exits(b,u,rows)
