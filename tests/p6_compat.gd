extends SceneTree
# Generate on the unmodified c49d382 checkout. No player slots are ever used.
const J=preload("res://src/run/journey.gd")
const A=preload("res://src/run/archive.gd")
const Cases=preload("res://tests/p5_common.gd")
const DIR="res://qa-output/p6/compat/"
var index: Dictionary={}
var problems:=0

func sample(j) -> void:
	var s: Dictionary=j.s
	var key: String=s.rules+"-"+s.phase
	if s.phase=="map" and s.history:key+="-paid"
	if index.has(key):return
	var slot:=A.new(DIR+key)
	if not slot.store(s):
		problems+=1
		return
	var expected: Array=[]
	if s.phase=="combat":
		var b=Cases.finish(s.locked_battle)
		expected=[b.tick,b.outcome]
	var digests: Array=[]
	if s.phase in ["won","lost"]:
		for h in s.history:digests.append(hash(Cases.finish(h.input).events))
	index[key]=[s.phase,s.gold,s.fire,s.history.size(),expected,digests]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if "record" in OS.get_cmdline_user_args():
		Cases.campaign(4,0,false,sample)
		Cases.campaign(11,1,true,sample)
		var j:=J.new()
		j.begin(17)
		j.s.rules=J.LEGACY
		j.s.content=J.legacy_id()
		sample(j)
		j.enter("N1")
		sample(j)
		j.deploy_lock()
		sample(j)
		j.begin(17,-1)
		var old=j.s.duplicate(true)
		old.rules="act1-0.2"
		old.version=1
		old.content=1825992524
		for k in ["act","contract","full","trail","forge_fee"]:old.erase(k)
		for u in old.army:u.erase("star")
		A.new()._temporary(DIR+"v1",old)
		index.v1=["map",10,3,0,[]]
		FileAccess.open(DIR+"index.json",FileAccess.WRITE).store_string(JSON.stringify(index))
	else:
		index=JSON.parse_string(FileAccess.get_file_as_string(DIR+"index.json"))
		for id in index:
			var slot:=A.new(DIR+id)
			var before:=FileAccess.get_sha256(slot.path)
			var s:=slot._read(slot.path,id=="v1")
			var row: Array=index[id]
			var ok: bool=not s.is_empty() and s.phase==row[0] and s.gold==row[1] and s.fire==row[2] and s.history.size()==row[3]
			if ok and row[4]:
				var b=Cases.finish(s.locked_battle)
				ok=b.tick==row[4][0] and b.outcome==row[4][1]
			if ok and s.phase in ["won","lost"]:
				for i in s.history.size():
					var h: Dictionary=s.history[i]
					var b=Cases.finish(h.input)
					if h.tick!=b.tick or h.win!=(b.outcome=="win"):ok=false
					if row.size()>5 and hash(b.events)!=int(row[5][i]):
						ok=false
						print("FAIL event digest ",id," ",i)
			if not ok or before!=FileAccess.get_sha256(slot.path):
				problems+=1
				print("FAIL ",id)
	print("Compatibility ",index.keys()," failures=",problems)
	quit(int(problems>0 or index.size()<13))
