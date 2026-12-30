extends RefCounted

const Journey=preload("res://src/run/journey.gd")
const DB=preload("res://src/core/chapter.gd")
const Roster=preload("res://src/core/roster.gd")
var path: String
var message := ""
var protected_slot:=false

func _init(location:="user://expedition.v2") -> void:
	path=location

func valid(d: Dictionary) -> bool:
	if d.get("version")!=Journey.SCHEMA or d.get("rules") not in [Journey.RULES,Journey.PRIOR,Journey.LEGACY]:
		return false
	var fingerprint:=Journey.identity(d.rules)
	if d.get("content")!=fingerprint or not d.get("run_id") is String or not d.run_id:
		return false
	for field in ["army","shop","broken","history","bag","relics","journey","forge"]:
		if not d.get(field) is Array:
			return false
	for field in ["locked_battle","candidates","last","reforge"]:
		if not d.get(field) is Dictionary:
			return false
	for field in ["stage","tick","seed","gold","fire","roll","next","attempt","income","mirror"]:
		if not d.get(field) is int:
			return false
	for field in ["locked","free","flip","full"]:
		if not d.get(field) is bool:return false
	for field in ["bounty","token","paid","node","event","phase"]:
		if not d.get(field) is String:return false
	if d.roll<0 or d.attempt<0 or d.next<=0 or d.income not in [0,1,2] or d.get("forge_fee") not in [0,2]:
		return false
	if (d.node and d.node not in DB.FIGHTS) or (d.bounty and d.bounty not in DB.POOL):return false
	if d.get("phase","") not in ["map","prep","combat","report","reward","forge","won","lost","cross"]:
		return false
	if d.get("event") not in DB.EVENTS or not d.get("trail") is Array:
		return false
	if d.gold<0 or d.fire not in range(4) or d.stage not in range(8) or d.tick<0 or d.tick>1500:
		return false
	if d.get("act") not in [1,2,3] or d.get("contract") not in [0,1,2]:
		return false
	if d.trail.size()>2 or not d.trail.all(func(route):return route is Array):return false
	for route in d.trail+[d.journey]:
		if not route.all(func(id):return id in DB.FIGHTS):return false
	if d.phase=="cross" and (not d.full or d.act>=3):return false
	if d.phase=="reward" and d.act==3 and d.node=="B":return false
	if d.fire==0 and d.phase not in ["report","lost"]:return false
	if d.locked and d.shop.size()!=5:return false
	if (d.phase in ["won","cross"])!=(d.stage==7):
		return false
	if d.phase=="lost" and d.fire!=0:
		return false
	if not _valid_party(d.army,d.broken) or not _valid_history(d):return false
	if d.army.any(func(u):return u.id>=d.next):return false
	if d.phase=="forge":
		if d.stage not in [2,5] or d.forge.size()!=3 or not d.forge.all(func(id):return id in DB.ITEMS):
			return false
		var j:=Journey.new()
		j.s=d
		if d.reforge not in j.equipment():return false
	if d.phase=="map":
		for key in Journey.MARCH[d.stage]:
			if not d.candidates.has(key):
				return false
		if d.stage==2 and not d.candidates.has("event"):return false
	for key in d.candidates:
		if key!="event" and key not in DB.FIGHTS:return false
		var options=d.candidates[key]
		if d.act==3 and key=="B" and options is Array and options.is_empty():
			continue
		if not options is Array or options.size()!=3 or not options.all(func(id):return id in DB.ITEMS or id in DB.RELICS):
			return false
	if not d.shop.all(func(id):return id=="" or id in DB.POOL):
		return false
	if d.phase in ["prep","combat","report","reward"]:
		if d.node not in Journey.MARCH[d.stage] or d.shop.size()!=5 or d.node not in d.candidates:
			return false
	return d.relics.all(func(i):return i in DB.RELICS) and d.bag.all(func(i):return i in DB.ITEMS)

