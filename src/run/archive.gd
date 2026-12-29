extends RefCounted

const Journey=preload("res://src/run/journey.gd")
const DB=preload("res://src/core/chapter.gd")
const Roster=preload("res://src/core/roster.gd")
var path: String
var message := ""

func _init(location:="user://expedition.v1") -> void:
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
	if d.get("phase","") not in ["map","prep","combat","report","reward","forge","won","lost"]:
		return false
	if not d.get("army",[]) or d.get("gold",-1)<0 or d.get("fire",-1) not in range(4):
		return false
	if d.get("stage",-1) not in range(8) or d.get("tick",-1) not in range(1501):
		return false
	if d.phase=="won" and d.stage!=7 or d.phase!="won" and d.stage==7:
		return false
	if d.phase=="lost" and d.fire!=0 or d.phase=="combat" and d.paid==d.token:
		return false
	if d.phase=="forge" and (d.forge.size()!=3 or not d.reforge.has_all(["item","slot","id"])):
		return false
	if d.phase=="map":
		for key in Journey.MARCH[d.stage]:
			if not d.candidates.has(key):
				return false
	for options in d.candidates.values():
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
		if u.code not in DB.POOL or u.id in ids or not u.gear is Array or u.gear.size()>2:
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
	if d.army.size()-cells.size()>8 or cells.size()>5 or not d.broken.all(func(id):return id in deployed):
		return false
	for u in d.army:
		if u.cmd in ["C05","C06"] and (u.ward not in deployed or u.ward==u.id):
			return false
	return d.relics.all(func(i):return i in DB.RELICS) and d.bag.all(func(i):return i in DB.ITEMS)

func _read(file: String) -> Dictionary:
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
	if data is Dictionary and valid(data):
		return data
	return {}

func restore() -> Dictionary:
	message=""
	var data:=_read(path)
	if data:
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
	var temp:=path+".tmp"
	var bytes:=var_to_bytes(d)
	var handle:=FileAccess.open(temp,FileAccess.WRITE)
	if not handle:
		return false
	handle.store_32(bytes.size())
	handle.store_buffer(bytes)
	handle.store_32(hash(bytes))
	handle.close()
	if _read(temp)!=d:
		return false
	if FileAccess.file_exists(path):
		var previous:=path+".bak" if _read(path) else path+".invalid-"+str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(path,previous)!=OK:
			return false
	return DirAccess.rename_absolute(temp,path)==OK
