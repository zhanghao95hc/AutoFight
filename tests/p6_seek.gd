extends "res://tests/p5_review.gd"

func probe(index: int) -> void:
	var entry: Dictionary=g.run.s.history[index]
	var b=Cases.finish(entry.input)
	var expected:=signature(b)
	var flashes: Array=[]
	var elapsed: Array=[]
	for i in 20:
		g.tape.clear()
		g.start_review(index)
		g.clock.paused=true
		await frame()
		var start:=Time.get_ticks_usec()
		g.request_seek(entry.tick)
		await frame()
		flashes.append((Time.get_ticks_usec()-start)*.001)
		verify(g.tape.cursor==entry.tick and g.tape.working!=null,"first feedback")
		var count:=0
		while g.tape.working and count<1000:
			await frame()
			count+=1
		elapsed.append((Time.get_ticks_usec()-start)*.001)
		verify(not g.tape.working and g.sim.tick==entry.tick and signature(g.sim)==expected and g.sim.events==b.events,"cold exact "+str(index))
		verify(g.mixer.last_event==g.sim.events.size(),"no stale sounds")
	print("COLD ",root.size," station=",index," n=",elapsed.size()," feedback_p95=",percentile(flashes)," exact_p95=",percentile(elapsed)," max=",elapsed.max())
	g.tape.clear()
	g.start_review(index)
	g.request_seek(entry.tick)
	await frame()
	g.request_seek(37)
	await frame()
	verify(not g.tape.working and g.sim.tick==37,"latest seek wins")
	g.request_seek(entry.tick-100)
	g.primary()
	await wait_seek()
	verify(g.sim.tick==entry.tick-100 and not g.clock.paused,"play queued during seek")
	await frame(1)
	verify(g.sim.tick==entry.tick-80,"queued playback advances from target")
	g.tape.clear()
	g.start_review(index)
	g.request_seek(entry.tick)
	await frame()
	g.do_action("review_back")
	await frame()
	verify(not g.replay_only and not g.tape.working,"exit cancels")

func run():
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/p6-seek-%s"%OS.get_process_id())
	root.add_child(g)
	g.run.s=Cases.campaign(4,0,false)
	var cfg:=Cases.timeout_input()
	g.run.s.history.append({"token":"test","input":cfg,"node":"B","act":1,"win":true,"first_loss":-1,"casualties":0,"tick":1500})
	g.sync_state(false)
	var before:=g.run.s.duplicate(true)
	await frame()
	for i in [7,11,12]:await probe(i)
	verify(before==g.run.s,"read only")
	print("P6 SEEK ",checks," checks, ",failed," failures")
	await finish_checks()
