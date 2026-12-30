extends "res://tests/act_play.gd"
const Cases=preload("res://tests/p5_common.gd")
const Advice=preload("res://src/run/advice.gd")
var lead: Array=[]

func check_report(c: int) -> void:
	var f: Dictionary=g.evidence()
	var events: Array=g.sim.events
	var kills:=events.filter(func(e):return e.key=="death" and g.sim.unit(e.dst).enemy and not g.sim.unit(e.dst).derived)
	verify(f.kill_tick==(-1 if not kills else kills[0].tick),"first enemy")
	var losses:=events.filter(func(e):return e.key=="death" and not g.sim.unit(e.dst).enemy and not g.sim.unit(e.dst).derived)
	verify(f.lost==(-1 if not losses else losses[0].tick),"first loss")
	var shots:=events.filter(func(e):return e.tick==f.at and e.key=="hit" and e.skill=="attack" and e.lost>0 and not g.sim.unit(e.src).enemy)
	verify(f.position!="" and not shots.is_empty(),"shot source "+str(c))
	var before:=g.run.s.duplicate(true)
	var at: int=f.at if g.run.s.last.win else f.lost
	if at>=0:
		var to:=maxi(0,at-60)
		await press("cue:%d-fact"%to)
		for i in 300:
			if not g.tape.working:break
			await frame()
		verify(g.sim.tick==to and g.clock.paused,"three seconds before")
		await press("review_back")
	if not g.run.s.last.win:
		await press("trial")
		verify(g.official!=null and g.phase=="ready","trial")
		await drag(g.run.front()[0].id,"J8")
		await press("primary")
		await frame(1.1)
		await frame(77)
		await photo("trial")
		await press("trial_back")
		verify(not g.official and g.changes,"trial kept one adjustment")
	verify(before==g.run.s and before==g.archive.restore(),"report read-only")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p6/"+str(root.size.x)+"-"
	g=Game.new()
	g.auto_run=false
	g.archive=Archive.new("user://tests/preview-p6-"+str(OS.get_process_id()))
	root.add_child(g)
	await frame()
	await photo("title")
	await press("settings")
	await press("quality")
	verify(g.profile.prefs.low,"low")
	await photo("settings")
	await press("close")
	await press("atlas")
	await press("atlas_tab:6")
	await photo("atlas")
	await press("close")
	for c in 3:
		g.company=c
		g.new_run(17)
		g.profile.prefs.font=130 if c else 100
		g.profile.prefs.scale=130 if c else 100
		g.profile.prefs.calm=c>0
		g.profile.prefs.colors=c>0
		g.profile.prefs.numbers=c==0
		await frame()
		await press("enter:N1")
		lead.append(Advice.tutorial(g.run,0)[0])
		await photo("lesson"+str(c))
		await press("primary")
		await frame(1.1)
		await frame(77)
		await frame()
		verify(g.phase=="done","direct opening")
		await photo("report"+str(c))
		await check_report(c)
	verify(lead[0]!=lead[1] and lead[1]!=lead[2] and lead[0]!=lead[2],"distinct objectives")
	g.company=0
	g.new_run(17)
	await frame()
	await press("enter:N1")
	for ally in g.run.front().slice(1):
		verify(g.run.deploy(ally.id,""),"bench deliberately")
	g.build_prep()
	await frame()
	await press("primary")
	await frame(1.1)
	await frame(77)
	await photo("defeat")
	verify(not g.run.s.last.win and g.run.s.fire==2,"earned loss")
	await check_report(3)
	g.run.s=Cases.campaign(4,0,false)
	g.sync_state(false)
	await photo("won")
	g.start_review(7)
	var reference=Cases.finish(g.review_entry.input)
	var revivals: Array=reference.events.filter(func(e):return e.get("revived",false))
	for i in revivals.size():
		var e: Dictionary=revivals[i]
		g.seek_review(e.tick)
		verify(g.sim.hazards.revivals==i+1 and e.restored==(5915 if i<2 else 2535),"revivals")
		if i==2:await photo("revival")
	g.seek_review(0)
	verify(g.sim.hazards.revivals==0,"rewind")
	g.start_review(11)
	g.seek_review(105)
	await photo("danger")
	print("P6 WINDOW ",checks," checks, ",failed," failures, aims=",lead," revivals=",revivals.size())
	await finish_checks()
