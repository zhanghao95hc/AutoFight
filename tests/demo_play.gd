extends "res://tests/full_play.gd"

# T17. Only seed a file when testing an old build. All transitions use visible UI.
func boot(slot: Archive) -> void:
	if g:
		g.queue_free()
		await process_frame
		await create_timer(.2).timeout
	g=Game.new()
	g.auto_run=false
	g.archive=slot
	root.add_child(g)
	for i in 8:
		await frame(1.0/60.0)

func fresh(expected: int,previous: String,found: Dictionary) -> void:
	var s=g.run.s
	verify(s.seed==expected and s.run_id!=previous and s.rules==Player.Journey.RULES,"new seed and run identity")
	verify(s.gold==10 and s.fire==3 and s.history.is_empty() and not s.relics and not s.bag,"reset resources")
	verify(s.army.size()==3 and s.army.all(func(u):return u.gear.is_empty() and u.star==1),"reset party")
	verify(g.profile.found.has_all(found.keys()) and g.archive.restore()==s,"atlas and saved state")

func restart() -> void:
	var completed: Dictionary=g.archive.restore()
	var found: Dictionary=g.profile.found.duplicate()
	verify(completed.phase=="won" and completed.relics and found.has("B03"),"win and discoveries")
	await press("continue")
	await press("same")
	verify(g.seed_text=="17" and g.company==completed.contract,"same plan")
	await press("new")
	fresh(17,completed.run_id,found)
	await press("enter:N1")
	verify(g.run.s.shop.size()==5 and g.sim.unit(101).max_hp==1802,"current balance")
	# Exhaust all three fires by allowing a lone ranged unit to fight.
	for id in [2,3]:
		await person(id)
		await press("bench")
	for fire in [2,1,0]:
		await press("primary")
		await frame(1.1)
		await frame(76.0)
		await frame()
		verify(g.sim.outcome=="loss" and g.run.s.fire==fire and g.run.s.phase=="report","natural loss")
		if fire==1:
			await resume_at("report")
			verify(g.run.s.history.size()==2 and g.run.s.fire==1,"no duplicate loss")
		await press("primary")
	verify(g.page=="lost" and g.archive.book().rows.size()==2,"fire exhausted")
	var lost_id: String=g.run.s.run_id
	await photo("loss")
	await press("home")
	await boot(g.archive)
	await press("book")
	verify(g.book.rows.size()==2 and g.book.rows[0].id==lost_id and g.book.rows[1].id==completed.run_id,"two distinct records")
	await press("past:1")
	await photo("records")
	await press("past:0")
	await press("latest")
	await press("records")
	await press("playback:0")
	await press("review_back")
	await press("home")
	await press("atlas")
	await photo("atlas")
	await press("close")
	await press("begin")
	await press("random")
	var random_seed:=int(g.seed_text)
	verify(random_seed>=1000 and random_seed!=17,"random seed")
	await press("new")
	fresh(random_seed,lost_id,found)
	await press("pause")
	await press("home")
	await press("begin")
	await press("new")
	verify(g.overlay=="ask","overwrite prompt")
	await key(KEY_ESCAPE)
	verify(g.archive.restore().seed==random_seed,"cancel protects active run")
	print("T17 victory, same seed, fire exhausted, records, atlas, random seed, cancel passed")

func legacy_resume() -> void:
	var slot:=g.archive
	if "--p3-slot" in OS.get_cmdline_user_args():
		var snapshot:=Archive.new("res://qa-output/p3-demo-slot").restore()
		verify(snapshot and slot.store(snapshot),"authentic P3 fixture")
	else:
		var j:=Player.Journey.new()
		j.begin(42)
		j.s.rules=Player.Journey.LEGACY
		j.s.content=4209395623
		j.enter("N1")
		j.deploy_lock()
		j.s.tick=45
		verify(slot.store(j.s),"reconstructed P3 fixture")
	if failed:return
	await boot(slot)
	await photo("old")
	await press("continue")
	verify(g.clock.paused and g.sim.tick==45 and g.sim.unit(101).max_hp==612,"resume old rule set")
	await press("primary")
	await frame(76.0)
	await frame()
	var paid: Dictionary=slot.restore()
	verify(paid.phase=="report" and paid.history.size()==1 and paid.paid==paid.token,"old settlement")
	await resume_at("report")
	verify(slot.restore()==paid and g.run.s==paid and g.sim.unit(101).max_hp==612,"report reload")
	await press("primary")
	await press("claim:0")
	await press("enter:N2A")
	verify(g.run.s.rules==Player.Journey.LEGACY and not g.config.has("tuning"),"old next encounter")
	print("T17 legacy combat restored at 45, paid once, next encounter retained")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa-output"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	out="res://qa-output/p4-"
	await boot(Archive.new("user://tests/demo-%s-%d"%[OS.get_process_id(),Time.get_ticks_usec()]))
	verify(g.page=="title" and not g.resume_data and not g.book.rows and not g.profile.found,"empty install")
	await photo("title")
	await expedition(1,false)
	if not failed:await restart()
	if not failed:await legacy_resume()
	verify(not g.last_error,"no save error")
	print("DEMO UI ",checks," checks, ",failed," failures")
	await finish_checks()
