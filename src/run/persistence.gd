extends RefCounted

# The command has already run. Retrying I/O must never run the command a second time.
var pending: Dictionary={}
var last:="尚无可恢复的进度"
var panel:="options"
var records: Array[Dictionary]=[]
var warning:=""

func location(state: Dictionary) -> String:
	if not state:return "尚无可恢复的进度"
	var labels:={"prep":"备战","combat":"战斗","report":"战报","map":"选路","forge":"工坊",
		"reward":"领取奖励","won":"通关","lost":"火尽","cross":"转幕"}
	var label: String=labels.get(state.phase,state.phase)
	if state.phase=="combat":label+=" %.2f 秒"%(state.tick*.05)
	return "种子 %d   ·   第 %d 幕 %s   ·   %s   ·   %d 金"%[state.seed,state.act,state.node,label,state.gold]

func commit(slot,profile,state: Dictionary) -> bool:
	var payload: Dictionary=pending if pending else state
	if not slot.store(payload):
		if not pending:pending=payload.duplicate(true)
		panel="options"
		return false
	last=location(payload)
	pending={}
	profile.note(payload)
	if payload.phase in ["won","lost"] and not records.any(func(r):return r.run_id==payload.run_id):
		records.append(payload.duplicate(true))
	retry_extras(slot,profile,false)
	return true

# Recover only side effects. Never replay the transaction or feed an incompatible
# journal entry into the current simulation.
func recover_extras(slot,profile,state: Dictionary) -> void:
	var journal: Dictionary=slot._decode(slot.path+".retry")
	if not journal:journal=slot._decode(slot.path+".retry.bak")
	if journal.get("atlas") is Dictionary:
		profile.found.merge(journal.atlas)
		profile.atlas_dirty=true
	if journal.get("records") is Array:
		for row in journal.records:
			if row is Dictionary and slot.valid(row) and row.phase in ["won","lost"]:
				records.append(row)
	if state:
		if journal:profile.note(state)
		if state.phase in ["won","lost"] and not records.any(func(d):return d.run_id==state.run_id):
			records.append(state)
	retry_extras(slot,profile)

func retry_extras(slot,profile,atlas:=true) -> void:
	if atlas and profile.atlas_dirty:profile.flush_atlas()
	while records and slot.remember(records[0]):
		records.pop_front()
	var missing: Array[String]=[]
	if profile.atlas_dirty:missing.append("图鉴")
	if records:missing.append("战绩")
	warning="远征已保存，"+"与".join(missing)+"待补写" if missing else ""
	var file: String=slot.path+".retry"
	if missing:
		var data:={"atlas":profile.found if profile.atlas_dirty else {},"records":records}
		if not slot._replace(file,data,slot._decode):
			warning+="，暂存失败，请在退出前重试"
	else:
		for name in [file,file+".bak"]:
			if FileAccess.file_exists(name):DirAccess.remove_absolute(name)
