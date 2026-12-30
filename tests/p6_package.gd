extends Node
# Added only by build_p6 -Probe, to an export with a unique data directory.
# All actions still go through the game's commands, sim, persistence and renderer.
var g
var stage: String
var bot
var folder: String

func _ready() -> void:
	if OS.is_debug_build():return
	call_deferred("run")

func fail(reason: String) -> void:
	printerr("FAIL ",stage," ",reason)
	get_tree().quit(1)

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path:=folder.path_join(label+".png")
	if get_viewport().get_texture().get_image().save_png(path)!=OK:fail(path)

func run() -> void:
	if not "AutoFight-P6QA-" in OS.get_user_data_dir() or OS.is_debug_build():
		fail("requires isolated release")
		return
	var args:=OS.get_cmdline_user_args()
	stage=args[0] if args else ""
	folder=OS.get_executable_path().get_base_dir().get_base_dir()
	g=get_tree().current_scene
	g.auto_run=false
	bot=load("res://route_strategy.gd").new()
	bot.j=g.run
	var j=g.run
	await RenderingServer.frame_post_draw
	print("P6 QA ",stage," clips=",g.mixer.clips.size())
	if g.mixer.clips.size()!=21 or ResourceLoader.exists("res://tests/act_play.gd"):
		fail("resources")
		return
	if stage in ["upgrade","rollback","reopen"]:
		if not g.resume_data or g.resume_data.rules!="journey-0.5":
			fail("missing 0.6.0 save")
			return
		g.do_action("continue")
		if stage=="upgrade":
			if j.s.phase!="prep":
				fail("old prep")
				return
			g.fight()
			g.advance(1.1)
			g.advance(2.85)
			if not g.save_leave() or g.sim.tick!=57:
				fail("upgrade write")
				return
		elif stage=="rollback":
			if j.s.phase!="prep" or j.s.tick!=0:
				fail("rollback prep")
				return
		elif not g.clock.paused or g.sim.tick!=57:
			fail("reopen combat")
			return
		await capture(stage)
		print("PASS ",stage," phase=",j.s.phase," tick=",j.s.tick," rules=",j.s.rules)
		g.shutdown()
		return
	if stage=="interrupt":
		if g.resume_data:
			fail("requires empty slot")
			return
		g.do_action("begin")
		g.seed_text="4"
		g.do_action("new")
		var first: Dictionary=j.s.duplicate(true)
		g.do_action("enter:N1")
		if not g.persistence.pending or first!=j.s or g.archive.restore():
			fail("write lock")
			return
		await capture("locked")
		for i in 400:
			if FileAccess.file_exists(folder.path_join("release")):break
			await get_tree().create_timer(.05).timeout
		g.do_action("save_again")
		if g.persistence.pending or g.archive.restore()!=first or not bot.route():
			fail("save retry")
			return
		g.sync_state()
		bot.prepare()
		g.build_prep()
		g.fight()
		g.advance(1.1)
		g.advance(5)
		g.advance(.85)
		if g.sim.tick!=117 or g.archive.restore().tick!=100:
			fail("checkpoint")
			return
		print("PASS locked write, retry and checkpoint")
		var marker:=FileAccess.open(folder.path_join("ready"),FileAccess.WRITE)
		marker.store_string(str(OS.get_process_id()))
		marker.close()
		await get_tree().create_timer(15).timeout
		fail("stop timed out")
		return
	if stage=="recovered":
		g.do_action("continue")
		if not g.clock.paused or g.sim.tick!=100 or j.s.phase!="combat" or not j.s.history.is_empty():
			fail("checkpoint lost")
			return
		g.primary()
		g.advance(76)
		if j.s.phase!="report" or not j.s.last.win or j.s.history.size()!=1 or g.archive.restore()!=j.s:
			fail("duplicate or incomplete settlement")
			return
		print("PASS recovered tick=100 records=1 fire=",j.s.fire)
		g.shutdown()
		return
	if stage=="material":
		await material()
		return
	if stage=="cold":
		await cold()
		return
	if stage=="create":
		if g.resume_data:
			fail("dirty probe")
			return
		g.do_action("begin")
		g.seed_text="4"
		g.do_action("new")
		if not bot.route():
			fail("opening")
			return
		g.sync_state()
		bot.prepare()
		g.build_prep()
		g.fight()
		g.advance(1.1)
		g.advance(6)
		await capture("suspend")
		if g.sim.tick!=120 or not g.save_leave():
			fail("suspend "+str(g.sim.tick))
			return
		print("PASS create tick=120")
		g.shutdown()
		return
	if stage!="resume":
		fail("unknown operation")
		return
	g.do_action("continue")
	if not g.clock.paused or g.sim.tick!=120 or j.s.phase!="combat":
		fail("resume")
		return
	g.primary()
	var victories:=0
	var fireouts:=0
	for i in 160:
		var ok:=true
		match j.s.phase:
			"map":ok=bot.route()
			"cross":ok=j.cross()
			"reward":ok=j.claim(bot.prize())
			"prep":
				bot.prepare()
				g.build_prep()
				g.fight()
				g.advance(1.1)
				continue
			"combat":
				for k in 80:
					if g.phase=="done":break
					g.advance(1)
				if g.phase!="done" or not j.s.last.win or g.sim.broken_chain:
					fail("combat "+str(i))
					return
				victories+=1
				await RenderingServer.frame_post_draw
				continue
			"report":
				g.primary()
				if g.page=="beacon":
					await capture("beacon")
					g.do_action("finish")
				continue
			"won":
				await capture("won")
				if j.s.act!=3 or victories!=12 or g.archive.restore()!=j.s:
					fail("victory")
					return
				g.home()
				g.do_action("begin")
				g.seed_text="17"
				g.do_action("new")
				g.do_action("enter:N1")
				for attempt in 3:
					g.fight()
					g.advance(1.1)
					g.advance(.5)
					g.do_action("yield_battle")
					g.primary()
					fireouts+=1
				await capture("lost")
				if j.s.phase!="lost" or j.s.fire!=0 or g.archive.restore()!=j.s or g.archive.book().rows.size()!=2:
					fail("loss "+str(j.s.phase))
					return
				print("PASS resume tick=120 victories=",victories," forfeits=",fireouts," records=2")
				g.shutdown()
				return
			_:ok=false
		if not ok or g.persistence.pending or g.last_error:
			fail("action "+str(i))
			return
		g.sync_state()
	fail("timeout")