# Validate nested records before profile discovery, replay or spawning units.
# P1 did not write star, region or flipped into each individual snapshot.
func _valid_party(army: Array,broken: Array,field_only:=false) -> bool:
	var ids: Dictionary={}
	var cells: Dictionary={}
	if army.is_empty() or army.size()>16:return false
	for u in army:
		if not u is Dictionary or not u.has_all(["code","id","gear","cell","branch","cmd","ward","hold"]):
			return false
		if not u.id is int or u.id<=0 or (u.id>=101 and u.id<1000) or ids.has(u.id):
			return false
		if not u.cell is String or not u.hold is bool or not u.ward is int or u.code not in DB.POOL:
			return false
		if u.cmd not in Roster.COMMANDS or u.branch not in ["","A","B"] or u.has("enemy") or u.has("owner") or u.has("copy"):
			return false
		if u.get("star",0) not in [1,2,3] or (u.star==1)!=(u.branch==""):
			return false
		if not u.gear is Array or u.gear.size()>2 or not u.gear.all(func(i):return i in DB.ITEMS and u.gear.count(i)==1):
			return false
		ids[u.id]=u
		if u.cell:
			if cells.has(u.cell) or not Journey.legal_cell(u.cell):return false
			cells[u.cell]=true
		elif field_only:return false
	if army.size()-cells.size()>8 or cells.size()>8 or not broken.all(func(id):return ids.has(id) and ids[id].cell!=""):
		return false
	for u in army:
		if u.cmd in ["C05","C06"]:
			if u.ward==u.id or not ids.has(u.ward) or not ids[u.ward].cell or not u.cell:return false
			if u.cmd=="C06" and ids[u.ward].cmd=="C06":return false
	return true

func _valid_input(cfg: Dictionary,d: Dictionary,act: int,node: String) -> bool:
	var encounter:=Journey.encounter_for(d.rules,act,node)
	if cfg.get("map")!=encounter[1] or cfg.get("node")!=node or cfg.get("cap")!=encounter[3]:
		return false
	if cfg.get("drill",false)!=false or cfg.get("seed")!=d.seed or cfg.get("rate")!=encounter[2] or cfg.get("region",1)!=act:
		return false
	if not cfg.get("mirror") is int or not cfg.get("flipped",false) is bool or not cfg.get("army") is Array:
		return false
	if not cfg.get("relics") is Array or not cfg.relics.all(func(i):return i in DB.RELICS):
		return false
	var tuned: bool=d.full and d.rules in [Journey.RULES,Journey.PRIOR]
	if tuned:
		if cfg.get("tuning")!=Journey.Balance.TAG or cfg.get("rules")!=d.rules or cfg.get("content")!=d.content:
			return false
	elif cfg.has("tuning"):return false
	var old_act: bool=not d.full and not cfg.has("region")
	var foes:=DB.foes(node,cfg.get("flipped",d.flip),act)
	var party: Array=[]
	if cfg.army.size()>foes.size()+cfg.cap:return false
	for u in cfg.army:
		if not u is Dictionary:return false
		if u.get("code") in DB.POOL:
			if old_act and not u.has("star"):
				u=u.duplicate()
				u.star=2 if u.get("branch") else 1
			party.append(u)
		else:
			if not foes:return false
			var enemy: Dictionary=foes.pop_front()
			if old_act:enemy.erase("region")
			if u!=enemy:return false
	return not foes and _valid_party(party,[],true) and cfg.get("links")==DB.links(party)

