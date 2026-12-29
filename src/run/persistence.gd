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

func retry_extras(slot,profile,atlas:=true) -> void:
	if atlas and profile.atlas_dirty:profile.flush_atlas()
	while records and slot.remember(records[0]):
		records.pop_front()
	var missing: Array[String]=[]
	if profile.atlas_dirty:missing.append("图鉴")
	if records:missing.append("战绩")
	warning="远征已保存，"+"与".join(missing)+"待补写" if missing else ""
