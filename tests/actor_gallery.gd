extends "res://tests/act_play.gd"

# Pointer and keyboard checks on a private, partially discovered catalogue.
func capture(label:String) -> void:
	motion(Vector2.ZERO)
	await photo(label)
	for id in g.hud.buttons:
		var r:Rect2=g.hud.buttons[id]
		verify(Rect2(0,0,1600,900).encloses(r) and g.hud.action_at(r.get_center())==id,label+" "+id)

func run() -> void:
	var large:="large" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var folder:="res://qa-output/casting/gallery/" if "casting" in OS.get_cmdline_user_args() else "res://qa-output/actors/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	out=folder+str(root.size.x)+("-large-" if large else "-")
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/actors-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(g)
	if large:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.calm=true
	for id in ["U01","U02","U04","U05","U08","U01A","E04","B03"]:g.profile.found[id]=true
	var before:=g.profile.found.duplicate(true)
	var tick:int=g.sim.tick
	var state:=g.run.s.duplicate(true)
	await frame()
	await press("atlas")
	await press("atlas_id:2")
	verify("actor:open" not in g.hud.buttons and not g.hud.miniatures,"locked entry")
	await press("atlas_id:3")
	await capture("atlas")
	await press("actor:open")
	if not g.hud.showing_action or g.hud.miniatures.is_empty():
		verify(false,"preview should be open")
		await finish_checks()
		return
	var v=g.hud.miniatures[0]
	verify(v.code=="U04" and v.figure.calm==large,"archer uses current preferences")
	await frame(.30)
	verify(v.figure.drawing==27,"bow fully drawn")
	verify(v.effects.impacts==2 and v.effects.calm==large,"charge and wreath respect current preferences")
	await capture("draw")
	await press("actor:play")
	var stamp:float=g.hud.actor_tick
	await frame(.21)
	verify(g.hud.actor_tick==stamp and v.figure.drawing==27,"pause")
	await press("actor:step")
	verify(g.hud.actor_tick==7. and not g.hud.actor_playing,"one tick")
	await press("actor:speed")
	await press("actor:play")
	await frame(.1)
	verify(is_equal_approx(g.hud.actor_tick,8.) and v.figure.frame_index==20,"half speed release")
	verify(v.effects.impacts>=7,"three arrows, trails and wreath")
	await frame(.46)
	verify(v.effects.impacts>0,"impact in gallery")
	await capture("volley")
	await press("actor:speed")
	for i in 6:
		await press("actor:"+str(i))
		await frame([.15,.12,.24,.3,.14,.41][i])
		verify(g.hud.actor_motion==i and v.figure.visible,"action "+str(i))
		if i==1:verify(v.figure.frame_index in [3,4,5,6],"moving")
		if i not in [2,3]:verify(v.effects.impacts==0,"no residual effects after changing action")
		if i==4:verify(v.figure.frame_index==13,"reaction")
		if i==5:verify(v.figure.drawing==31,"ash")
	await frame(.21)
	verify(not v.figure.visible,"removed")
	await key(KEY_ESCAPE)
	verify(g.overlay=="atlas" and not g.hud.showing_action and g.atlas_index==3,"back to selection")
	verify(v.figure.visible and v.figure.frame_index in [0,1,2] and v.model.death<0,"portrait restored")
	verify(is_equal_approx(v.lens.size,v.framing),"portrait zoom restored "+str([v.lens.size,v.framing]))
	verify(v.effects.impacts==0 and is_zero_approx(v.lens.position.x),"effect and camera reset")
	for sample in [[0,1,"sword",.46],[0,7,"cannon",.4],[1,0,"branch",.52],[4,3,"raven",.36],[5,3,"dragon",.52]]:
		await press("atlas_tab:"+str(sample[0]))
		await press("atlas_id:"+str(sample[1]))
		await press("actor:open")
		await frame(sample[3])
		verify(g.hud.showing_action and g.hud.miniatures.size()==1,sample[2])
		if sample[0]==5:verify(not g.hud.buttons.has("actor:1"),"stationary boss")
		await capture(sample[2])
		await press("close")
	await press("close")
	verify(g.overlay=="" and g.hud.miniatures.is_empty(),"inactive viewports released")
	await press("atlas")
	await press("actor:open")
	mouse(Vector2(30,30),true,MOUSE_BUTTON_RIGHT)
	mouse(Vector2(30,30),false,MOUSE_BUTTON_RIGHT)
	await frame()
	verify(g.overlay=="atlas" and not g.hud.showing_action,"right-click returns to journal")
	await press("close")
	verify(g.profile.found==before and g.sim.tick==tick and g.run.s==state,"no discovery, battle or expedition edits")
	print("ACTOR GALLERY ",checks," checks, ",failed," failures")
	await finish_checks()
