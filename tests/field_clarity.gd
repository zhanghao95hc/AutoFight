extends "res://tests/field_art.gd"

var opt:=OS.get_cmdline_user_args()

func masks(label: String) -> void:
	var dir:=out+label+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var cam:Camera3D=g.table.camera
	var old_env:=cam.environment
	var old_mask:=cam.cull_mask
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color.BLACK
	cam.cull_mask=8
	var old:=[]
	g.hud.hide()
	for u in g.sim.units:
		if u.hp<=0:continue
		var actor:Node3D=g.table.pieces[u.id]
		if not actor.visible:continue
		var parts:=actor.find_children("*","GeometryInstance3D",true,false)
		for node in parts:
			old.append([node,node.material_override,node.layers])
			node.set_instance_shader_parameter("silhouette",1.)
			node.layers=8
		await RenderingServer.frame_post_draw
		var capture:=root.get_texture().get_image()
		verify(capture.save_png(dir+"%02d-%s.png"%[u.id,u.code])==OK,"mask")
		for node in parts:node.layers=1
	for item in old:
		item[0].set_instance_shader_parameter("silhouette",0.)
		item[0].layers=item[2]
	cam.environment=old_env
	cam.cull_mask=old_mask
	g.hud.show()
	await frame()

func sample_view(label: String) -> void:
	await take(label)
	print("EVENTS ",label," ",var_to_bytes(g.sim.events).hex_encode().sha256_text())
	var scale_px:float=float(root.size.x)/1600.
	var a:Vector2=g.table.project(Vector3.ZERO)
	var x:Vector2=g.table.project(Vector3.RIGHT)-a
	var y:Vector2=g.table.project(Vector3.BACK)-a
	var z:Vector2=g.table.project(Vector3.UP)-a
	var ui_area:=0.
	var drift:=0
	var n:=0
	for u in g.sim.units:
		if u.hp<=0:continue
		var r:Rect2=g.hud.label_rects[n]
		ui_area+=r.get_area()
		var p:Vector2=g.table.project(g.table.pieces[u.id].position)
		if absf(r.get_center().x-p.x)>x.length()*.4:
			drift+=1
			print("SHIFT ",label," ",u.id," ",u.code," ",r.get_center()-p)
		n+=1
	print("PROJECTION ",label," ",[x*scale_px,y*scale_px,z*scale_px]," UI ",roundi(ui_area*scale_px*scale_px)," shifted ",drift,"/",n)
	if "mask" in opt:await masks(label)

func run() -> void:
	var dir:="res://qa-output/px16/" if "px16" in opt else "res://qa-output/px15/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out=dir+str(root.size.x)+("-assist-" if "assist" in opt else "-")
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/lens-%s"%OS.get_process_id())
	root.add_child(g)
	if "assist" in opt:
		g.profile.prefs.font=130
		g.profile.prefs.scale=130
		g.profile.prefs.calm=true
		g.profile.prefs.colors=true
	await frame()
	if "movie" in opt:
		out=dir+"frames/"
		await film()
		return
	Cases.campaign(4,0,false,save_boss)
	for act in [2,3]:
		g.run.s=bosses[act].duplicate(true)
		g.sync_state(false)
		await frame()
		await press("review")
		g.seek_review(105 if act==3 else 85)
		await sample_view("warning"+str(act))
		if act==3 and "wing" in opt:
			g.seek_review(180)
			for u in g.sim.units:
				if u.code=="B03":g.selected=u.id
			await frame()
			var dragon=g.table.pieces[g.selected]
			verify(dragon.swing_type=="wing" and dragon.frame_index==18,"wing release after seek")
			await photo("wing")
		await press("review_back")
	await stress_board()
	g.profile.prefs.slow=false
	for step in 145:
		await frame(.05)
		if step in [46,84,129]:await sample_view("crowd"+str(step+1))
	print("CLARITY ",checks," checks, ",failed," failures")
	await finish_checks()
