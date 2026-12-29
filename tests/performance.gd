extends "res://tests/act_play.gd"

const FRIENDS=["U01","U02","U03","U04","U05","U07","U09","U10"]
const ENEMIES=["E01","E03","E11","E15","E02","E06","E07","E05","E08","E14"]
var snapshot: Dictionary={}
var samples: Array=[]
var returns: Array=[]
var latencies: Array=[]

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	g=Game.new()
	g.archive=Archive.new("user://tests/measure-%s-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.auto_run=false
	root.add_child(g)
	for i in 32:await frame(.0167)
	print("HARDWARE ",OS.get_processor_name()," ",RenderingServer.get_video_adapter_name()," ",root.get_texture().get_image().get_size()," ",Engine.get_version_info().string)
	verify(root.get_texture().get_image().get_size()==Vector2i(1920,1080),"performance dimensions")
	g.run.begin(800)
	g.run.s.act=3
	g.run._region()
	g.run.s.stage=3
	g.run._options()
	g.run.enter("N3")
	g.run.s.army.clear()
	g.run.s.next=1
	for i in 8:g.run._add(FRIENDS[i],char(66+i)+("6" if i<4 else "8"))
	snapshot=g.run.s.duplicate(true)
	await load_board()
	for i in 95:await frame(.0167)
	out="res://qa-output/p3-"
	await photo("load")
	for speed in [1,4]:
		await load_board()
		await benchmark(speed)
	for i in 30:
		g.home()
		for n in 4:await frame(.016)
		await load_board()
		for n in 8:await frame(.25)
		verify(g.table.pieces.size()==34 and g.sim.units.size()==34,"all 34")
		for n in 5:await frame(.016)
		var row:=metrics()
		returns.append(row)
		print("CYCLE ",i+1," ",row)
	print("CACHED load ms p50 ",median(latencies)," max ",latencies.max())
	verify(latencies.max()<2000,"map transition")
	verify(returns.back()[0]-returns[4][0]<75 and returns.back()[1]-returns[4][1]<30,"stable object and resource count")
	print("PERFORMANCE ",checks," checks, ",failed," failures")
	await finish_checks()

func load_board() -> void:
	g.run.s=snapshot.duplicate(true)
	g.sync_state(false)
	await frame()
	var t0:=Time.get_ticks_usec()
	g.config=g.run.battle_data()
	g.config.army=g.run.front().duplicate(true)
	for i in 10:
		g.config.army.append({"id":101+i,"code":ENEMIES[i],"cell":char(65+i)+("3" if i<4 else "1")})
	# Raise HP in this test fixture only, to keep every actor on screen for the sample.
	g.sim=g.Act.new(g.config)
	for id in 8:
		for who in [id+1,id+101]:
			var u=g.sim.unit(who)
			g.sim._spawn(u,"S02" if id%2 else "S01",u.pos)
	for u in g.sim.units:
		u.max_hp=1000000
		u.hp=u.max_hp
	g.table.framing="battle"
	g.table.reset_camera()
	g.table.attach(g.sim)
	g.phase="battle"
	g.clock.speed=1
	g.clock.paused=false
	g.clock.fraction=0
	await frame()
	latencies.append((Time.get_ticks_usec()-t0)/1000.0)
	verify(g.sim.units.size()==34 and g.sim.units.filter(func(u):return u.derived).size()==16,"18 + 16")

func metrics() -> Array:
	return [int(Performance.get_monitor(Performance.OBJECT_COUNT)),int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),int(Performance.get_monitor(Performance.MEMORY_STATIC)/1024),int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1024),int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))]

func median(list: Array) -> float:
	var a:=list.duplicate()
	a.sort()
	return a[floori(a.size()*.5)]

func benchmark(speed: int) -> void:
	g.clock.speed=speed
	for n in 45:await frame(.016)
	var start:=g.sim.tick+g.clock.fraction
	var elapsed:=0
	var prev:=Time.get_ticks_usec()
	var dt:=.016
	samples.clear()
	while elapsed<6700000:
		await frame(dt)
		var end:=Time.get_ticks_usec()
		var span:=end-prev
		elapsed+=span
		samples.append(span)
		prev=end
		dt=span/1000000.0
	var expected:=floori(start+(.016+elapsed/1000000.0-dt)*speed*20+.0000001)
	verify(g.sim.tick==expected,"no dropped simulation steps")
	verify(g.sim.units.filter(func(u):return u.hp>0).size()==34,"34 survived")
	var low:=samples.duplicate()
	low.sort()
	low.reverse()
	low=low.slice(0,ceili(samples.size()*.01))
	var p50:=1000000.0/median(samples)
	var bottom:=1000000.0*low.size()/float(low.reduce(func(a,b):return a+b,0))
	print("SAMPLE ",speed,"x frames ",samples.size()," median %.2f slowest 1%% %.2f"%[p50,bottom]," steps ",g.sim.tick," expected ",expected," ",metrics())
	if speed==1:verify(p50>=60 and bottom>=40,"60/40")
