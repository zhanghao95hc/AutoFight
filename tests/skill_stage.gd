extends "res://tests/act_play.gd"
# Deterministic T16 pairs. Only the test fixture changes initial mana.
# Units use the real decision loop, targets, simulation clock and combat HUD.
const Skill=preload("res://src/art/skills.gd")
const OUT="res://qa-output/px16/"
const SHOW=["U02","U04","U08","U09","U05","U06","U01","U03","U07","U10","U11","U12"]
var opts:=OS.get_cmdline_user_args()

func special_rows() -> Array:
	var rows:=[]
	var fx=g.table.signals
	for k in fx.impacts:
		var data:Color=fx.sprites.get_instance_custom_data(k)
		if data.r>=Skill.BASE:
			rows.append(int(data.r)-Skill.BASE)
			if "assist" in opts:verify(data.g<=.46,"reduced brightness")
	return rows

func freeze_fx() -> Array:
	var fx=g.table.signals
	var snapshot:=[]
	for k in fx.impacts:
		snapshot.append([fx.sprites.get_instance_transform(k),fx.sprites.get_instance_color(k),fx.sprites.get_instance_custom_data(k)])
	return snapshot

func check_beat(i:int,u,spell:bool) -> void:
	var p=g.table.pieces[1]
	var rows:=special_rows()
	if not spell:
		verify(rows.is_empty() and p.wind<0. and p.release_age<0.,u.code+" basic isolated "+str(i))
		return
	match i:
		9:
			verify(p.frame_index==19 and is_equal_approx(p.wind,.5) and Skill.spark(u.code) in rows,u.code+" wind "+str(rows))
			verify(Skill.CIRCLE+Skill.spark(u.code)-Skill.Art.LIGHT in rows,u.code+" wreath")
		15:
			if u.code in Skill.SHOTS:
				verify(Skill.SHOTS[u.code] in rows and p.frame_index==20,u.code+" travel "+str(rows))
				verify(Skill.TRAIL in rows and Skill.spark(u.code) not in rows,u.code+" wake replaces hand light")
				verify(rows.count(Skill.SHOTS[u.code])==(3 if u.code=="U04" else 1),u.code+" missile count")
		19:
			verify(p.frame_index==20 and p.release_age==1.,u.code+" release")
			verify(rows.count(Skill.art(u.code))==1,u.code+" single main impact "+str(rows))
			if u.code in ["U02","U04","U08","U09","U10"]:verify(rows.count(Skill.ACCENT)==2,u.code+" secondary contacts "+str(rows))
			if u.code in Skill.SHOTS:verify(Skill.SHOTS[u.code] not in rows,u.code+" projectile retired")
		31:
			if u.code!="U06":verify(Skill.art(u.code) in rows,u.code+" lingering "+str(rows))
		45:
			verify(rows.is_empty(),u.code+" settled "+str(rows))

func stage(id:String,spell:bool) -> void:
	var melee:=id in ["U01","U02","U05","U10","U12"]
	g.config=g.run.battle_data()
	g.config.army=[{"id":1,"code":id,"cell":"E5" if melee else "E6"}]
	var targets:=["E4","D5","F5"] if melee else ["E4","D4","F4"]
	if id in ["U03","U08"]:targets=["E4","E3","E2"]
	for i in targets.size():
		g.config.army.append({"id":101+i,"code":"E02","cell":targets[i]})
	g.sim=g.Act.new(g.config)
	var u=g.sim.unit(1)
	u.mp=u.cap if spell else 0
	if id=="U06":u.hp=roundi(u.max_hp*.5)
	# Hold the training targets for the first volley to isolate the single action.
	for foe in g.sim.targets(u,false):foe.next_ai=40
	g.table.framing="battle"
	g.table.reset_camera()
	g.table.attach(g.sim)
	g.selected=1
	g.phase="battle"
	g.clock.speed=1
	g.clock.paused=false
	g.clock.fraction=0.
	await frame()
	var name_id:=id+("-skill" if spell else "-basic")
	var film:bool="movie" in opts and id in SHOW.slice(0,6)
	var when:=0
	for i in 56:
		await frame(.025)
		if i==1:
			verify(u.act==(id if spell else "attack"),name_id+" opening "+u.act)
			when=u.due
			if spell:verify(when-u.start==8,name_id+" pre-cast")
		if "before" not in opts and i in [9,15,19,23,31,45]:check_beat(i,u,spell)
		if i in [9,15,19,23,31,39,45]:
			verify(root.get_texture().get_image().save_png(out+name_id+"-%02d.png"%i)==OK,"snapshot")
		if "pairs" in opts:
			# Fixed-camera crop of the real board. Retain full views at the
			# probes above, and an identically framed comparison for every unit.
			var path:=out+("skill/" if spell else "basic/")+"%04d.png"%(SHOW.find(id)*56+i)
			var crop:=root.get_texture().get_image().get_region(Rect2i(240,100,432,432))
			verify(crop.save_png(path)==OK,path)
		elif film:
			var file:=out+("skill/" if spell else "basic/")+"%04d.png"%(SHOW.find(id)*56+i)
			verify(root.get_texture().get_image().save_png(file)==OK,file)
		if i==19:
			var elapsed:float=g.sim_time
			g.clock.paused=true
			var pose:int=g.table.pieces[1].frame_index
			var cel:int=g.table.pieces[1].drawing
			var count:int=g.table.signals.impacts
			var fx:=freeze_fx()
			await frame(.15)
			verify(g.sim_time==elapsed and g.table.pieces[1].frame_index==pose and g.table.signals.impacts==count,"pause "+id)
			verify(g.table.pieces[1].drawing==cel,"held drawing "+id)
			verify(freeze_fx()==fx,"stationary colours, animation and transforms "+id)
			g.clock.paused=false
	var hits:=[]
	for e in g.sim.events:
		if e.src==1 and e.key in ["hit","shield","heal"]:hits.append([e.tick,e.skill])
	verify(not hits.is_empty() and hits[0][0]==when,name_id+" impact "+str(hits)+" expected "+str(when))
	print("DUEL ",name_id," ",when," ",hits," ",hash(g.sim.events))

func run() -> void:
	out=OUT+("baseline/" if "before" in opts else "assist/" if "assist" in opts else "current/")
	if "pairs" in opts:
		out="res://qa-output/casting/"+("before/" if "before" in opts else "after/")
		verify(root.size==Vector2i(1280,720),"paired crop uses 720p")
	for dir in [out+"basic",out+"skill","user://tests"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/skill-stage-%s"%OS.get_process_id())
	root.add_child(g)
	if "assist" in opts:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.calm=true
		g.profile.prefs.colors=true
		g.profile.prefs.numbers=false
	await frame()
	g.run.begin(17)
	g.run.enter("N1")
	g.sync_state(false)
	await frame()
	motion(Vector2(1,1))
	for id in SHOW:
		for spell in [false,true]:await stage(id,spell)
	print("DUELS ",checks," checks, ",failed," failures")
	await finish_checks()
