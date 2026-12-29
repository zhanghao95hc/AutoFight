extends SceneTree

# V09 wall-clock soak. Run with --headless to keep the desktop free. The regular
# window and physical frame timing are verified separately in presentation/performance.
const Game=preload("res://src/expedition.gd")
const Bot=preload("res://tests/route_strategy.gd")
const Archive=preload("res://src/run/archive.gd")
var game: Game
var slot:=Archive.new("user://tests/soak-%s"%OS.get_process_id())
var battles:=0
var reviews:=0
var runs:=0
var restores:=0
var began:=0
var until:=0
var samples:=0
var short:=false

func _initialize() -> void:
	call_deferred("exercise")

func summary(tag: String) -> void:
	print(tag," elapsed=",snappedf((Time.get_ticks_msec()-began)*.001,.01)," runs=",runs," fights=",battles," reviews=",reviews," restores=",restores," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," orphan=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," memory=",OS.get_static_memory_usage())

func fail(reason: String) -> void:
	printerr("FAIL ",reason)
	quit(1)

func exercise() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var args:=OS.get_cmdline_user_args()
	var duration:=int(args[0]) if args else 7200
	short=duration<180
	Engine.max_fps=30 if short else 15
	game=Game.new()
	game.auto_run=false
	game.archive=slot
	root.add_child(game)
	await process_frame
	began=Time.get_ticks_msec()
	until=began+1000*duration
	summary("START")
	while Time.get_ticks_msec()<until:
		var bot:=Bot.new()
		bot.j=game.run
		bot.extra=runs%2==1
		var j=bot.j
		game.company=runs%3
		game.new_run(1+runs%60)
		for step in 160:
			if game.persistence.pending or game.last_error:
				fail("write failure")
				return
			var ok:=true
			match j.s.phase:
				"map":ok=bot.route()
				"cross":ok=j.cross()
				"reward":ok=j.claim(bot.prize())
				"prep":
					bot.prepare()
					game.build_prep()
					game.fight()
					game.advance(1.1)
					for tick in 780:
						if game.phase=="done":break
						game.advance(7.0 if short else .25)
						await process_frame
					if game.phase!="done" or game.sim.broken_chain or j.s.phase!="report":
						fail("battle")
						return
					battles+=1
					var entry: Dictionary=j.s.history.back()
					var events: Array=game.sim.events.duplicate()
					game.start_review()
					for fraction in [.4,.1,1.0]:
						game.seek_review(roundi(entry.tick*fraction))
						game.advance(0)
						await process_frame
					if game.sim.events!=events or j.s!=slot.restore():
						fail("replay drift")
						return
					reviews+=1
					game.do_action("review_back")
					if battles%4==0:
						game.home()
						game.resume_game()
						restores+=1
					if Time.get_ticks_msec()>=until:break
					continue
				"report":ok=j.dismiss()
				"won","lost":
					runs+=1
					if slot.book().rows.size()!=mini(runs,20):
						fail("record retention")
						return
					game.home()
					if runs<=3 or Time.get_ticks_msec()-began>=samples*300000:
						summary("CYCLE")
						samples=floori((Time.get_ticks_msec()-began)/300000.0)+1
					break
				_:ok=false
			if not ok:
				fail("invalid action")
				return
			game.sync_state()
			await process_frame
	if battles==0 or reviews!=battles or (not short and runs<3):
		fail("coverage")
		return
	game.home()
	if game.resume_data!=game.run.s:
		fail("reopen")
		return
	summary("SOAK PASS")
	for ext in ["",".atlas",".options",".records"]:
		for extra in ["",".bak",".tmp"]:
			var f: String=slot.path+ext+extra
			if FileAccess.file_exists(f):DirAccess.remove_absolute(f)
	game.shutdown()