func cold() -> void:
	var sample:=FileAccess.open(folder.path_join("sample.dat"),FileAccess.READ)
	if not sample:
		fail("no sample")
		return
	var data: Array=sample.get_var()
	sample.close()
	g.run.s=data[0]
	g.sync_state(false)
	for index in [7,11,12]:
		var target: int=g.run.s.history[index].tick
		var exact: Array=[]
		var feedback: Array=[]
		for count in 20:
			g.tape.clear()
			g.start_review(index)
			g.clock.paused=true
			await RenderingServer.frame_post_draw
			var began:=Time.get_ticks_usec()
			g.request_seek(target)
			g.advance(0)
			await RenderingServer.frame_post_draw
			feedback.append((Time.get_ticks_usec()-began)*.001)
			if g.tape.cursor!=target:
				fail("cursor")
				return
			while g.tape.working:
				g.advance(0)
				await RenderingServer.frame_post_draw
			exact.append((Time.get_ticks_usec()-began)*.001)
			if g.sim.tick!=target or g.sim.events!=data[1][index] or g.mixer.last_event!=g.sim.events.size():
				fail("stream "+str(index))
				return
		feedback.sort()
		exact.sort()
		print("COLD ",get_viewport().size," station=",index," n=",exact.size()," feedback_p95=",feedback[18]," exact_p95=",exact[18]," max=",exact[19])
	print("PASS cold")
	g.shutdown()

# Silent reference footage, using the release renderer and legal commands only.
var frame_index:=0
func take(count: int) -> void:
	for i in count:
		g.advance(1./30.)
		await RenderingServer.frame_post_draw
		var file:=folder.path_join("frames/%04d.jpg"%frame_index)
		if get_viewport().get_texture().get_image().save_jpg(file,.97)!=OK:
			fail("capture")
			return
		frame_index+=1

func move_lanes() -> bool:
	var posts:=["D6","H6","B7","I7","C6","G7","A7","J7"]
	var team: Array=g.run.front()
	for i in team.size():
		if team[i].cell!=posts[i] and not g.run.deploy(team[i].id,posts[i]):return false
	g.build_prep()
	return true

func material() -> void:
	var j=g.run
	if DirAccess.make_dir_absolute(folder.path_join("frames"))!=OK or g.resume_data:
		fail("fresh export required")
		return
	await take(45)
	g.do_action("begin")
	g.do_action("company:1")
	g.seed_text="32"
	g.do_action("new")
	bot.extra=true
	var changed:=false
	var fought:=0
	for i in 160:
		var ok:=true
		match j.s.phase:
			"map":
				if j.s.act==2 and j.s.stage==1:
					await capture("route")
					await take(60)
				ok=bot.route()
			"cross":ok=j.cross()
			"reward":ok=j.claim(bot.prize())
			"prep":
				bot.prepare()
				g.build_prep()
				if j.s.act==3 and j.s.node=="X" and j.s.attempt and not move_lanes():
					fail("real deploy")
					return
				if j.s.act==1 and j.s.node=="B":
					await capture("prepare")
					await take(60)
				g.fight()
				g.advance(1.1)
				continue
			"combat":
				if j.s.node=="B":
					g.advance(4.25)
					if j.s.act==3:
						await take(30)
						await capture("inhale")
						await take(90)
					else:await take(90)
				for step in 78:
					if g.phase=="done":break
					g.advance(1)
				if g.phase!="done" or g.sim.broken_chain:
					fail("battle")
					return
				fought+=1
				continue
			"report":
				if not j.s.last.win:
					if changed or j.s.act!=3 or j.s.node!="X":
						fail("unexpected defeat %d-%s"%[j.s.act,j.s.node])
						return
					var before: Dictionary=j.s.duplicate(true)
					await capture("original")
					await take(75)
					g.start_trial()
					if not move_lanes():
						fail("trial deploy")
						return
					await take(45)
					g.fight()
					g.advance(1.1)
					await take(60)
					g.advance(77)
					await take(75)
					await capture("adjusted")
					if not g.trial_outcome.win or g.official.s!=before:
						fail("trial")
						return
					g.end_trial()
					changed=true
				g.primary()
				if g.page=="beacon":
					await take(100)
					if g.page=="beacon":g.do_action("finish")
				continue
			"won":
				await take(65)
				await capture("ending")
				if not changed or fought!=16:
					fail("route")
					return
				print("PASS material frames=",frame_index," fights=",fought)
				g.shutdown()
				return
			_:ok=false
		if not ok or g.persistence.pending or g.last_error:
			fail("command "+str(i))
			return
		g.sync_state()
	fail("timeout")