func _valid_history(d: Dictionary) -> bool:
	var tokens: Dictionary={}
	for e in d.history:
		if not e is Dictionary or not e.has_all(["act","node","tick","win","casualties","token","coins","input","yielded"]):
			return false
		if e.act not in [1,2,3] or e.node not in DB.FIGHTS or not e.tick is int or e.tick<0 or e.tick>1500:
			return false
		if not e.win is bool or not e.yielded is bool or not e.coins is int or not e.casualties is int:
			return false
		if not e.token is String or not e.token or tokens.has(e.token):return false
		tokens[e.token]=true
		if not e.input is Dictionary or not _valid_input(e.input,d,e.act,e.node):return false
		if e.has("keepsake") and (not e.keepsake is String or e.keepsake not in DB.EVENTS or e.node not in ["N2A","N2B"]):return false
		if e.has("moment"):
			var m=e.moment
			if not m is Array or m.size()!=2 or not m[0] is int or m[0]<0 or m[0]>e.tick or not m[1] is String or m[1].length()>96:return false
		if e.has("opening"):
			var o=e.opening
			if not o is Dictionary or not o.get("gold") is int or o.gold<0 or o.get("fire") not in [1,2,3]:return false
			if not o.get("attempt") is int or o.attempt<1:return false
		var first=e.get("first_loss",-1)
		if not first is int or first< -1 or first>e.tick:return false
		if not e.get("alerts",[]) is Array:return false
		for t in e.get("alerts",[]):
			if not t is int or t<0 or t>e.tick:return false
		if not e.get("damage",{}) is Dictionary:return false
		for k in e.get("damage",{}):
			if not k is String or not e.damage[k] is int:return false
	if d.history:
		var last: Dictionary=d.history.back()
		for key in ["act","node","tick","win","token","coins","yielded"]:
			if d.last.get(key)!=last[key]:return false
		if d.paid!=last.token:return false
	elif d.paid or d.last:return false
	if d.phase=="combat":
		var token:="%s/%d/%s/%d"%[d.run_id,d.act,d.node,d.attempt]
		if d.token!=token or tokens.has(token) or d.attempt<1 or d.fire==0:return false
		if not _valid_input(d.locked_battle,d,d.act,d.node):return false
		if d.full and d.rules in [Journey.RULES,Journey.PRIOR]:
			var j:=Journey.new()
			j.s=d
			if j.battle_data()!=d.locked_battle:return false
	if d.phase in ["report","reward","won","lost","cross"]:
		if not d.history or d.token!=d.paid or d.tick!=d.last.tick or d.history.back().input!=d.locked_battle:
			return false
		if d.node!=d.last.node or d.act!=d.last.act:return false
		if d.phase in ["report","reward"] and (d.last.has("prize") or d.history.back().has("prize")):return false
		if d.phase in ["reward","cross","won"] and not d.last.win:return false
		if d.phase=="lost" and d.last.win:return false
	return true

