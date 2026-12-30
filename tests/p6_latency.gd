extends "res://tests/act_play.gd"
# Times include the real input dispatch, synchronous saves and a rendered frame.
var samples: Dictionary={}

func sample(label: String,began: int,warm: bool) -> void:
	if warm:return
	if not label in samples:samples[label]=[]
	samples[label].append((Time.get_ticks_usec()-began)*.001)

func measure(warm: bool) -> void:
	g.company=0
	g.new_run(17)
	await frame()
	var began:=Time.get_ticks_usec()
	await press("enter:N1")
	verify(g.run.s.phase=="prep","opening")
	sample("map",began,warm)
	began=Time.get_ticks_usec()
	await press("buy:0")
	verify(g.run.s.gold==7,"buy")
	sample("buy",began,warm)
	began=Time.get_ticks_usec()
	await person(1)
	sample("select",began,warm)
	began=Time.get_ticks_usec()
	await press("cmd:C01")
	verify(g.run.find(1).cmd=="C01","actual order")
	sample("order",began,warm)
	began=Time.get_ticks_usec()
	await drag(1,"J8")
	verify(g.run.find(1).cell=="J8","drop")
	sample("drag",began,warm)
	began=Time.get_ticks_usec()
	await press("primary")
	verify(g.run.s.phase=="combat","locked")
	sample("start",began,warm)
	await frame(1.1)
	await frame(.6)
	g.home()
	await frame()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/p6-times-"+str(OS.get_process_id()))
	root.add_child(g)
	for i in 4:await frame()
	var original:=root.size
	var low:=root.size.x==1280
	if low:
		await press("settings")
		await press("quality")
		await press("close")
	verify(g.profile.prefs.low==low,"quality")
	g.resize_window(Vector2i(50000,50000))
	verify(root.size==original and g.profile.warning!="","cannot go off screen")
	g.resize_window(Vector2i(1280,720))
	for i in 6:await frame()
	verify(root.size==Vector2i(1280,720),"recover")
	if not low:
		g.resize_window(original)
		for i in 6:await frame()
	verify(root.size==original,"restore size")
	for i in 32:
		await measure(i<2)
		if failed:break
	for label in samples:
		var times: Array=samples[label]
		times.sort()
		var limit:=2000 if label in ["map","start"] else 100
		print("LATENCY ",root.size," low=",low," ",label," n=",times.size()," p95=",times[ceili(times.size()*.95)-1]," max=",times.back())
		verify(times.size()==30 and times.max()<limit,label)
	print("P6 LATENCY ",checks," checks, ",failed," failures")
	await finish_checks()
