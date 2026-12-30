extends Node

# Per-game players keep the player's system mixer and the editor's buses intact.
const MUSIC=["route","prepare","battle","boss"]
const AMBIENT=["river","clock","forge"]
const HITS=["strike","arrow","guard","wings","inhale","breath","heal","ice","smash","bell"]
const INTERFACE=["deal","tap","coin","upgrade"]
var tracks: Dictionary={}
var clips: Dictionary={}
var playing: Array=[]
var recent: Dictionary={}
var prefs: Dictionary
var stage:=""
var region:=""
var stamp:=0.0
var last_event:=0
var watching:=0
var heard:=0
var last_tick:=-1
var breath_at:=-1
var kick:=0.0
var frozen:=false

func setup(options: Dictionary) -> void:
	prefs=options
	if DisplayServer.get_name()=="headless":return
	for id in MUSIC+AMBIENT+HITS+INTERFACE:
		var path: String="res://assets/audio/"+id+".ogg"
		# A fresh checkout can start through the Windows launcher before editor import.
		# Exported builds have only the imported resource, not the raw file.
		var clip: AudioStreamOggVorbis
		if FileAccess.file_exists(path):
			clip=AudioStreamOggVorbis.load_from_file(path)
		else:
			clip=load(path) as AudioStreamOggVorbis
		if clip==null:
			continue
		clips[id]=clip
		if id in MUSIC or id in AMBIENT:
			clip.loop=true
			var player:=AudioStreamPlayer.new()
			player.stream=clip
			player.volume_db=-80
			add_child(player)
			tracks[id]=player

func gain(group: String) -> float:
	return (prefs.master*prefs[group])/10000.0

var priority_until:=0.0

func cue(id: String,amount:=1.0,tick:=-1,signal_id:="") -> void:
	if not clips.has(id):return
	var ui:=id in INTERFACE
	var group:="ui" if ui else "combat"
	if not gain(group) or (not ui and frozen):return
	var key: String="weapon" if id in ["strike","arrow"] else id
	if signal_id:key=signal_id
	if not signal_id and stamp-recent.get(key,-1.0)<(0.055 if ui else 0.1):return
	var same:=0
	for voice in playing:
		if voice.key==key:same+=1
	if same>=4:return
	if signal_id or id in ["inhale","bell","wings"]:priority_until=stamp+.60
	recent[key]=stamp
	var p:=AudioStreamPlayer.new()
	p.stream=clips[id]
	if signal_id:p.pitch_scale={"break":.78,"stop":.84,"revive":1.18}[signal_id]
	var volume:=amount*(0.96 if id in ["guard","inhale","breath","bell"] else 0.54)
	p.volume_linear=gain(group)*volume*(.4 if stamp<priority_until and key=="weapon" else 1.)
	add_child(p)
	p.play()
	playing.append({"p":p,"key":key,"volume":volume,"group":group})
	if tick>=0:
		last_tick=tick
		heard+=1

func _read_events(b) -> void:
	for i in range(last_event,b.events.size()):
		var e: Dictionary=b.events[i]
		match e.key:
			"alert":
				if e.has("stop_hp"):cue("bell",.94,e.tick,"stop")
				elif e.get("revived",false):cue("heal",1.35,e.tick,"revive")
				elif "boss_id" in b and b.boss_id and e.src==b.boss_id and not e.dst:cue("guard",1,e.tick,"break")
			"warning":
				cue("inhale" if e.skill=="breath" else "bell",1,e.tick)
				if e.skill=="breath":breath_at=e.tick+36
			"lock":cue("wings",1,e.tick)
			"guard":cue("guard",1,e.tick)
			"heal":cue("heal",0.62,e.tick)
			"cast":
				if e.skill=="smash":
					kick=1
					cue("smash",1,e.tick)
			"blast":
				kick=0.7
				cue("breath",0.7,e.tick)
			"hit":
				if e.skill in ["breath","smash","barrel"]:continue
				if e.skill in ["U09","E09"]:
					cue("ice",0.62,e.tick)
				else:
					var shooter: bool=e.src and b.unit(e.src) and b.unit(e.src).reach>1
					cue("arrow" if shooter else "strike",0.44 if e.skill=="attack" else 0.75,e.tick)
	if breath_at>=0 and b.tick>=breath_at:
		cue("breath",1,breath_at)
		kick=1
		breath_at=-1
	last_event=b.events.size()

func attach(sim) -> void:
	# Seeking replaces the simulation. Discard pending voices and all earlier events.
	watching=sim.get_instance_id()
	last_event=sim.events.size()
	recent.clear()
	priority_until=0.0
	kick=0
	breath_at=sim.hazards.breath_due if "hazards" in sim and sim.hazards.breath_due else -1
	for v in playing:
		if v.group=="combat":v.p.stop()

func advance(game,delta: float) -> void:
	stamp+=delta
	prefs=game.profile.prefs
	var field: bool=game.page in ["field","drill"]
	var b=game.sim
	if watching!=b.get_instance_id():attach(b)
	var act: int=game.review_entry.act if game.replay_only else game.run.s.get("act",1)
	region=AMBIENT[clampi(act,1,3)-1]
	var boss: bool=(game.review_entry.node if game.replay_only else game.run.s.get("node",""))=="B"
	stage=("prepare" if game.phase=="ready" else "boss" if boss else "battle") if field else "route"
	frozen=not field or game.clock.paused or game.overlay!="" or game.dragging_time
	var quiet:=0.33 if frozen and field or field and game.phase=="done" else 1.0
	if stamp<priority_until:quiet*=.52
	for id in tracks:
		var p: AudioStreamPlayer=tracks[id]
		var goal:=0.0
		if id==region:goal=gain("ambience")*0.41*quiet
		if id==stage:goal=gain("music")*0.74*quiet
		var v:=move_toward(p.volume_linear,goal,delta*0.42)
		p.volume_linear=maxf(.00001,v)
		if goal>0 and not p.playing:p.play()
		if goal==0 and v<=.0001 and p.playing:p.stop()
	for i in range(playing.size()-1,-1,-1):
		var v: Dictionary=playing[i]
		var player: AudioStreamPlayer=v.p
		if not player.playing or frozen and v.group=="combat":
			player.stop()
			player.queue_free()
			playing.remove_at(i)
		else:
			player.volume_linear=v.volume*gain(v.group)*(.4 if stamp<priority_until and v.key=="weapon" else 1.)
	kick=maxf(0,kick-5*delta)
	if field and game.phase in ["battle","done"] and not frozen:
		_read_events(b)
	var shake:=kick*kick*4 if prefs.shake and not prefs.calm and not frozen else 0.0
	game.table.shake=Vector2(cos(stamp*114.0),sin(stamp*83.0))*shake
	if shake>0 or game.table.shaken:game.table.align_camera()

func _exit_tree() -> void:
	for node in get_children():
		node.stop()
		node.stream=null
	playing.clear()
	tracks.clear()
	clips.clear()
