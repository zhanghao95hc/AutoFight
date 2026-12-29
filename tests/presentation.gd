extends "res://tests/act_play.gd"

const SETS=[[1,1,"N2B"],[1,6,"B"],[2,6,"B"],[1,4,"X"],[3,6,"B"]]
var cases:=0
var pixel_width:=0
var capture:=AudioEffectCapture.new()
var audio_peak:=0.0
var tick_hits:=0
var latencies: Array=[]

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/p3-render-%s-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	root.add_child(g)
	AudioServer.add_bus_effect(0,capture)
	for i in 16:await frame(.0167)
	var dims:=root.get_texture().get_image().get_size()
	pixel_width=dims.x
	out="res://qa-output/p3-%d-"%pixel_width
	print("RENDER ",dims,"  ",RenderingServer.get_video_adapter_name(),"  ",AudioServer.get_driver_name())
	verify(dims in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)],"target dimensions")
	await options()
	for i in SETS.size():await station(i)
	sample()
	latencies.sort()
	print("DRAG ms median ",latencies[20]," max ",latencies.max())
	verify(latencies[20]<100,"median drag response")
	print("MIX peak ",audio_peak," events ",g.mixer.heard," aligned ",tick_hits," clips ",g.mixer.clips.size())
	verify(audio_peak>.0001 and g.mixer.clips.size()==21,"mixed audio")
	verify(tick_hits>0,"tick cues")
	verify(cases==40,"40 camera combinations")
	print("PRESENTATION ",dims," ",cases," cases, ",checks," checks, ",failed," failures")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	await finish_checks()

func sample() -> void:
	var n:=capture.get_frames_available()
	if n>0:
		var buffer:=capture.get_buffer(n)
		for point in buffer:audio_peak=maxf(audio_peak,point.length())

func options() -> void:
	sample()
	await press("settings")
	for i in 3:
		await press("adjust:scale:10")
		await press("adjust:font:10")
	for id in ["slow","colors","coords","calm","numbers"]:await press("toggle:"+id)
	await photo("settings")
	await press("settings_tab:1")
	await press("adjust:music:-5")
	await photo("sound")
	await press("settings_tab:2")
	await press("bind:2")
	await key(KEY_W)
	var copy:=preload("res://src/run/profile.gd").new()
	copy.bind(g.archive)
	verify(copy.prefs.music==50 and copy.prefs.font==130 and copy.prefs.scale==130 and copy.prefs.coords and copy.keys[2]==KEY_W,"reload options")
	await press("close")
	await press("atlas")
	await photo("unseen")
	await press("close")
	g.run.begin(77)
	g.run.enter("N1")
	g.sync_state()
	await frame()
	verify(g.sim.unit(g.selected).code=="E02","first threat")
	await key(KEY_W)
	verify(g.table.rotation_index==3,"remapped left")
	await key(KEY_Q)
	verify(g.table.rotation_index==3,"old binding released")
	await press("camera")
	await photo("large")
	await press("pause")
	await press("atlas")
	for i in 6:
		await press("atlas_tab:%d"%i)
		for code in g.profile.catalog[i]:
			verify(g.profile.title(code)!="空位" and g.profile.info(code).size()==3,"atlas "+code)
	await press("atlas_tab:2")
	await photo("atlas")
	await press("atlas_tab:0")
	await frame(.1)
	await photo("model")
	verify(g.hud.miniatures.size()==1,"atlas figure")
	await press("close")
	await press("settings")
	await press("defaults")
	await press("toggle:slow")
	await key(KEY_ESCAPE)
	verify(g.overlay=="pause","return to pause")
	await press("close")
	await press("buy:0")
	await press("buy:1")
	await press("merge")
	await frame(.1)
	await photo("branches")
	verify(g.hud.miniatures.size()==2,"two previews")
	await press("close")
	copy.bind(g.archive)
	verify(copy.found.has("U01") and copy.found.has("E02"),"atlas preserved")
	sample()

func check_board(place: String,limit: int) -> void:
	for y in 8:
		for x in 10:
			var p:=Vector2i(x,y)
			var pt:=g.table.screen(p)
			verify(g.table.cell_at(pt)==p and pt.x>=0 and pt.x<1226 and pt.y>=74 and pt.y<limit,place+" projection "+Grid.label(p)+" "+str(pt))
	for i in g.hud.tag_count:
		var tag: Rect2=g.hud.label_rects[i]
		verify(tag.position.y>=74 and tag.end.y<=limit and tag.position.x>=0 and tag.end.x<=1226,place+" bars "+str(tag))
		for j in i:verify(not tag.intersects(g.hud.label_rects[j]),"overlap "+place)
	for unit in g.sim.units:
		if unit.hp>0 and unit.act not in ["walk","leap"]:
			var piece=g.table.pieces[unit.id]
			verify(piece.visible and piece.position.distance_to(g.table.pos(unit.pos))<.001,place+" ground "+unit.code)
			if g.phase=="ready":verify(g.table.pick(g.table.screen(unit.pos))==unit.id,place+" pick "+unit.code)

