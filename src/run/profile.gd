extends RefCounted

const DB=preload("res://src/core/chapter.gd")
const Archive=preload("res://src/run/archive.gd")
const DEFAULTS={"master":80,"music":55,"ambience":50,"combat":80,"ui":70,"scale":100,"font":100,
	"shake":true,"calm":false,"numbers":true,"slow":false,"colors":false,"coords":false,"tips":true,"low":false}
const BINDINGS=[KEY_SPACE,KEY_ENTER,KEY_Q,KEY_E,KEY_R,KEY_TAB,KEY_L,KEY_F1,KEY_F11,KEY_1,KEY_2,KEY_3,KEY_4]
const LABELS=["预览 / 暂停","确认 / 开战","向左旋转","向右旋转","复位镜头","全场状态","战斗记录","操作说明","切换全屏","半速","正常速度","二倍速","四倍速"]
const CATEGORIES=["团员","分支","装备","遗物","敌军","首领"]
const HINTS=["从商店招募，或在委托队伍中遇见","收集三份对应职业的契约，进阶时选择分支","在前哨、腹地或工坊查看装备","挑战岔路、悬赏或前两幕首领","在对应区域的战场遭遇","在每幕最后的关口遭遇"]
var prefs:=DEFAULTS.duplicate()
var keys:=BINDINGS.duplicate()
var found: Dictionary={}
var catalog: Array=[[],[],[],[],[],[]]
var store: Archive
var warning:=""
var atlas_dirty:=false

func bind(slot: Archive) -> void:
	store=slot
	var data:=_load_copy(".options")
	for key in DEFAULTS:
		var val=data.get(key)
		if typeof(val)!=typeof(DEFAULTS[key]):
			continue
		if typeof(val)==TYPE_INT:
			val=clampi(val,90,130) if key in ["font","scale"] else clampi(val,0,100)
		prefs[key]=val
	if data.get("keys") is Array and data["keys"].size()==BINDINGS.size() and data["keys"].all(func(k):return k is int and k!=KEY_ESCAPE):
		keys=data["keys"].duplicate()
	found=_load_copy(".atlas")
	catalog[0]=DB.POOL.duplicate()
	catalog[2]=DB.ITEMS.keys()
	catalog[3]=DB.RELICS.keys()
	catalog[2].sort()
	catalog[3].sort()
	for id in DB.POOL:
		catalog[1].append_array([id+"A",id+"B"])
	for i in range(1,16):
		catalog[4].append("E%02d"%i)
	catalog[5]=["B01","B02","B02E","B03"]

func _load_copy(suffix: String) -> Dictionary:
	var data:=store._decode(store.path+suffix)
	return data if data else store._decode(store.path+suffix+".bak")

func save_options() -> void:
	var payload:=prefs.duplicate()
	payload["keys"]=keys
	if not store._replace(store.path+".options",payload,store._decode):
		warning="设置暂时只在本次运行有效"

func remap(index: int,k: Key) -> bool:
	if k in [KEY_ESCAPE,KEY_NONE,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_KP_ENTER]:
		return false
	var other:=keys.find(k)
	if other>=0:
		keys[other]=keys[index]
	keys[index]=k
	save_options()
	return true

func logical(k: Key) -> Key:
	var index:=keys.find(k)
	if index>=0:
		return BINDINGS[index]
	if k in BINDINGS:
		return KEY_NONE
	return k

func note(state: Dictionary) -> void:
	if not state or not store:
		return
	var old:=found.size()
	for hero in state.army:
		_discover(hero)
	for item in state.bag+state.relics+state.shop+state.forge:
		if item:
			found[item]=true
	if state.phase in ["map","reward","prep","combat","report","forge"]:
		for node in state.candidates:
			if node!="event":
				for item in state.candidates[node]:
					found[item]=true
				for enemy in DB.foes(node,state.flip,state.act):
					found[enemy.code]=true
	for e in state.history:
		for member in e.get("input",{}).get("army",[]):
			_discover(member)
	if found.size()!=old or atlas_dirty:
		flush_atlas()

func flush_atlas() -> void:
	atlas_dirty=not store._replace(store.path+".atlas",found,store._decode)
	if atlas_dirty:warning="图鉴记录保存失败"
	elif warning=="图鉴记录保存失败":warning=""

func _discover(u: Dictionary) -> void:
	found[u.code]=true
	if u.get("branch",""):
		found[u.code+u.branch]=true
	for id in u.get("gear",[]):
		found[id]=true

func title(id: String) -> String:
	if id.begins_with("U") and id.length()==4:
		return DB.PATHS[id.left(3)][int(id.ends_with("B"))][0]
	return DB.name_of(id)

func info(id: String) -> Array:
	if id in DB.ITEMS:
		return ["随身装备",DB.ITEMS[id][1],"团员最多装备两件，同一人不能重复穿戴。"]
	if id in DB.RELICS:
		return ["旅团遗物   /   "+DB.RELICS[id][2],DB.RELICS[id][1],"获得后生效，持续至本次远征结束。"]
	var code:=id.left(3) if id.begins_with("U") else id
	var stats: Array=DB.Roster.STATS[code]
	if id!=code:
		return [DB.name_of(code)+"   /   "+stats[8],DB.PATHS[code][int(id.ends_with("B"))][1],"三星   "+DB.STARS[code]]
	var line: String="基础生命 %d   攻击 %d   护甲 %d   魔抗 %d   射程 %d"%[stats[1],stats[2],stats[3],stats[4],stats[5]]
	return [DB.ROLES.get(id,"敌军情报")+"   /   "+stats[8],stats[9],line]
