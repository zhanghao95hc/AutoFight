extends RefCounted

# In-memory only. A tape belongs to exactly one battle attempt. We retain the
# actual unit identities because pending hits, oil pools and bells refer to them.
const INTERVAL:=40
class ReplayBattle extends "res://src/core/act_battle.gd":
	signal checkpoint(battle)
	func step() -> void:
		super.step()
		if tick%40==0:checkpoint.emit(self)

var frames: Dictionary={}
var fields: Dictionary={}
var token:=""
var source: Dictionary={}
var cursor:=-1

func clear() -> void:
	frames.clear()
	fields.clear()
	source={}
	token=""
	cursor=-1

func open(input: Dictionary,id: String) -> ReplayBattle:
	if token!=id or input!=source:
		clear()
		token=id
		source=input.duplicate(true)
	var battle:=ReplayBattle.new(input)
	battle.checkpoint.connect(_capture)
	if not frames:_capture(battle)
	return battle

func _copy(value,events: bool):
	# Events are append-only. No event dictionary is modified after publication.
	if value is Array or value is Dictionary:return value.duplicate(not events)
	return value

func _save(obj: Object) -> Dictionary:
	var kind: Script=obj.get_script()
	if not fields.has(kind):
		var names: Array[StringName]=[]
		for field in obj.get_property_list():
			if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				if field.name not in ["grid","hazards"]:names.append(field.name)
		fields[kind]=names
	var data:={}
	for name in fields[kind]:data[name]=_copy(obj.get(name),name==&"events")
	return data

func _load(obj: Object,data: Dictionary) -> void:
	for name in data:obj.set(name,_copy(data[name],name==&"events"))

func _capture(b) -> void:
	if frames.has(b.tick):return
	var members: Array=[]
	for u in b.units:members.append(_save(u))
	frames[b.tick]=[_save(b),_save(b.grid),_save(b.hazards),members]

func seek(b,target: int) -> void:
	var start:=target-target%INTERVAL
	while start>0 and not frames.has(start):start-=INTERVAL
	if b.tick>target or b.tick<start:
		var frame: Array=frames[start]
		_load(b,frame[0])
		_load(b.grid,frame[1])
		_load(b.hazards,frame[2])
		for i in b.units.size():_load(b.units[i],frame[3][i])
	while b.tick<target and not b.outcome:b.step()

func first_loss(entry: Dictionary,b) -> int:
	if "first_loss" in entry:return entry.first_loss
	# Older saves predate the index. Stop at the first casualty.
	if entry.get("casualties",1)==0:return -1
	var read:=0
	while b.tick<entry.tick and not b.outcome:
		b.step()
		while read<b.events.size():
			var e: Dictionary=b.events[read]
			read+=1
			if e.key=="death" and not b.unit(e.dst).enemy and not b.unit(e.dst).derived:return e.tick
	return -1