func turn_to(turn: int,far: bool) -> void:
	g.table.rotation_index=turn
	g.table.zoom=.76 if far else 1.09
	g.table.pan=Vector2.ZERO
	g.table.align_camera()
	await frame()

func station(i: int) -> void:
	var spec: Array=SETS[i]
	var j=g.run
	j.begin(55)
	j.s.act=spec[0]
	j._region()
	j.s.stage=spec[1]
	j._options()
	verify(j.enter(spec[2]),"test location")
	for hero in j.s.army:
		hero.star=2
		hero.branch="A"
	g.sync_state(false)
	var id: String=g.sim.grid.map_id
	verify(id=="M0"+str(i+1),"map "+id)
	await frame()
	await press("turn:1")
	verify(g.table.rotation_index==1,"click turn")
	await press("zoom:-0.08")
	verify(is_equal_approx(g.table.zoom,.92),"click zoom")
	await press("camera")
	var start_y: float=0
	for k in 8:
		await turn_to(k%4,k>=4)
		check_board(id+" prep",641)
		if k==0:start_y=g.table.screen(Vector2i(9,0)).y
		if k==4:verify(absf(start_y-g.table.screen(Vector2i(9,0)).y)>2,"zoom changed")
		var dst:="D7" if k%2==0 else "E6"
		var before:=Time.get_ticks_usec()
		await drag(1,dst)
		latencies.append((Time.get_ticks_usec()-before)*.001)
		verify(j.find(1).cell==dst and g.sim.unit(1).pos==Grid.cell(dst),"landed "+id+dst)
		for shop in 5:verify(g.hud.buttons.has("buy:"+str(shop)),"visible contract")
		verify(g.hud.buttons.has("primary"),"visible start")
		if pixel_width==1920 and k in [0,1,2,3]:await photo(id+"-ready"+str(k))
	await press("primary")
	await press("primary")
	g.clock.speed=4
	for step in 260:
		await frame(.05/g.clock.speed)
		if g.mixer.last_tick==g.sim.tick:tick_hits+=1
		if g.warning_active or g.phase=="done":break
	verify(g.warning_active and g.clock.speed==1 and g.slow_active,id+" warning "+str(g.sim.tick))
	var mark:=g.sim.tick
	if i==4:
		verify(g.mixer.last_tick==mark and g.mixer.breath_at==mark+36,"inhale/warning same tick")
	await press("primary")
	verify(g.clock.paused,"pause")
	for k in 8:
		await turn_to(k%4,k>=4)
		check_board(id+" warning",814)
		verify(g.sim.tick==mark and g.warning_active,"paused warning")
		if k==0 or pixel_width==1920 and k in [1,2,3,6]:await photo(id+"-alert"+str(k))
	await press("primary")
	var recovered:=false
	for step in 150:
		await frame(.05/g.clock.speed)
		if g.mixer.last_tick==g.sim.tick:tick_hits+=1
		if not g.slow_active and g.clock.speed==4:
			if i==4:verify(g.mixer.last_tick==mark+36 and g.mixer.breath_at==-1,"burst matches due step")
			recovered=true
			break
	verify(recovered,"restore speed "+id)
	for step in 25:
		if g.phase=="done":break
		await frame(6)
	verify(g.phase=="done","settled "+id)
	await press("stats")
	await press("report_side:1")
	verify(g.overlay=="stats" and g.report_side==1,"enemy stats")
	if i==4:await photo("stats")
	var foe=g.sim.units.filter(func(u):return u.enemy)[0]
	await press("report_unit:"+str(foe.id))
	verify(g.overlay=="log" and g.filter==2 and g.selected==foe.id,"filtered log")
	await press("close")
	var snapshot: Dictionary=j.s.duplicate(true)
	if i==3:
		var button_id: String=g.hud.buttons.keys().filter(func(k):return k.begins_with("cue:"))[0]
		await press(button_id)
		verify(g.replay_only and g.clock.paused,"report timeline")
	else:
		await press("review")
	var count: int=g.mixer.heard
	g.seek_review(mark)
	await frame()
	verify(count==g.mixer.heard and g.sim.tick==mark,"silent seek")
	for k in 8:
		await turn_to(k%4,k>=4)
		check_board(id+" review",776)
		verify(g.replay_only and g.warning_active,"review warning "+id)
		if k==4:await photo(id+"-replay")
		cases+=1
		print("T16 ",pixel_width," ",id," ",k%4*90," degrees ",g.table.zoom,"×  tick ",mark)
	await press("review_back")
	verify(snapshot==j.s,"review isolation")
	sample()
	if i==0 and j.s.last.win:
		await press("primary")
		await press("prize_info:0")
		await photo("compare")
		await press("close")
	g.home()
	await frame()
