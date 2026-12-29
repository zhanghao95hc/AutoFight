extends RefCounted

const Journey=preload("res://src/run/journey.gd")
const DB=preload("res://src/core/chapter.gd")
const Roster=preload("res://src/core/roster.gd")
var path: String
var message := ""

func _init(location:="user://expedition.v2") -> void:
	path=location

func valid(d: Dictionary) -> bool:
	if d.get("version")!=Journey.SCHEMA or d.get("rules")!=Journey.RULES:
		return false
	if d.get("content")!=Journey.content_id() or not d.get("run_id",""):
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
	if not d.has_all(["locked","free","bounty","token","paid","node","event","flip"]):
		return false
	if d.get("phase","") not in ["map","prep","combat","report","reward","forge","won","lost","cross"]:
		return false
	if d.get("event") not in DB.EVENTS or not d.get("trail") is Array:
		return false
	if d.phase in ["lost","won","report","cross"] and d.history.is_empty():
		return false
	for e in d.history:
		if not e is Dictionary or not e.has_all(["act","node","tick","win","casualties"]) or e.act not in [1,2,3] or e.node not in DB.FIGHTS:
			return false
	if not d.get("army",[]) or d.get("gold",-1)<0 or d.get("fire",-1) not in range(4):
		return false
	if d.get("stage",-1) not in range(8) or d.get("tick",-1) not in range(1501):
		return false
	if d.get("act",0) not in [1,2,3] or d.get("contract",-1) not in range(3) or not d.has_all(["full","trail","forge_fee"]):
		return false
	if (d.phase in ["won","cross"])!=(d.stage==7):
		return false
	if d.phase=="lost" and d.fire!=0 or d.phase=="combat" and d.paid==d.token:
		return false
	if d.phase=="forge" and (d.forge.size()!=3 or not d.reforge.has_all(["item","slot","id"])):
		return false
	if d.phase=="map":
		for key in Journey.MARCH[d.stage]:
			if not d.candidates.has(key):
				return false
	for key in d.candidates:
		var options=d.candidates[key]
		if d.act==3 and key=="B" and options==[]:
			continue
		if not options is Array or options.size()!=3 or not options.all(func(id):return id in DB.ITEMS or id in DB.RELICS):
			return false
	if not d.shop.all(func(id):return id=="" or id in DB.POOL):
		return false
	if d.phase in ["prep","combat","report","reward"]:
		if d.node not in DB.FIGHTS or d.shop.size()!=5 or d.node not in d.candidates:
			return false
	if d.phase in ["combat","report","reward","won","lost"] and not d.locked_battle.get("army",[]):
		return false
	if d.phase in ["report","reward"] and d.token!=d.paid:
		return false
	var ids: Array=[]
	var cells: Array=[]
	var deployed: Array=[]
	for u in d.army:
		if not u is Dictionary or not u.has_all(["code","id","gear","cell","branch","cmd","ward","hold"]):
			return false
		if u.get("star",0) not in [1,2,3] or u.code not in DB.POOL or u.id in ids or not u.gear is Array or u.gear.size()>2:
			return false
		if u.cmd not in Roster.COMMANDS or u.branch not in ["","A","B"]:
			return false
		for item in u.gear:
			if item not in DB.ITEMS or u.gear.count(item)>1:
				return false
		ids.append(u.id)
		if u.cell:
			if u.cell in cells or not Journey.legal_cell(u.cell):
				return false
			cells.append(u.cell)
			deployed.append(u.id)
	if d.army.size()-cells.size()>8 or cells.size()>8 or not d.broken.all(func(id):return id in deployed):
		return false
	for u in d.army:
		if u.cmd in ["C05","C06"] and (u.ward not in deployed or u.ward==u.id):
			return false
	return d.relics.all(func(i):return i in DB.RELICS) and d.bag.all(func(i):return i in DB.ITEMS)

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
	for u in d.get("army",[]):
		u.star=2 if u.branch else 1
	for e in d.get("history",[]):
		e.act=1
	if d.get("last"):
		d.last.act=1
	return d

func restore() -> Dictionary:
	message=""
	var data:=_read(path)
	if data:
		return data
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
	if not valid(d):
		return false
	return _replace(path,d,_read)

func _replace(file: String,d: Dictionary,read: Callable) -> bool:
	var temp:=file+".tmp"
	var bytes:=var_to_bytes(d)
	var handle:=FileAccess.open(temp,FileAccess.WRITE)
	if not handle:
		return false
	handle.store_32(bytes.size())
	handle.store_buffer(bytes)
	handle.store_32(hash(bytes))
	handle.close()
	if read.call(temp)!=d:
		return false
	if FileAccess.file_exists(file):
		var previous:=file+".bak" if read.call(file) else file+".invalid-"+str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(file,previous)!=OK:
			return false
	return DirAccess.rename_absolute(temp,file)==OK

# The most recently completed run remains reviewable after a new run starts.
# Older summaries are display data only. We never replay them with newer rules.
func _read_book(file: String) -> Dictionary:
	var data:=_decode(file)
	if not data.get("rows") is Array or not data.get("latest") is Dictionary:
		return {}
	for row in data.rows:
		if not row is Dictionary or not row.has_all(["id","title","time","party","route","damage"]):
			return {}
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
	if data.latest.get("run_id")==d.run_id:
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
