extends SceneTree
const Cases=preload("res://tests/p5_common.gd")
class Track extends "res://src/art/mix.gd":
	var signals: Array=[]
	func cue(id: String,_amount:=1.0,at:=-1,reason:="") -> void:
		if reason or id in ["breath","inhale"]:signals.append([at,reason if reason else id])

func _initialize() -> void:
	var mix:=Track.new()
	var state:=Cases.campaign(4,0,false)
	var failed:=0
	for i in [3,7,11]:
		var b:=Cases.Act.new(state.history[i].input)
		mix.attach(b)
		mix.signals.clear()
		while not b.outcome:
			b.step()
			mix._read_events(b)
			mix._read_events(b)
		var wants: Array=[]
		for e in b.events:
			if e.has("stop_hp"):wants.append([e.tick,"stop"])
			if e.get("revived",false):wants.append([e.tick,"revive"])
			if e.key=="alert" and b.boss_id and e.src==b.boss_id and not e.dst:wants.append([e.tick,"break"])
			if e.key=="warning" and e.skill=="breath":
				wants.append([e.tick,"inhale"])
				if e.tick+36<=b.tick:wants.append([e.tick+36,"breath"])
		mix.attach(b)
		mix._read_events(b)
		if not wants or wants!=mix.signals:failed+=1
		print("AUDIO ",i," ",mix.signals)
	mix.free()
	print("P6 AUDIO ",failed," failures")
	quit(int(failed>0))