func _decode(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var handle:=FileAccess.open(file,FileAccess.READ)
	if not handle or handle.get_length()<12 or handle.get_length()>4194304:
		return {}
	var length:=handle.get_32()
	if length!=handle.get_length()-8:
		return {}
	var bytes:=handle.get_buffer(length)
	if handle.get_32()!=hash(bytes):
		return {}
	var data=bytes_to_var(bytes)
	return data if data is Dictionary else {}

func _read(file: String,legacy:=false) -> Dictionary:
	var data:=_decode(file)
	if legacy and data.get("content")==1825992524 and data.get("rules")=="act1-0.2":
		data=_upgrade(data)
	if valid(data):
		return data
	return {}

func _upgrade(d: Dictionary) -> Dictionary:
	# The old file remains read-only. Subsequent saves go to the v2 slot.
	d.merge({"act":1,"contract":0,"trail":[],"full":false,"forge_fee":0,
		"version":Journey.SCHEMA,"rules":Journey.RULES,"content":Journey.content_id()},true)
	if not d.get("army") is Array or not d.get("history") is Array or not d.get("last") is Dictionary:
		return {}
	for u in d.army:
		if not u is Dictionary or not u.has("branch"):return {}
		u.star=2 if u.branch else 1
	for e in d.history:
		if not e is Dictionary:return {}
		e.act=1
	if d.get("last"):
		d.last.act=1
	return d

func _unknown(file: String) -> bool:
	var d:=_decode(file)
	if not d or not d.has_all(["version","rules","content"]):return false
	if d.version!=Journey.SCHEMA:return true
	if not d.rules is String:return true
	var id:=Journey.identity(d.rules)
	return id<0 or d.content!=id

func restore() -> Dictionary:
	message=""
	protected_slot=false
	if _unknown(path) or _unknown(path+".bak"):
		protected_slot=true
		message="此进度来自其他规则版本，原档受保护。请使用匹配版本继续，可先进入独立演练。"
		return {}
	var data:=_read(path)
	if data:return data
	if path=="user://expedition.v2" and not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		for old in ["user://expedition.v1","user://expedition.v1.bak"]:
			data=_read(old,true)
			if data:
				message="可继续旧版第一幕，原文件将保留。"
				return data
	data=_read(path+".bak")
	if data:
		message="主档不可用，已恢复备份 · 第 %d 步"%data.tick
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		message="存档损坏或版本不兼容，原档已保留。"
	return data

func store(d: Dictionary) -> bool:
	if protected_slot or not valid(d) or _unknown(path) or _unknown(path+".bak"):
		return false
	return _replace(path,d,_read)

func _temporary(temp: String,d: Dictionary) -> bool:
	var bytes:=var_to_bytes(d)
	var handle:=FileAccess.open(temp,FileAccess.WRITE)
	if not handle:
		return false
	handle.store_32(bytes.size())
	handle.store_buffer(bytes)
	handle.store_32(hash(bytes))
	handle.close()
	return true

func _publish(temp: String,file: String) -> bool:
	return DirAccess.rename_absolute(temp,file)==OK

func _replace(file: String,d: Dictionary,read: Callable) -> bool:
	var temp:=file+".tmp"
	if not _temporary(temp,d) or read.call(temp)!=d:
		return false
	if FileAccess.file_exists(file):
		var previous:=file+".bak" if read.call(file) else file+".invalid-"+str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(file,previous)!=OK:
			return false
	return _publish(temp,file)

# The most recently completed run remains reviewable after a new run starts.
# Older summaries are display data only. We never replay them with newer rules.
func _read_book(file: String) -> Dictionary:
	var data:=_decode(file)
	if not data.get("rows") is Array or not data.get("latest") is Dictionary:
		return {}
	for row in data.rows:
		if not row is Dictionary or not row.get("time") is int or not row.get("summary","") is String:
			return {}
		for field in ["id","title","party","route","damage"]:
			if not row.get(field) is String:return {}
	return data

func book() -> Dictionary:
	var data:=_read_book(path+".records")
	if not data:
		data=_read_book(path+".records.bak")
	return data if data else {"rows":[],"latest":{}}

func remember(d: Dictionary) -> bool:
	if d.phase not in ["lost","won"] or not valid(d):
		return false
	var data:=book()
	if data.latest.get("run_id")==d.run_id or data.rows.any(func(row):return row.id==d.run_id):
		return true
	var ticks:=0
	var counts: Dictionary={}
	var route: Array=[]
	for e in d.history:
		ticks+=e.tick
		route.append("%d-%s"%[e.act,e.node]+("" if e.win else "×"))
		for k in e.get("damage",{}):
			counts[k]=counts.get(k,0)+e.damage[k]
	var line: Array=[]
	var highest:=1
	for u in d.army:
		highest=maxi(highest,u.star)
		if u.cell:
			line.append(u.cell+" "+DB.title(u))
	var sources: Array=[]
	for k in counts:
		sources.append("%s %d"%[k,counts[k]])
	var title: String=DB.CONTRACTS[d.contract]+"   "+("通关" if d.phase=="won" else "失利")+"   "+str(highest)+" 星   #"+str(d.seed)
	var won: int=d.history.filter(func(e):return e.win).size()
	var summary:="胜 %d   败 %d     火种 %d     金币 %d     遗物 %d 件"%[won,d.history.size()-won,d.fire,d.gold,d.relics.size()]
	data.rows.push_front({"id":d.run_id,"summary":summary,"title":title,"time":ticks,"route":"  ".join(route),"party":"  ".join(line),"damage":"   ".join(sources)})
	if data.rows.size()>20:
		data.rows.resize(20)
	data.latest=d
	return _replace(path+".records",data,_read_book)
