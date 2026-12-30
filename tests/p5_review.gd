extends "res://tests/act_play.gd"
const Cases=preload("res://tests/p5_common.gd")

func signature(b) -> int:
	var v: Array=[b.tick,b.outcome,b.events.size(),b.grid.tiles,b.hazards.breath_due,b.hazards.stops]
	for u in b.units:v.append([u.id,u.hp,u.pos,u.act,u.focus,u.mp,u.shields,u.burns,u.stun,u.stopped,u.free_at,u.damage,u.healed])
	return hash(v)

func percentile(times: Array) -> float:
	times.sort()
	return times[ceili(times.size()*.95)-1]

func check_sample(index: int) -> void:
	var entry: Dictionary=g.run.s.history[index]
	var reference:=Cases.Act.new(entry.input)
	var signatures: Array=[signature(reference)]
	while reference.tick<entry.tick and not reference.outcome:
		reference.step()
		signatures.append(signature(reference))
	var rng:=RandomNumberGenerator.new()
	rng.seed=109
	var start:=Time.get_ticks_usec()
	g.start_review(index)
	g.clock.paused=true
	await frame()
	var first:=(Time.get_ticks_usec()-start)*.001
	var times: Array=[]
	var move: Array=[]
	var bar: Rect2=g.hud.buttons.timeline
	for i in 121:
		var target:=roundi(entry.tick*i/20.0) if i<21 else rng.randi_range(0,entry.tick)
		var p:=Vector2(bar.position.x+bar.size.x*target/float(entry.tick),bar.get_center().y)
		start=Time.get_ticks_usec()
		mouse(bar.get_center(),true)
		for j in 5:motion(bar.get_center().lerp(p,(j+1)*.2))
		await frame()
		move.append((Time.get_ticks_usec()-start)*.001)
		start=Time.get_ticks_usec()
		mouse(p,false)
		await frame()
		times.append((Time.get_ticks_usec()-start)*.001)
		verify(g.sim.tick==target and signatures[target]==signature(g.sim),"frame %d expected %d got %d"%[index,target,g.sim.tick])
		verify(g.sim.events==reference.events.slice(0,g.sim.events.size()),"events %d / %d"%[index,target])
		verify(g.mixer.last_event==g.sim.events.size(),"audio seek")
	var cur:=percentile(move)
	var end:=percentile(times)
	print("REVIEW ",root.size," battle=",index," steps=",entry.tick," first_ms=",first," cursor_p95=",cur," seek_p95=",end," max=",times.max()," frames=",g.tape.frames.size())
	verify(cur<50 and end<100 and first<200,"response")
	g.seek_review(entry.tick)
	verify(g.sim.events==reference.events,"full stream after rewind")
	# Unlike normal review from the immediate report, a historical battle may
	# have no in-memory checkpoints yet. Report a first jump separately.
	g.tape.clear()
	g.start_review(index)
	var cold:=Time.get_ticks_usec()
	g.seek_review(entry.tick)
	await frame()
	print("COLD LAST ",index," ms=",(Time.get_ticks_usec()-cold)*.001)
	verify(g.sim.events==reference.events,"cold last frame")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p5/review-"+str(root.size.x)+"-"
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/review-test-"+str(OS.get_process_id()))
	root.add_child(g)
	var state:=Cases.campaign(4,0,false)
	g.run.s=state
	g.sync_state(false)
	var copy:=state.duplicate(true)
	await frame()
	for index in [7,11,0]:
		g.start_review(index)
		g.seek_review(1226 if index==7 else 105)
		await photo("case"+str(index))
		verify(g.review_number==index+1 and g.review_entry.opening.fire==3 and g.review_entry.opening.attempt==1,"opening fire and attempt")
		verify(g.review_entry.opening.gold==[1,5,4][[0,7,11].find(index)],"historic gold")
		verify(g.review_entry.input.cap==[4,7,8][[0,7,11].find(index)],"historic cap")
	for index in [7,11]:await check_sample(index)
	verify(copy==g.run.s,"no writes during review")
	var cfg:=Cases.timeout_input()
	var timeout=Cases.finish(cfg)
	verify(timeout.tick==1500,"time limit fixture")
	g.run.s.history.append({"token":"test","input":cfg,"node":"B","act":1,"win":true,"first_loss":-1,"tick":timeout.tick})
	await check_sample(12)
	await photo("legacy")
	g.run.s.history.pop_back()
	var late:=Cases.campaign(11,1,true)
	g.run.s=late
	g.sync_state(false)
	var last: Dictionary=late.history.back()
	g.start_review()
	await wait_seek()
	verify(g.review_entry.opening.attempt==2 and g.review_entry.opening.fire==1 and not last.win,"failed retry identity")
	verify(g.sim.tick==maxi(0,last.first_loss-60),"rewind to first formal casualty")
	g.run.s=state
	g.sync_state(false)
	for i in 30:
		g.start_review(i%12)
		g.do_action("review_back")
		await frame()
		verify(g.tape.frames.is_empty(),"release")
		if i in [4,14,29]:print("EXIT ",i+1," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," orphan=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," bytes=",OS.get_static_memory_usage())
	print("P5 REVIEW ",checks," checks, ",failed," failures")
	await finish_checks()
