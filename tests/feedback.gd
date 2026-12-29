extends "res://tests/act_play.gd"

# Separate from the 16:9 matrix, with pointer input in the wider viewport.
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	out="res://qa-output/p3-wide-"
	g=Game.new()
	g.archive=Archive.new("user://tests/p3-gallery-%s-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.auto_run=false
	root.add_child(g)
	for i in 20:await frame(.016)
	print("Wide render ",root.get_texture().get_image().get_size()," margin ",g.table.margin)
	verify(g.table.margin.x>0,"wide sides")
	await photo("title")
	await click(g.hud.buttons["settings"].get_center()+g.table.margin)
	verify(g.overlay=="settings","wide settings")
	await click(g.hud.buttons["close"].get_center()+g.table.margin)
	verify(not g.overlay,"wide close")
	var mixer=g.mixer
	mixer.stamp+=1
	mixer.frozen=false
	mixer.cue("strike",.1,1)
	mixer.stamp+=.05
	mixer.cue("arrow",.1,2)
	verify(mixer.heard==1,"merged hit")
	for i in 5:
		mixer.stamp+=.12
		mixer.cue("strike",.1,i+4)
	verify(mixer.heard==4,"four concurrent hits")
	mixer.cue("inhale",.1,10)
	verify(mixer.heard==5 and mixer.last_tick==10,"warning reserved")
	g.profile.prefs.master=0
	mixer.cue("guard",.1,11)
	verify(mixer.heard==5,"mute prevents playback")
	for i in 40:await frame(.02)
	verify(not mixer.tracks.route.playing and not mixer.tracks.river.playing,"quiet buses")
	g.profile.prefs.master=80
	var canvas:=Image.create(1500,900,false,Image.FORMAT_RGBA8)
	canvas.fill(Color("#0f2029"))
	g.do_action("atlas")
	var n:=0
	for cat in [0,1,4,5]:
		g.do_action("atlas_tab:"+str(cat))
		for i in g.profile.catalog[cat].size():
			var code: String=g.profile.catalog[cat][i]
			g.profile.found[code]=true
			g.do_action("atlas_id:"+str(i))
			await frame(.05)
			await frame(.05)
			var thumb: Image=g.hud.miniatures[0].get_texture().get_image()
			verify(thumb.get_used_rect().get_area()>3500,"miniature "+code)
			thumb.resize(150,150,Image.INTERPOLATE_LANCZOS)
			thumb.convert(Image.FORMAT_RGBA8)
			canvas.blend_rect(thumb,Rect2i(0,0,150,150),Vector2i(150*(n%10),floori(n/10.0)*150))
			n+=1
			if code in ["U09A","B03"]:await photo(code)
	verify(n==55,"12 + 24 + 15 + 4")
	verify(canvas.save_png(out+"figures.png")==OK,"model roster")
	for cat in [2,3]:
		for code in g.profile.catalog[cat]:g.profile.found[code]=true
		g.do_action("atlas_tab:"+str(cat))
		await photo("icons-"+str(cat))
	g.do_action("close")
	g.run.begin(234)
	g.run.enter("N1")
	g.sync_state(false)
	await frame()
	verify(not g.hud.miniatures,"gallery released")
	await photo("prep")
	var a: Vector2=g.table.screen(g.sim.unit(1).pos)+g.table.margin
	var b: Vector2=g.table.screen(Grid.cell("D7"))+g.table.margin
	motion(a)
	mouse(a,true)
	motion(b)
	await frame()
	verify(g.drag_id==1,"wide pointer")
	mouse(b,false)
	await frame()
	verify(g.run.find(1).cell=="D7","wide drop")
	var same: Vector2=g.table.screen(Grid.cell("D7"))+g.table.margin
	await click(same)
	await click(same)
	verify(not g.details_open and g.hud.buttons.has("panel"),"click again to release selection")
	await click(same)
	verify(g.details_open and g.inspect_id==1,"reopen details")
	var p=g.profile
	p.prefs.music=35
	p.save_options()
	p.prefs.music=65
	p.save_options()
	FileAccess.open(g.archive.path+".options",FileAccess.WRITE).store_string("broken")
	var copy:=preload("res://src/run/profile.gd").new()
	copy.bind(g.archive)
	verify(copy.prefs.music==35,"backup options")
	print("FEEDBACK ",checks," checks, ",failed," failures")
	await finish_checks()
